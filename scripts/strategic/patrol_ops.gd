# Build 184: Automated Fleet Patrol Schedules, Active "Investigate System" Sweeps & Pirate/Raider Backline Skirt-Past AI.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name PatrolOps
extends RefCounted

const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")

const MAX_PATROL_WAYPOINTS := 8
const DEFAULT_DWELL_DAYS := 10.0
const DEFAULT_MIN_READINESS := 60.0
const PATROL_ACTIVE_SENSOR_MULT := 1.25
const INVESTIGATE_BASE_DAYS := 8.0
const INVESTIGATE_SENSOR_MULT := 1.65
const RAIDER_STEALTH_SIGNATURE := 0.62
const SKIRT_THREAT_RADIUS := 115.0
const SKIRT_FORT_RADIUS := 95.0
const HYPER_SPOOL_DAYS := 1.6
const RAIDER_EVADE_RADIUS := 105.0


static func sanitize_fleet(state, flt: Dictionary) -> void:
	if flt.is_empty():
		return
	ensure_patrol(state, flt)
	ensure_investigate(state, flt)
	var rmode: String = str(flt.get("raider_mode", ""))
	if rmode != "" and rmode != "skirt":
		rmode = ""
	flt["raider_mode"] = rmode
	var r_tgt: String = str(flt.get("raider_target_sys", ""))
	if r_tgt != "" and state != null and not state.systems.has(r_tgt):
		r_tgt = ""
	flt["raider_target_sys"] = r_tgt
	flt["raider_exposed"] = bool(flt.get("raider_exposed", false))
	if flt.has("raider_detected_by_player"):
		flt["raider_detected_by_player"] = bool(flt["raider_detected_by_player"])
	else:
		flt["raider_detected_by_player"] = true
	flt["hyper_cooldown_days"] = clampf(float(flt.get("hyper_cooldown_days", 0.0)), 0.0, 15.0)
	flt["hyper_spool_days"] = clampf(float(flt.get("hyper_spool_days", 0.0)), 0.0, 5.0)
	flt["spotted_until_day"] = float(flt.get("spotted_until_day", -1.0))
	flt["hold_station"] = bool(flt.get("hold_station", false))


static func ensure_patrol(state, flt: Dictionary) -> Dictionary:
	var raw_p: Variant = flt.get("patrol", {})
	var p: Dictionary = (raw_p as Dictionary) if typeof(raw_p) == TYPE_DICTIONARY else {}
	var clean_wps: Array = []
	var raw_wps: Variant = p.get("waypoints", [])
	if typeof(raw_wps) == TYPE_ARRAY:
		for wp_item in (raw_wps as Array):
			var sid: String = str(wp_item)
			if sid == "" or clean_wps.has(sid):
				continue
			if state != null and not state.systems.has(sid):
				continue
			clean_wps.append(sid)
			if clean_wps.size() >= MAX_PATROL_WAYPOINTS:
				break
	var mode_str: String = str(p.get("mode", "loop"))
	if mode_str != "loop" and mode_str != "pingpong":
		mode_str = "loop"
	var p_reason: String = str(p.get("pause_reason", ""))
	if p_reason != "" and p_reason != "manual" and p_reason != "low_readiness" and p_reason != "auto_rotate" and p_reason != "investigate":
		p_reason = "manual"
	var wp_cnt: int = clean_wps.size()
	var active_flag: bool = bool(p.get("active", false)) and wp_cnt >= 2
	var idx_val: int = clampi(int(p.get("idx", 0)), 0, maxi(0, wp_cnt - 1))
	var dir_val: int = -1 if int(p.get("dir", 1)) < 0 else 1
	var dwell_d: float = clampf(float(p.get("dwell_days", DEFAULT_DWELL_DAYS)), 2.0, 20.0)
	if dwell_d < 9.5:
		dwell_d = DEFAULT_DWELL_DAYS
	var dwell_l: float = clampf(float(p.get("dwell_left", 0.0)), 0.0, 20.0)
	var min_r: float = clampf(float(p.get("min_readiness_pct", DEFAULT_MIN_READINESS)), 30.0, 90.0)
	var clean: Dictionary = {
		"active": active_flag,
		"paused": bool(p.get("paused", false)) if active_flag else false,
		"pause_reason": p_reason if (active_flag and bool(p.get("paused", false))) else "",
		"waypoints": clean_wps,
		"mode": mode_str,
		"idx": idx_val,
		"dir": dir_val,
		"dwell_days": dwell_d,
		"dwell_left": dwell_l,
		"min_readiness_pct": min_r,
		"auto_rotate": bool(p.get("auto_rotate", false)),
		"qship_ambush": bool(p.get("qship_ambush", false)),
	}
	flt["patrol"] = clean
	return clean


static func ensure_investigate(state, flt: Dictionary) -> Dictionary:
	var raw_inv: Variant = flt.get("investigate", {})
	var inv: Dictionary = (raw_inv as Dictionary) if typeof(raw_inv) == TYPE_DICTIONARY else {}
	var tid: String = str(inv.get("target_sys_id", ""))
	if tid != "" and state != null and not state.systems.has(tid):
		tid = ""
	var phase_s: String = str(inv.get("phase", ""))
	if phase_s != "" and phase_s != "transit" and phase_s != "sweeping":
		phase_s = ""
	var active_f: bool = bool(inv.get("active", false)) and tid != "" and phase_s != ""
	var days_tot: float = clampf(float(inv.get("days_total", INVESTIGATE_BASE_DAYS)), 3.0, 12.0)
	var days_d: float = clampf(float(inv.get("days_done", 0.0)), 0.0, days_tot)
	var leg_i: int = clampi(int(inv.get("sweep_leg", 0)), 0, 3)
	var clean_find: Array = []
	var raw_f: Variant = inv.get("findings", [])
	if typeof(raw_f) == TYPE_ARRAY:
		for f_item in (raw_f as Array):
			var fs: String = str(f_item)
			if fs != "":
				clean_find.append(fs)
	var clean: Dictionary = {
		"active": active_f,
		"target_sys_id": tid if active_f else "",
		"phase": phase_s if active_f else "",
		"days_done": days_d if active_f else 0.0,
		"days_total": days_tot,
		"sweep_leg": leg_i if active_f else 0,
		"findings": clean_find if active_f else [],
	}
	flt["investigate"] = clean
	return clean


static func has_patrol(flt: Dictionary) -> bool:
	var raw_p: Variant = flt.get("patrol", {})
	if typeof(raw_p) != TYPE_DICTIONARY:
		return false
	var p: Dictionary = raw_p as Dictionary
	var wps: Array = p.get("waypoints", []) as Array
	return bool(p.get("active", false)) and wps.size() >= 2


static func is_patrolling(flt: Dictionary) -> bool:
	if not has_patrol(flt):
		return false
	var p: Dictionary = flt["patrol"] as Dictionary
	return not bool(p.get("paused", false))


static func is_investigating(flt: Dictionary) -> bool:
	var raw_i: Variant = flt.get("investigate", {})
	if typeof(raw_i) != TYPE_DICTIONARY:
		return false
	var inv: Dictionary = raw_i as Dictionary
	return bool(inv.get("active", false)) and str(inv.get("target_sys_id", "")) != ""


static func is_actively_sweeping_system(flt: Dictionary, sys_id: String = "") -> bool:
	if not is_investigating(flt):
		return false
	var inv: Dictionary = flt["investigate"] as Dictionary
	if str(inv.get("phase", "")) != "sweeping":
		return false
	if sys_id != "" and str(inv.get("target_sys_id", "")) != sys_id:
		return false
	return true


static func system_on_active_patrol(state, sys_id: String, faction_id: String = "") -> bool:
	if state == null or sys_id == "":
		return false
	var fac: String = faction_id if faction_id != "" else str(state.player_faction)
	for fid_k in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_k]
		if str(flt.get("faction", "")) != fac:
			continue
		if not is_patrolling(flt):
			continue
		var p: Dictionary = flt["patrol"] as Dictionary
		var wps: Array = p.get("waypoints", []) as Array
		if wps.has(sys_id):
			return true
	return false


static func _fleet_departure_blocker(flt: Dictionary) -> String:
	for sh_item in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_item
		if bool(sh.get("refitting", false)):
			return "%s cannot depart while %s is undergoing drydock refit." % [str(flt.get("name", "Fleet")), str(sh.get("name", "ship"))]
		if bool(sh.get("mothballed", false)):
			return "%s cannot depart while %s is mothballed in reserve." % [str(flt.get("name", "Fleet")), str(sh.get("name", "ship"))]
		if bool(sh.get("reactivating", false)):
			return "%s cannot depart while %s is reactivating from reserve." % [str(flt.get("name", "Fleet")), str(sh.get("name", "ship"))]
	return ""


