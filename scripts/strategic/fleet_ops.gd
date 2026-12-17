# Build 122 (Track B): Strategic Fleet Reorganization — Split, Merge, Transfer Ships & Rename Fleets.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name FleetOps
extends RefCounted

const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")

const MAX_FLEET_SHIPS := 48


static func _retarget_pax_for_ship(state, ship_uid: String, new_fleet_id: String) -> void:
	if state == null or ship_uid == "" or typeof(state.convoys) != TYPE_DICTIONARY:
		return
	for raw_cid in state.convoys.keys():
		var cid := str(raw_cid)
		var cnv: Dictionary = state.convoys[cid]
		if bool(cnv.get("is_pax", false)) and str(cnv.get("target_ship_uid", "")) == ship_uid:
			cnv["target_fleet_id"] = new_fleet_id


static func _validate_qship_disguise(flt: Dictionary) -> void:
	var ships: Array = flt.get("ships", [])
	if ships.is_empty():
		flt["qship_disguised"] = false
		return
	for sh_item in ships:
		if typeof(sh_item) != TYPE_DICTIONARY:
			flt["qship_disguised"] = false
			return
		if str((sh_item as Dictionary).get("class_id", "")) != "wayfarer_q":
			flt["qship_disguised"] = false
			return


static func _return_admiral_to_pool(state, faction_id: String, flt: Dictionary) -> void:
	var raw_adm = flt.get("admiral", {})
	if typeof(raw_adm) != TYPE_DICTIONARY or (raw_adm as Dictionary).is_empty():
		flt["admiral"] = {}
		return
	var adm: Dictionary = raw_adm
	var sys_id := str(flt.get("system_id", ""))
	if sys_id == "" or not state.systems.has(sys_id):
		sys_id = BuPersType.capital_of(state, faction_id)
	if str(adm.get("casualty", "")) != "kia" and state.empires.has(faction_id):
		adm["location_sys_id"] = sys_id
		var bp: Dictionary = BuPersType.ensure_empire_bupers(state, faction_id)
		(bp["officer_pool"] as Array).append(adm)
	flt["admiral"] = {}


static func rename_fleet(state, faction_id: String, fleet_id: String, new_name: String) -> Dictionary:
	if state == null or fleet_id == "" or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Fleet does not belong to your empire."}
	var trimmed := new_name.strip_edges()
	if trimmed.length() < 1 or trimmed.length() > 30:
		return {"ok": false, "msg": "Fleet name must be between 1 and 30 characters."}
	var old_name := str(flt.get("name", ""))
	flt["name"] = trimmed
	return {
		"ok": true,
		"fleet_id": fleet_id,
		"name": trimmed,
		"msg": "Renamed '%s' to '%s'." % [old_name, trimmed],
	}


