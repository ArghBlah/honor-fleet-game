class_name DamageResolver
extends RefCounted

# Damage allocation (rulebook C6). Ships whose data and hit table support it use the book's
# penetration model: depth = 2d10- + damage - scale + sidewall, cells reached in order, core armor
# crossed on the way in and out, span across adjacent columns. Other ships use the simple house model.

const ShipDamageStateType = preload("res://scripts/ship_damage_state.gd")
const FiringArcsType = preload("res://scripts/combat/firing_arcs.gd")

const MOUNT_FOR_SIDE := {
	"forward": "forward_hammerhead",
	"aft": "aft_hammerhead",
	"port": "port_broadside",
	"starboard": "starboard_broadside",
}
const SIDE_FOR_MOUNT := {
	"forward_hammerhead": "forward",
	"aft_hammerhead": "aft",
	"port_broadside": "port",
	"starboard_broadside": "starboard",
}

# Sidewall tracks read from the Ship Book 1 and Ship Book 2 ship sheets (1905 PD), used when the
# pilot JSON has no "hit_location.sidewall" entry. Port and starboard are the same on every class.
# Civilian ships (Pegasus, Starhauler) print no sidewall: [0] means no sidewall bonus at all.
# The Schronienie station has one "bubble" sidewall covering every side (see BUBBLE_SIDEWALL).
# The Mazur LAC is missing on purpose: LACs use a squadron damage track, not a hit location table.
const SHIP_BOOK_SIDEWALLS := {
	# Royal Manticoran Navy (Ship Book 1)
	"falcon": [-3, -1, 1, 3],
	"chanson": [-4, -2, 1, 3],
	"courageous": [-3, -1, 1, 3],
	"apollo": [-3, -1, 1, 3],
	"crusader": [-3, -1, 0, 2, 3],
	"prince_consort": [-3, -1, 0, 2, 3],
	"star_knight": [-4, -3, -1, 0, 2, 3],
	"reliant": [-4, -3, -2, -1, 0, 1, 2, 3],
	# People's Navy (Ship Book 1)
	"bastogne": [-3, -1, 1, 3],
	"brilliance": [-2, -1, 1, 3],
	"conqueror": [-3, -2, 0, 1, 3],
	"sword": [-3, -2, -1, 1, 2, 3],
	"mars_b": [-3, -2, -1, 0, 1, 2, 3],
	"astra": [-2, -1, -1, 0, 0, 1, 1, 2, 2, 3],
	# Silesian Confederacy Navy (Ship Book 2)
	"gryf": [-2, 0, 3],
	"cheslav": [-3, -1, 1, 3],
	"wroclaw": [-2, -1, 1, 3],
	"telmach": [-3, -1, 0, 2, 3],
	"jarmon": [-2, -1, 0, 2, 3],
	"silesia": [-3, -2, -1, 0, 1, 2, 3],
	# Imperial Andermani Navy (Ship Book 2)
	"dolch": [-3, -1, 1, 3],
	"nachtschatten": [-3, -1, 1, 3],
	"emden": [-3, -2, 0, 1, 3],
	"mendelssohn": [-3, -2, -1, 0, 1, 2, 3],
	# Pirate and civilian (Ship Book 2)
	"liberator": [-2, 0, 1, 3],
	"pegasus": [0],
	"starhauler": [0],
	"schronienie": [-2, -2, -1, -1, 0, 0, 1, 1, 2, 2, 3, 3],
}
# Ships with one sidewall all round (a station's bubble): every side, ends included, uses and burns
# the same track. It is stored under "port".
const BUBBLE_SIDEWALL := ["schronienie"]
# Bow and stern armor where the sheet prints something other than +1, as [forward, aft]. Used when
# the pilot JSON has no bow_armor / stern_armor.
const SHIP_BOOK_END_ARMOR := {
	"astra": [2, 2],
	"pegasus": [2, 2],
	"starhauler": [2, 2],
}
# Hammerhead armor printed at the ends of the hit table ("+1 FORWARD", "AFT +1").
const DEFAULT_END_ARMOR := 1
# Build 92 (HOUSE): -1 penetration depth on missile warheads so exteriors, weapons and hull get
# chewed up before core SI kills destroy nearly-intact ships.
const MISSILE_DEPTH_MOD := -1
# Build 329 + Build 412 (Packet 13): Targeted Subsystem Aim hit-table code sets (DRV / WPN / SEN).
const DRIVE_AIM_CODES := ["fwd", "2fwd", "aft", "2aft", "piv", "rol"]
const WEAPON_AIM_CODES := ["M", "MB", "L", "G", "ET", "pod", "mag"]
const SENSOR_AIM_CODES := ["B", "C", "FC", "S", "EW"]


static func _path_has_aim_code(path: Array, codes: Array) -> bool:
	for cell_raw in path:
		var cell_d: Dictionary = cell_raw as Dictionary
		if codes.has(str(cell_d.get("code", ""))):
			return true
	return false


static func ensure_state(ship: Dictionary) -> ShipDamageState:
	if not ship.has("damage_state") or ship["damage_state"] == null:
		ship["damage_state"] = ShipDamageStateType.new()
	return ship["damage_state"]


# 2d10-: roll two d10, subtract the low die from the high (A1.2). Result 0-9, skewed low.
static func roll_2d10_minus(rng: RandomNumberGenerator) -> int:
	return absi(rng.randi_range(0, 9) - rng.randi_range(0, 9))