static func fleet_readiness_pct(flt: Dictionary) -> Dictionary:
	var ships_arr: Array = flt.get("ships", []) as Array
	var hull_sum: float = 0.0
	var ammo_sum: float = 0.0
	var fat_sum: float = 0.0
	var fat_max: float = 0.0
	var cnt: int = 0
	for sh_item in ships_arr:
		var sh: Dictionary = sh_item
		if bool(sh.get("mothballed", false)):
			continue
		hull_sum += float(sh.get("hull_pct", 100.0))
		ammo_sum += float(sh.get("mag_pct", 100.0))
		var f_v: float = clampf(float(sh.get("fatigue_pct", 0.0)), 0.0, 100.0)
		fat_sum += f_v
		fat_max = maxf(fat_max, f_v)
		cnt += 1
	if cnt <= 0:
		return {"hull": 100.0, "ammo": 100.0, "min": 100.0, "fatigue": 0.0, "avg_fatigue": 0.0}
	var avg_h: float = hull_sum / float(cnt)
	var avg_a: float = ammo_sum / float(cnt)
	return {"hull": avg_h, "ammo": avg_a, "min": minf(avg_h, avg_a), "fatigue": fat_max, "avg_fatigue": fat_sum / float(cnt)}


static func toggle_auto_rotate(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Invalid fleet."}
	var flt: Dictionary = state.fleets[fleet_id]
	var p: Dictionary = ensure_patrol(state, flt)
	var next_v: bool = not bool(p.get("auto_rotate", false))
	p["auto_rotate"] = next_v
	var msg: String = "%s patrol Auto-Rotate (High Wear/Fatigue) %s." % [str(flt.get("name", fleet_id)), "ENABLED" if next_v else "DISABLED"]
	if str(flt.get("faction", "")) == state.player_faction:
		state.add_log(msg, "info")
	return {"ok": true, "auto_rotate": next_v, "msg": msg}


static func find_nearest_friendly_port(state, faction_id: String, from_sys_id: String, need_yard: bool) -> String:
	if state == null or from_sys_id == "":
		return ""
	var sp: Dictionary = state.shortest_paths_from(from_sys_id, faction_id)
	var prev_map: Dictionary = sp["prev"] as Dictionary
	var best_sid: String = ""
	var best_score: float = INF
	for sid_k in state.systems.keys():
		var sid: String = str(sid_k)
		var sys: Dictionary = state.systems[sid]
		if str(sys.get("owner", "")) != faction_id:
			continue
		var has_yard: bool = bool(sys.get("shipyard", false))
		if need_yard and not has_yard:
			continue
		var dist_hops: float = 0.0
		if sid != from_sys_id:
			if not prev_map.has(sid):
				continue
			var hops: int = 0
			var step_id: String = sid
			while step_id != from_sys_id and prev_map.has(step_id):
				hops += 1
				step_id = str(prev_map[step_id])
			if step_id != from_sys_id:
				continue
			dist_hops = float(hops)
		var score: float = dist_hops - (0.35 if has_yard else 0.0)
		if score < best_score:
			best_score = score
			best_sid = sid
	if best_sid == "" and need_yard:
		return find_nearest_friendly_port(state, faction_id, from_sys_id, false)
	return best_sid


static func _advance_patrol_index(p: Dictionary) -> void:
	var wps: Array = p.get("waypoints", []) as Array
	var n: int = wps.size()
	if n <= 1:
		p["idx"] = 0
		return
	var cur_idx: int = clampi(int(p.get("idx", 0)), 0, n - 1)
	if str(p.get("mode", "loop")) == "pingpong":
		var d: int = -1 if int(p.get("dir", 1)) < 0 else 1
		var nxt: int = cur_idx + d
		if nxt >= n:
			d = -1
			nxt = maxi(0, n - 2)
		elif nxt < 0:
			d = 1
			nxt = mini(n - 1, 1)
		p["dir"] = d
		p["idx"] = nxt
	else:
		p["idx"] = (cur_idx + 1) % n


static func add_patrol_waypoint(state, fleet_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id) or not state.systems.has(sys_id):
		return {"ok": false, "msg": "Invalid fleet or star system."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != str(state.player_faction):
		return {"ok": false, "msg": "Only friendly fleets can be assigned patrol schedules."}
	var p: Dictionary = ensure_patrol(state, flt)
	var wps: Array = p["waypoints"] as Array
	if wps.has(sys_id):
		return {"ok": false, "msg": "%s is already on this patrol route." % str((state.systems[sys_id] as Dictionary).get("name", sys_id))}
	if wps.size() >= MAX_PATROL_WAYPOINTS:
		return {"ok": false, "msg": "Patrol route is at the %d-system maximum." % MAX_PATROL_WAYPOINTS}
	var start_sys: String = str(flt["transit_to"]) if str(flt.get("transit_to", "")) != "" else str(flt.get("system_id", ""))
	if wps.is_empty() and start_sys != "" and start_sys != sys_id and state.systems.has(start_sys):
		wps.append(start_sys)
	wps.append(sys_id)
	p["waypoints"] = wps
	var fname: String = str(flt.get("name", fleet_id))
	var sname: String = str((state.systems[sys_id] as Dictionary).get("name", sys_id))
	if wps.size() >= 2:
		var was_active: bool = bool(p.get("active", false))
		p["active"] = true
		p["paused"] = false
		p["pause_reason"] = ""
		cancel_investigate(flt)
		flt.erase("_return_dock")
		if not was_active:
			p["idx"] = 1 if wps.size() > 1 else 0
			p["dwell_left"] = float(p.get("dwell_days", DEFAULT_DWELL_DAYS))
		var tgt_sid: String = str(wps[clampi(int(p["idx"]), 0, wps.size() - 1)])
		if str(flt.get("transit_to", "")) == "" and (flt.get("route", []) as Array).is_empty() and str(flt.get("system_id", "")) != tgt_sid:
			var blk: String = _fleet_departure_blocker(flt)
			if blk == "":
				state.order_fleet_move(fleet_id, tgt_sid, true)
		state.add_log("PATROL SCHEDULE: %s route updated (%d stops -> %s)." % [fname, wps.size(), sname], "move")
		return {"ok": true, "msg": "%s patrol: %d stops (added %s)." % [fname, wps.size(), sname]}
	return {"ok": true, "msg": "Added %s as patrol stop 1. Add one more star to start patrol." % sname}


static func remove_patrol_waypoint(state, fleet_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var p: Dictionary = ensure_patrol(state, flt)
	var wps: Array = p["waypoints"] as Array
	var rm_idx: int = wps.find(sys_id)
	if rm_idx < 0:
		return {"ok": false, "msg": "System is not on this patrol route."}
	wps.remove_at(rm_idx)
	p["waypoints"] = wps
	var sname: String = str((state.systems.get(sys_id, {}) as Dictionary).get("name", sys_id))
	if wps.size() < 2:
		p["active"] = false
		p["paused"] = false
		p["pause_reason"] = ""
		p["idx"] = 0
		p["dwell_left"] = 0.0
		return {"ok": true, "msg": "Removed %s — patrol cleared (fewer than 2 stops)." % sname}
	p["idx"] = clampi(int(p.get("idx", 0)), 0, wps.size() - 1)
	return {"ok": true, "msg": "Removed %s from %s patrol (%d stops left)." % [sname, str(flt.get("name", "Fleet")), wps.size()]}


static func toggle_patrol_mode(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var p: Dictionary = ensure_patrol(state, flt)
	var nxt_mode: String = "pingpong" if str(p.get("mode", "loop")) == "loop" else "loop"
	p["mode"] = nxt_mode
	p["dir"] = 1
	var lbl: String = "Back-and-Forth" if nxt_mode == "pingpong" else "Loop"
	return {"ok": true, "msg": "%s patrol mode: %s." % [str(flt.get("name", "Fleet")), lbl]}


static func set_patrol_paused(state, fleet_id: String, should_pause: bool, reason: String = "manual") -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var p: Dictionary = ensure_patrol(state, flt)
	if not bool(p.get("active", false)):
		return {"ok": false, "msg": "No active patrol schedule on this fleet."}
	p["paused"] = should_pause
	p["pause_reason"] = reason if should_pause else ""
	var fname: String = str(flt.get("name", "Fleet"))
	if should_pause:
		return {"ok": true, "msg": "%s patrol paused." % fname}
	cancel_investigate(flt)
	flt.erase("_return_dock")
	var wps: Array = p["waypoints"] as Array
	if not wps.is_empty():
		var tgt_sid: String = str(wps[clampi(int(p.get("idx", 0)), 0, wps.size() - 1)])
		if str(flt.get("transit_to", "")) == "" and (flt.get("route", []) as Array).is_empty() and str(flt.get("system_id", "")) != tgt_sid:
			var blk: String = _fleet_departure_blocker(flt)
			if blk == "":
				state.order_fleet_move(fleet_id, tgt_sid, true)
	return {"ok": true, "msg": "%s patrol resumed." % fname}


static func clear_patrol(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var p: Dictionary = ensure_patrol(state, flt)
	p["active"] = false
	p["paused"] = false
	p["pause_reason"] = ""
	p["waypoints"] = []
	p["idx"] = 0
	p["dir"] = 1
	p["dwell_left"] = 0.0
	return {"ok": true, "msg": "%s patrol schedule cleared." % str(flt.get("name", "Fleet"))}


static func patrol_status_summary(state, flt: Dictionary) -> String:
	if is_investigating(flt):
		var inv: Dictionary = flt["investigate"] as Dictionary
		var tsid: String = str(inv.get("target_sys_id", ""))
		var tname: String = str((state.systems.get(tsid, {}) as Dictionary).get("name", tsid)) if state != null else tsid
		if str(inv.get("phase", "")) == "transit":
			return "Investigate -> %s (En Route)" % tname
		var pct: int = roundi(clampf(float(inv.get("days_done", 0.0)) / maxf(1.0, float(inv.get("days_total", INVESTIGATE_BASE_DAYS))), 0.0, 1.0) * 100.0)
		return "Sweeping %s (%d%% · Active Sensors)" % [tname, pct]
	if has_patrol(flt):
		var p: Dictionary = flt["patrol"] as Dictionary
		var wps: Array = p["waypoints"] as Array
		var names_arr := PackedStringArray()
		for wp_i in wps:
			var sid: String = str(wp_i)
			var sn: String = str((state.systems.get(sid, {}) as Dictionary).get("name", sid)) if state != null else sid
			names_arr.append(sn)
		var route_str: String = " → ".join(names_arr)
		var mode_tag: String = "Ping-Pong" if str(p.get("mode", "loop")) == "pingpong" else "Loop"
		if bool(p.get("paused", false)):
			var pr: String = str(p.get("pause_reason", "manual"))
			var why: String = "Low Readiness" if pr == "low_readiness" else ("Sweeping" if pr == "investigate" else "Paused")
			return "Patrol [%s · %s]: %s" % [why, mode_tag, route_str]
		return "Patrol [%s]: %s" % [mode_tag, route_str]
	return "Patrol: None (right-click stars to add stops)"


static func cancel_investigate(flt: Dictionary) -> void:
	if flt.is_empty():
		return
	flt["investigate"] = {
		"active": false,
		"target_sys_id": "",
		"phase": "",
		"days_done": 0.0,
		"days_total": INVESTIGATE_BASE_DAYS,
		"sweep_leg": 0,
		"findings": [],
	}
	var raw_ord: Variant = flt.get("sys_order", {})
	if typeof(raw_ord) == TYPE_DICTIONARY and str((raw_ord as Dictionary).get("kind", "")) == "sweep":
		flt["sys_order"] = {}


static func _sweep_waypoint_pos(orr: Dictionary, leg: int) -> Vector2:
	var hl_r: float = float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var r: float = clampf(hl_r * 0.56, 130.0, hl_r - 36.0)
	var ang: float = (PI * 0.25) + float(leg % 4) * (PI * 0.5)
	return Vector2.from_angle(ang) * r


static func order_investigate_system(state, fleet_id: String, target_sys_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id) or not state.systems.has(target_sys_id):
		return {"ok": false, "msg": "Invalid fleet or star system."}
	var flt: Dictionary = state.fleets[fleet_id]
	var fac: String = str(flt.get("faction", ""))
	if fac != str(state.player_faction):
		return {"ok": false, "msg": "Only friendly fleets can execute an Investigate System sweep."}
	var cur_sid: String = str(flt.get("system_id", ""))
	var in_transit: bool = str(flt.get("transit_to", "")) != ""
	var already_orbiting: bool = (not in_transit and cur_sid == target_sys_id)
	if not already_orbiting:
		var blk: String = _fleet_departure_blocker(flt)
		if blk != "":
			return {"ok": false, "msg": blk}
	var s_lvl: int = 0
	if state.empires.has(fac):
		s_lvl = BuResType.field_level(state.empires[fac] as Dictionary, "sensors")
	var adm_b: Dictionary = BuPersType.admiral_bonuses_for_fleet(flt)
	var sens_m: float = maxf(1.0, float(adm_b.get("sensor_mult", 1.0)))
	var days_tot: float = clampf(INVESTIGATE_BASE_DAYS / ((1.0 + 0.08 * float(s_lvl)) * sens_m), 5.0, 8.5)
	var p: Dictionary = ensure_patrol(state, flt)
	if bool(p.get("active", false)) and not bool(p.get("paused", false)):
		p["paused"] = true
		p["pause_reason"] = "investigate"
	var sname: String = str((state.systems[target_sys_id] as Dictionary).get("name", target_sys_id))
	var fname: String = str(flt.get("name", fleet_id))
	if already_orbiting:
		flt["route"] = []
		flt["investigate"] = {
			"active": true,
			"target_sys_id": target_sys_id,
			"phase": "sweeping",
			"days_done": 0.0,
			"days_total": days_tot,
			"sweep_leg": 0,
			"findings": [],
		}
		var orr: Dictionary = SystemOrreryDataType.build_system_orrery(state, target_sys_id)
		var wp0: Vector2 = _sweep_waypoint_pos(orr, 0)
		flt["sys_order"] = {
			"kind": "sweep",
			"target_id": target_sys_id,
			"target_pos": wp0,
			"label": "Active Sensor Sweep (%s)" % sname,
		}
		state.add_log("ACTIVE SWEEP: %s commenced gravitic sweep of %s (~%.1fd)." % [fname, sname, days_tot], "intel")
		return {"ok": true, "msg": "%s sweeping %s with active sensors (~%.1fd)." % [fname, sname, days_tot]}
	if not state.order_fleet_move(fleet_id, target_sys_id, true):
		return {"ok": false, "msg": "No valid hyper-route to %s." % sname}
	flt["investigate"] = {
		"active": true,
		"target_sys_id": target_sys_id,
		"phase": "transit",
		"days_done": 0.0,
		"days_total": days_tot,
		"sweep_leg": 0,
		"findings": [],
	}
	state.add_log("INVESTIGATE ORDER: %s dispatched to sweep %s." % [fname, sname], "move")
	return {"ok": true, "msg": "%s en route to investigate %s." % [fname, sname]}


static func _hidden_pirate_base_pos(sys_id: String, orr: Dictionary) -> Vector2:
	var hl_r: float = float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var pb_ang: float = float(abs(hash(sys_id + "::pirate_base_pos")) % 360) * (PI / 180.0)
	return Vector2.from_angle(pb_ang) * (hl_r * 0.84)


static func _step_investigate(state, flt: Dictionary, fid: String, dt_days: float, orr_cache: Dictionary, hostile_engaged: bool = false) -> void:
	var inv: Dictionary = ensure_investigate(state, flt)
	if not bool(inv.get("active", false)):
		return
	var tgt_sid: String = str(inv.get("target_sys_id", ""))
	if tgt_sid == "" or not state.systems.has(tgt_sid):
		cancel_investigate(flt)
		return
	var phase_s: String = str(inv.get("phase", ""))
	var in_transit: bool = str(flt.get("transit_to", "")) != ""
	var cur_sid: String = str(flt.get("system_id", ""))
	var fname: String = str(flt.get("name", fid))
	var sname: String = str((state.systems[tgt_sid] as Dictionary).get("name", tgt_sid))
	if not orr_cache.has(tgt_sid):
		orr_cache[tgt_sid] = SystemOrreryDataType.build_system_orrery(state, tgt_sid)
	var orr: Dictionary = orr_cache[tgt_sid] as Dictionary
	if phase_s == "transit":
		if not in_transit and cur_sid == tgt_sid and (flt.get("route", []) as Array).is_empty():
			inv["phase"] = "sweeping"
			inv["days_done"] = 0.0
			inv["sweep_leg"] = 0
			var wp0: Vector2 = _sweep_waypoint_pos(orr, 0)
			flt["sys_order"] = {
				"kind": "sweep",
				"target_id": tgt_sid,
				"target_pos": wp0,
				"label": "Active Sensor Sweep (%s)" % sname,
			}
			state.add_log("ACTIVE SWEEP: %s began active-sensor sweep of %s." % [fname, sname], "intel")
		return
	if in_transit or cur_sid != tgt_sid:
		return
	inv["days_done"] = float(inv.get("days_done", 0.0)) + dt_days
	var cur_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt, orr_cache)
	var raw_ord: Variant = flt.get("sys_order", {})
	var cur_ord: Dictionary = (raw_ord as Dictionary) if typeof(raw_ord) == TYPE_DICTIONARY else {}
	var ord_kind: String = str(cur_ord.get("kind", ""))
	if not hostile_engaged and (ord_kind == "" or (ord_kind == "sweep" and cur_pos.distance_to(Vector2(cur_ord.get("target_pos", cur_pos))) <= 24.0)):
		var nxt_leg: int = (int(inv.get("sweep_leg", 0)) + 1) % 4
		inv["sweep_leg"] = nxt_leg
		var wp_n: Vector2 = _sweep_waypoint_pos(orr, nxt_leg)
		flt["sys_order"] = {
			"kind": "sweep",
			"target_id": tgt_sid,
			"target_pos": wp_n,
			"label": "Active Sensor Sweep (%s)" % sname,
		}
	var sys: Dictionary = state.systems[tgt_sid]
	var fac: String = str(flt.get("faction", ""))
	var sens_r: float = FogOfWarType.fleet_sensor_radius(state, flt)
	var days_done: float = float(inv["days_done"])
	var days_tot: float = maxf(1.0, float(inv.get("days_total", INVESTIGATE_BASE_DAYS)))
	var findings: Array = inv["findings"] as Array

	# 1. Flush hidden Pirate Base / Search Capture-for-Intel Candidate
	if PirateOpsType.is_hunt_candidate(state, tgt_sid):
		var pb_pos_c: Vector2 = _hidden_pirate_base_pos(tgt_sid, orr)
		if days_done >= days_tot * 0.45 or cur_pos.distance_to(pb_pos_c) <= sens_r:
			var sr_res: Dictionary = PirateOpsType.mark_candidate_searched(state, tgt_sid)
			var sr_kind: String = str(sr_res.get("result", "none"))
			if sr_kind == "unmasked":
				if not findings.has("Hidden Pirate Base"):
					findings.append("Hidden Pirate Base")
			elif sr_kind == "cleared":
				if not findings.has("Lead Cleared"):
					findings.append("Lead Cleared")
	elif bool(sys.get("pirate_den", false)) and bool(sys.get("pirate_base_alive", false)) and not bool(sys.get("den_discovered", false)):
		if days_done >= days_tot * 0.45 and not bool(inv.get("inconclusive_logged", false)):
			inv["inconclusive_logged"] = true
			state.add_log("SWEEP INCONCLUSIVE: Stealth baffles masked faint echoes in %s — capture a pirate vessel to obtain nav-log vectors first." % sname, "intel")

	# 2. Unmask disguised Q-ships & skirting raiders in-system
	for oflt_item in state.fleets_in_system(tgt_sid):
		var ofd: Dictionary = oflt_item
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fac:
			continue
		var opos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, ofd, orr_cache)
		if cur_pos.distance_to(opos) <= sens_r:
			if bool(ofd.get("qship_disguised", false)):
				ofd["qship_disguised"] = false
				var q_lbl: String = "Unmasked Q-Ship (%s)" % str(ofd.get("name", "Raider"))
				if not findings.has(q_lbl):
					findings.append(q_lbl)
				state.add_log("SWEEP DISCOVERY: %s burned through false merchant transponders on %s in %s!" % [fname, str(ofd.get("name", "vessel")), sname], "alert")
			if str(ofd.get("raider_mode", "")) == "skirt" and not bool(ofd.get("raider_exposed", false)):
				ofd["raider_exposed"] = true
				ofd["raider_detected_by_player"] = true
				var r_lbl: String = "Exposed Raider (%s)" % str(ofd.get("name", "Raider"))
				if not findings.has(r_lbl):
					findings.append(r_lbl)
				state.add_log("SWEEP DISCOVERY: %s locked active gravitic sensors onto skirting raider %s in %s!" % [fname, str(ofd.get("name", "raider")), sname], "alert")

	# 3. Counter ONI Telemetry Spoofing & Detect Compromised Sensor Nets on owned systems
	if str(sys.get("owner", "")) == fac and str(sys.get("sensor_hacked_by", "")) != "" and not bool(sys.get("sensor_hack_detected", false)):
		sys["sensor_hack_detected"] = true
		if not findings.has("Detected Sensor Net Hack"):
			findings.append("Detected Sensor Net Hack")
		state.add_log("SWEEP DISCOVERY: %s detected a compromised sensor net in %s (%s by %s)! Purge & re-key in System Inspector." % [
			fname, sname, str(sys.get("sensor_hack_mode", "tap")).to_upper(), str(sys.get("sensor_hacked_by", "unknown")).capitalize()
		], "alert")
	if str(sys.get("owner", "")) == fac and float(sys.get("sensor_fouled_days", 0.0)) > 0.01:
		var rem_f: float = maxf(0.0, float(sys["sensor_fouled_days"]) - dt_days * 3.0)
		sys["sensor_fouled_days"] = rem_f
		if rem_f <= 0.01:
			sys["sensor_fouled_days"] = 0.0
			sys["sensor_fouled_by"] = ""
			if not findings.has("Purged ONI Spoof"):
				findings.append("Purged ONI Spoof")
			state.add_log("COUNTER-EW: %s active sweep purged ONI sensor fouling in %s." % [fname, sname], "intel")

	# 4. Survey frontier stars
	if not bool(sys.get("surveyed", false)) and days_done >= days_tot * 0.50:
		sys["surveyed"] = true
		if not findings.has("System Surveyed"):
			findings.append("System Surveyed")

	# 5. Completion
	if days_done >= days_tot:
		var summary: String = ""
		if findings.is_empty():
			summary = "sector clear — no concealed bases or raiders detected."
		else:
			var f_psa := PackedStringArray()
			for fi in findings:
				f_psa.append(str(fi))
			summary = "contacts logged: %s." % ", ".join(f_psa)
		state.add_log("ONI RECON COMPLETE (%s in %s): %s" % [fname, sname, summary], "intel")
		cancel_investigate(flt)
		var p: Dictionary = ensure_patrol(state, flt)
		if bool(p.get("active", false)) and bool(p.get("paused", false)) and str(p.get("pause_reason", "")) == "investigate":
			set_patrol_paused(state, fid, false)


static func _auto_intercept_for_player_fleet(state, flt: Dictionary, fid: String, orr_cache: Dictionary) -> bool:
	if state == null or flt.is_empty():
		return false
	if str(flt.get("transit_to", "")) != "" or not (flt.get("route", []) as Array).is_empty():
		return false
	if bool(flt.get("hold_station", false)) or bool(flt.get("qship_disguised", false)):
		return false
	if _fleet_departure_blocker(flt) != "":
		return false
	var raw_o: Variant = flt.get("sys_order", {})
	var cur_o_kind: String = str((raw_o as Dictionary).get("kind", "")) if typeof(raw_o) == TYPE_DICTIONARY else ""
	if cur_o_kind == "retreat_hyper" or cur_o_kind == "capture" or cur_o_kind == "raid" or cur_o_kind == "escort":
		return false
	var cur_sid: String = str(flt.get("system_id", ""))
	var fac: String = str(flt.get("faction", ""))
	if cur_sid == "" or not state.systems.has(cur_sid):
		return false
	if not orr_cache.has(cur_sid):
		orr_cache[cur_sid] = SystemOrreryDataType.build_system_orrery(state, cur_sid)
	var orr: Dictionary = orr_cache[cur_sid] as Dictionary
	var cur_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt, orr_cache)
	var nearest_h: Dictionary = {}
	var best_hd: float = INF
	for oflt_item in state.fleets_in_system(cur_sid):
		var ofd: Dictionary = oflt_item
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fac or not bool(state.is_hostile_in_system(fac, ofac, cur_sid)):
			continue
		var opos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, ofd, orr_cache)
		var is_spotted: bool = float(ofd.get("spotted_until_day", -1.0)) >= float(state.day_float)
		var stealth_m: float = 1.0 if is_spotted else (RAIDER_STEALTH_SIGNATURE if (str(ofd.get("raider_mode", "")) == "skirt" and not bool(ofd.get("raider_exposed", false))) else 1.0)
		if is_spotted or FogOfWarType.is_entity_detected_in_system(state, fac, cur_sid, opos, ofac, orr, float(state.day_float), stealth_m):
			var d_val: float = cur_pos.distance_to(opos)
			if d_val < best_hd:
				best_hd = d_val
				nearest_h = ofd
	if nearest_h.is_empty():
		flt.erase("_last_intercept_id")
		if flt.has("_return_dock") and typeof(flt["_return_dock"]) == TYPE_DICTIONARY:
			var rd: Dictionary = flt["_return_dock"]
			if str(rd.get("sys_id", "")) == cur_sid and not is_patrolling(flt) and not is_investigating(flt) and not bool(flt.get("hold_station", false)) and (cur_o_kind == "" or cur_o_kind == "attack_fleet"):
				var st_info: Dictionary = InSystemMovementType.resolve_station_pos(state, cur_sid, str(rd.get("station_id", "")), Vector2(rd.get("pos", cur_pos)), orr_cache)
				var st_pos: Vector2 = Vector2(st_info.get("pos", cur_pos))
				var st_name: String = str(st_info.get("name", ""))
				if st_name == "":
					st_name = str(rd.get("station_name", "Station"))
				var st_id: String = str(st_info.get("id", str(rd.get("station_id", ""))))
				flt.erase("_return_dock")
				if cur_pos.distance_to(st_pos) > InSystemMovementType.DOCK_ORBIT_RADIUS:
					flt["sys_order"] = {
						"kind": "dock",
						"target_id": st_id,
						"target_pos": st_pos,
						"label": "Dock at %s" % st_name,
					}
					state.add_log("%s returning to %s in %s." % [str(flt.get("name", fid)), st_name, str((state.systems[cur_sid] as Dictionary).get("name", cur_sid))], "move")
				elif cur_o_kind == "attack_fleet":
					flt["sys_order"] = {}
			elif str(rd.get("sys_id", "")) != cur_sid or is_patrolling(flt) or is_investigating(flt):
				flt.erase("_return_dock")
		return false
	InSystemMovementType.save_return_dock_if_applicable(state, flt, cur_sid, orr_cache)
	var h_id: String = str(nearest_h.get("id", ""))
	var h_name: String = str(nearest_h.get("name", "Hostile"))
	nearest_h["spotted_until_day"] = maxf(float(nearest_h.get("spotted_until_day", -1.0)), float(state.day_float) + 2.0)
	var h_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, nearest_h, orr_cache)
	flt["sys_order"] = {
		"kind": "attack_fleet",
		"target_id": h_id,
		"target_pos": h_pos,
		"label": "Intercept %s" % h_name,
	}
	if str(flt.get("_last_intercept_id", "")) != h_id:
		flt["_last_intercept_id"] = h_id
		var sname: String = str((state.systems[cur_sid] as Dictionary).get("name", cur_sid))
		state.add_log("INTERCEPT: %s moving to engage hostile %s in %s!" % [str(flt.get("name", fid)), h_name, sname], "alert")
	return true


