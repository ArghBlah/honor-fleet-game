# Build 99 (Option A): Escape pods launching from destroyed ships, post-battle officer/CO rescue rolls,
# and drifting wreckage debris particles. Pure logic so it can be verified headlessly.
class_name EscapePods
extends RefCounted

const POD_DRIFT_SPEED_MIN := 0.25
const POD_DRIFT_SPEED_MAX := 0.75
const DEBRIS_LIFE_S := 45.0
const DEBRIS_CAP := 180
const REQ_PER_RESCUED_CREW := 2


static func pod_count_for_ship(tons: int, exploded: bool) -> int:
	var base := 4
	if tons >= 2000000:
		base = 10
	elif tons >= 400000:
		base = 8
	elif tons >= 150000:
		base = 6
	if exploded:
		base = maxi(2, floori(float(base) * 0.5))
	return base


static func rescue_chance_pct(held_field: bool, exploded: bool) -> int:
	if held_field:
		return 60 if exploded else 85
	return 10 if exploded else 25


static func make_pod_cluster(ship_id: String, ship_name: String, side: String, pos: Vector2, vel: Vector2, tons: int, exploded: bool, rng: RandomNumberGenerator) -> Dictionary:
	var count := pod_count_for_ship(tons, exploded)
	var pods: Array = []
	for i in range(count):
		var angle := (TAU * float(i) / float(count)) + rng.randf_range(-0.35, 0.35)
		var spd := rng.randf_range(POD_DRIFT_SPEED_MIN, POD_DRIFT_SPEED_MAX)
		var pvel := vel * 0.45 + Vector2.from_angle(angle) * spd
		pods.append({"pos": pos + Vector2.from_angle(angle) * rng.randf_range(0.4, 1.2), "vel": pvel, "phase": rng.randf_range(0.0, TAU)})
	return {
		"ship_id": ship_id,
		"ship_name": ship_name,
		"side": side,
		"exploded": exploded,
		"pods": pods,
	}


static func make_debris(pos: Vector2, vel: Vector2, heft: float, exploded: bool, rng: RandomNumberGenerator) -> Array:
	var count := (14 if exploded else 8) + roundi(heft * 6.0)
	var out: Array = []
	for _i in range(count):
		var ang := rng.randf_range(0.0, TAU)
		var spd := rng.randf_range(0.3, 2.2 if exploded else 1.1)
		out.append({
			"pos": pos + Vector2.from_angle(ang) * rng.randf_range(0.2, 1.0),
			"vel": vel * 0.6 + Vector2.from_angle(ang) * spd,
			"angle": rng.randf_range(0.0, TAU),
			"spin": rng.randf_range(-2.4, 2.4),
			"size": rng.randf_range(1.6, 3.8 + heft * 2.0),
			"hot": exploded or rng.randf() < 0.45,
			"age": 0.0,
			"duration": rng.randf_range(DEBRIS_LIFE_S * 0.65, DEBRIS_LIFE_S),
		})
	return out


static func resolve_rescue(officers: Dictionary, captain: Dictionary, held_field: bool, exploded: bool, rng: RandomNumberGenerator) -> Dictionary:
	var chance := rescue_chance_pct(held_field, exploded)
	var saved_officers := {}
	var rescued_names := PackedStringArray()
	var lost_names := PackedStringArray()
	var saved_captain := {}
	if not captain.is_empty():
		var c_cas := str(captain.get("casualty", ""))
		if c_cas != "kia" and rng.randi_range(1, 100) <= chance:
			var clean_c := captain.duplicate(true)
			clean_c["casualty"] = ""
			saved_captain = clean_c
			rescued_names.append("CO %s" % str(clean_c.get("name", "")))
		else:
			lost_names.append("CO %s" % str(captain.get("name", "")))
	for role in officers.keys():
		var role_s := str(role)
		if role_s == "CREW":
			continue
		var o: Dictionary = officers[role]
		if o.is_empty():
			continue
		if str(o.get("casualty", "")) != "kia" and rng.randi_range(1, 100) <= chance:
			var clean_o := o.duplicate(true)
			clean_o["casualty"] = ""
			saved_officers[role_s] = clean_o
			rescued_names.append("%s %s" % [role_s, str(clean_o.get("name", ""))])
		else:
			lost_names.append("%s %s" % [role_s, str(o.get("name", ""))])
	return {
		"officers": saved_officers,
		"captain": saved_captain,
		"rescued_names": rescued_names,
		"lost_names": lost_names,
		"chance": chance,
	}