static func transfer_ship(state, faction_id: String, from_fleet_id: String, to_fleet_id: String, ship_uid: String) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "Invalid campaign state."}
	if from_fleet_id == "" or to_fleet_id == "" or not state.fleets.has(from_fleet_id) or not state.fleets.has(to_fleet_id):
		return {"ok": false, "msg": "Source or destination fleet not found."}
	if from_fleet_id == to_fleet_id:
		return {"ok": false, "msg": "Source and destination fleets must be different."}
	var from_flt: Dictionary = state.fleets[from_fleet_id]
	var to_flt: Dictionary = state.fleets[to_fleet_id]
	if str(from_flt.get("faction", "")) != faction_id or str(to_flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Both fleets must belong to your empire."}
	if str(from_flt.get("transit_to", "")) != "" or str(to_flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Both fleets must be stationary in orbit to transfer warships."}
	var from_sys := str(from_flt.get("system_id", ""))
	var to_sys := str(to_flt.get("system_id", ""))
	if from_sys == "" or from_sys != to_sys:
		return {"ok": false, "msg": "Both fleets must be stationed in the same star system."}
	var to_ships: Array = to_flt.get("ships", [])
	if to_ships.size() >= MAX_FLEET_SHIPS:
		return {"ok": false, "msg": "%s is already at maximum capacity (%d/%d ships)." % [str(to_flt["name"]), to_ships.size(), MAX_FLEET_SHIPS]}
	var from_ships: Array = from_flt.get("ships", [])
	var found_idx := -1
	for i in range(from_ships.size()):
		if str((from_ships[i] as Dictionary).get("uid", "")) == ship_uid:
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "msg": "Selected warship not found in %s." % str(from_flt["name"])}
	var moved_ship: Dictionary = from_ships[found_idx]
	from_ships.remove_at(found_idx)
	to_ships.append(moved_ship)
	from_flt["ships"] = from_ships
	to_flt["ships"] = to_ships
	_retarget_pax_for_ship(state, ship_uid, to_fleet_id)
	_validate_qship_disguise(to_flt)
	_validate_qship_disguise(from_flt)
	FleetSyncType.cancel_fleet_sync(from_flt)
	FleetSyncType.cancel_fleet_sync(to_flt)
	var disbanded := false
	if from_ships.is_empty():
		_return_admiral_to_pool(state, faction_id, from_flt)
		state.fleets.erase(from_fleet_id)
		disbanded = true
	var tail := " (Empty source fleet disbanded.)" if disbanded else ""
	return {
		"ok": true,
		"disbanded_source": disbanded,
		"msg": "Transferred %s to %s.%s" % [str(moved_ship.get("name", ship_uid)), str(to_flt["name"]), tail],
	}


static func split_fleet(state, faction_id: String, from_fleet_id: String, ship_uids: Array, new_name: String = "") -> Dictionary:
	if state == null or from_fleet_id == "" or not state.fleets.has(from_fleet_id):
		return {"ok": false, "msg": "Source fleet not found."}
	var from_flt: Dictionary = state.fleets[from_fleet_id]
	if str(from_flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Fleet does not belong to your empire."}
	if str(from_flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Fleet must be stationary in orbit to split."}
	var uid_set: Dictionary = {}
	for raw_u in ship_uids:
		var u_str := str(raw_u)
		if u_str != "":
			uid_set[u_str] = true
	if uid_set.is_empty():
		return {"ok": false, "msg": "Select at least 1 warship to split into a new fleet."}
	var from_ships: Array = from_flt.get("ships", [])
	var moved_ships: Array = []
	var remain_ships: Array = []
	for sh_item in from_ships:
		var sd: Dictionary = sh_item
		if uid_set.has(str(sd.get("uid", ""))):
			moved_ships.append(sd)
		else:
			remain_ships.append(sd)
	if moved_ships.is_empty():
		return {"ok": false, "msg": "None of the selected warships were found in %s." % str(from_flt["name"])}
	if remain_ships.is_empty():
		return {"ok": false, "msg": "At least 1 warship must remain in %s when splitting." % str(from_flt["name"])}
	if moved_ships.size() > MAX_FLEET_SHIPS:
		return {"ok": false, "msg": "New fleet cannot exceed %d warships." % MAX_FLEET_SHIPS}
	var trimmed := new_name.strip_edges()
	if trimmed.length() > 30:
		return {"ok": false, "msg": "Fleet name must be 30 characters or fewer."}
	var fid_num := int(state.next_fleet_id)
	state.next_fleet_id = fid_num + 1
	var new_fid := "flt_%d" % fid_num
	if trimmed == "":
		trimmed = "Task Force %d" % fid_num
	var sys_id := str(from_flt.get("system_id", ""))
	var sys_pos := Vector2((state.systems[sys_id] as Dictionary)["pos"]) if state.systems.has(sys_id) else Vector2(from_flt.get("world_pos", Vector2.ZERO))
	var new_flt := {
		"id": new_fid,
		"name": trimmed,
		"faction": faction_id,
		"system_id": sys_id,
		"role": str(from_flt.get("role", "patrol")),
		"ships": moved_ships,
		"route": [],
		"transit_from": "",
		"transit_to": "",
		"transit_wormhole": false,
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"world_pos": sys_pos,
		"ai_wait": 12.0,
		"sync_op_id": "",
		"sync_target": "",
		"sync_arrival_day": 0.0,
		"sync_hold_days": 0.0,
		"sync_route": [],
		"qship_disguised": false,
		"admiral": {},
		"raider_mode": "",
		"raider_target_sys": "",
		"raider_exposed": false,
		"raider_detected_by_player": true,
	}
	from_flt["ships"] = remain_ships
	state.fleets[new_fid] = new_flt
	for m_item in moved_ships:
		_retarget_pax_for_ship(state, str((m_item as Dictionary).get("uid", "")), new_fid)
	FleetSyncType.cancel_fleet_sync(from_flt)
	_validate_qship_disguise(from_flt)
	_validate_qship_disguise(new_flt)
	return {
		"ok": true,
		"fleet_id": new_fid,
		"fleet": new_flt,
		"msg": "Split %d warship(s) from %s into new fleet '%s'." % [moved_ships.size(), str(from_flt["name"]), trimmed],
	}


static func merge_fleets(state, faction_id: String, keep_fleet_id: String, absorb_fleet_id: String) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "Invalid campaign state."}
	if keep_fleet_id == "" or absorb_fleet_id == "" or not state.fleets.has(keep_fleet_id) or not state.fleets.has(absorb_fleet_id):
		return {"ok": false, "msg": "One or both fleets not found."}
	if keep_fleet_id == absorb_fleet_id:
		return {"ok": false, "msg": "Cannot merge a fleet with itself."}
	var keep_flt: Dictionary = state.fleets[keep_fleet_id]
	var absorb_flt: Dictionary = state.fleets[absorb_fleet_id]
	if str(keep_flt.get("faction", "")) != faction_id or str(absorb_flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Both fleets must belong to your empire."}
	if str(keep_flt.get("transit_to", "")) != "" or str(absorb_flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Both fleets must be stationary in orbit to merge."}
	var keep_sys := str(keep_flt.get("system_id", ""))
	var abs_sys := str(absorb_flt.get("system_id", ""))
	if keep_sys == "" or keep_sys != abs_sys:
		return {"ok": false, "msg": "Both fleets must be stationed in the same star system to merge."}
	var keep_ships: Array = keep_flt.get("ships", [])
	var abs_ships: Array = absorb_flt.get("ships", [])
	if keep_ships.size() + abs_ships.size() > MAX_FLEET_SHIPS:
		return {"ok": false, "msg": "Combined fleet size (%d) exceeds %d-ship command cap." % [keep_ships.size() + abs_ships.size(), MAX_FLEET_SHIPS]}
	for sh_item in abs_ships:
		var sd: Dictionary = sh_item
		keep_ships.append(sd)
		_retarget_pax_for_ship(state, str(sd.get("uid", "")), keep_fleet_id)
	keep_flt["ships"] = keep_ships
	var keep_adm: Dictionary = keep_flt.get("admiral", {})
	var abs_adm: Dictionary = absorb_flt.get("admiral", {})
	if keep_adm.is_empty() and not abs_adm.is_empty():
		keep_flt["admiral"] = abs_adm
		absorb_flt["admiral"] = {}
	elif not abs_adm.is_empty():
		_return_admiral_to_pool(state, faction_id, absorb_flt)
	FleetSyncType.cancel_fleet_sync(keep_flt)
	FleetSyncType.cancel_fleet_sync(absorb_flt)
	_validate_qship_disguise(keep_flt)
	var abs_name := str(absorb_flt.get("name", absorb_fleet_id))
	var abs_cnt := abs_ships.size()
	state.fleets.erase(absorb_fleet_id)
	return {
		"ok": true,
		"fleet_id": keep_fleet_id,
		"msg": "Merged %s (%d ship(s)) into %s (%d/%d ships)." % [abs_name, abs_cnt, str(keep_flt["name"]), keep_ships.size(), MAX_FLEET_SHIPS],
	}