static func _patrol_departure_target(state, orr: Dictionary, cur_sid: String, next_hop: String, cur_pos: Vector2, fac: String) -> Dictionary:
	var leg: Dictionary = state.leg_travel_days(cur_sid, next_hop, fac)
	var is_wh: bool = bool(leg.get("wormhole", false))
	var hl_r: float = float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	if is_wh:
		var wh_node: Dictionary = orr.get("wormhole_node", {}) as Dictionary
		if not wh_node.is_empty():
			return {"pos": Vector2(wh_node.get("pos", Vector2.ZERO)), "is_wh": true, "hl_r": hl_r}
	var out_dir: Vector2 = cur_pos.normalized() if cur_pos.length() > 8.0 else Vector2.RIGHT
	if cur_pos.length() <= 8.0 and state.systems.has(cur_sid) and state.systems.has(next_hop):
		var p_cur: Vector2 = Vector2((state.systems[cur_sid] as Dictionary).get("pos", Vector2.ZERO))
		var p_nxt: Vector2 = Vector2((state.systems[next_hop] as Dictionary).get("pos", Vector2.ZERO))
		if p_cur.distance_to(p_nxt) > 1.0:
			out_dir = (p_nxt - p_cur).normalized()
	return {"pos": out_dir * (hl_r + 2.0), "is_wh": false, "hl_r": hl_r}


