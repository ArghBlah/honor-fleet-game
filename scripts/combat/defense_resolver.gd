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
const EW_UMBRELLA_RANGE := 6.0  # Build 265: Active Jamming projects +1 cooperative ECM within 6 hexes
const DECOY_MODES := ["auto", "heavy", "hold"]

# Share of the array (%) a posture commits, by salvo size: [up to 4, 5-10, more than 10].
const CM_POSTURES := {
	"light": [20, 30, 50],
	"standard": [30, 60, 100],
	"heavy": [50, 100, 100],
}
const AUTO_CM_RANGE := 40.0         # HOUSE: auto CMs launch once a tracked salvo is this close
const AUTO_CM_LOCK_BASE := 1.5      # HOUSE: seconds of tracking needed before an automatic launch
const AUTO_CM_LOCK_PASSIVE := 1.5   # HOUSE: extra seconds when the salvo is coasting (passive track only)
# Build 96: Auto-defense wedge roll postures (reused by both player automation and AI).
const WEDGE_POSTURES := {
	"manual": {"enabled": false, "range": 0.0, "min_salvo": 999},
	"aggressive": {"enabled": true, "range": 24.0, "min_salvo": 10},
	"balanced": {"enabled": true, "range": 30.0, "min_salvo": 6},
	"cautious": {"enabled": true, "range": 40.0, "min_salvo": 3},
}
# Build 250 + Build 412 (Packet 13): Active Electronic Warfare modes (Passive / Active Jamming / Sensor Burn-Through / Signature Spoof).
const EW_MODES := ["passive", "jamming", "burn_through", "spoof"]
const EW_MODE_DEFS := {
	"passive": {
		"label": "Passive",
		"short": "OK",
		"ecm_mod": 0,
		"mql_mod": 0,
		"sensor_mult": 1.0,
		"signature_mult": 1.0,
		"cm_lock_mod": 0.0,
		"desc": "Standard passive gravitic watch. Baseline ECM, MQL, sensors, and signature.",
	},
	"jamming": {
		"label": "Active Jamming",
		"short": "JAM+2",
		"ecm_mod": 2,
		"mql_mod": 1,
		"sensor_mult": 0.85,
		"signature_mult": 1.45,
		"cm_lock_mod": 0.0,
		"desc": "Broad-spectrum barrage jamming: +2 ECM strength, but +1 outgoing MQL (self-jamming), -15% passive sensor range, and +45% emission signature (breaks Silent Running).",
	},
	"burn_through": {
		"label": "Sensor Burn-Through",
		"short": "BURN",
		"ecm_mod": -1,
		"mql_mod": -1,
		"sensor_mult": 1.30,
		"signature_mult": 1.55,
		"cm_lock_mod": -0.4,
		"desc": "High-power active radar/gravitic burn-through: +30% passive/track sensor range, -1 outgoing MQL, and -0.4s Auto-CM lock time, but -1 ECM strength and +55% emission signature (breaks Silent Running).",
	},
	"spoof": {
		"label": "Signature Spoof",
		"short": "SPOOF",
		"ecm_mod": 1,
		"mql_mod": 0,
		"sensor_mult": 0.90,
		"signature_mult": 2.35,
		"cm_lock_mod": 0.0,
		"desc": "Projects a Dreadnought-grade gravitic/impeller signature (+135% signature, +1 ECM) to bait hostile AI focus fire onto this hull beyond 25 hx.",
	},
}


static func ew_mode(ship: Dictionary) -> String:
	var m: String = str(ship.get("ew_mode", "passive"))
	return m if EW_MODE_DEFS.has(m) else "passive"


static func ew_mode_label(mode: String) -> String:
	var d: Dictionary = EW_MODE_DEFS.get(mode, EW_MODE_DEFS["passive"]) as Dictionary
	return str(d.get("label", "Passive"))


static func ew_mode_short(mode: String) -> String:
	var d: Dictionary = EW_MODE_DEFS.get(mode, EW_MODE_DEFS["passive"]) as Dictionary
	return str(d.get("short", "OK"))


static func ew_ecm_mod(ship: Dictionary) -> int:
	var d: Dictionary = EW_MODE_DEFS.get(ew_mode(ship), EW_MODE_DEFS["passive"]) as Dictionary
	return int(d.get("ecm_mod", 0))


static func ew_mql_mod(ship: Dictionary) -> int:
	var d: Dictionary = EW_MODE_DEFS.get(ew_mode(ship), EW_MODE_DEFS["passive"]) as Dictionary
	return int(d.get("mql_mod", 0))


