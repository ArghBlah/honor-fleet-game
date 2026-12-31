class_name ShipDamageState
extends RefCounted

const CORE_CODES := ["SI", "brg", "com", "lif", "CIC", "hyp", "flg"]
const WEAPON_CODES := ["M", "L", "G", "MB", "ET"]

var hits_by_code: Dictionary = {}
var last_hits: Array[Dictionary] = []


func record_hit(code: String, roll: int, hull_damage: int) -> void:
	hits_by_code[code] = int(hits_by_code.get(code, 0)) + 1
	last_hits.append({"code": code, "roll": roll, "hull_damage": hull_damage})
	if last_hits.size() > 12:
		last_hits.pop_front()


func hit_count(code: String) -> int:
	return int(hits_by_code.get(code, 0))


func total_hits(codes: Array) -> int:
	var total := 0
	for code in codes:
		total += hit_count(str(code))
	return total


func defense_box_losses(key: String) -> int:
	match key:
		"ecm_track": return hit_count("ECM")
		"cm_track": return hit_count("CM")
		"pd_track": return hit_count("PD")
	return 0


func launcher_losses() -> int:
	return total_hits(WEAPON_CODES)


# A CIC hit is one fire-control hit to every mount (C6.443).
func fire_control_penalty() -> int:
	return hit_count("fcon") + hit_count("CIC")


func forward_impeller_hits() -> int:
	return hit_count("fwd") + (2 * hit_count("2fwd"))


func aft_impeller_hits() -> int:
	return hit_count("aft") + (2 * hit_count("2aft"))


func pivot_hits() -> int:
	return hit_count("piv")


func roll_hits() -> int:
	return hit_count("rol")


func core_hits() -> int:
	return total_hits(CORE_CODES)


func summary() -> String:
	if hits_by_code.is_empty():
		return "No systems damaged"
	var keys := hits_by_code.keys()
	keys.sort()
	var parts := PackedStringArray()
	for code in keys:
		parts.append("%s x%d" % [str(code), int(hits_by_code[code])])
	return ", ".join(parts)


func to_dict() -> Dictionary:
	return {
		"hits_by_code": hits_by_code.duplicate(true),
		"last_hits": last_hits.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	hits_by_code.clear()
	last_hits.clear()
	var raw_hbc: Variant = d.get("hits_by_code", {})
	if raw_hbc is Dictionary:
		var hd: Dictionary = raw_hbc as Dictionary
		for k in hd.keys():
			var cnt: int = clampi(int(hd[k]), 0, 999)
			if cnt > 0:
				hits_by_code[str(k)] = cnt
	var raw_lh: Variant = d.get("last_hits", [])
	if raw_lh is Array:
		var arr: Array = raw_lh as Array
		var start_i: int = maxi(0, arr.size() - 12)
		for i in range(start_i, arr.size()):
			var item: Variant = arr[i]
			if item is Dictionary:
				var id_d: Dictionary = item as Dictionary
				last_hits.append({
					"code": str(id_d.get("code", "")),
					"roll": clampi(int(id_d.get("roll", 0)), 0, 100),
					"hull_damage": clampi(int(id_d.get("hull_damage", 0)), 0, 9999),
				})