static func _step_patrol(state, flt: Dictionary, fid: String, dt_days: float, orr_cache: Dictionary, hostile_engaged: bool = false) -> void:
	var p: Dictionary = ensure_patrol(state, flt)
	if not bool(p.get("active", false)):
		return
	if is_investigating(flt):
		return
	if str(flt.get("transit_to", "")) != "" or float(flt.get("sync_hold_days", 0.0)) > 0.01:
		return
	if bool(p.get("qship_ambush", false)) and state.is_qship_fleet(flt):
		flt["qship_disguised"] = true
	var fac: String = str(flt.get("faction", ""))
	var cur_sid: String = str(flt.get("system_id", ""))
	var fname: String = str(flt.get("name", fid))
	var ready: Dictionary = fleet_readiness_pct(flt)
	var min_r: float = float(p.get("min_readiness_pct", DEFAULT_MIN_READINESS))
	if bool(p.get("paused", false)):
		var pr_s: String = str(p.get("pause_reason", ""))
		if pr_s == "low_readiness" and float(ready["min"]) >= 92.0:
			set_patrol_paused(state, fid, false)
			state.add_log("PATROL RESUMED: %s repairs/rearming complete — returning to patrol route." % fname, "move")
		elif pr_s == "auto_rotate" and float(ready["hull"]) >= 95.0 and float(ready["ammo"]) >= 90.0 and float(ready.get("fatigue", 0.0)) <= 15.0:
			set_patrol_paused(state, fid, false)
			state.add_log("PATROL ROTATION COMPLETE: %s shore leave & overhaul finished — returning to patrol." % fname, "move")
		return
	if bool(p.get("auto_rotate", false)) and (float(ready["hull"]) < 80.0 or float(ready.get("fatigue", 0.0)) >= 60.0):
		var need_y_rot: bool = float(ready["hull"]) < 80.0
		var rot_sid: String = find_nearest_friendly_port(state, fac, cur_sid, need_y_rot)
		p["paused"] = true
		p["pause_reason"] = "auto_rotate"
		var rot_tail: String = "standing down for shore leave & overhaul."
		if rot_sid != "" and rot_sid != cur_sid and _fleet_departure_blocker(flt) == "":
			state.order_fleet_move(fid, rot_sid, true)
			rot_tail = "rotating to %s for shore leave & overhaul." % str((state.systems[rot_sid] as Dictionary).get("name", rot_sid))
		state.add_log("PATROL AUTO-ROTATE: %s (%d%% hull, %d%% fatigue) — %s" % [fname, roundi(float(ready["hull"])), roundi(float(ready.get("fatigue", 0.0))), rot_tail], "logistics")
		return
	if float(ready["min"]) < min_r:
		var need_yard: bool = float(ready["hull"]) < min_r
		var port_sid: String = find_nearest_friendly_port(state, fac, cur_sid, need_yard)
		p["paused"] = true
		p["pause_reason"] = "low_readiness"
		var msg_tail: String = "holding for resupply."
		if port_sid != "" and port_sid != cur_sid and _fleet_departure_blocker(flt) == "":
			state.order_fleet_move(fid, port_sid, true)
			msg_tail = "routing to %s for %s." % [str((state.systems[port_sid] as Dictionary).get("name", port_sid)), "drydock repair" if need_yard else "resupply"]
		state.add_log("PATROL SAFETY: %s readiness %d%% (<%d%%) — patrol paused, %s" % [fname, roundi(float(ready["min"])), roundi(min_r), msg_tail], "alert")
		return
	if not (flt.get("route", []) as Array).is_empty():
		return
	if _has_pending_move_order(state, fid):
		return

	if hostile_engaged:
		return
	if not orr_cache.has(cur_sid):
		orr_cache[cur_sid] = SystemOrreryDataType.build_system_orrery(state, cur_sid)
	var orr: Dictionary = orr_cache[cur_sid] as Dictionary
	var cur_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt, orr_cache)

	var wps: Array = p["waypoints"] as Array
	var wp_idx: int = clampi(int(p.get("idx", 0)), 0, wps.size() - 1)
	var target_sid: String = str(wps[wp_idx])
	if cur_sid == target_sid:
		var dl: float = float(p.get("dwell_left", 0.0))
		if dl <= 0.001:
			dl = float(p.get("dwell_days", DEFAULT_DWELL_DAYS))
		dl -= dt_days
		p["dwell_left"] = maxf(0.0, dl)
		var raw_ord: Variant = flt.get("sys_order", {})
		var ord_k: String = str((raw_ord as Dictionary).get("kind", "")) if typeof(raw_ord) == TYPE_DICTIONARY else ""
		if dl > 0.001:
			var need_next_leg: bool = (ord_k == "")
			if not need_next_leg and ord_k == "move":
				var cur_tgt_p: Vector2 = Vector2((raw_ord as Dictionary).get("target_pos", cur_pos))
				if cur_pos.distance_to(cur_tgt_p) <= 24.0:
					need_next_leg = true
			if need_next_leg:
				var hl_r: float = float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
				var pat_ang: float = cur_pos.angle() + (PI / 3.0)
				var pat_r: float = clampf(hl_r * 0.56, 125.0, hl_r - 42.0)
				var pat_pt: Vector2 = Vector2.from_angle(pat_ang) * pat_r
				flt["sys_order"] = {
					"kind": "move",
					"target_id": cur_sid,
					"target_pos": pat_pt,
					"label": "Sector Patrol",
				}
			return
		_advance_patrol_index(p)
		p["dwell_left"] = float(p.get("dwell_days", DEFAULT_DWELL_DAYS))
		target_sid = str(wps[clampi(int(p["idx"]), 0, wps.size() - 1)])
	if target_sid != "" and target_sid != cur_sid and _fleet_departure_blocker(flt) == "":
		var next_hop: String = ""
		if str(p.get("depart_from", "")) == cur_sid and str(p.get("depart_to", "")) == target_sid and str(p.get("depart_next_hop", "")) != "":
			next_hop = str(p["depart_next_hop"])
		else:
			var p_path: Array = state.shortest_path(cur_sid, target_sid, fac)
			if p_path.is_empty():
				return
			next_hop = str(p_path[0])
			p["depart_from"] = cur_sid
			p["depart_to"] = target_sid
			p["depart_next_hop"] = next_hop
		var dep: Dictionary = _patrol_departure_target(state, orr, cur_sid, next_hop, cur_pos, fac)
		var dep_pos: Vector2 = Vector2(dep["pos"])
		var is_wh: bool = bool(dep["is_wh"])
		var hl_r_dep: float = float(dep["hl_r"])
		var at_boundary: bool = (cur_pos.distance_to(dep_pos) <= 24.0) if is_wh else (cur_pos.length() >= hl_r_dep - 16.0)
		if not at_boundary:
			var nxt_name: String = str((state.systems.get(next_hop, {}) as Dictionary).get("name", next_hop))
			flt["sys_order"] = {
				"kind": "depart_burn",
				"target_id": target_sid,
				"target_pos": dep_pos,
				"label": "Burn to %s -> %s" % [("Wormhole" if is_wh else "Hyper-Limit"), nxt_name],
			}
			return
		flt["sys_order"] = {}
		if _has_pending_move_order(state, fid):
			return
		state.order_fleet_move(fid, target_sid, true)


