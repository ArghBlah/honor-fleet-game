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
	var side_contacts: Dictionary = contacts_by_side.get(side, {})
	var contact: Dictionary = side_contacts.get(contact_id, {
		"id": contact_id, "quality": Quality.UNDETECTED, "last_position": position,
		"last_velocity": velocity, "last_seen": -1.0, "track_seconds": 0.0,
		"uncertainty": 0.0, "powered": powered,
	})
	if detected:
		contact["track_seconds"] = float(contact.get("track_seconds", 0.0)) + dt * maxf(0.1, track_rate_mult)
		contact["last_position"] = position
		contact["last_velocity"] = velocity
		contact["last_seen"] = game_time
		contact["uncertainty"] = 0.0
		contact["powered"] = powered
		var tracked: float = float(contact["track_seconds"])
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
		if int(contact.get("quality", Quality.UNDETECTED)) > Quality.UNDETECTED and int(contact.get("quality", Quality.UNDETECTED)) != Quality.LOST:
			contact["quality"] = Quality.LOST
		contact["uncertainty"] = float(contact.get("uncertainty", 0.0)) + velocity.length() * dt * 0.25 + dt * 0.5
	if float(contact["last_seen"]) >= 0.0:
		var drift_t: float = minf(GHOST_DRIFT_CAP_S, maxf(0.0, game_time - float(contact["last_seen"])))
		contact["estimated_position"] = Vector2(contact["last_position"]) + Vector2(contact["last_velocity"]) * drift_t
	else:
		contact["estimated_position"] = Vector2(contact["last_position"])
	side_contacts[contact_id] = contact
	contacts_by_side[side] = side_contacts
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
