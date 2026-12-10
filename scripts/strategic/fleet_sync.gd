# Build 110: Coordinated Multi-Fleet Simultaneous Arrival ("Time-on-Target" / Fleet Sync).
# Pure simulation logic with no SceneTree/Control dependencies.
class_name FleetSync
extends RefCounted

const ARRIVAL_SYNC_WINDOW_DAYS := 0.45


static func path_travel_days(state, start_sys: String, path: Array, faction_id: String) -> float:
	var total := 0.0
	var cur := start_sys
	for hop in path:
		var nxt := str(hop)
		var leg: Dictionary = state.leg_travel_days(cur, nxt, faction_id)
		var d := float(leg.get("days", INF))
		if d == INF:
			return INF
		total += d
		cur = nxt
	return total


static func fleet_remaining_transit(flt: Dictionary) -> float:
	if str(flt.get("transit_to", "")) == "":
		return 0.0
	return maxf(0.0, float(flt.get("transit_days", 0.0)) - float(flt.get("transit_progress", 0.0)))


static func preview_coordinated_arrival(state, fleet_ids: Array, target_sys_id: String) -> Dictionary:
	if not state.systems.has(target_sys_id):
		return {"ok": false, "msg": "Invalid target system.", "entries": []}
	var raw_entries: Array = []
	var max_days := 0.0
	var seen := {}
	for raw_fid in fleet_ids:
		var fid := str(raw_fid)
		if seen.has(fid) or not state.fleets.has(fid):
			continue
		seen[fid] = true
		var flt: Dictionary = state.fleets[fid]
		if (flt.get("ships", []) as Array).is_empty():
			continue
		var has_refit := false
		for sh in (flt.get("ships", []) as Array):
			if bool((sh as Dictionary).get("refitting", false)):
				has_refit = true
				break
		if has_refit:
			continue
		var fac := str(flt.get("faction", ""))
		var in_transit := str(flt.get("transit_to", "")) != ""
		var start_sys := str(flt["transit_to"]) if in_transit else str(flt["system_id"])
		var rem_leg := fleet_remaining_transit(flt)
		var path: Array = []
		var travel_d := rem_leg
		var already_there := (not in_transit and start_sys == target_sys_id)
		var direct_in_transit := (in_transit and start_sys == target_sys_id)
		if start_sys != target_sys_id:
			path = state.shortest_path(start_sys, target_sys_id, fac)
			if path.is_empty():
				continue
			var p_days := path_travel_days(state, start_sys, path, fac)
			if p_days == INF:
				continue
			travel_d += p_days
		max_days = maxf(max_days, travel_d)
		raw_entries.append({
			"fleet_id": fid,
			"name": str(flt["name"]),
			"faction": fac,
			"start_sys": start_sys,
			"in_transit": in_transit,
			"path": path,
			"travel_days": travel_d,
			"already_there": already_there,
			"direct_in_transit": direct_in_transit,
		})
	if raw_entries.is_empty():
		return {"ok": false, "msg": "No selected fleets can reach that star system.", "entries": []}
	var entries: Array = []
	for item in raw_entries:
		var e: Dictionary = item
		var hold := 0.0 if (bool(e["already_there"]) or bool(e.get("direct_in_transit", false))) else maxf(0.0, max_days - float(e["travel_days"]))
		e["hold_days"] = hold
		entries.append(e)
	return {
		"ok": true,
		"target_sys_id": target_sys_id,
		"target_name": str((state.systems[target_sys_id] as Dictionary)["name"]),
		"max_days": max_days,
		"arrival_day": float(state.day_float) + max_days,
		"entries": entries,
	}