static func _has_pending_move_order(state, fid: String) -> bool:
	if state == null or fid == "":
		return false
	var oni_d: Dictionary = state.oni if typeof(state.oni) == TYPE_DICTIONARY else {}
	if oni_d.is_empty():
		return false
	for list_k in ["pending_couriers", "pending_radio_orders"]:
		var arr_v: Variant = oni_d.get(list_k, [])
		if typeof(arr_v) != TYPE_ARRAY:
			continue
		for item in (arr_v as Array):
			if typeof(item) == TYPE_DICTIONARY and str((item as Dictionary).get("fleet_id", "")) == fid:
				return true
	return false


# --- 3. PIRATE & RAIDER BACKLINE SKIRT-PAST AI ---

static func is_raider_fleet(state, flt: Dictionary) -> bool:
	if flt.is_empty():
		return false
	var fac: String = str(flt.get("faction", ""))
	if fac == "pirates":
		return true
	if fac == "solarian":
		return false
	if state == null or fac == str(state.player_faction):
		return false
	var role_s: String = str(flt.get("role", "patrol"))
	if role_s == "guard":
		return false
	if role_s == "raider":
		return true
	var adm_b: Dictionary = BuPersType.admiral_bonuses_for_fleet(flt)
	var doc_id: String = str(adm_b.get("doctrine", ""))
	if doc_id == "offensive" or doc_id == "maneuver":
		return true
	var ships_arr: Array = flt.get("ships", []) as Array
	if ships_arr.size() <= 4 and InSystemMovementType.fleet_class_speed_mult(flt) >= 1.08:
		return true
	return false