static func ew_sensor_mult(ship: Dictionary) -> float:
	var d: Dictionary = EW_MODE_DEFS.get(ew_mode(ship), EW_MODE_DEFS["passive"]) as Dictionary
	return float(d.get("sensor_mult", 1.0))


static func ew_signature_mult(ship: Dictionary) -> float:
	var d: Dictionary = EW_MODE_DEFS.get(ew_mode(ship), EW_MODE_DEFS["passive"]) as Dictionary
	return float(d.get("signature_mult", 1.0))


static func ew_cm_lock_mod(ship: Dictionary) -> float:
	var d: Dictionary = EW_MODE_DEFS.get(ew_mode(ship), EW_MODE_DEFS["passive"]) as Dictionary
	return float(d.get("cm_lock_mod", 0.0))


static func decoy_mode(ship: Dictionary) -> String:
	var m: String = str(ship.get("decoy_mode", "auto"))
	return m if m in DECOY_MODES else "auto"


static func decoy_min_salvo_for(ship: Dictionary, default_min: int = DECOY_MIN_SALVO) -> int:
	var m: String = decoy_mode(ship)
	if m == "hold":
		return 9999
	if m == "heavy":
		return 10
	return default_min


static func ew_umbrella_ecm_bonus(ship: Dictionary, allies: Array) -> int:
	if ship.is_empty() or not bool(ship.get("alive", false)):
		return 0
	var sid: String = str(ship.get("id", ""))
	var pos: Vector2 = Vector2(ship.get("pos", Vector2.ZERO))
	var r2: float = EW_UMBRELLA_RANGE * EW_UMBRELLA_RANGE
	for a_raw in allies:
		var a: Dictionary = a_raw as Dictionary
		if str(a.get("id", "")) == sid or not bool(a.get("alive", false)):
			continue
		if ew_mode(a) == "jamming" and Vector2(a.get("pos", Vector2.ZERO)).distance_squared_to(pos) <= r2:
			return 1
	return 0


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


# Build 105: O(1) memoization caches for ecm_kills() and active_kills() so 12v12 CM/PD planning
# never repeats thousands of linear table scans per tick. Keyed by a fast table signature so unit
# tests passing custom mock tables stay 100% isolated.
static var _ecm_cache_sig := ""
static var _ecm_cache: Dictionary = {}
static var _active_cache_sig := ""
static var _active_row_cache: Dictionary = {}


static func _table_sig(rows: Array, key: String) -> String:
	var n := rows.size()
	var first_row: Dictionary = rows[0]
	var last_row: Dictionary = rows[n - 1]
	return "%d|%s|%s|%s" % [n, str(first_row.get(key, "")), str(last_row.get(key, "")), str((first_row.get("vals", [0]) as Array)[0])]


# C5.125: salvo sizes without their own row are built from several rows (63 = row 60 + row 3).
static func ecm_kills(ecm_rows: Array, missiles_n: int, quality: int) -> int:
	if missiles_n <= 0 or ecm_rows.is_empty():
		return 0
	var q := clampi(quality, 1, 25)
	var sig := _table_sig(ecm_rows, "n")
	if sig != _ecm_cache_sig:
		_ecm_cache_sig = sig
		_ecm_cache.clear()
	var cache_key := (missiles_n << 5) | q
	if _ecm_cache.has(cache_key):
		return int(_ecm_cache[cache_key])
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
	var res := mini(missiles_n, kills)
	if _ecm_cache.size() < 4096:
		_ecm_cache[cache_key] = res
	return res


static func active_kills(active_rows: Array, missiles_n: int, probable: float, quality: int) -> int:
	if missiles_n <= 0 or probable <= 0.0 or active_rows.is_empty():
		return 0
	var sig := _table_sig(active_rows, "p")
	if sig != _active_cache_sig:
		_active_cache_sig = sig
		_active_row_cache.clear()
	var p_key := roundi(probable * 1000.0)
	var best_idx := 0
	if _active_row_cache.has(p_key):
		best_idx = int(_active_row_cache[p_key])
	else:
		var best_diff := absf(float((active_rows[0] as Dictionary)["p"]) - probable)
		for i in range(1, active_rows.size()):
			var diff := absf(float((active_rows[i] as Dictionary)["p"]) - probable)
			if diff < best_diff:
				best_diff = diff
				best_idx = i
		if _active_row_cache.size() < 2048:
			_active_row_cache[p_key] = best_idx
	var q := clampi(quality, 1, 19)
	var vals: Array = (active_rows[best_idx] as Dictionary)["vals"]
	return mini(missiles_n, int(vals[q - 1]))


