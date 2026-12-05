# Electronic countermeasures, point defense, and countermissile calculations.
# Pure combat logic with no scene dependencies so it can be verified headlessly.
class_name DefenseResolver
extends RefCounted

const DamageResolverType = preload("res://scripts/damage_resolver.gd")

const PD_COOLDOWN := 2.0        # HOUSE: seconds before a PD box can fire again
const ECM_COOLDOWN := 1.0       # HOUSE: terminal ECM processing window
const CM_COOLDOWN := 2.0
const CM_PER_ARRAY := 20        # HOUSE: countermissiles used by a full (100%) array per salvo
const DECOY_MIN_SALVO := 4      # HOUSE: decoys are spent automatically on salvos at least this big
const ESCORT_PD_RANGE := 3.0    # HOUSE: escorts share PD within this many hexes (book: adjacent, C5.143)

# Share of the array (%) a posture commits, by salvo size: [up to 4, 5-10, more than 10].
const CM_POSTURES := {
	"light": [20, 30, 50],
	"standard": [30, 60, 100],
	"heavy": [50, 100, 100],
}
const AUTO_CM_RANGE := 40.0         # HOUSE: auto CMs launch once a tracked salvo is this close
const AUTO_CM_LOCK_BASE := 1.5      # HOUSE: seconds of tracking needed before an automatic launch
const AUTO_CM_LOCK_PASSIVE := 1.5   # HOUSE: extra seconds when the salvo is coasting (passive track only)


static func parse_fraction(s: String) -> float:
	if "/" in s:
		var parts := s.split("/")
		return float(parts[0]) / float(parts[1])
	return float(s)


static func parse_fraction_any(x) -> float:
	if typeof(x) == TYPE_STRING:
		return parse_fraction(x)
	return float(x)


static func parse_ecm_rows(csv_rows: Array) -> Array:
	var out: Array = []
	for cells in csv_rows:
		var vals: Array = []
		for i in range(1, 26):
			vals.append(int(cells[i]))
		out.append({"n": int(cells[0]), "vals": vals})
	return out


static func parse_active_rows(csv_rows: Array) -> Array:
	var out: Array = []
	for cells in csv_rows:
		var vals: Array = []
		for i in range(1, 20):
			vals.append(int(cells[i]))
		out.append({"p": parse_fraction(str(cells[0])), "vals": vals})
	return out


# C5.125: salvo sizes without their own row are built from several rows (63 = row 60 + row 3).
static func ecm_kills(ecm_rows: Array, missiles_n: int, quality: int) -> int:
	if missiles_n <= 0 or ecm_rows.is_empty():
		return 0
	var q := clampi(quality, 1, 25)
	var left := missiles_n
	var kills := 0
	while left > 0:
		var best = null
		for row in ecm_rows:
			if int(row["n"]) <= left and (best == null or int(row["n"]) > int(best["n"])):
				best = row
		if best == null:
			break
		kills += int(best["vals"][q - 1])
		left -= int(best["n"])
	return mini(missiles_n, kills)


static func active_kills(active_rows: Array, missiles_n: int, probable: float, quality: int) -> int:
	if missiles_n <= 0 or probable <= 0.0 or active_rows.is_empty():
		return 0
	var best = active_rows[0]
	for row in active_rows:
		if absf(float(row["p"]) - probable) < absf(float(best["p"]) - probable):
			best = row
	var q := clampi(quality, 1, 19)
	return mini(missiles_n, int(best["vals"][q - 1]))


static func ecm_strength(ship: Dictionary, ewo_grade: String = "AVG", alert_mod: int = 0) -> int:
	var track: Array = ship["data"].get("defenses_ship", {}).get("ecm_track", [0]).duplicate()
	var damage_state = DamageResolverType.ensure_state(ship)
	var losses: int = int(damage_state.defense_box_losses("ecm_track"))
	while losses > 0 and not track.is_empty():
		track.pop_front()
		losses -= 1
	if track.is_empty():
		return 0
	# Electronic warfare officer (D1.142): Poor -1, Veteran +1, Elite +2, while the ECM track lasts.
	return int(track[0]) + int({"POOR": -1, "VETERAN": 1, "ELITE": 2}.get(ewo_grade, 0)) + alert_mod


static func ecm_status(ship: Dictionary, game_time: float) -> Dictionary:
	var remaining := maxf(0.0, float(ship.get("ecm_ready_at", 0.0)) - game_time)
	return {"ready": remaining <= 0.0, "remaining": remaining}


static func sum_mount_track(ship: Dictionary, key: String) -> float:
	var boxes: Array[float] = []
	for mname in ship["data"].get("mounts", {}).keys():
		var track = ship["data"]["mounts"][mname].get(key, [])
		for value in track:
			boxes.append(parse_fraction_any(value))
	boxes.sort()
	boxes.reverse()
	var damage_state = DamageResolverType.ensure_state(ship)
	var losses: int = int(damage_state.defense_box_losses(key))
	while losses > 0 and not boxes.is_empty():
		boxes.pop_front()
		losses -= 1
	var total := 0.0
	for value in boxes:
		total += value
	return total