# 2d10+: two d10 added, 2-20. Used to place hits on the table (C6.23).
static func roll_2d10_plus(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(1, 10) + rng.randi_range(1, 10)


# ---------- geometry ----------

# The mount facing an attack that comes from from_point (C6.412: "which mount could shoot back?").
static func facing_mount(ship: Dictionary, from_point) -> String:
	if from_point == null or not ship.has("pos") or not ship.has("facing"):
		return ""
	var origin := Vector2(ship["pos"])
	var source := Vector2(from_point)
	if origin.is_equal_approx(source):
		return ""
	var s_data: Dictionary = ship.get("data", {}) if typeof(ship.get("data", null)) == TYPE_DICTIONARY else {}
	var mounts: Dictionary = s_data.get("mounts", {})
	for mname in FiringArcsType.MOUNT_SECTORS.keys():
		if mounts.has(mname) and FiringArcsType.mount_bears(float(ship["facing"]), origin, source, str(mname), s_data):
			return str(mname)
	return ""


# Which end of the ship is nearer to the attack: "forward" or "aft".
static func nearer_end(ship: Dictionary, from_point) -> String:
	if from_point == null or not ship.has("pos"):
		return "forward"
	var relative := wrapf((Vector2(from_point) - Vector2(ship["pos"])).angle() - float(ship.get("facing", 0.0)), -PI, PI)
	return "forward" if absf(relative) <= PI / 2.0 else "aft"


# The side an attack lands on: forward, aft, port, starboard, "wedge" when it comes from the
# broadside the ship has rolled its wedge toward, or "" when unknown.
# Decoupled from weapon mounts so unarmed ships, stations, and unmounted arcs resolve accurately.
static func incoming_side(ship: Dictionary, from_point) -> String:
	if from_point == null or not ship.has("pos") or not ship.has("facing"):
		return ""
	var origin := Vector2(ship["pos"])
	var source := Vector2(from_point)
	if origin.is_equal_approx(source):
		return ""
	var s_data: Dictionary = ship.get("data", {}) if typeof(ship.get("data", null)) == TYPE_DICTIONARY else {}
	var side := ""
	for mname in FiringArcsType.MOUNT_SECTORS.keys():
		if FiringArcsType.mount_bears(float(ship["facing"]), origin, source, str(mname), s_data):
			side = str(SIDE_FOR_MOUNT.get(str(mname), ""))
			break
	if side == "":
		return ""
	if side == str(ship.get("wedge_side", "")):
		return "wedge"
	return side


static func is_wedge_hit(ship: Dictionary, from_point) -> bool:
	return incoming_side(ship, from_point) == "wedge"


# Build 96 (SITS C6.113): oblique broadside shots ("one window adjacent to Forward or Aft")
# shift the broadside hit location roll by -10 (forward shoulder) or +10 (aft shoulder).
# Pure broadside shots (60..120 deg off bow) and end shots return 0.
static func sidewall_leak_shift(ship: Dictionary, from_point) -> int:
	if from_point == null or not ship.has("pos") or not ship.has("facing"):
		return 0
	var side := incoming_side(ship, from_point)
	if side != "port" and side != "starboard":
		return 0
	var origin := Vector2(ship["pos"])
	var source := Vector2(from_point)
	if origin.is_equal_approx(source):
		return 0
	var abs_rel := absf(wrapf((source - origin).angle() - float(ship["facing"]), -PI, PI))
	if abs_rel < deg_to_rad(60.0):
		return -10
	if abs_rel > deg_to_rad(120.0):
		return 10
	return 0


# ---------- ship tracks ----------

static func _class_id(ship: Dictionary) -> String:
	return str(ship.get("data", {}).get("class_id", ship.get("id", "")))


# The side whose track a hit uses: always "port" for a bubble sidewall.
static func wall_side(ship: Dictionary, side: String) -> String:
	return "port" if BUBBLE_SIDEWALL.has(_class_id(ship)) else side


static func sidewall_track(ship: Dictionary, side: String) -> Array:
	side = wall_side(ship, side)
	var hl: Dictionary = ship.get("data", {}).get("hit_location", {})
	if hl.has("sidewall"):
		var entry = hl["sidewall"]
		if entry is Dictionary:
			return (entry as Dictionary).get(side, [])
		return entry
	return SHIP_BOOK_SIDEWALLS.get(_class_id(ship), [])


static func sidewall_boxes_left(ship: Dictionary, side: String) -> int:
	var lost: Dictionary = ship.get("sidewall_lost", {})
	return maxi(0, sidewall_track(ship, side).size() - int(lost.get(wall_side(ship, side), 0)))


# The sidewall modifier for a hit on this side: the leftmost unchecked box, or the last value once
# the track is gone (C6.214). Ends use the hammerhead armor (or the bubble, for a station).
static func sidewall_value(ship: Dictionary, side: String) -> int:
	if (side == "forward" or side == "aft") and not BUBBLE_SIDEWALL.has(_class_id(ship)):
		var hl: Dictionary = ship.get("data", {}).get("hit_location", {})
		var key := "bow_armor" if side == "forward" else "stern_armor"
		var end_val: int = DEFAULT_END_ARMOR
		if hl.has(key):
			end_val = int(hl[key])
		else:
			var ends: Array = SHIP_BOOK_END_ARMOR.get(_class_id(ship), [DEFAULT_END_ARMOR, DEFAULT_END_ARMOR])
			end_val = int(ends[0 if side == "forward" else 1])
		# Build 329: Active Bow/Stern Wall lowers penetration by 2 (at the cost of blocking chase mounts).
		if not sidewalls_down(ship):
			if side == "forward" and bool(ship.get("bow_wall", false)):
				return maxi(-2, end_val - 2)
			if side == "aft" and bool(ship.get("stern_wall", false)):
				return maxi(-2, end_val - 2)
		return end_val
	var track := sidewall_track(ship, side)
	if track.is_empty():
		return 0
	# Build 89: a dark (stealthed) ship has its sidewall generators off. It counts as having no
	# sidewall left, the track's last value (C6.214), until its defenses are back up.
	if sidewalls_down(ship):
		return int(track[track.size() - 1])
	var lost := int(ship.get("sidewall_lost", {}).get(wall_side(ship, side), 0))
	var base_sw: int = int(track[mini(lost, track.size() - 1)])
	var shunt_sw: int = int(ship.get("eng_shunt_sw_shift", 0))
	return maxi(-2, base_sw - shunt_sw) if shunt_sw != 0 else base_sw


# Build 89: set by playtest.gd while a ship is dark or waking up from stealth.
static func sidewalls_down(ship: Dictionary) -> bool:
	return bool(ship.get("sidewalls_down", false))


static func uses_book_model(ship: Dictionary) -> bool:
	var grid = ship.get("hit_grid")
	if grid == null or not grid.has_method("supports_depth") or not grid.supports_depth():
		return false
	var hl: Dictionary = ship.get("data", {}).get("hit_location", {})
	return hl.has("scale") and not sidewall_track(ship, "port").is_empty()


# Launcher tubes are numbered in mount order, so the mount is found from cumulative launcher counts.
static func mount_for_tube(ship: Dictionary, tube_id: String) -> String:
	var index := int(tube_id.trim_prefix("tube-")) - 1
	var cumulative := 0
	var mounts: Dictionary = ship.get("data", {}).get("mounts", {})
	for mname in mounts.keys():
		cumulative += int(mounts[mname].get("missile_launchers", 0))
		if index < cumulative:
			return str(mname)
	return ""


static func tubes_left(ship: Dictionary, mount: String) -> int:
	var count := 0
	for launcher in ship.get("launcher_boxes", []):
		if not bool(launcher.get("destroyed", false)) and (mount == "" or mount_for_tube(ship, str(launcher.get("id", ""))) == mount):
			count += 1
	return count


# Destroys one surviving tube. With a known mount, only that mount's tubes can be hit.
# Returns the destroyed tube id, or "" if nothing was destroyed.
static func destroy_tube(ship: Dictionary, mount: String = "") -> String:
	for launcher in ship.get("launcher_boxes", []):
		if bool(launcher.get("destroyed", false)):
			continue
		if mount != "" and mount_for_tube(ship, str(launcher.get("id", ""))) != mount:
			continue
		launcher["destroyed"] = true
		ship["launchers_lost"] = int(ship.get("launchers_lost", 0)) + 1
		return str(launcher.get("id", "tube"))
	return ""


# Missiles left in a mount's magazine. Ships without per-mount magazines share one total.
static func mount_ammo(ship: Dictionary, mount: String) -> int:
	var mags: Dictionary = ship.get("mount_mags", {})
	if mags.has(mount):
		return int(mags[mount])
	return int(ship.get("magazine", 0))


# Removes up to n missiles from a mount (or the shared total). Returns how many were removed.
# Never inflates ship["magazine"] above its starting value even if mount_mags was out of sync.
static func take_ammo(ship: Dictionary, mount: String, n: int) -> int:
	var has_mag := ship.has("magazine")
	var before_mag := maxi(0, int(ship.get("magazine", 0)))
	var want := maxi(0, n)
	var mags: Dictionary = ship.get("mount_mags", {})
	if mags.has(mount):
		var mount_avail := maxi(0, int(mags[mount]))
		var cap := mini(mount_avail, before_mag) if has_mag else mount_avail
		var taken := mini(want, cap)
		mags[mount] = mount_avail - taken
		var total := 0
		for key in mags.keys():
			total += maxi(0, int(mags[key]))
		ship["magazine"] = mini(before_mag - taken, total) if has_mag else total
		return taken
	var shared := mini(want, before_mag)
	ship["magazine"] = before_mag - shared
	return shared


# Deducts combat-destroyed magazine rounds proportionally from ship["missile_stocks"] (if present)
# so phantom specialty rounds cannot survive magazine explosions back into the 4X campaign.
static func _deduct_missile_stocks(ship: Dictionary, lost: int) -> void:
	if lost <= 0 or not ship.has("missile_stocks") or typeof(ship["missile_stocks"]) != TYPE_DICTIONARY:
		return
	var stocks: Dictionary = ship["missile_stocks"]
	var keys: Array = stocks.keys()
	var total := 0
	for k in keys:
		total += maxi(0, int(stocks[k]))
	if total <= 0:
		return
	var to_remove := mini(lost, total)
	var removed := 0
	for k in keys:
		var cur := maxi(0, int(stocks[k]))
		if cur <= 0:
			continue
		var share := mini(cur, int(floor(float(cur) * float(to_remove) / float(total))))
		stocks[k] = cur - share
		removed += share
	while removed < to_remove:
		var best_k := ""
		var best_v := 0
		for k in keys:
			var cur := maxi(0, int(stocks[k]))
			if cur > best_v:
				best_v = cur
				best_k = str(k)
		if best_k == "" or best_v <= 0:
			break
		stocks[best_k] = best_v - 1
		removed += 1


static func beam_key(code: String) -> String:
	match code:
		"L": return "laser"
		"G": return "graser"
		"ET": return "energy_torpedo"
		"GL": return "grav_lance"
	return ""


static func beams_left(ship: Dictionary, mount: String, key: String) -> int:
	var m: Dictionary = (ship.get("data", {}) as Dictionary).get("mounts", {}).get(mount, {}) as Dictionary
	var total: int = 0
	if key == "energy_torpedo":
		if m.has("energy_torpedo_boxes"):
			total = (m["energy_torpedo_boxes"] as Array).size()
		elif m.has("energy_torpedoes"):
			total = int(m.get("energy_torpedoes", 0))
		elif m.has("energy_torpedo_damage"):
			total = 1
	elif key == "grav_lance":
		if m.has("grav_lance_boxes"):
			total = (m["grav_lance_boxes"] as Array).size()
		elif m.has("grav_lance") or m.has("grav_lances"):
			total = int(m.get("grav_lances", m.get("grav_lance", 0)))
		elif m.has("grav_lance_damage"):
			total = 1
	else:
		if not m.has(key + "_damage"):
			return 0
		var boxes_key: String = key + "_boxes"
		total = (m.get(boxes_key, [1]) as Array).size()
	if total <= 0:
		return 0
	var lost: int = int(((ship.get("beam_lost", {}) as Dictionary).get(mount, {}) as Dictionary).get(key, 0))
	return maxi(0, total - lost)


static func destroy_beam(ship: Dictionary, mount: String, key: String) -> bool:
	if beams_left(ship, mount, key) <= 0:
		return false
	if not ship.has("beam_lost"):
		ship["beam_lost"] = {}
	var per_mount: Dictionary = ship["beam_lost"].get(mount, {})
	per_mount[key] = int(per_mount.get(key, 0)) + 1
	ship["beam_lost"][mount] = per_mount
	return true


static func decoys_left(ship: Dictionary, mount: String) -> Array:
	if not ship.has("decoys_left"):
		var all := {}
		var mounts: Dictionary = ship.get("data", {}).get("mounts", {})
		for mname in mounts.keys():
			all[mname] = (mounts[mname].get("decoys", []) as Array).duplicate()
		ship["decoys_left"] = all
	return ship["decoys_left"].get(mount, [])


# Spends one decoy from the mount and returns its column shift, or 0 if none are left.
static func spend_decoy(ship: Dictionary, mount: String) -> int:
	var left := decoys_left(ship, mount)
	if left.is_empty():
		return 0
	return int(left.pop_front())


static func _track_boxes_left(ship: Dictionary, key: String) -> int:
	var total := 0
	if key == "ecm_track":
		total = (ship.get("data", {}).get("defenses_ship", {}).get("ecm_track", []) as Array).size()
	else:
		for mname in ship.get("data", {}).get("mounts", {}).keys():
			total += (ship["data"]["mounts"][mname].get(key, []) as Array).size()
	return total - int(ensure_state(ship).defense_box_losses(key))


# ---------- pure helpers (tested headless) ----------

# Modified penetration roll (C6.21). Below 1 means the sidewall deflected the hit.
static func penetration_depth(damage: int, scale: int, sidewall: int, roll: int) -> int:
	return roll + damage - scale + sidewall


# Chance that one hit penetrates (depth 1 or more), over all 100 equally likely 2d10- rolls.
static func penetration_chance(damage: int, scale: int, sidewall: int) -> float:
	var through := 0
	for a in range(1, 11):
		for b in range(1, 11):
			if penetration_depth(damage, scale, sidewall, absi(a - b)) >= 1:
				through += 1
	return float(through) / 100.0


# Planning aid: the side a hit from from_point lands on, and the chance a hit of this damage gets
# through there. A hit on the wedge goes to the nearer end. Uses 1.0 for ships on the simple model.
static func expected_penetration(ship: Dictionary, damage: int, from_point, is_missile: bool = true) -> Dictionary:
	var side := incoming_side(ship, from_point)
	if not uses_book_model(ship):
		return {"side": side, "chance": 1.0, "sidewall": 0}
	if side == "wedge" or side == "":
		side = nearer_end(ship, from_point)
	var scale := int(ship["data"]["hit_location"].get("scale", 0))
	var sw := sidewall_value(ship, side)
	var eff_damage := damage + (MISSILE_DEPTH_MOD if is_missile else 0)
	return {"side": side, "chance": penetration_chance(eff_damage, scale, sw), "sidewall": sw}


# The cells a hit of `points` depth damages along a path (C6.24-25). Crossing the core armor belt,
# in or out, costs core_armor points. can_take returns false for systems already used up, which are
# skipped without spending damage (C6.413). Damage that runs off the path is lost.
static func cells_reached(path: Array, points: int, core_armor: int, can_take: Callable = Callable()) -> Array[String]:
	var out: Array[String] = []
	var inside := false
	for cell in path:
		if points <= 0:
			break
		var core := bool(cell["core"])
		if core != inside:
			if points <= core_armor:
				break
			points -= core_armor
			inside = core
		var code := str(cell["code"])
		if can_take.is_valid() and not bool(can_take.call(code)):
			continue
		out.append(code)
		points -= 1
	return out


# ---------- damage entry points ----------

# Missile warheads. from_point: where the salvo comes from. Pass null when unknown.
static func apply_hits(ship: Dictionary, hit_count: int, missile_size: int, rng: RandomNumberGenerator, from_point = null, aim_mode: String = "") -> Dictionary:
	if uses_book_model(ship):
		var hits: Array = []
		for i in range(hit_count):
			hits.append({"damage": missile_size, "span": 1})
		return _resolve_book(ship, hits, rng, from_point, "missile", aim_mode)
	return _resolve_house_missiles(ship, hit_count, missile_size, rng, from_point, aim_mode)


# Beam hits: one entry per beam, each {"damage": int, "span": int}. Damage is already adjusted for range.
static func apply_beam_hits(ship: Dictionary, hits: Array, rng: RandomNumberGenerator, from_point, aim_mode: String = "") -> Dictionary:
	if uses_book_model(ship):
		return _resolve_book(ship, hits, rng, from_point, "beam", aim_mode)
	return _resolve_house_beams(ship, hits, rng, from_point, aim_mode)


static func _new_result(hit_count: int, model: String) -> Dictionary:
	return {
		"model": model,
		"hits": hit_count,
		"penetrated": 0,
		"deflected": 0,
		"hull_damage": 0,
		"core_hits": 0,
		"weapon_hits": 0,
		"magazine_hits": 0,
		"magazine_lost": 0,
		"si_hits": 0,
		"sidewall_lost": 0,
		"leaked": 0,
		"core_cascades": 0,
		"cascade_locations": PackedStringArray(),
		"facing_mount": "",
		"side": "",
		"destroyed": false,
		"exploded": false,
		"tubes_destroyed": PackedStringArray(),
		"beams_destroyed": PackedStringArray(),
		"pod_bays_hit": 0,
		"lac_bays_hit": 0,
		"locations": PackedStringArray(),
	}


static func _resolve_book(ship: Dictionary, hits: Array, rng: RandomNumberGenerator, from_point, kind: String, aim_mode: String = "") -> Dictionary:
	ship["book_damage"] = true
	var result := _new_result(hits.size(), "book")
	var state: ShipDamageState = ensure_state(ship)
	var grid = ship["hit_grid"]
	var hl: Dictionary = ship["data"]["hit_location"]
	var scale := int(hl.get("scale", 0))
	var core_armor := int(hl.get("core_armor", 0))
	var side := incoming_side(ship, from_point)
	if side == "wedge":
		if kind == "beam":
			# C6.111: the wedge stops beams completely.
			result["side"] = "wedge"
			result["deflected"] = hits.size()
			return result
		# Missiles that get past the defenses slide around the wedge onto the nearer end.
		side = nearer_end(ship, from_point)
	if side == "":
		side = "starboard"
	result["side"] = side
	var mount: String = MOUNT_FOR_SIDE.get(side, "")
	var ship_mounts: Dictionary = ship.get("data", {}).get("mounts", {})
	if mount != "" and not ship_mounts.has(mount) and ship_mounts.has("weapon_mount"):
		mount = "weapon_mount"
	result["facing_mount"] = mount
	var sidewall := sidewall_value(ship, side)
	var broadside := side == "port" or side == "starboard"
	var has_sidewall_facing: bool = broadside or BUBBLE_SIDEWALL.has(_class_id(ship))
	var sw_track: Array = sidewall_track(ship, side)
	var sw_lost_base: int = int(ship.get("sidewall_lost", {}).get(wall_side(ship, side), 0))
	var pending_burns := 0
	var penetrating: Array = []
	var norm_aim: String = aim_mode.strip_edges().to_lower()
	var aim_active: bool = norm_aim in ["drive", "weapons", "sensors"]
	var depth_mod: int = MISSILE_DEPTH_MOD if kind == "missile" else (-1 if aim_active else 0)
	for hit in hits:
		var hd: Dictionary = hit as Dictionary
		# Build 204 (SITS C6.342): Grav Lance strips sidewall boxes directly at point-blank range.
		if bool(hd.get("grav_lance", false)):
			var strip_n: int = maxi(1, int(hd.get("strip_boxes", 2)))
			if has_sidewall_facing and not sidewalls_down(ship) and sidewall_boxes_left(ship, side) - pending_burns > 0:
				var avail_sw: int = maxi(0, sidewall_boxes_left(ship, side) - pending_burns)
				pending_burns += mini(strip_n, avail_sw)
				result["penetrated"] = int(result["penetrated"]) + 1
			else:
				_apply_cell(ship, "hull", mount, side, rng, result, state)
			continue
		# Build 204 (SITS C6.341): Energy Torpedo has no effect against an intact sidewall.
		var is_et: bool = bool(hd.get("energy_torpedo", false))
		if is_et and has_sidewall_facing and not sidewalls_down(ship) and sidewall_boxes_left(ship, side) - pending_burns > 0:
			result["deflected"] = int(result["deflected"]) + 1
			continue
		var roll := roll_2d10_minus(rng)
		var base_dmg := int(hd["damage"])
		if roll == 0:
			# C6.213 + Build 92 guard: a natural 0 burns a sidewall box on an active broadside; on
			# bow/stern or sidewall-down it only scores a direct SI hit when the warhead isn't heavily
			# out-scaled (damage >= scale - 1), otherwise it chews outer hull instead.
			if has_sidewall_facing and not sidewalls_down(ship) and sidewall_boxes_left(ship, side) - pending_burns > 0:
				pending_burns += 1
			elif base_dmg >= scale - 1:
				_si_hit(ship, rng, result)
			else:
				_apply_cell(ship, "hull", mount, side, rng, result, state)
		var eff_sw: int = sidewall
		if has_sidewall_facing and not sw_track.is_empty():
			if sidewalls_down(ship):
				eff_sw = int(sw_track[sw_track.size() - 1])
			else:
				var eff_idx: int = mini(sw_lost_base + pending_burns, sw_track.size() - 1)
				eff_sw = int(sw_track[eff_idx])
		var depth := penetration_depth(base_dmg + depth_mod, scale, eff_sw, roll)
		if depth < 1:
			result["deflected"] += 1
			continue
		if is_et or bool(hd.get("double_depth", false)):
			depth *= 2
		penetrating.append({"depth": depth, "span": maxi(1, int(hd.get("span", 1)))})
	# C6.22: resolve the deepest hits first.
	penetrating.sort_custom(func(a, b) -> bool: return int(a["depth"]) > int(b["depth"]))
	var leak_shift := sidewall_leak_shift(ship, from_point) if broadside else 0
	for hit in penetrating:
		result["penetrated"] += 1
		var eff_side := side
		var eff_mount := mount
		var lane := roll_2d10_plus(rng)
		if leak_shift != 0:
			# Build 96 (SITS C6.113): shift forward (-10) or aft (+10); rolls < 2 or > 20 leak around
			# the sidewall and re-roll onto the Forward or Aft end of the hit location table.
			var shifted := lane + leak_shift
			if shifted < 2:
				eff_side = "forward"
				eff_mount = MOUNT_FOR_SIDE["forward"]
				if not ship_mounts.has(eff_mount) and ship_mounts.has("weapon_mount"):
					eff_mount = "weapon_mount"
				lane = roll_2d10_plus(rng)
				result["leaked"] += 1
			elif shifted > 20:
				eff_side = "aft"
				eff_mount = MOUNT_FOR_SIDE["aft"]
				if not ship_mounts.has(eff_mount) and ship_mounts.has("weapon_mount"):
					eff_mount = "weapon_mount"
				lane = roll_2d10_plus(rng)
				result["leaked"] += 1
			else:
				lane = shifted
		var can_take := func(code: String) -> bool: return _can_take(ship, code, eff_mount, eff_side)
		# Build 329: Targeted Subsystem Aim (best-of-2 lane roll + +/-1 nudge toward desired system codes)
		if aim_active:
			var aim_codes: Array = DRIVE_AIM_CODES if norm_aim == "drive" else (SENSOR_AIM_CODES if norm_aim == "sensors" else WEAPON_AIM_CODES)
			if not _path_has_aim_code(grid.path(eff_side, lane, 0), aim_codes):
				var alt_lane: int = roll_2d10_plus(rng)
				if _path_has_aim_code(grid.path(eff_side, alt_lane, 0), aim_codes):
					lane = alt_lane
				else:
					for nudge in [-1, 1]:
						var n_lane: int = clampi(lane + int(nudge), 2, 20)
						if n_lane != lane and _path_has_aim_code(grid.path(eff_side, n_lane, 0), aim_codes):
							lane = n_lane
							break
		var reach := floori(float(int(hit["span"])) / 2.0)
		for shift in range(-reach, reach + 1):
			var cells := cells_reached(grid.path(eff_side, lane, shift), int(hit["depth"]), core_armor, can_take)
			for code in cells:
				_apply_cell(ship, code, eff_mount, eff_side, rng, result, state)
				if bool(result["destroyed"]):
					break
			if bool(result["destroyed"]):
				break
		if bool(result["destroyed"]):
			break
	if pending_burns > 0 and has_sidewall_facing:
		_lose_sidewall(ship, side, pending_burns)
		result["sidewall_lost"] += pending_burns
	return result


static func _can_take(ship: Dictionary, code: String, mount: String, side: String) -> bool:
	match code:
		"M", "MB":
			return tubes_left(ship, mount) > 0
		"L", "G":
			return beams_left(ship, mount, beam_key(code)) > 0
		"mag":
			return mount_ammo(ship, mount) > 0
		"dcy":
			if side == "forward" or side == "aft":
				return not decoys_left(ship, "port_broadside").is_empty() or not decoys_left(ship, "starboard_broadside").is_empty()
			return not decoys_left(ship, mount).is_empty()
		"CM":
			return _track_boxes_left(ship, "cm_track") > 0
		"PD":
			return _track_boxes_left(ship, "pd_track") > 0
		"ECM":
			return _track_boxes_left(ship, "ecm_track") > 0
		"sdwl":
			return sidewall_boxes_left(ship, "port") + sidewall_boxes_left(ship, "starboard") > 0
		"pod":
			return int(ship.get("pod_roll_rate", 0)) > 0
		"bay":
			return int(ship.get("lac_launch_rate", 0)) > 0 or not (ship.get("lac_embarked", []) as Array).is_empty()
	return true


static func _apply_cell(ship: Dictionary, code: String, mount: String, side: String, rng: RandomNumberGenerator, result: Dictionary, state: ShipDamageState, allow_cascade: bool = true) -> void:
	result["locations"].append(code)
	match code:
		"hull":
			# C6.422: a hull hit marks off 2d10- boxes; once hull runs out the rest cascade to SI.
			var wanted := roll_2d10_minus(rng)
			var lost := mini(wanted, maxi(0, int(ship.get("hull", 0))))
			ship["hull"] = int(ship.get("hull", 0)) - lost
			result["hull_damage"] += lost
			state.record_hit(code, wanted, lost)
			if wanted > lost:
				_si_hit(ship, rng, result, allow_cascade)
			return
		"SI":
			result["core_hits"] += 1
			_si_hit(ship, rng, result, allow_cascade)
			return
		"M", "MB":
			result["weapon_hits"] += 1
			var tube := destroy_tube(ship, mount)
			if tube != "":
				result["tubes_destroyed"].append(tube)
		"L", "G":
			result["weapon_hits"] += 1
			if destroy_beam(ship, mount, beam_key(code)):
				result["beams_destroyed"].append("%s %s" % [mount, beam_key(code)])
		"mag":
			# C6.433: a magazine hit loses 2d10- missiles from that mount. A 0 roll loses nothing.
			# Build 97: "hard_luck_mag" ship hull quirk adds +1 missile lost when ammo cooks off.
			result["magazine_hits"] += 1
			var mag_roll := roll_2d10_minus(rng)
			if mag_roll > 0 and Array(ship.get("traits", [])).has("hard_luck_mag"):
				mag_roll += 1
			var mag_lost := take_ammo(ship, mount, mag_roll)
			result["magazine_lost"] += mag_lost
			_deduct_missile_stocks(ship, mag_lost)
		"dcy":
			# C6.434: from fore or aft, the defender chooses which side loses a decoy.
			var dmount := mount
			if side == "forward" or side == "aft":
				dmount = "port_broadside" if decoys_left(ship, "port_broadside").size() >= decoys_left(ship, "starboard_broadside").size() else "starboard_broadside"
			spend_decoy(ship, dmount)
		"sdwl":
			var wside := side
			if not (side == "port" or side == "starboard") or sidewall_boxes_left(ship, side) <= 0:
				wside = "port" if sidewall_boxes_left(ship, "port") >= sidewall_boxes_left(ship, "starboard") else "starboard"
			_lose_sidewall(ship, wside, 1)
			result["sidewall_lost"] += 1
		"PD":
			_lose_pd(ship, mount)
		"pod":
			if int(ship.get("pod_roll_rate", 0)) > 0:
				ship["pod_roll_rate"] = maxi(0, int(ship.get("pod_roll_rate", 0)) - 1)
				ship["pod_bays_damaged"] = int(ship.get("pod_bays_damaged", 0)) + 1
				result["pod_bays_hit"] = int(result.get("pod_bays_hit", 0)) + 1
		"bay":
			_apply_lac_bay_hit(ship, rng, result)
	if code in ShipDamageStateType.CORE_CODES:
		result["core_hits"] += 1
	state.record_hit(code, 0, 0)


static func _lose_sidewall(ship: Dictionary, side: String, n: int) -> void:
	if not ship.has("sidewall_lost"):
		ship["sidewall_lost"] = {}
	side = wall_side(ship, side)
	ship["sidewall_lost"][side] = mini(sidewall_track(ship, side).size(), int(ship["sidewall_lost"].get(side, 0)) + n)


# Build 91: record a PD box loss against the facing mount (falling back to any mount with PD left).
static func _lose_pd(ship: Dictionary, mount: String) -> void:
	var mounts: Dictionary = ship.get("data", {}).get("mounts", {})
	if mounts.is_empty():
		return
	if not ship.has("pd_lost"):
		ship["pd_lost"] = {}
	var pd_lost: Dictionary = ship["pd_lost"]
	var chosen := mount
	if chosen == "" or not mounts.has(chosen) or int(pd_lost.get(chosen, 0)) >= (mounts[chosen].get("pd_track", []) as Array).size():
		chosen = ""
		for mname in mounts.keys():
			var track: Array = mounts[mname].get("pd_track", [])
			if int(pd_lost.get(mname, 0)) < track.size():
				chosen = str(mname)
				break
	if chosen != "":
		var cap := (mounts[chosen].get("pd_track", []) as Array).size()
		pd_lost[chosen] = mini(cap, int(pd_lost.get(chosen, 0)) + 1)


# C6.421: Structural Integrity is how ships die.
# C6.4211: plain square (0) has no penalty.
# C6.4212 (Build 96): circular "C" triggers a Core Cascade — roll 2d10+ on the broadside and apply
# every unique non-SI Core hit in that column (columns 2, 3, 19 and 20 have no effect).
# C6.4213: numbered octagon rolls that number or higher on d10 or the ship explodes.
# C6.4214: a hit past the last box destroys the ship.
static func _si_hit(ship: Dictionary, rng: RandomNumberGenerator, result: Dictionary, allow_cascade: bool = true) -> void:
	if bool(ship.get("destroyed", false)):
		return
	var state: ShipDamageState = ensure_state(ship)
	state.record_hit("SI", 0, 0)
	result["si_hits"] += 1
	var index := int(ship.get("si_hits", 0))
	ship["si_hits"] = index + 1
	var track: Array = ship.get("data", {}).get("internals", {}).get("structural_integrity", [])
	if index >= track.size():
		ship["destroyed"] = true
		result["destroyed"] = true
		return
	var box_val = track[index]
	if typeof(box_val) == TYPE_STRING and str(box_val).strip_edges().to_upper() == "C":
		if allow_cascade:
			result["core_cascades"] += 1
			var grid = ship.get("hit_grid")
			if grid != null and grid.has_method("core_cascade_codes"):
				var col := roll_2d10_plus(rng)
				var codes: Array[String] = grid.core_cascade_codes(col)
				for c_code in codes:
					result["cascade_locations"].append(c_code)
					_apply_cell(ship, c_code, "starboard_broadside", "starboard", rng, result, state, false)
					if bool(result["destroyed"]):
						break
		return
	# Build 208 (SITS C6.4213): Support explicit octagon markers ("O4".."O10" or {"v": N, "octagon": true}) vs plain SI boxes (0 / "P" / octagon=false)
	var threshold: int = 0
	if typeof(box_val) == TYPE_INT or typeof(box_val) == TYPE_FLOAT:
		threshold = int(box_val)
	elif typeof(box_val) == TYPE_STRING:
		var bs: String = str(box_val).strip_edges().to_upper()
		if bs.begins_with("O") and bs.substr(1).is_valid_int():
			threshold = int(bs.substr(1))
	elif typeof(box_val) == TYPE_DICTIONARY:
		var bd: Dictionary = box_val as Dictionary
		if bool(bd.get("octagon", false)):
			threshold = int(bd.get("v", 0))
	if threshold > 0 and rng.randi_range(1, 10) < threshold:
		ship["destroyed"] = true
		result["destroyed"] = true
		result["exploded"] = true
		ship["exploded"] = true


# ---------- simple house model (ships without book data, and the headless tests) ----------

static func _resolve_house_missiles(ship: Dictionary, hit_count: int, missile_size: int, rng: RandomNumberGenerator, from_point, aim_mode: String = "") -> Dictionary:
	var state: ShipDamageState = ensure_state(ship)
	var grid = ship.get("hit_grid")
	# HOUSE: each hit does ceil(size / 4) hull boxes, doubled on core codes.
	var per_hit := maxi(1, ceili(float(missile_size) / 4.0))
	var mount := facing_mount(ship, from_point)
	var result := _new_result(hit_count, "house")
	result["facing_mount"] = mount
	var norm_aim_m: String = aim_mode.strip_edges().to_lower()
	for _index in range(hit_count):
		var rolled := {"roll": 0, "code": "hull"}
		if grid != null and grid.has_method("roll_location"):
			rolled = grid.roll_location(rng)
		var code := str(rolled["code"])
		if not (code in ShipDamageStateType.CORE_CODES) and norm_aim_m in ["drive", "weapons", "sensors"] and rng.randf() < 0.35:
			code = ("fwd" if rng.randf() < 0.5 else "aft") if norm_aim_m == "drive" else (("FC" if rng.randf() < 0.6 else "B") if norm_aim_m == "sensors" else ("M" if rng.randf() < 0.6 else "L"))
		var damage := per_hit * (2 if code in ShipDamageStateType.CORE_CODES else 1)
		state.record_hit(code, int(rolled["roll"]), damage)
		result["hull_damage"] += damage
		result["locations"].append(code)
		if code in ShipDamageStateType.CORE_CODES:
			result["core_hits"] += 1
		elif code in ShipDamageStateType.WEAPON_CODES:
			result["weapon_hits"] += 1
			var tube := destroy_tube(ship, mount)
			if tube != "":
				result["tubes_destroyed"].append(tube)
		elif code == "mag":
			result["magazine_hits"] += 1
			var h_mag_lost := take_ammo(ship, mount, roll_2d10_minus(rng))
			result["magazine_lost"] += h_mag_lost
			_deduct_missile_stocks(ship, h_mag_lost)
		elif code == "pod" and int(ship.get("pod_roll_rate", 0)) > 0:
			ship["pod_roll_rate"] = maxi(0, int(ship.get("pod_roll_rate", 0)) - 1)
			ship["pod_bays_damaged"] = int(ship.get("pod_bays_damaged", 0)) + 1
			result["pod_bays_hit"] = int(result.get("pod_bays_hit", 0)) + 1
		elif code == "bay":
			_apply_lac_bay_hit(ship, rng, result)
	ship["hull"] = int(ship.get("hull", 0)) - int(result["hull_damage"])
	return result


static func _resolve_house_beams(ship: Dictionary, hits: Array, rng: RandomNumberGenerator, from_point, aim_mode: String = "") -> Dictionary:
	var state: ShipDamageState = ensure_state(ship)
	var grid = ship.get("hit_grid")
	var mount := facing_mount(ship, from_point)
	var result := _new_result(hits.size(), "house")
	result["facing_mount"] = mount
	var side_h: String = incoming_side(ship, from_point)
	var broad_h: bool = (side_h == "port" or side_h == "starboard")
	var norm_aim_b: String = aim_mode.strip_edges().to_lower()
	for hit in hits:
		var hd: Dictionary = hit as Dictionary
		if bool(hd.get("grav_lance", false)):
			if broad_h and not sidewalls_down(ship) and sidewall_boxes_left(ship, side_h) > 0:
				var st_n: int = mini(maxi(1, int(hd.get("strip_boxes", 2))), sidewall_boxes_left(ship, side_h))
				_lose_sidewall(ship, side_h, st_n)
				result["sidewall_lost"] = int(result["sidewall_lost"]) + st_n
				continue
		if bool(hd.get("energy_torpedo", false)) and broad_h and not sidewalls_down(ship) and sidewall_boxes_left(ship, side_h) > 0:
			result["deflected"] = int(result["deflected"]) + 1
			continue
		# HOUSE: a beam costs half its damage in hull boxes; core hits double (ET doubles depth/boxes).
		var boxes := maxi(1, floori(float(int(hd["damage"])) / 2.0))
		if bool(hd.get("energy_torpedo", false)) or bool(hd.get("double_depth", false)):
			boxes *= 2
		var code := "hull"
		if grid != null and grid.has_method("roll_location"):
			code = str(grid.roll_location(rng)["code"])
		if not (code in ShipDamageStateType.CORE_CODES) and norm_aim_b in ["drive", "weapons", "sensors"] and rng.randf() < 0.35:
			code = ("fwd" if rng.randf() < 0.5 else "aft") if norm_aim_b == "drive" else (("FC" if rng.randf() < 0.6 else "B") if norm_aim_b == "sensors" else ("M" if rng.randf() < 0.6 else "L"))
		if code in ShipDamageStateType.CORE_CODES:
			boxes *= 2
			result["core_hits"] += 1
		elif code in ["M", "MB"]:
			result["weapon_hits"] += 1
			var tube := destroy_tube(ship, mount)
			if tube != "":
				result["tubes_destroyed"].append(tube)
		elif code == "pod" and int(ship.get("pod_roll_rate", 0)) > 0:
			ship["pod_roll_rate"] = maxi(0, int(ship.get("pod_roll_rate", 0)) - 1)
			ship["pod_bays_damaged"] = int(ship.get("pod_bays_damaged", 0)) + 1
			result["pod_bays_hit"] = int(result.get("pod_bays_hit", 0)) + 1
		elif code == "bay":
			_apply_lac_bay_hit(ship, rng, result)
		state.record_hit(code, 0, boxes)
		result["hull_damage"] += boxes
		result["locations"].append(code)
	ship["hull"] = int(ship.get("hull", 0)) - int(result["hull_damage"])
	return result


static func _apply_lac_bay_hit(ship: Dictionary, rng: RandomNumberGenerator, result: Dictionary) -> void:
	if int(ship.get("lac_bays_max", 0)) <= 0:
		return
	if int(ship.get("lac_launch_rate", 0)) > 0:
		ship["lac_launch_rate"] = maxi(0, int(ship.get("lac_launch_rate", 0)) - 1)
	ship["lac_bays_damaged"] = int(ship.get("lac_bays_damaged", 0)) + 1
	result["lac_bays_hit"] = int(result.get("lac_bays_hit", 0)) + 1
	var emb: Array = ship.get("lac_embarked", [])
	if not emb.is_empty() and rng.randf() < 0.45:
		var idx := rng.randi_range(0, emb.size() - 1)
		var sqn: Dictionary = emb[idx]
		var alive_n := maxi(0, int(sqn.get("craft_alive", 6)) - 1)
		sqn["craft_alive"] = alive_n
		if alive_n <= 0:
			emb.remove_at(idx)