static func ecm_strength(ship: Dictionary, ewo_grade: String = "AVG", alert_mod: int = 0) -> int:
	# Build 105: index ecm_track directly instead of duplicating & pop_front()ing on every call.
	var track: Array = ship["data"].get("defenses_ship", {}).get("ecm_track", [0])
	var damage_state := DamageResolverType.ensure_state(ship)
	var losses: int = int(damage_state.defense_box_losses("ecm_track"))
	if losses >= track.size():
		return 0
	# Electronic warfare officer (D1.142): Poor -1, Veteran +1, Elite +2, while the ECM track lasts.
	return int(track[losses]) + int({"POOR": -1, "VETERAN": 1, "ELITE": 2}.get(ewo_grade, 0)) + alert_mod


static func ecm_status(ship: Dictionary, game_time: float) -> Dictionary:
	var remaining := maxf(0.0, float(ship.get("ecm_ready_at", 0.0)) - game_time)
	return {"ready": remaining <= 0.0, "remaining": remaining}


static func sum_mount_track(ship: Dictionary, key: String) -> float:
	var boxes: Array[float] = []
	for mname in ship["data"].get("mounts", {}).keys():
		var track: Array = ship["data"]["mounts"][mname].get(key, [])
		for value in track:
			boxes.append(parse_fraction_any(value))
	boxes.sort()
	boxes.reverse()
	var damage_state := DamageResolverType.ensure_state(ship)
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
	var damage_state := DamageResolverType.ensure_state(ship)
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


# Build 91 (SITS C5.14): which mount's point defense faces an incoming salvo.
# On a wedge hit the rolled broadside is blocked, so the nearer hammerhead defends (at half kills).
static func pd_mount_for(ship: Dictionary, from_point = null, on_wedge: bool = false) -> String:
	var mounts: Dictionary = ship.get("data", {}).get("mounts", {})
	if mounts.is_empty():
		return ""
	var chosen := ""
	if from_point != null:
		if on_wedge:
			var end_side := DamageResolverType.nearer_end(ship, from_point)
			chosen = str(DamageResolverType.MOUNT_FOR_SIDE.get(end_side, ""))
		else:
			chosen = DamageResolverType.facing_mount(ship, from_point)
	if chosen != "" and mounts.has(chosen) and not (mounts[chosen].get("pd_track", []) as Array).is_empty():
		return chosen
	for mname in mounts.keys():
		if not (mounts[mname].get("pd_track", []) as Array).is_empty():
			return str(mname)
	return ""


# Surviving PD box losses on one mount, reconciled with total ship PD losses (so repairs count).
static func mount_pd_losses(ship: Dictionary, mount: String) -> int:
	var mounts: Dictionary = ship.get("data", {}).get("mounts", {})
	if not mounts.has(mount):
		return 0
	var track: Array = mounts[mount].get("pd_track", [])
	var total_lost := int(DamageResolverType.ensure_state(ship).defense_box_losses("pd_track"))
	if total_lost <= 0:
		return 0
	var pd_lost: Dictionary = ship.get("pd_lost", {})
	if not pd_lost.is_empty():
		return mini(track.size(), mini(total_lost, int(pd_lost.get(mount, 0))))
	# Fallback when PD hits were recorded without per-mount tracking: share proportionally across mounts.
	var all_boxes := 0
	for mname in mounts.keys():
		all_boxes += (mounts[mname].get("pd_track", []) as Array).size()
	if all_boxes <= 0:
		return 0
	return mini(track.size(), int(round(float(total_lost) * float(track.size()) / float(all_boxes))))


# Leftmost unchecked value on the facing mount's pd_track (SITS C5.14), plus Elite ATO (+1, D1.143).
static func mount_pd_power(ship: Dictionary, mount: String, ato_grade: String = "AVG") -> float:
	var mounts: Dictionary = ship.get("data", {}).get("mounts", {})
	if mount == "" or not mounts.has(mount):
		return 0.0
	var track: Array = mounts[mount].get("pd_track", [])
	if track.is_empty():
		return 0.0
	var lost := mount_pd_losses(ship, mount)
	if lost >= track.size():
		return 0.0
	var base := parse_fraction_any(track[lost])
	if ato_grade == "ELITE" and base > 0.0:
		base += 1.0
	return base