static func _system_danger_for_raider(state, sys_id: String, flt: Dictionary, raider_pwr: float) -> float:
	if state == null or not state.systems.has(sys_id):
		return 0.0
	var fac: String = str(flt.get("faction", ""))
	var sys: Dictionary = state.systems[sys_id]
	var owner_id: String = str(sys.get("owner", ""))
	var penalty: float = 0.0
	var enemy_pwr: float = 0.0
	for oflt_item in state.fleets_in_system(sys_id):
		var ofd: Dictionary = oflt_item
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fac or not bool(state.is_hostile_in_system(fac, ofac, sys_id)):
			continue
		enemy_pwr += float(state.fleet_power(ofd))
	if enemy_pwr > raider_pwr * 1.15:
		penalty += 95.0
	elif enemy_pwr > raider_pwr * 0.75:
		penalty += 55.0
	if owner_id != "" and bool(state.is_hostile(fac, owner_id)):
		var ft_r: int = int(state.get_system_fort_tier(sys))
		if ft_r >= 1:
			penalty += 22.0 + 10.0 * float(ft_r)
		if not SensorNetSystemType.is_system_fouled_for(sys, fac):
			penalty += 14.0 * float(SensorNetSystemType.effective_sat_count(sys))
		if owner_id == str(state.player_faction) and system_on_active_patrol(state, sys_id, owner_id):
			penalty += 22.0
	return penalty


static func raider_skirt_path(state, from_sys: String, to_sys: String, flt: Dictionary) -> Array:
	if state == null or from_sys == to_sys or not state.systems.has(from_sys) or not state.systems.has(to_sys):
		return []
	var fac: String = str(flt.get("faction", ""))
	var raider_pwr: float = maxf(1.0, float(state.fleet_power(flt)))
	var dist_map: Dictionary = {from_sys: 0.0}
	var prev_map: Dictionary = {}
	var unvisited: Array = state.systems.keys()
	while not unvisited.is_empty():
		var cur: String = ""
		var cur_d: float = INF
		for u_item in unvisited:
			var u: String = str(u_item)
			var dv: float = float(dist_map.get(u, INF))
			if dv < cur_d:
				cur_d = dv
				cur = u
		if cur == "" or cur == to_sys or cur_d == INF:
			break
		unvisited.erase(cur)
		for nb_item in state.neighbors_of(cur):
			var nb: Dictionary = nb_item
			var nxt: String = str(nb.get("to", ""))
			if nxt == "":
				continue
			var leg: Dictionary = state.leg_travel_days(cur, nxt, fac)
			var edge_cost: float = float(leg.get("days", 5.0))
			if nxt != to_sys:
				edge_cost += _system_danger_for_raider(state, nxt, flt, raider_pwr)
			var alt: float = cur_d + edge_cost
			if alt < float(dist_map.get(nxt, INF)):
				dist_map[nxt] = alt
				prev_map[nxt] = cur
	if not prev_map.has(to_sys):
		return []
	var path: Array = []
	var step_id: String = to_sys
	while step_id != from_sys:
		path.push_front(step_id)
		step_id = str(prev_map[step_id])
	return path


static func _score_raider_target(state, flt: Dictionary, tid: String, hops: int) -> float:
	var fac: String = str(flt.get("faction", ""))
	var raider_pwr: float = maxf(1.0, float(state.fleet_power(flt)))
	var ts: Dictionary = state.systems[tid]
	var towner: String = str(ts.get("owner", ""))
	var score: float = -float(hops) * 6.5

	var enemy_pwr: float = 0.0
	var weak_prey: bool = false
	for oflt_i in state.fleets_in_system(tid):
		var ofd: Dictionary = oflt_i
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fac or not bool(state.is_hostile_in_system(fac, ofac, tid)):
			continue
		var fp: float = float(state.fleet_power(ofd))
		enemy_pwr += fp
		if fp > 0.0 and fp < raider_pwr * 0.65:
			weak_prey = true

	var is_hostile_owner: bool = (towner != "" and bool(state.is_hostile(fac, towner)))
	if enemy_pwr > raider_pwr * 1.45:
		score -= 115.0
	elif enemy_pwr > raider_pwr * 1.05:
		score -= 62.0
	elif weak_prey and enemy_pwr <= raider_pwr * 0.80:
		score += 24.0
	if is_hostile_owner and state.empires.has(towner) and str((state.empires[towner] as Dictionary).get("capital", "")) == tid and enemy_pwr > raider_pwr * 0.80:
		score -= 35.0

	if bool(ts.get("shipyard", false)):
		if is_hostile_owner and enemy_pwr < raider_pwr * 0.45:
			score += 30.0
		elif enemy_pwr > raider_pwr * 0.60:
			score -= 38.0

	if is_hostile_owner:
		var ft_s: int = int(state.get_system_fort_tier(ts))
		if ft_s >= 1:
			score -= 16.0 + 9.0 * float(ft_s)
		if not SensorNetSystemType.is_system_fouled_for(ts, fac):
			score -= 8.0 * float(clampi(int(ts.get("sensor_net_tier", 0)), 0, 3))
		if towner == str(state.player_faction) and system_on_active_patrol(state, tid, towner):
			score -= 18.0
		var raid_cd_rem: float = FrontierOpsType.RAID_COOLDOWN_DAYS - (float(state.day_float) - float(ts.get("raid_cooldown_day", -999.0)))
		if enemy_pwr < raider_pwr * 0.55 and raid_cd_rem <= 0.5:
			score += 38.0
		elif enemy_pwr < raider_pwr * 0.50:
			score += 18.0
	elif fac != "pirates" and towner != "" and not bool(state.is_hostile(fac, towner)):
		score -= 40.0

	# Hit-and-fade pirates duck back to unclaimed frontier nebulae/asteroids after raiding
	if fac == "pirates":
		if enemy_pwr > raider_pwr * 0.72:
			score -= 85.0
		if bool(flt.get("raider_fading", false)):
			var f_terr: String = str(ts.get("terrain", "open"))
			if towner == "":
				score += 48.0
				if f_terr == "nebula" or f_terr == "asteroid":
					score += 22.0
				if bool(ts.get("pirate_base_alive", false)):
					score += 28.0
			else:
				score -= 80.0

	# Backline trade lanes & convoys
	var tb: Dictionary = TradeLanesType.system_trade_bonus(state, tid, "")
	var best_stg: int = int(tb.get("best_stage", 0))
	if best_stg >= 2:
		score += 18.0 * float(best_stg)
	elif best_stg == 1:
		score += 10.0

	for cid in state.convoys.keys():
		var cnv: Dictionary = state.convoys[cid]
		if str(cnv.get("faction", "")) == fac:
			continue
		if str(cnv.get("system_id", "")) == tid or str(cnv.get("transit_to", "")) == tid:
			var is_pax: bool = bool(cnv.get("is_pax", false))
			score += (48.0 if is_pax else 36.0)
			if enemy_pwr > raider_pwr * 0.90:
				score -= 22.0

	for civ_i in (state.civilian_ships as Array):
		if typeof(civ_i) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = civ_i
		var ckind: String = str(cd.get("kind", ""))
		if ckind != "colony" and ckind != "trader":
			continue
		if str(cd.get("system_id", "")) == tid or str(cd.get("transit_to", "")) == tid:
			if ckind == "colony":
				score += 40.0
			elif str(cd.get("faction", "")) != fac and state.is_hostile(fac, str(cd.get("faction", ""))):
				score += (24.0 if enemy_pwr < raider_pwr * 0.70 else 8.0)

	if state.claim_projects.has(tid) and enemy_pwr < raider_pwr * 0.85:
		score += 26.0

	score += float(state.rng.randf_range(0.0, 8.0))
	return score


