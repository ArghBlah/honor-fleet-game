# Build 110: Coordinated Multi-Fleet Simultaneous Arrival ("Time-on-Target" / Fleet Sync).
# Pure simulation logic with no SceneTree/Control dependencies.
class_name FleetSync
extends RefCounted

const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")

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


static func _fleet_approach_vector(state, sys_id: String, flt: Dictionary, idx: int, total: int, fallback_base_ang: float) -> Dictionary:
	var from_id: String = str(flt.get("last_from_sys", ""))
	if state != null and from_id != "" and from_id != sys_id and state.systems.has(from_id) and state.systems.has(sys_id):
		var tgt_sys: Dictionary = state.systems[sys_id]
		var from_sys: Dictionary = state.systems[from_id]
		var dvec: Vector2 = Vector2(from_sys["pos"]) - Vector2(tgt_sys["pos"])
		var base_ang: float = dvec.angle() if dvec.length() > 1.0 else fallback_base_ang
		var ev_id: String = str(flt.get("entry_vector", "direct"))
		var ev_def: Dictionary = InSystemMovementType.entry_vector_def(ev_id)
		var off_deg: float = float(ev_def.get("angle_deg", 0.0))
		var ang: float = wrapf(base_ang + deg_to_rad(off_deg), -PI, PI)
		var from_name: String = str(from_sys.get("name", from_id))
		var lbl: String = ("via %s · %s" % [from_name, str(ev_def.get("label", ev_id))]) if ev_id != "direct" else ("via %s" % from_name)
		return {
			"angle": ang,
			"direct_angle": base_ang,
			"has_off_axis": ev_id != "direct",
			"label": lbl,
			"has_lane": true,
		}
	var sys_pos_raw = flt.get("sys_pos", null)
	if typeof(sys_pos_raw) == TYPE_VECTOR2 and Vector2(sys_pos_raw).length() > 15.0:
		var s_ang: float = Vector2(sys_pos_raw).angle()
		return {
			"angle": s_ang,
			"direct_angle": s_ang,
			"has_off_axis": false,
			"label": "In-System Orbit",
			"has_lane": false,
		}
	var spread: float = (float(idx) - float(maxi(1, total) - 1) * 0.5) * 0.95
	var fb_ang: float = wrapf(fallback_base_ang + spread, -PI, PI)
	return {
		"angle": fb_ang,
		"direct_angle": fb_ang,
		"has_off_axis": false,
		"label": "Approach Sector",
		"has_lane": false,
	}


static func _spread_angle(ang: float, used_angles: Array, min_sep: float) -> float:
	var cur: float = ang
	for step_i in range(1, 13):
		var conflict: bool = false
		for prev_a in used_angles:
			if absf(angle_difference(cur, float(prev_a))) < min_sep:
				conflict = true
				break
		if not conflict:
			return cur
		var sign_s: float = 1.0 if (step_i % 2) == 1 else -1.0
		var mag_s: float = float(ceili(float(step_i) * 0.5)) * 0.65
		cur = wrapf(ang + sign_s * mag_s, -PI, PI)
	return cur