static func mount_pd_ready_at(ship: Dictionary, mount: String) -> float:
	if mount == "":
		return 0.0
	return float(ship.get("pd_mount_ready", {}).get(mount, 0.0))


# Build 96 (SITS C5.143): remaining unused PD fraction (0..1) on a mount within its current cooldown window.
# Allows an escort to donate part of its PD to a partner while keeping the held-back share ready for itself.
static func mount_pd_remaining_fraction(ship: Dictionary, mount: String, game_time: float) -> float:
	if mount == "":
		return 0.0
	var budget_map: Dictionary = ship.get("pd_mount_budget", {})
	if budget_map.has(mount):
		var entry: Dictionary = budget_map[mount]
		if game_time < float(entry.get("until", 0.0)):
			return maxf(0.0, 1.0 - float(entry.get("used", 0.0)))
		return 1.0
	if mount_pd_ready_at(ship, mount) > game_time:
		return 0.0
	return 1.0


# Build 96 (SITS C5.143): share (0..1) of an escort's PD mount it donates to a partner.
# hold_self_pct (0..100) is the reserve kept back for self-defense.
static func escort_pd_donation_fraction(hold_self_pct: int, under_self_threat: bool = false) -> float:
	var reserve := clampi(hold_self_pct, 0, 100)
	if under_self_threat and reserve < 25:
		reserve = 25
	return clampf(1.0 - float(reserve) / 100.0, 0.0, 1.0)


# Build 96: Auto-defense wedge roll thresholds for a posture ("manual", "aggressive", "balanced", "cautious").
static func wedge_thresholds(posture: String) -> Dictionary:
	return WEDGE_POSTURES.get(posture, WEDGE_POSTURES["manual"])


# Build 91/96 (SITS C5.14 & C5.143): only the facing mount defends a salvo, rolling once at its
# leftmost surviving pd_track value on a per-mount PD_COOLDOWN. `power_fraction` (< 1.0) lets an
# escort commit part of its mount to a ward and keep the remainder ready for self-defense.
static func resolve_point_defense(ship: Dictionary, missiles_n: int, mql: int, game_time: float, active_rows: Array, rng: RandomNumberGenerator, on_wedge: bool = false, pd_cooldown: float = PD_COOLDOWN, ato_grade: String = "AVG", alert_mod: int = 0, from_point = null, power_fraction: float = 1.0, extra_pd_power: float = 0.0) -> Dictionary:
	var total_boxes := effective_pd_boxes(ship).size()
	if not bool(ship.get("alive", true)) or bool(ship.get("destroyed", false)) or bool(ship.get("hulked", false)) or bool(ship.get("struck", false)) or bool(ship.get("going_critical", false)):
		return {"kills": 0, "boxes": 0, "power": 0.0, "total_boxes": total_boxes, "mount": "", "fraction": 0.0}
	var mount := pd_mount_for(ship, from_point, on_wedge)
	if missiles_n <= 0 or mount == "" or power_fraction <= 0.0:
		return {"kills": 0, "boxes": 0, "power": 0.0, "total_boxes": total_boxes, "mount": mount, "fraction": 0.0}
	var full_power := mount_pd_power(ship, mount, ato_grade)
	if full_power <= 0.0:
		return {"kills": 0, "boxes": 0, "power": 0.0, "total_boxes": total_boxes, "mount": mount, "fraction": 0.0}
	full_power = maxf(0.1, full_power + extra_pd_power)
	var avail_frac := mount_pd_remaining_fraction(ship, mount, game_time)
	if avail_frac <= 0.01:
		return {"kills": 0, "boxes": 0, "power": 0.0, "total_boxes": total_boxes, "mount": mount, "fraction": 0.0}
	var commit_frac := minf(avail_frac, clampf(power_fraction, 0.05, 1.0))
	var power := full_power * commit_frac
	if not ship.has("pd_mount_ready"):
		ship["pd_mount_ready"] = {}
	if not ship.has("pd_mount_budget"):
		ship["pd_mount_budget"] = {}
	var budget_map: Dictionary = ship["pd_mount_budget"]
	var cur_entry: Dictionary = budget_map.get(mount, {})
	var until_t := float(cur_entry.get("until", 0.0))
	var prev_used := float(cur_entry.get("used", 0.0)) if game_time < until_t else 0.0
	if game_time >= until_t:
		until_t = game_time + pd_cooldown
	var new_used := minf(1.0, prev_used + commit_frac)
	budget_map[mount] = {"until": until_t, "used": new_used}
	if new_used >= 0.99:
		ship["pd_mount_ready"][mount] = until_t
	# Sync the ship card's PD box grid proportionally to how much of this mount is spent.
	var track_size := (ship.get("data", {}).get("mounts", {}).get(mount, {}).get("pd_track", []) as Array).size()
	var mount_alive := maxi(1, track_size - mount_pd_losses(ship, mount))
	var spent_boxes := maxi(1, roundi(float(mount_alive) * new_used))
	var marked := 0
	for box in ship.get("pd_boxes", []):
		if str(box.get("mount", "")) == mount and marked < spent_boxes:
			box["ready_at"] = until_t
			marked += 1
	var kills := active_kills(active_rows, missiles_n, power, mql + DamageResolverType.roll_2d10_minus(rng) + alert_mod)
	if on_wedge:
		# C5.141: point defense kills are halved against missiles on the wedge, rounded for the attacker.
		kills = floori(float(kills) / 2.0)
	return {"kills": kills, "boxes": maxi(1, roundi(float(mount_alive) * commit_frac)), "power": power, "total_boxes": total_boxes, "mount": mount, "fraction": commit_frac}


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