static func pick_raider_move(state, flt: Dictionary) -> bool:
	if state == null or flt.is_empty():
		return false
	var cur_s: String = str(flt.get("system_id", ""))
	var nbs: Array = state.neighbors_of(cur_s)
	if nbs.is_empty():
		return false
	var fac: String = str(flt.get("faction", ""))

	# Build 287: Any hostile commerce raider (Havenite, Silesian, Pirate) takes disguised Q-ship bait if adjacent
	var lure_targets: Array = []
	for nb_l in nbs:
		var l_tid: String = str((nb_l as Dictionary).get("to", ""))
		for oflt in state.fleets_in_system(l_tid):
			var ofd: Dictionary = oflt
			var ofac_l: String = str(ofd.get("faction", ""))
			if ofac_l != fac and bool(state.is_hostile_in_system(fac, ofac_l, l_tid)) and bool(ofd.get("qship_disguised", false)) and state.is_qship_fleet(ofd):
				if not lure_targets.has(l_tid):
					lure_targets.append(l_tid)
				break
	if not lure_targets.is_empty():
		var lure_pick: String = str(lure_targets[int(state.rng.randi_range(0, lure_targets.size() - 1))])
		flt["raider_mode"] = "skirt"
		flt["raider_target_sys"] = lure_pick
		flt["raider_exposed"] = false
		state.order_fleet_move(str(flt["id"]), lure_pick, true)
		flt["ai_wait"] = float(state.rng.randf_range(10.0, 16.0))
		return true

	# BFS up to 4 hops to discover soft backline targets
	var hop_map: Dictionary = {cur_s: 0}
	var queue: Array = [cur_s]
	while not queue.is_empty():
		var head: String = str(queue.pop_front())
		var h_depth: int = int(hop_map[head])
		if h_depth >= 4:
			continue
		for nb_i in state.neighbors_of(head):
			var nxt: String = str((nb_i as Dictionary).get("to", ""))
			if nxt != "" and not hop_map.has(nxt):
				hop_map[nxt] = h_depth + 1
				queue.append(nxt)

	var best_tid: String = ""
	var best_score: float = -9999.0
	var scored: Array = []
	for sid_k in hop_map.keys():
		var tid: String = str(sid_k)
		var hops: int = int(hop_map[tid])
		if hops <= 0:
			continue
		var sc: float = _score_raider_target(state, flt, tid, hops)
		scored.append({"tid": tid, "score": sc})
		if sc > best_score:
			best_score = sc
			best_tid = tid

	var top_cands: Array = []
	for sc_i in scored:
		var scd: Dictionary = sc_i
		if float(scd["score"]) >= best_score - 6.0:
			top_cands.append(str(scd["tid"]))
	if not top_cands.is_empty():
		best_tid = str(top_cands[int(state.rng.randi_range(0, top_cands.size() - 1))])
	if best_tid == "":
		return false

	var path: Array = raider_skirt_path(state, cur_s, best_tid, flt)
	if path.is_empty():
		return false
	var t_sys: Dictionary = state.systems.get(best_tid, {}) as Dictionary
	var t_own: String = str(t_sys.get("owner", ""))
	if t_own != "" and bool(state.is_hostile(fac, t_own)):
		var flk_pool: Array = ["direct", "flank_port", "flank_stbd"]
		flt["entry_vector"] = str(flk_pool[int(state.rng.randi_range(0, flk_pool.size() - 1))])
	else:
		flt["entry_vector"] = "direct"
	flt["raider_mode"] = "skirt"
	flt["raider_target_sys"] = best_tid
	flt["raider_exposed"] = false
	state.order_fleet_path(str(flt["id"]), path, true)
	flt["ai_wait"] = float(state.rng.randf_range(9.0, 16.0))
	return true


static func _seg_min_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	if l2 <= 0.001:
		return a.distance_to(p)
	var t: float = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return (a + ab * t).distance_to(p)


static func _step_raider_in_system(state, flt: Dictionary, fid: String, dt_days: float, orr: Dictionary, orr_cache: Dictionary) -> void:
	var fac: String = str(flt.get("faction", ""))
	if fac == str(state.player_faction) or str(flt.get("transit_to", "")) != "":
		return
	if not is_raider_fleet(state, flt):
		return
	var sid: String = str(flt.get("system_id", ""))
	var sys: Dictionary = state.systems.get(sid, {}) as Dictionary
	var cur_p: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt, orr_cache)
	var raider_pwr: float = maxf(1.0, float(state.fleet_power(flt)))
	var hl_r: float = float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))

	# Gather in-system threats & soft targets
	var strong_threats: Array = []
	var weak_targets: Array = []
	var closest_strong_p: Vector2 = Vector2.ZERO
	var closest_strong_d: float = INF
	for oflt_item in state.fleets_in_system(sid):
		var ofd: Dictionary = oflt_item
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fac or not bool(state.is_hostile_in_system(fac, ofac, sid)):
			continue
		var op: Vector2 = InSystemMovementType.ensure_fleet_pos(state, ofd, orr_cache)
		var fp: float = float(state.fleet_power(ofd))
		var evade_mult: float = 0.68 if fac == "pirates" else 0.85
		if fp > raider_pwr * evade_mult:
			strong_threats.append({"pos": op, "r": SKIRT_THREAT_RADIUS})
			var d_s: float = cur_p.distance_to(op)
			if d_s < closest_strong_d:
				closest_strong_d = d_s
				closest_strong_p = op
		elif fp < raider_pwr * 0.72 or (bool(ofd.get("qship_disguised", false)) and state.is_qship_fleet(ofd)):
			weak_targets.append(ofd)

	# 1. Evade / break off if a stronger defender closes in (burn to HL, then spool hyper-drive for 1.6d before jumping)
	if cur_p.length() < hl_r - 16.0:
		flt["hyper_spool_days"] = 0.0
	var raw_ev_o: Variant = flt.get("sys_order", {})
	var ev_okind: String = str((raw_ev_o as Dictionary).get("kind", "")) if typeof(raw_ev_o) == TYPE_DICTIONARY else ""
	var already_evading: bool = (ev_okind == "retreat_hyper" or ev_okind == "spool_hyper")
	if closest_strong_d <= RAIDER_EVADE_RADIUS or (already_evading and closest_strong_d <= 155.0):
		flt["raider_mode"] = "skirt"
		var away: Vector2 = (cur_p - closest_strong_p).normalized() if cur_p.distance_to(closest_strong_p) > 1.0 else cur_p.normalized()
		if cur_p.length() >= hl_r - 8.0 and float(flt.get("hyper_cooldown_days", 0.0)) <= 0.01 and (flt.get("route", []) as Array).is_empty():
			if closest_strong_d > InSystemMovementType.CONTACT_RADIUS + 10.0:
				var sp_d: float = float(flt.get("hyper_spool_days", 0.0)) + dt_days
				flt["hyper_spool_days"] = sp_d
				flt["_spool_ticked_day"] = float(state.day_float)
				if sp_d >= HYPER_SPOOL_DAYS:
					flt["hyper_spool_days"] = 0.0
					pick_raider_move(state, flt)
					return
				flt["sys_order"] = {
					"kind": "spool_hyper",
					"target_id": "",
					"target_pos": cur_p,
					"label": "Spooling Hyper-Drive",
				}
				return
		var escape_p: Vector2 = (cur_p + away * 120.0)
		if escape_p.length() > hl_r + 12.0:
			escape_p = escape_p.normalized() * (hl_r + 12.0)
		flt["sys_order"] = {
			"kind": "retreat_hyper",
			"target_id": "",
			"target_pos": escape_p,
			"label": "Evade Defender",
		}
		return

	if not (flt.get("route", []) as Array).is_empty():
		return
	if _has_pending_move_order(state, fid):
		return

	# Add fort & active unfouled sensor domes as skirt-past hazards
	var hazards: Array = strong_threats.duplicate()
	var sys_owner: String = str(sys.get("owner", ""))
	var fouled_for_me: bool = SensorNetSystemType.is_system_fouled_for(sys, fac)
	for inst_item in (orr.get("installations", []) as Array):
		var inst: Dictionary = inst_item
		var ik: String = str(inst.get("kind", ""))
		var iow: String = str(inst.get("owner", ""))
		if ik == "fort" and iow != "" and bool(state.is_hostile_in_system(fac, iow, sid)):
			hazards.append({"pos": Vector2(inst.get("pos", Vector2.ZERO)), "r": SKIRT_FORT_RADIUS})
	if sys_owner != "" and bool(state.is_hostile(fac, sys_owner)) and not fouled_for_me:
		for sat_item in (orr.get("satellites", []) as Array):
			var sat: Dictionary = sat_item
			hazards.append({"pos": Vector2(sat.get("pos", Vector2.ZERO)), "r": float(sat.get("ping_radius", 98.0)) * RAIDER_STEALTH_SIGNATURE + 10.0})

	# 2. Sneak around hazards to raid hostile backline depot
	var raid_chk: Dictionary = FrontierOpsType.can_raid_depot(state, fac, sid, cur_p)
	if bool(raid_chk.get("ok", false)):
		var depot_inst: Dictionary = {}
		for inst_i in (orr.get("installations", []) as Array):
			var idict: Dictionary = inst_i
			var ikind: String = str(idict.get("kind", ""))
			if ikind == "depot" or (depot_inst.is_empty() and ikind == "shipyard"):
				depot_inst = idict
				if ikind == "depot":
					break
		if not depot_inst.is_empty():
			var d_pos: Vector2 = Vector2(depot_inst.get("pos", Vector2.ZERO))
			var guarded_close: bool = false
			for th_item in strong_threats:
				var thd: Dictionary = th_item
				if d_pos.distance_to(Vector2(thd["pos"])) <= SKIRT_THREAT_RADIUS:
					guarded_close = true
					break
			if not guarded_close:
				flt["raider_mode"] = "skirt"
				var blocked_by: Dictionary = {}
				for hz_item in hazards:
					var hz: Dictionary = hz_item
					var hp: Vector2 = Vector2(hz["pos"])
					var hr: float = float(hz["r"])
					if cur_p.distance_to(d_pos) > 95.0 and _seg_min_dist(cur_p, d_pos, hp) < hr:
						blocked_by = hz
						break
				if not blocked_by.is_empty():
					var raw_o: Variant = flt.get("sys_order", {})
					var okind: String = str((raw_o as Dictionary).get("kind", "")) if typeof(raw_o) == TYPE_DICTIONARY else ""
					if okind != "skirt":
						var d_delta: Vector2 = d_pos - cur_p
						var dir_to: Vector2 = d_delta.normalized() if d_delta.length_squared() > 0.0001 else Vector2.RIGHT
						var perp: Vector2 = dir_to.orthogonal()
						var bp: Vector2 = Vector2(blocked_by["pos"])
						var br: float = float(blocked_by["r"]) + 28.0
						var cand_a: Vector2 = bp + perp * br
						var cand_b: Vector2 = bp - perp * br
						var best_wp: Vector2 = cand_a if cand_a.length() <= cand_b.length() else cand_b
						if best_wp.length() > hl_r - 12.0:
							best_wp = best_wp.normalized() * (hl_r - 12.0)
						flt["sys_order"] = {
							"kind": "skirt",
							"target_id": str(depot_inst.get("id", "")),
							"target_pos": best_wp,
							"label": "Skirt Defenses",
						}
					return
				var raid_kind: String = "munitions" if (int(state.day_float) % 2 == 0) else "spares"
				flt["sys_order"] = {
					"kind": "raid",
					"target_id": raid_kind,
					"target_pos": d_pos,
					"label": "Raid %s" % str(depot_inst.get("name", "Depot")),
				}
				return

	# 3. Opportunistically attack weaker prey if safe
	if not weak_targets.is_empty():
		var prey: Dictionary = weak_targets[0] as Dictionary
		flt["sys_order"] = {
			"kind": "attack_fleet",
			"target_id": str(prey.get("id", "")),
			"target_pos": InSystemMovementType.ensure_fleet_pos(state, prey, orr_cache),
			"label": "Ambush %s" % str(prey.get("name", "Target")),
		}
		return

	# 4. Nothing soft left here — burn toward Hyper-Limit so raider exfiltrates physically
	if cur_p.length() < hl_r - 14.0:
		var raw_idle_o: Variant = flt.get("sys_order", {})
		var idle_okind: String = str((raw_idle_o as Dictionary).get("kind", "")) if typeof(raw_idle_o) == TYPE_DICTIONARY else ""
		if idle_okind == "":
			var out_v: Vector2 = cur_p.normalized() if cur_p.length() > 1.0 else Vector2.RIGHT
			flt["sys_order"] = {
				"kind": "retreat_hyper",
				"target_id": "",
				"target_pos": out_v * (hl_r + 12.0),
				"label": "Burn to Hyper-Limit",
			}
	flt["ai_wait"] = minf(float(flt.get("ai_wait", 8.0)), 3.0)