static func effective_pd_boxes(ship: Dictionary) -> Array:
	var boxes: Array = ship.get("pd_boxes", [])
	var damage_state = DamageResolverType.ensure_state(ship)
	var losses: int = int(damage_state.defense_box_losses("pd_track"))
	var usable_count := maxi(0, boxes.size() - losses)
	return boxes.slice(0, usable_count)


static func pd_status(ship: Dictionary, game_time: float) -> Dictionary:
	var boxes := effective_pd_boxes(ship)
	var ready_count := 0
	var next_ready := 0.0
	for box in boxes:
		var remaining := maxf(0.0, float(box["ready_at"]) - game_time)
		if remaining <= 0.0:
			ready_count += 1
		elif next_ready <= 0.0 or remaining < next_ready:
			next_ready = remaining
	return {"ready": ready_count, "total": boxes.size(), "next": next_ready}


# HOUSE: commit one ready PD box per incoming missile so spare boxes stay ready for the next salvo.
static func allocate_pd_boxes(ship: Dictionary, missiles_n: int, game_time: float) -> Array:
	if missiles_n <= 0:
		return []
	var ready_boxes: Array = []
	for box in effective_pd_boxes(ship):
		if float(box["ready_at"]) <= game_time:
			ready_boxes.append(box)
	if ready_boxes.is_empty():
		return []
	return ready_boxes.slice(0, mini(missiles_n, ready_boxes.size()))


static func resolve_point_defense(ship: Dictionary, missiles_n: int, mql: int, game_time: float, active_rows: Array, rng: RandomNumberGenerator, on_wedge: bool = false, pd_cooldown: float = PD_COOLDOWN, ato_grade: String = "AVG", alert_mod: int = 0) -> Dictionary:
	var total_boxes := effective_pd_boxes(ship).size()
	if missiles_n <= 0:
		return {"kills": 0, "boxes": 0, "power": 0.0, "total_boxes": total_boxes}
	var committed := allocate_pd_boxes(ship, missiles_n, game_time)
	if committed.is_empty():
		return {"kills": 0, "boxes": 0, "power": 0.0, "total_boxes": total_boxes}
	var power := 0.0
	for box in committed:
		power += float(box["power"])
		box["ready_at"] = game_time + pd_cooldown
	# An Elite ATO adds one probable kill to point defense too (D1.143).
	if ato_grade == "ELITE":
		power += 1.0
	var kills := active_kills(active_rows, missiles_n, power, mql + DamageResolverType.roll_2d10_minus(rng) + alert_mod)
	if on_wedge:
		# C5.141: point defense kills are halved against missiles on the wedge, rounded for the attacker.
		kills = floori(float(kills) / 2.0)
	return {"kills": kills, "boxes": committed.size(), "power": power, "total_boxes": total_boxes}


# HOUSE (2D adaptation of C5.143 "adjacent to the Impact Window"): escort must be within max_range,
# on the side the salvo comes from, and not have its own wedge interposed.
static func escort_eligible(escort: Dictionary, target: Dictionary, from_point, max_range: float = ESCORT_PD_RANGE) -> Dictionary:
	if from_point == null:
		return {"ok": false, "reason": "no_origin"}
	if str(escort.get("id", "")) == str(target.get("id", "")) or not bool(escort.get("alive", false)) or not bool(escort.get("escort_ok", false)):
		return {"ok": false, "reason": "inactive"}
	var offset: Vector2 = Vector2(escort["pos"]) - Vector2(target["pos"])
	if offset.length() > max_range:
		return {"ok": false, "reason": "range"}
	var incoming: Vector2 = Vector2(from_point) - Vector2(target["pos"])
	if incoming.length() > 0.01 and offset.length() > 0.01 and offset.dot(incoming) < 0.0:
		return {"ok": false, "reason": "far_side"}
	if DamageResolverType.is_wedge_hit(escort, Vector2(from_point)):
		return {"ok": false, "reason": "wedge"}
	return {"ok": true, "reason": ""}