# Build 232: Scale tactical starting separation by real 4X engagement context
# (Close-Orbit/Siege ~126 hx, Mid-System ~180 hx, Deep-Space / Hyper-Limit ~250 hx).
static func _resolve_engagement_scale(state, sys_id: String, player_fleet_ids: Array, hostile_fleet_ids: Array, enc: Dictionary) -> Dictionary:
	var tier := "mid_system"
	var ekind := str(enc.get("encounter_kind", "fleet")).to_lower()
	if ekind in ["siege", "orbital_siege", "station", "pirate_base"]:
		tier = "close_orbit"
	elif state != null and state.systems.has(sys_id):
		var orr: Dictionary = SystemOrreryDataType.build_system_orrery(state, sys_id)
		var bpos := Vector2.ZERO
		var got_pos := false
		var pf_id: String = str(enc.get("player_fleet_id", player_fleet_ids[0] if not player_fleet_ids.is_empty() else ""))
		var hf_id: String = str(enc.get("hostile_fleet_id", hostile_fleet_ids[0] if not hostile_fleet_ids.is_empty() else ""))
		var has_pf: bool = state.fleets.has(pf_id)
		var has_hf: bool = state.fleets.has(hf_id)
		if has_pf and has_hf:
			bpos = (Vector2((state.fleets[pf_id] as Dictionary).get("sys_pos", Vector2.ZERO)) + Vector2((state.fleets[hf_id] as Dictionary).get("sys_pos", Vector2.ZERO))) * 0.5
			got_pos = true
		elif has_pf:
			bpos = Vector2((state.fleets[pf_id] as Dictionary).get("sys_pos", Vector2.ZERO))
			got_pos = true
		elif has_hf:
			bpos = Vector2((state.fleets[hf_id] as Dictionary).get("sys_pos", Vector2.ZERO))
			got_pos = true
		var nearest_dist := 999999.0
		var sim_day: float = float(state.day_float) if state.get("day_float") != null else 0.0
		var planets: Array = orr.get("planets", []) as Array
		if got_pos and not planets.is_empty():
			for pl_item in planets:
				if pl_item is Dictionary:
					var pl_pos: Vector2 = SystemOrreryDataType.planet_pos_at(pl_item as Dictionary, sim_day)
					nearest_dist = minf(nearest_dist, bpos.distance_to(pl_pos))
		var hyper_r: float = float(orr.get("hyper_limit_radius", 360.0))
		var at_hyper: bool = got_pos and bpos.length() >= (hyper_r - 58.0)
		if at_hyper and nearest_dist > 110.0:
			tier = "deep_space"
		elif nearest_dist <= 62.0:
			tier = "close_orbit"
		elif nearest_dist <= 155.0:
			tier = "mid_system"
		else:
			tier = "deep_space"
	match tier:
		"close_orbit":
			return {"scale_tier": "close_orbit", "target_sep": 126.0, "fx": -88.0, "hx": 38.0, "w": 50.0, "h": 96.0, "multi_r": 96.0, "def_off": 20.0}
		"deep_space":
			return {"scale_tier": "deep_space", "target_sep": 250.0, "fx": -158.0, "hx": 92.0, "w": 66.0, "h": 120.0, "multi_r": 148.0, "def_off": 28.0}
		_:
			return {"scale_tier": "mid_system", "target_sep": 180.0, "fx": -120.0, "hx": 60.0, "w": 60.0, "h": 110.0, "multi_r": 118.0, "def_off": 24.0}