static func try_ai_depart_from_hyper_limit(state, flt: Dictionary, dt_days: float = 0.0) -> bool:
	if state == null or flt.is_empty():
		return true
	if str(flt.get("role", "patrol")) == "guard":
		return true
	var sid: String = str(flt.get("system_id", ""))
	if sid == "" or not state.systems.has(sid):
		return true
	var fac: String = str(flt.get("faction", ""))
	var cur_p: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt)
	var hl_r: float = SystemOrreryDataType.hyper_limit_radius_for(state, sid)
	var flt_pwr: float = maxf(1.0, float(state.fleet_power(flt)))
	var any_hostile_in_sys: bool = false
	for oflt_item in state.fleets_in_system(sid):
		var ofd: Dictionary = oflt_item
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fac or not bool(state.is_hostile_in_system(fac, ofac, sid)):
			continue
		any_hostile_in_sys = true
		var opos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, ofd)
		if cur_p.distance_to(opos) <= InSystemMovementType.CONTACT_RADIUS + 10.0 and float(state.fleet_power(ofd)) > flt_pwr * 0.65:
			return false
	if cur_p.length() < hl_r - 14.0:
		flt["hyper_spool_days"] = 0.0
		var raw_o: Variant = flt.get("sys_order", {})
		var okind: String = str((raw_o as Dictionary).get("kind", "")) if typeof(raw_o) == TYPE_DICTIONARY else ""
		if okind != "retreat_hyper" and okind != "attack_fleet" and okind != "raid" and okind != "skirt":
			var out_dir: Vector2 = cur_p.normalized() if cur_p.length() > 1.0 else Vector2.RIGHT
			flt["sys_order"] = {
				"kind": "retreat_hyper",
				"target_id": "",
				"target_pos": out_dir * (hl_r + 12.0),
				"label": "Burn to Hyper-Limit",
			}
		return false
	if any_hostile_in_sys:
		var sp_d: float = float(flt.get("hyper_spool_days", 0.0))
		if sp_d < HYPER_SPOOL_DAYS:
			if absf(float(flt.get("_spool_ticked_day", -999.0)) - float(state.day_float)) > 0.0001:
				sp_d += dt_days
				flt["hyper_spool_days"] = sp_d
				flt["_spool_ticked_day"] = float(state.day_float)
			if sp_d < HYPER_SPOOL_DAYS:
				flt["sys_order"] = {
					"kind": "spool_hyper",
					"target_id": "",
					"target_pos": cur_p,
					"label": "Spooling Hyper-Drive",
				}
				return false
	flt["hyper_spool_days"] = 0.0
	return true


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var orr_cache: Dictionary = {}
	var pf: String = str(state.player_faction)
	for fid_k in state.fleets.keys():
		var fid: String = str(fid_k)
		var flt: Dictionary = state.fleets[fid]
		if (flt.get("ships", []) as Array).is_empty():
			continue
		sanitize_fleet(state, flt)
		if str(flt.get("transit_to", "")) == "" and float(flt.get("hyper_cooldown_days", 0.0)) > 0.0:
			flt["hyper_cooldown_days"] = maxf(0.0, float(flt["hyper_cooldown_days"]) - dt_days)
		var fac: String = str(flt.get("faction", ""))
		if fac == pf:
			var hostile_engaged: bool = _auto_intercept_for_player_fleet(state, flt, fid, orr_cache)
			_step_investigate(state, flt, fid, dt_days, orr_cache, hostile_engaged)
			_step_patrol(state, flt, fid, dt_days, orr_cache, hostile_engaged)
			# Close-range passive discovery of hidden pirate base if player flies right over it
			if str(flt.get("transit_to", "")) == "":
				var psid: String = str(flt.get("system_id", ""))
				if state.systems.has(psid):
					var psys: Dictionary = state.systems[psid]
					if bool(psys.get("pirate_den", false)) and bool(psys.get("pirate_base_alive", false)) and not bool(psys.get("den_discovered", false)) and PirateOpsType.can_unmask_den(state, psid):
						if not orr_cache.has(psid):
							orr_cache[psid] = SystemOrreryDataType.build_system_orrery(state, psid)
						var porr: Dictionary = orr_cache[psid] as Dictionary
						var ppos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt, orr_cache)
						var pb_p: Vector2 = _hidden_pirate_base_pos(psid, porr)
						if ppos.distance_to(pb_p) <= FogOfWarType.fleet_sensor_radius(state, flt) * 0.65:
							PirateOpsType.mark_candidate_searched(state, psid)
		else:
			if str(flt.get("transit_to", "")) == "":
				var esid: String = str(flt.get("system_id", ""))
				if state.systems.has(esid):
					if not orr_cache.has(esid):
						orr_cache[esid] = SystemOrreryDataType.build_system_orrery(state, esid)
					var eorr: Dictionary = orr_cache[esid] as Dictionary
					_step_raider_in_system(state, flt, fid, dt_days, eorr, orr_cache)
					if str(flt.get("raider_mode", "")) == "skirt":
						var epos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt, orr_cache)
						var is_spot_e: bool = float(flt.get("spotted_until_day", -1.0)) >= float(state.day_float)
						var smult: float = 1.0 if (bool(flt.get("raider_exposed", false)) or is_spot_e) else RAIDER_STEALTH_SIGNATURE
						var det_now: bool = FogOfWarType.is_entity_detected_in_system(state, pf, esid, epos, fac, eorr, float(state.day_float), smult)
						flt["raider_detected_by_player"] = det_now
						if det_now:
							flt["spotted_until_day"] = maxf(float(flt.get("spotted_until_day", -1.0)), float(state.day_float) + 2.0)
					else:
						flt["raider_detected_by_player"] = true
				else:
					flt["raider_detected_by_player"] = true
			else:
				flt["hyper_spool_days"] = 0.0
				flt["raider_detected_by_player"] = true