static func plan_coordinated_arrival(state, fleet_ids: Array, target_sys_id: String) -> Dictionary:
	var prev := preview_coordinated_arrival(state, fleet_ids, target_sys_id)
	if not bool(prev.get("ok", false)):
		return prev
	var entries: Array = prev["entries"]
	if entries.size() == 1:
		var only_id := str((entries[0] as Dictionary)["fleet_id"])
		state.order_fleet_move(only_id, target_sys_id)
		return {"ok": true, "op_id": "", "msg": "Dispatched %s to %s." % [str((entries[0] as Dictionary)["name"]), str(prev["target_name"])]}
	var op_id := "op_%d" % int(state.next_sync_op_id)
	state.next_sync_op_id = int(state.next_sync_op_id) + 1
	var arrival_day := float(prev["arrival_day"])
	var names := PackedStringArray()
	for item in entries:
		var e: Dictionary = item
		var fid := str(e["fleet_id"])
		var flt: Dictionary = state.fleets[fid]
		var hold := float(e["hold_days"])
		var path: Array = (e["path"] as Array).duplicate()
		flt["sync_op_id"] = op_id
		flt["sync_target"] = target_sys_id
		flt["sync_arrival_day"] = arrival_day
		if bool(e["already_there"]) or bool(e.get("direct_in_transit", false)):
			flt["sync_hold_days"] = 0.0
			flt["sync_route"] = []
			flt["route"] = []
		elif hold > 0.02 and not path.is_empty():
			flt["sync_hold_days"] = hold
			flt["sync_route"] = path
			flt["route"] = []
		else:
			flt["sync_hold_days"] = 0.0
			flt["sync_route"] = []
			flt["route"] = path
			if str(flt.get("transit_to", "")) == "" and not path.is_empty():
				state._begin_next_leg(flt)
		names.append(str(flt["name"]))
	var msg := "COORDINATED STRIKE [%s]: %s synchronized to arrive at %s together in %.1f days." % [
		op_id.to_upper(), ", ".join(names), str(prev["target_name"]), float(prev["max_days"])]
	state.add_log(msg, "move")
	return {"ok": true, "op_id": op_id, "arrival_day": arrival_day, "max_days": float(prev["max_days"]), "msg": msg}


static func cancel_fleet_sync(flt: Dictionary) -> void:
	flt["sync_op_id"] = ""
	flt["sync_target"] = ""
	flt["sync_arrival_day"] = 0.0
	flt["sync_hold_days"] = 0.0
	flt["sync_route"] = []


static func clear_op(state, op_id: String) -> void:
	if op_id == "":
		return
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("sync_op_id", "")) == op_id:
			var saved_sr: Array = (flt.get("sync_route", []) as Array).duplicate()
			cancel_fleet_sync(flt)
			if not saved_sr.is_empty():
				flt["route"] = saved_sr
				if str(flt.get("transit_to", "")) == "":
					state._begin_next_leg(flt)


static func step_holds(state, dt_days: float) -> Array:
	var launched: Array = []
	if dt_days <= 0.0:
		return launched
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("transit_to", "")) != "":
			continue
		var hold := float(flt.get("sync_hold_days", 0.0))
		if hold <= 0.0:
			continue
		hold -= dt_days
		if hold <= 0.0:
			var leftover := clampf(-hold, 0.0, dt_days)
			flt["sync_hold_days"] = 0.0
			var sr: Array = flt.get("sync_route", [])
			flt["sync_route"] = []
			if not sr.is_empty():
				flt["route"] = sr.duplicate()
				state._begin_next_leg(flt)
				# Apply exact sub-day launch remainder so arrival matches sibling fleets cleanly without double-counting dt_days
				if str(flt.get("transit_to", "")) != "":
					flt["transit_progress"] = leftover
					launched.append(str(fid))
		else:
			flt["sync_hold_days"] = hold
	return launched


# Returns true if a coordinated fleet arrived slightly ahead of a sibling fleet that is
# right on final approach into the same target system (<= ARRIVAL_SYNC_WINDOW_DAYS out),
# allowing all synchronized task forces to drop into the engagement together.
static func should_wait_for_sync_siblings(state, sys_id: String, player_fleets_here: Array) -> bool:
	var op_ids: Dictionary = {}
	for flt in player_fleets_here:
		var op := str((flt as Dictionary).get("sync_op_id", ""))
		if op != "" and str((flt as Dictionary).get("sync_target", "")) == sys_id:
			op_ids[op] = true
	if op_ids.is_empty():
		return false
	for op in op_ids.keys():
		var op_str := str(op)
		var sibling_inbound := false
		for fid in state.fleets.keys():
			var other: Dictionary = state.fleets[fid]
			if str(other.get("sync_op_id", "")) != op_str:
				continue
			if str(other.get("transit_to", "")) == "" and str(other.get("system_id", "")) == sys_id:
				continue
			var rem := _estimated_remaining_to_target(state, other, sys_id)
			if rem <= ARRIVAL_SYNC_WINDOW_DAYS:
				sibling_inbound = true
				break
		if sibling_inbound:
			return true
		clear_op(state, op_str)
	return false


