class_name ContactManager
extends RefCounted

enum Quality { UNDETECTED, BEARING_ONLY, DETECTED, CLASSIFIED, IDENTIFIED, TARGET_QUALITY, LOST }

const QUALITY_NAMES := ["UNDETECTED", "BEARING ONLY", "DETECTED", "CLASSIFIED", "IDENTIFIED", "TARGET QUALITY", "LOST"]
const GHOST_MAX_AGE_S := 90.0
const GHOST_DRIFT_CAP_S := 60.0

var contacts_by_side: Dictionary = {"friendly": {}, "hostile": {}}

func reset() -> void:
	contacts_by_side = {"friendly": {}, "hostile": {}}

func update_contact(side: String, contact_id: String, detected: bool, position: Vector2, velocity: Vector2, game_time: float, dt: float, powered: bool = true, track_rate_mult: float = 1.0) -> Dictionary:
	var side_contacts: Dictionary = contacts_by_side[side] as Dictionary
	var contact: Dictionary
	var is_new: bool = false
	if side_contacts.has(contact_id):
		contact = side_contacts[contact_id] as Dictionary
	else:
		is_new = true
		contact = {
			"id": contact_id, "quality": Quality.UNDETECTED, "last_position": position,
			"last_velocity": velocity, "last_seen": -1.0, "track_seconds": 0.0,
			"uncertainty": 0.0, "powered": powered,
		}
	if detected:
		var tracked: float = float(contact["track_seconds"]) + dt * maxf(0.1, track_rate_mult)
		contact["track_seconds"] = tracked
		contact["last_position"] = position
		contact["last_velocity"] = velocity
		contact["last_seen"] = game_time
		contact["uncertainty"] = 0.0
		contact["powered"] = powered
		if tracked >= 8.0:
			contact["quality"] = Quality.TARGET_QUALITY
		elif tracked >= 5.0:
			contact["quality"] = Quality.IDENTIFIED
		elif tracked >= 3.0:
			contact["quality"] = Quality.CLASSIFIED
		elif tracked >= 1.0:
			contact["quality"] = Quality.DETECTED
		else:
			contact["quality"] = Quality.BEARING_ONLY
	else:
		var cur_q: int = int(contact["quality"])
		if cur_q > Quality.UNDETECTED and cur_q != Quality.LOST:
			contact["quality"] = Quality.LOST
		contact["uncertainty"] = float(contact["uncertainty"]) + velocity.length() * dt * 0.25 + dt * 0.5
	var ls: float = float(contact["last_seen"])
	if ls >= 0.0:
		var drift_t: float = minf(GHOST_DRIFT_CAP_S, maxf(0.0, game_time - ls))
		contact["estimated_position"] = (contact["last_position"] as Vector2) + (contact["last_velocity"] as Vector2) * drift_t
	else:
		contact["estimated_position"] = contact["last_position"]
	if is_new:
		side_contacts[contact_id] = contact
	return contact

func get_contact(side: String, contact_id: String) -> Dictionary:
	return contacts_by_side.get(side, {}).get(contact_id, {})

func quality(side: String, contact_id: String) -> int:
	return int(get_contact(side, contact_id).get("quality", Quality.UNDETECTED))

func is_currently_detected(side: String, contact_id: String) -> bool:
	var q := quality(side, contact_id)
	return q >= Quality.BEARING_ONLY and q <= Quality.TARGET_QUALITY

func can_target(side: String, contact_id: String) -> bool:
	return quality(side, contact_id) >= Quality.TARGET_QUALITY and quality(side, contact_id) != Quality.LOST

func quality_name(side: String, contact_id: String) -> String:
	return QUALITY_NAMES[clampi(quality(side, contact_id), 0, QUALITY_NAMES.size() - 1)]

func ghost_decay_info(side: String, contact_id: String, game_time: float) -> Dictionary:
	var c: Dictionary = get_contact(side, contact_id)
	var q: int = int(c.get("quality", Quality.UNDETECTED))
	var last_seen: float = float(c.get("last_seen", -1.0))
	if q != Quality.LOST or last_seen < 0.0:
		return {"active": false, "age": 0.0, "fresh_frac": 0.0, "stale": true, "last_pos": Vector2.ZERO, "est_pos": Vector2.ZERO, "uncertainty": 0.0, "velocity": Vector2.ZERO}
	var age: float = maxf(0.0, game_time - last_seen)
	var fresh_frac: float = clampf(1.0 - (age / GHOST_MAX_AGE_S), 0.0, 1.0)
	var last_pos: Vector2 = Vector2(c.get("last_position", Vector2.ZERO))
	var est_pos: Vector2 = Vector2(c.get("estimated_position", last_pos))
	return {
		"active": true,
		"age": age,
		"fresh_frac": fresh_frac,
		"stale": age >= GHOST_MAX_AGE_S,
		"last_pos": last_pos,
		"est_pos": est_pos,
		"uncertainty": float(c.get("uncertainty", 0.0)),
		"velocity": Vector2(c.get("last_velocity", Vector2.ZERO)),
	}