# Build 92: continuous ECM with soft saturation. Every salvo faces ECM (so high-MQL long-range
# salvos never bypass jamming), but each extra salvo arriving inside the same `ecm_cooldown` window
# reduces effective ECM strength by 1 (floor 0). The wedge (+12) is unaffected by saturation.
static func resolve_ecm(ship: Dictionary, missiles_n: int, mql: int, game_time: float, ecm_rows: Array, rng: RandomNumberGenerator, from_point = null, ewo_grade: String = "AVG", alert_mod: int = 0, ecm_cooldown: float = ECM_COOLDOWN, decoy_min_salvo: int = DECOY_MIN_SALVO, extra_ecm_mod: int = 0) -> Dictionary:
	if missiles_n <= 0:
		return {"kills": 0, "strength": 0, "saturated": 0, "fired": false, "side": "", "decoy_mount": "", "decoy_shift": 0, "busy_remaining": 0.0}
	# C5.123: the roll needs at least one surviving ECM box, even a "0" box.
	var ecm_boxes: int = ship["data"].get("defenses_ship", {}).get("ecm_track", []).size()
	var ecm_lost: int = int(DamageResolverType.ensure_state(ship).defense_box_losses("ecm_track"))
	if ecm_boxes - ecm_lost <= 0:
		return {"kills": 0, "strength": 0, "saturated": 0, "fired": false, "side": "", "decoy_mount": "", "decoy_shift": 0, "busy_remaining": 0.0}
	var recent: Array = []
	for t in ship.get("ecm_recent", []):
		if float(t) > game_time - ecm_cooldown:
			recent.append(float(t))
	var sat_penalty := recent.size()
	var base_strength := maxi(0, ecm_strength(ship, ewo_grade, alert_mod) + extra_ecm_mod)
	var eff_strength := maxi(0, base_strength - sat_penalty)
	var side := DamageResolverType.incoming_side(ship, from_point)
	# C5.122: missiles meeting the wedge use the +12 column and ignore the ship's ECM value.
	var column := mql + DamageResolverType.roll_2d10_minus(rng) + (12 if side == "wedge" else eff_strength)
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
	recent.append(game_time)
	ship["ecm_recent"] = recent
	ship["ecm_ready_at"] = game_time + ecm_cooldown
	return {"kills": kills, "strength": eff_strength, "saturated": 0 if side == "wedge" else mini(base_strength, sat_penalty), "fired": true, "side": side, "decoy_mount": decoy_mount, "decoy_shift": decoy_shift, "busy_remaining": 0.0}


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
	var damage_state := DamageResolverType.ensure_state(ship)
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


static func cm_lock_time(ship: Dictionary, salvo_powered: bool, ato_grade: String = "AVG", alert_mod: int = 0, has_hawkeye: bool = false, extra_lock_mod: float = 0.0) -> float:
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
	var damage_state := DamageResolverType.ensure_state(ship)
	t += 0.5 * float(int(damage_state.hit_count("ECM")) + int(damage_state.fire_control_penalty()))
	t -= 0.5 * float(alert_mod)
	if has_hawkeye:
		t -= 0.5
	t += extra_lock_mod
	return maxf(0.5, t)