static func resolve_ecm(ship: Dictionary, missiles_n: int, mql: int, game_time: float, ecm_rows: Array, rng: RandomNumberGenerator, from_point = null, ewo_grade: String = "AVG", alert_mod: int = 0, ecm_cooldown: float = ECM_COOLDOWN, decoy_min_salvo: int = DECOY_MIN_SALVO) -> Dictionary:
	if missiles_n <= 0:
		return {"kills": 0, "strength": 0, "fired": false, "side": "", "decoy_mount": "", "decoy_shift": 0, "busy_remaining": 0.0}
	var status := ecm_status(ship, game_time)
	if not bool(status["ready"]):
		return {"kills": 0, "strength": 0, "fired": false, "side": "", "decoy_mount": "", "decoy_shift": 0, "busy_remaining": float(status["remaining"])}
	var strength := ecm_strength(ship, ewo_grade, alert_mod)
	# C5.123: the roll needs at least one surviving ECM box, even a "0" box.
	var ecm_boxes: int = ship["data"].get("defenses_ship", {}).get("ecm_track", []).size()
	var ecm_lost: int = int(DamageResolverType.ensure_state(ship).defense_box_losses("ecm_track"))
	if ecm_boxes - ecm_lost <= 0:
		return {"kills": 0, "strength": 0, "fired": false, "side": "", "decoy_mount": "", "decoy_shift": 0, "busy_remaining": 0.0}
	var side := DamageResolverType.incoming_side(ship, from_point)
	# C5.122: missiles meeting the wedge use the +12 column and ignore the ship's ECM value.
	var column := mql + DamageResolverType.roll_2d10_minus(rng) + (12 if side == "wedge" else strength)
	var kills := ecm_kills(ecm_rows, missiles_n, column)
	# C5.124: after the roll, a decoy from the facing mount shifts the column and always kills at
	# least one more. Hits from ahead, astern or on the wedge can use either broadside's decoys.
	var decoy_mount := ""
	var decoy_shift := 0
	if missiles_n >= decoy_min_salvo and kills < missiles_n:
		var decoy_mounts: Array = []
		if side == "port" or side == "starboard":
			decoy_mounts = [DamageResolverType.MOUNT_FOR_SIDE[side]]
		elif side != "":
			decoy_mounts = ["port_broadside", "starboard_broadside"]
		for dm in decoy_mounts:
			var shift := DamageResolverType.spend_decoy(ship, str(dm))
			if shift > 0:
				kills = mini(missiles_n, maxi(ecm_kills(ecm_rows, missiles_n, column + shift), kills + 1))
				decoy_mount = str(dm)
				decoy_shift = shift
				break
	ship["ecm_ready_at"] = game_time + ecm_cooldown
	return {"kills": kills, "strength": strength, "fired": true, "side": side, "decoy_mount": decoy_mount, "decoy_shift": decoy_shift, "busy_remaining": 0.0}


static func cm_cost(share_pct: int, cm_per_array: int = CM_PER_ARRAY) -> int:
	return maxi(1, int(round(float(clampi(share_pct, 10, 100)) / 100.0 * float(cm_per_array))))


static func cm_boxes(ship: Dictionary) -> Array:
	# Probable kills of each countermissile box, flattened across mounts, in data order.
	if not ship.has("cm_boxes"):
		var out: Array = []
		for mname in ship["data"].get("mounts", {}).keys():
			for v in ship["data"]["mounts"][mname].get("cm_track", []):
				out.append(parse_fraction_any(v))
		ship["cm_boxes"] = out
	return ship["cm_boxes"]


static func cm_probable(ship: Dictionary, share_pct: float, ato_grade: String = "AVG") -> float:
	# Lost boxes are removed from the end, as point defense already does.
	var boxes: Array = cm_boxes(ship)
	var damage_state = DamageResolverType.ensure_state(ship)
	var losses: int = int(damage_state.defense_box_losses("cm_track"))
	var usable := maxi(0, boxes.size() - losses)
	var total := 0.0
	for i in range(usable):
		total += float(boxes[i])
	var prob := total * share_pct / 100.0
	# Assistant tactical officer (D1.143): Poor -1 (never below 1), Veteran and Elite +1.
	match ato_grade:
		"POOR":
			prob = maxf(minf(prob, 1.0), prob - 1.0)
		"VETERAN", "ELITE":
			prob += 1.0
	return prob


static func cm_posture_share(posture: String, salvo_size: int) -> int:
	var row: Array = CM_POSTURES.get(posture, [0, 0, 0])
	if salvo_size <= 4:
		return int(row[0])
	if salvo_size <= 10:
		return int(row[1])
	return int(row[2])


static func cm_lock_time(ship: Dictionary, salvo_powered: bool, ato_grade: String = "AVG", alert_mod: int = 0, has_hawkeye: bool = false) -> float:
	var t := AUTO_CM_LOCK_BASE
	if not salvo_powered:
		t += AUTO_CM_LOCK_PASSIVE
	match ato_grade:
		"POOR":
			t += 1.0
		"VETERAN":
			t -= 0.5
		"ELITE":
			t -= 1.0
	var damage_state = DamageResolverType.ensure_state(ship)
	t += 0.5 * float(int(damage_state.hit_count("ECM")) + int(damage_state.fire_control_penalty()))
	t -= 0.5 * float(alert_mod)
	if has_hawkeye:
		t -= 0.5
	return maxf(0.5, t)