# Build 98: remove dead or merged salvo contacts so long battles and full-battle replays stay lean.
func prune_salvos(active_salvo_ids: Dictionary) -> void:
	for side in ["friendly", "hostile"]:
		var side_contacts: Dictionary = contacts_by_side.get(side, {})
		var drop: Array[String] = []
		for cid in side_contacts.keys():
			var k := str(cid)
			if k.begins_with("salvo-") and not active_salvo_ids.has(k):
				drop.append(k)
		for k in drop:
			side_contacts.erase(k)


func side_snapshot(side: String, include_salvos: bool = true) -> Dictionary:
	var src: Dictionary = contacts_by_side.get(side, {})
	if include_salvos:
		return src.duplicate(true)
	var out: Dictionary = {}
	for cid in src.keys():
		var k := str(cid)
		if k.begins_with("salvo-"):
			continue
		out[k] = (src[cid] as Dictionary).duplicate()
	return out


func to_dict() -> Dictionary:
	var out: Dictionary = {"friendly": {}, "hostile": {}}
	for side in ["friendly", "hostile"]:
		var src: Dictionary = contacts_by_side.get(side, {}) as Dictionary
		var dst: Dictionary = {}
		for cid in src.keys():
			var c: Dictionary = src[cid] as Dictionary
			var lp: Vector2 = Vector2(c.get("last_position", Vector2.ZERO))
			var lv: Vector2 = Vector2(c.get("last_velocity", Vector2.ZERO))
			var ep: Vector2 = Vector2(c.get("estimated_position", lp))
			dst[str(cid)] = {
				"id": str(c.get("id", cid)),
				"quality": int(c.get("quality", Quality.UNDETECTED)),
				"last_position": [lp.x, lp.y],
				"last_velocity": [lv.x, lv.y],
				"estimated_position": [ep.x, ep.y],
				"last_seen": float(c.get("last_seen", -1.0)),
				"track_seconds": float(c.get("track_seconds", 0.0)),
				"uncertainty": float(c.get("uncertainty", 0.0)),
				"powered": bool(c.get("powered", true)),
			}
		out[side] = dst
	return out


func from_dict(d: Dictionary) -> void:
	contacts_by_side = {"friendly": {}, "hostile": {}}
	for side in ["friendly", "hostile"]:
		var raw_s: Variant = d.get(side, {})
		if not (raw_s is Dictionary):
			continue
		var src: Dictionary = raw_s as Dictionary
		var dst: Dictionary = {}
		for cid in src.keys():
			var raw_c: Variant = src[cid]
			if not (raw_c is Dictionary):
				continue
			var c: Dictionary = raw_c as Dictionary
			var lp: Vector2 = _arr_to_v2(c.get("last_position", []))
			var lv: Vector2 = _arr_to_v2(c.get("last_velocity", []))
			var ep: Vector2 = _arr_to_v2(c.get("estimated_position", [])) if c.has("estimated_position") else lp
			dst[str(cid)] = {
				"id": str(c.get("id", cid)),
				"quality": clampi(int(c.get("quality", Quality.UNDETECTED)), 0, Quality.LOST),
				"last_position": lp,
				"last_velocity": lv,
				"estimated_position": ep,
				"last_seen": clampf(float(c.get("last_seen", -1.0)), -1.0, 1000000.0),
				"track_seconds": clampf(float(c.get("track_seconds", 0.0)), 0.0, 100000.0),
				"uncertainty": clampf(float(c.get("uncertainty", 0.0)), 0.0, 100000.0),
				"powered": bool(c.get("powered", true)),
			}
		contacts_by_side[side] = dst


static func _arr_to_v2(raw: Variant) -> Vector2:
	if raw is Vector2:
		var v: Vector2 = raw as Vector2
		return v if v.is_finite() else Vector2.ZERO
	if raw is Array:
		var a: Array = raw as Array
		if a.size() >= 2:
			var x: float = float(a[0])
			var y: float = float(a[1])
			if is_finite(x) and is_finite(y):
				return Vector2(x, y)
	if raw is Dictionary:
		var dd: Dictionary = raw as Dictionary
		var x2: float = float(dd.get("x", 0.0))
		var y2: float = float(dd.get("y", 0.0))
		if is_finite(x2) and is_finite(y2):
			return Vector2(x2, y2)
	return Vector2.ZERO