# Build 111 / Build 175 / Build 232: Compute directional tactical deployment zones when 2+ fleets arrive
# simultaneously or a fleet uses an off-axis flanking entry vector (friendly AND hostile), scaled by engagement tier.
static func compute_directional_zones(state, sys_id: String, player_fleet_ids: Array, hostile_fleet_ids: Array = [], enc: Dictionary = {}) -> Dictionary:
	var sc: Dictionary = _resolve_engagement_scale(state, sys_id, player_fleet_ids, hostile_fleet_ids, enc)
	var scale_tier: String = str(sc["scale_tier"])
	var target_sep: float = float(sc["target_sep"])
	var multi_r: float = float(sc["multi_r"])
	var def_off: float = float(sc["def_off"])
	var sw: float = float(sc["w"])
	var sh: float = float(sc["h"])
	var default_fz := {"id": "fz1", "side": "friendly", "name": "Friendly Approach", "facing_deg": 0.0, "rect": {"x": float(sc["fx"]), "y": -sh * 0.5, "w": sw, "h": sh}}
	var default_hz := {"id": "hz1", "side": "hostile", "name": "Hostile Approach", "facing_deg": 180.0, "rect": {"x": float(sc["hx"]), "y": -sh * 0.5, "w": sw, "h": sh}}
	if state == null or not state.systems.has(sys_id):
		return {"multi_vector": false, "friendly_multi": false, "hostile_multi": false, "scale_tier": scale_tier, "target_sep": target_sep, "zones": [default_fz, default_hz], "fleet_zones": [default_fz], "hostile_zones": [default_hz], "summary_notes": PackedStringArray()}

	var p_vecs: Array = []
	for idx in range(player_fleet_ids.size()):
		var fid: String = str(player_fleet_ids[idx])
		var flt: Dictionary = state.fleets.get(fid, {})
		var v: Dictionary = _fleet_approach_vector(state, sys_id, flt, idx, player_fleet_ids.size(), PI)
		v["fleet_id"] = fid
		v["fleet_name"] = str(flt.get("name", "Task Force %d" % (idx + 1)))
		p_vecs.append(v)

	var h_vecs: Array = []
	for h_idx in range(hostile_fleet_ids.size()):
		var hfid: String = str(hostile_fleet_ids[h_idx])
		var hflt: Dictionary = state.fleets.get(hfid, {})
		var hv: Dictionary = _fleet_approach_vector(state, sys_id, hflt, h_idx, hostile_fleet_ids.size(), 0.0)
		hv["fleet_id"] = hfid
		hv["fleet_name"] = str(hflt.get("name", "Hostile Squadron %d" % (h_idx + 1)))
		h_vecs.append(hv)

	var p_multi: bool = player_fleet_ids.size() >= 2
	var h_multi: bool = hostile_fleet_ids.size() >= 2
	var p_flank: bool = (player_fleet_ids.size() == 1 and not p_vecs.is_empty() and bool((p_vecs[0] as Dictionary).get("has_off_axis", false)))
	var h_flank: bool = (hostile_fleet_ids.size() == 1 and not h_vecs.is_empty() and bool((h_vecs[0] as Dictionary).get("has_off_axis", false)))

	if not p_multi and not h_multi and not p_flank and not h_flank:
		return {"multi_vector": false, "friendly_multi": false, "hostile_multi": false, "scale_tier": scale_tier, "target_sep": target_sep, "zones": [default_fz, default_hz], "fleet_zones": [default_fz], "hostile_zones": [default_hz], "summary_notes": PackedStringArray()}

	var f_zones: Array = []
	var h_zones: Array = []
	var used_angles: Array = []
	var p_desc_parts := PackedStringArray()
	var h_desc_parts := PackedStringArray()

	if p_multi and h_multi:
		var f_sum := Vector2.ZERO
		for i in range(p_vecs.size()):
			var vd: Dictionary = p_vecs[i]
			var ang: float = _spread_angle(float(vd["angle"]), used_angles, 0.62)
			used_angles.append(ang)
			var zc: Vector2 = Vector2.from_angle(ang) * multi_r
			f_sum += zc
			p_desc_parts.append("%s (%s)" % [str(vd["fleet_name"]), str(vd["label"])])
			f_zones.append({
				"id": "fz%d" % (i + 1),
				"side": "friendly",
				"name": "%s Approach" % str(vd["fleet_name"]),
				"facing_deg": rad_to_deg((-zc).angle()),
				"rect": {"x": zc.x - 32.0, "y": zc.y - 32.0, "w": 64.0, "h": 64.0},
				"fleet_id": str(vd["fleet_id"]),
			})
		var h_sum := Vector2.ZERO
		for hi in range(h_vecs.size()):
			var hvd: Dictionary = h_vecs[hi]
			var hang: float = _spread_angle(float(hvd["angle"]), used_angles, 0.62)
			used_angles.append(hang)
			var hzc: Vector2 = Vector2.from_angle(hang) * multi_r
			h_sum += hzc
			h_desc_parts.append("%s (%s)" % [str(hvd["fleet_name"]), str(hvd["label"])])
			h_zones.append({
				"id": "hz%d" % (hi + 1),
				"side": "hostile",
				"name": "%s Approach" % str(hvd["fleet_name"]),
				"facing_deg": rad_to_deg((-hzc).angle()),
				"rect": {"x": hzc.x - 32.0, "y": hzc.y - 32.0, "w": 64.0, "h": 64.0},
				"fleet_id": str(hvd["fleet_id"]),
			})
		var f_avg: Vector2 = f_sum / float(maxi(1, f_zones.size()))
		var h_avg: Vector2 = h_sum / float(maxi(1, h_zones.size()))
		for fz_item in f_zones:
			var fzd: Dictionary = fz_item
			var r_d: Dictionary = fzd["rect"] as Dictionary
			var zc_f := Vector2(float(r_d["x"]) + float(r_d["w"]) * 0.5, float(r_d["y"]) + float(r_d["h"]) * 0.5)
			fzd["facing_deg"] = rad_to_deg((h_avg - zc_f).angle())
		for hz_item in h_zones:
			var hzd: Dictionary = hz_item
			var r_dh: Dictionary = hzd["rect"] as Dictionary
			var zc_h := Vector2(float(r_dh["x"]) + float(r_dh["w"]) * 0.5, float(r_dh["y"]) + float(r_dh["h"]) * 0.5)
			hzd["facing_deg"] = rad_to_deg((f_avg - zc_h).angle())
	elif p_multi or p_flank:
		var avg_f_dir := Vector2.ZERO
		for i in range(p_vecs.size()):
			var vd: Dictionary = p_vecs[i]
			var ang: float = _spread_angle(float(vd["angle"]), used_angles, 0.58)
			used_angles.append(ang)
			var dir: Vector2 = Vector2.from_angle(ang)
			avg_f_dir += dir
			var zc: Vector2 = dir * multi_r
			p_desc_parts.append("%s (%s)" % [str(vd["fleet_name"]), str(vd["label"])])
			f_zones.append({
				"id": "fz%d" % (i + 1),
				"side": "friendly",
				"name": "%s Approach" % str(vd["fleet_name"]),
				"facing_deg": rad_to_deg((-dir).angle()),
				"rect": {"x": zc.x - 32.0, "y": zc.y - 32.0, "w": 64.0, "h": 64.0},
				"fleet_id": str(vd["fleet_id"]),
			})
		var h_center: Vector2 = (-avg_f_dir.normalized() * def_off) if avg_f_dir.length() > 0.2 else Vector2.ZERO
		var h_facing_rad: float = float((p_vecs[0] as Dictionary)["direct_angle"]) if p_flank else (avg_f_dir.angle() if avg_f_dir.length() > 0.2 else 0.0)
		for fz_item in f_zones:
			var fzd: Dictionary = fz_item
			var r_d: Dictionary = fzd["rect"] as Dictionary
			var zc_f := Vector2(float(r_d["x"]) + float(r_d["w"]) * 0.5, float(r_d["y"]) + float(r_d["h"]) * 0.5)
			fzd["facing_deg"] = rad_to_deg((h_center - zc_f).angle())
		h_zones.append({
			"id": "hz1",
			"side": "hostile",
			"name": "System Defense Sector",
			"facing_deg": rad_to_deg(h_facing_rad),
			"rect": {"x": h_center.x - 35.0, "y": h_center.y - 35.0, "w": 70.0, "h": 70.0},
		})
	else:
		var avg_h_dir := Vector2.ZERO
		for hi in range(h_vecs.size()):
			var hvd: Dictionary = h_vecs[hi]
			var hang: float = _spread_angle(float(hvd["angle"]), used_angles, 0.58)
			used_angles.append(hang)
			var hdir: Vector2 = Vector2.from_angle(hang)
			avg_h_dir += hdir
			var hzc: Vector2 = hdir * multi_r
			h_desc_parts.append("%s (%s)" % [str(hvd["fleet_name"]), str(hvd["label"])])
			h_zones.append({
				"id": "hz%d" % (hi + 1),
				"side": "hostile",
				"name": "%s Approach" % str(hvd["fleet_name"]),
				"facing_deg": rad_to_deg((-hdir).angle()),
				"rect": {"x": hzc.x - 32.0, "y": hzc.y - 32.0, "w": 64.0, "h": 64.0},
				"fleet_id": str(hvd["fleet_id"]),
			})
		var f_center: Vector2 = (-avg_h_dir.normalized() * def_off) if avg_h_dir.length() > 0.2 else Vector2.ZERO
		var f_facing_rad: float = float((h_vecs[0] as Dictionary)["direct_angle"]) if h_flank else (avg_h_dir.angle() if avg_h_dir.length() > 0.2 else PI)
		for hz_item in h_zones:
			var hzd: Dictionary = hz_item
			var r_dh: Dictionary = hzd["rect"] as Dictionary
			var zc_h := Vector2(float(r_dh["x"]) + float(r_dh["w"]) * 0.5, float(r_dh["y"]) + float(r_dh["h"]) * 0.5)
			hzd["facing_deg"] = rad_to_deg((f_center - zc_h).angle())
		f_zones.append({
			"id": "fz1",
			"side": "friendly",
			"name": "Friendly Defense Sector",
			"facing_deg": rad_to_deg(f_facing_rad),
			"rect": {"x": f_center.x - 35.0, "y": f_center.y - 35.0, "w": 70.0, "h": 70.0},
		})

	var summary_notes := PackedStringArray()
	if not p_desc_parts.is_empty():
		var tag_p: String = "Off-Axis Flanking Approach" if p_flank else "Multi-Axis Friendly Deployment"
		summary_notes.append("[color=#66e0ff]%s: %s.[/color]" % [tag_p, ", ".join(p_desc_parts)])
	if not h_desc_parts.is_empty():
		var tag_h: String = "Enemy Flanking Approach" if h_flank else "Multi-Axis Hostile Approach"
		summary_notes.append("[color=orange]%s: %s.[/color]" % [tag_h, ", ".join(h_desc_parts)])

	var all_zones: Array = []
	all_zones.append_array(f_zones)
	all_zones.append_array(h_zones)
	return {
		"multi_vector": true,
		"friendly_multi": p_multi or p_flank,
		"hostile_multi": h_multi or h_flank,
		"scale_tier": scale_tier,
		"target_sep": target_sep,
		"zones": all_zones,
		"fleet_zones": f_zones,
		"hostile_zones": h_zones,
		"summary_notes": summary_notes,
	}