static func _estimated_remaining_to_target(state, flt: Dictionary, target_sys_id: String) -> float:
	var hold := maxf(0.0, float(flt.get("sync_hold_days", 0.0)))
	var rem := hold + fleet_remaining_transit(flt)
	var cur := str(flt["transit_to"]) if str(flt.get("transit_to", "")) != "" else str(flt["system_id"])
	var route: Array = flt.get("sync_route", []) if hold > 0.0 else flt.get("route", [])
	if cur != target_sys_id:
		if not route.is_empty():
			rem += path_travel_days(state, cur, route, str(flt.get("faction", "")))
		else:
			return INF
	return rem


# Build 111: Compute directional tactical deployment zones when 2+ friendly fleets arrive
# from different star systems into a battle (true multi-axis pincer deployment!).
static func compute_directional_zones(state, sys_id: String, player_fleet_ids: Array) -> Dictionary:
	var default_fz := {"id": "fz1", "side": "friendly", "name": "Friendly Approach", "facing_deg": 0.0, "rect": {"x": -115.0, "y": -55.0, "w": 65.0, "h": 110.0}}
	var default_hz := {"id": "hz1", "side": "hostile", "name": "Hostile Approach", "facing_deg": 180.0, "rect": {"x": 55.0, "y": -55.0, "w": 65.0, "h": 110.0}}
	if player_fleet_ids.size() < 2 or not state.systems.has(sys_id):
		return {"multi_vector": false, "zones": [default_fz, default_hz], "fleet_zones": [default_fz]}
	var tgt_pos := Vector2((state.systems[sys_id] as Dictionary)["pos"])
	var f_zones: Array = []
	var used_angles: Array = []
	var avg_dir := Vector2.ZERO
	for idx in range(player_fleet_ids.size()):
		var fid := str(player_fleet_ids[idx])
		var flt: Dictionary = state.fleets.get(fid, {})
		var from_id := str(flt.get("last_from_sys", ""))
		var dir := Vector2.LEFT
		if from_id != "" and state.systems.has(from_id):
			var dvec := Vector2((state.systems[from_id] as Dictionary)["pos"]) - tgt_pos
			if dvec.length() > 1.0:
				dir = dvec.normalized()
		else:
			dir = Vector2.from_angle(PI + (float(idx) - 0.5) * 1.1)
		# Keep distinct deployment sectors if 2+ fleets came down the same hyper-lane
		var ang := dir.angle()
		var tries := 0
		while tries < 12:
			var conflict := false
			for prev_a in used_angles:
				if absf(angle_difference(ang, float(prev_a))) < 0.55:
					conflict = true
					break
			if not conflict:
				break
			ang = wrapf(ang + 0.85, -PI, PI)
			tries += 1
		dir = Vector2.from_angle(ang)
		used_angles.append(ang)
		avg_dir += dir
		var z_center := dir * 112.0
		var facing_in := rad_to_deg((-dir).angle())
		var flt_name := str(flt.get("name", "Task Force %d" % (idx + 1)))
		f_zones.append({
			"id": "fz%d" % (idx + 1),
			"side": "friendly",
			"name": "%s Approach" % flt_name,
			"facing_deg": facing_in,
			"rect": {"x": z_center.x - 32.0, "y": z_center.y - 32.0, "w": 64.0, "h": 64.0},
			"fleet_id": fid,
		})
	# Place hostile defender/patrol near system center (slightly shifted away from average approach)
	var h_center := (-avg_dir.normalized() * 24.0) if avg_dir.length() > 0.2 else Vector2.ZERO
	var h_facing := rad_to_deg(avg_dir.angle()) if avg_dir.length() > 0.2 else 180.0
	var hz := {
		"id": "hz1",
		"side": "hostile",
		"name": "System Defense Sector",
		"facing_deg": h_facing,
		"rect": {"x": h_center.x - 35.0, "y": h_center.y - 35.0, "w": 70.0, "h": 70.0},
	}
	var all_zones: Array = f_zones.duplicate(true)
	all_zones.append(hz)
	return {"multi_vector": true, "zones": all_zones, "fleet_zones": f_zones}
