# Build 217: WEGO Phase 3 — Autonomous Admiral & CO Detached Task Forces.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
# Evaluates adjoining systems under 3 rules:
#   1) Force odds check against known/detected enemy strength
#   2) Interdiction incentive (owned/allied auto-interdict; neutral decided by CO/Admiral traits & history)
#   3) Wartime restraint (during major wars, avoid splitting battlefleets for pirates while still scouting)
class_name AutonomousDetachments
extends RefCounted

const FleetOpsType = preload("res://scripts/strategic/fleet_ops.gd")
const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")
const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const DiplomacyType = preload("res://scripts/strategic/diplomacy_system.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")

const EVAL_IDLE_COOLDOWN_DAYS := 3.5
const EVAL_LAUNCH_COOLDOWN_DAYS := 8.0
const INTERDICT_DWELL_DAYS := 6.0
const SCOUT_DWELL_DAYS := 3.5
const PATROL_DWELL_DAYS := 4.5
const MIN_PARENT_SHIPS_LEFT := 2
const MAJOR_FACTIONS := ["manticore", "haven", "andermani", "silesia"]


static func is_enabled(flt: Dictionary) -> bool:
	return bool(flt.get("auto_detach_enabled", true))


static func toggle_enabled(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var nxt: bool = not is_enabled(flt)
	flt["auto_detach_enabled"] = nxt
	var fname: String = str(flt.get("name", fleet_id))
	var state_s: String = "ON" if nxt else "OFF"
	state.add_log("%s autonomous detachments set to %s." % [fname, state_s], "info")
	return {"ok": true, "enabled": nxt, "msg": "%s: Autonomous Detachments %s." % [fname, state_s]}


static func is_detachment(flt: Dictionary) -> bool:
	var raw_d = flt.get("detachment", null)
	if typeof(raw_d) != TYPE_DICTIONARY:
		return false
	return bool((raw_d as Dictionary).get("active", false))


static func clear_detachment_tag(flt: Dictionary) -> void:
	flt.erase("detachment")


static func detachment_summary(flt: Dictionary) -> String:
	if not is_detachment(flt):
		return ""
	var det: Dictionary = flt["detachment"] as Dictionary
	var m_lbl: String = str(det.get("mission", "patrol")).to_upper()
	var ph: String = str(det.get("phase", "outbound"))
	var tgt_name: String = str(det.get("target_sys_name", det.get("target_sys_id", "Target")))
	var p_name: String = str(det.get("parent_name", "Parent Fleet"))
	if ph == "returning":
		return "%s (%s -> Rejoining %s)" % [m_lbl, tgt_name, p_name]
	if ph == "on_station":
		return "%s (%s · On Station)" % [m_lbl, tgt_name]
	return "%s -> %s" % [m_lbl, tgt_name]


static func recall_detachment(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if not is_detachment(flt):
		return {"ok": false, "msg": "%s is not a detached task force." % str(flt.get("name", fleet_id))}
	var det: Dictionary = flt["detachment"] as Dictionary
	det["phase"] = "returning"
	det["dwell_left"] = 0.0
	var fid: String = str(flt.get("faction", state.player_faction))
	var p_fid: String = str(det.get("parent_fleet_id", ""))
	if p_fid != "" and state.fleets.has(p_fid) and str(flt.get("transit_to", "")) == "":
		var p_flt: Dictionary = state.fleets[p_fid]
		var p_sys: String = str(p_flt["transit_to"]) if str(p_flt.get("transit_to", "")) != "" else str(p_flt.get("system_id", ""))
		var cur_sid: String = str(flt.get("system_id", ""))
		if p_sys != "" and p_sys != cur_sid:
			var r_path: Array = state.shortest_path(cur_sid, p_sys, fid)
			if not r_path.is_empty():
				flt["route"] = r_path
				state._begin_next_leg(flt)
	var msg: String = "%s recalled to rejoin %s." % [str(flt.get("name", fleet_id)), str(det.get("parent_name", "Parent Fleet"))]
	state.add_log(msg, "move")
	return {"ok": true, "msg": msg}


static func _hull_is_capital(hc: String) -> bool:
	return hc == "bc" or hc == "bc_p" or hc == "bb" or hc == "dn" or hc == "sd" or hc == "sd_p" or hc == "clac"


static func _ship_power(state, sh: Dictionary) -> float:
	var cid: String = str(sh.get("class_id", ""))
	var base_p: float = float(state.CLASS_POWER.get(cid, 25.0))
	var hull_m: float = clampf(float(sh.get("hull_pct", 100.0)) / 100.0, 0.25, 1.0)
	var mag_m: float = clampf(float(sh.get("mag_pct", 100.0)) / 100.0, 0.35, 1.0)
	return base_p * hull_m * (0.55 + 0.45 * mag_m)


static func _avg_hull_pct(flt: Dictionary) -> float:
	var ships: Array = flt.get("ships", [])
	if ships.is_empty():
		return 0.0
	var sum_h: float = 0.0
	for sh in ships:
		sum_h += float((sh as Dictionary).get("hull_pct", 100.0))
	return sum_h / float(ships.size())


static func _commander_profile(flt: Dictionary) -> Dictionary:
	var cmd_name: String = ""
	var personality: String = "steady"
	var battles: int = 0
	var kills: int = 0
	var scarred: bool = false
	var trait_ids: Array = []
	var raw_adm = flt.get("admiral", {})
	if typeof(raw_adm) == TYPE_DICTIONARY and not (raw_adm as Dictionary).is_empty() and str((raw_adm as Dictionary).get("casualty", "")) == "":
		var adm: Dictionary = raw_adm
		cmd_name = "%s %s" % [str(adm.get("rank", "Adm.")), str(adm.get("name", "Commander"))]
		personality = str(adm.get("personality", "steady"))
		battles = int(adm.get("battles", 0))
		kills = int(adm.get("kills", 0))
		scarred = bool(adm.get("scarred", false))
		var raw_t = adm.get("traits", [])
		if typeof(raw_t) == TYPE_ARRAY:
			trait_ids = raw_t as Array
	else:
		var ships: Array = flt.get("ships", [])
		if not ships.is_empty() and typeof(ships[0]) == TYPE_DICTIONARY:
			var flag_sh: Dictionary = ships[0]
			var raw_cap = flag_sh.get("captain", {})
			if typeof(raw_cap) == TYPE_DICTIONARY and not (raw_cap as Dictionary).is_empty():
				var cap: Dictionary = raw_cap
				cmd_name = "Capt. %s" % str(cap.get("name", "Senior CO"))
				personality = str(cap.get("personality", "steady"))
				battles = int(cap.get("battles", 0))
				kills = int(cap.get("kills", 0))
				scarred = bool(cap.get("scarred", false))
				var raw_ct = cap.get("traits", [])
				if typeof(raw_ct) == TYPE_ARRAY:
					trait_ids = raw_ct as Array
	if cmd_name == "":
		cmd_name = str(flt.get("name", "Fleet CO"))
	var base_b: float = 0.48
	match personality:
		"glory":
			base_b = 0.85
		"hardline":
			base_b = 0.80
		"honourable":
			base_b = 0.62
		"steady":
			base_b = 0.48
		"compassionate":
			base_b = 0.28
		"cautious":
			base_b = 0.22
	base_b += 0.04 * float(mini(battles, 5)) + 0.03 * float(mini(kills, 4))
	if scarred and personality != "hardline" and personality != "glory":
		base_b -= 0.10
	for t_raw in trait_ids:
		var ts: String = str(t_raw)
		if ts == "sharp_salvo" or ts == "born_helmsman" or ts == "quick_lock" or ts == "aggressive":
			base_b += 0.08
	return {
		"name": cmd_name,
		"personality": personality,
		"boldness": clampf(base_b, 0.05, 1.0),
	}


static func _is_at_major_war(state, fid: String) -> bool:
	for mf in MAJOR_FACTIONS:
		if mf != fid and state.is_hostile(fid, mf):
			return true
	return false


static func _is_owned_or_allied(state, fid: String, sys_owner: String) -> bool:
	if sys_owner == "":
		return false
	if sys_owner == fid:
		return true
	if DiplomacyType.has_sensor_pact(state, fid, sys_owner):
		return true
	var tr_s: String = DiplomacyType.get_treaty(state, fid, sys_owner)
	if SolarianCrisisType.is_in_grand_alliance(state, fid) and SolarianCrisisType.is_in_grand_alliance(state, sys_owner):
		return true
	return tr_s == "alliance" or tr_s == "nap" or tr_s == "trade"


static func _system_has_friendly_fleet(state, fid: String, sid: String, exclude_fid: String = "") -> bool:
	for flt_v in state.fleets_in_system(sid):
		var fd: Dictionary = flt_v
		if str(fd.get("id", "")) == exclude_fid:
			continue
		if str(fd.get("faction", "")) == fid and not (fd.get("ships", []) as Array).is_empty():
			return true
	for raw_k in state.fleets.keys():
		var f2: Dictionary = state.fleets[raw_k]
		if str(f2.get("id", "")) == exclude_fid:
			continue
		if str(f2.get("faction", "")) == fid and str(f2.get("transit_to", "")) == sid:
			return true
	return false


static func _system_has_hostile_fleet(state, fid: String, sid: String) -> bool:
	for flt_v in state.fleets_in_system(sid):
		var fd: Dictionary = flt_v
		var ofac: String = str(fd.get("faction", ""))
		if ofac != fid and not (fd.get("ships", []) as Array).is_empty() and bool(state.is_hostile_in_system(fid, ofac, sid)):
			return true
	return false


static func _gather_light_candidates(state, flt: Dictionary, include_ca: bool) -> Array:
	var ships: Array = flt.get("ships", [])
	var active_count: int = 0
	var has_heavy_anchor: bool = false
	for sh_a in ships:
		var sd_a: Dictionary = sh_a
		if bool(sd_a.get("mothballed", false)):
			continue
		active_count += 1
		if _hull_is_capital(InSystemMovementType.ship_hull_code(sd_a)):
			has_heavy_anchor = true
	if active_count < 3:
		return []
	var out: Array = []
	for i in range(1, ships.size()):
		var sd: Dictionary = ships[i]
		if bool(sd.get("refitting", false)) or bool(sd.get("mothballed", false)) or bool(sd.get("reactivating", false)):
			continue
		if float(sd.get("hull_pct", 100.0)) < 75.0 or float(sd.get("mag_pct", 100.0)) < 45.0:
			continue
		var hc: String = InSystemMovementType.ship_hull_code(sd)
		var rank: int = -1
		if hc == "sc" or hc == "scout" or hc == "pathfinder":
			rank = 0
		elif hc == "dd" or hc == "ff":
			rank = 1
		elif hc == "cl" or hc == "cl_p":
			rank = 2
		elif hc == "ca" and include_ca and has_heavy_anchor:
			rank = 3
		if rank >= 0:
			out.append({
				"uid": str(sd.get("uid", "")),
				"name": str(sd.get("name", "Ship")),
				"hc": hc,
				"rank": rank,
				"power": _ship_power(state, sd),
			})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["rank"]) != int(b["rank"]):
			return int(a["rank"]) < int(b["rank"])
		return float(a["power"]) < float(b["power"])
	)
	return out


static func _can_detach_from(state, flt: Dictionary) -> bool:
	if str(flt.get("faction", "")) != str(state.player_faction):
		return false
	if is_detachment(flt) or not is_enabled(flt):
		return false
	if str(flt.get("transit_to", "")) != "" or not (flt.get("route", []) as Array).is_empty():
		return false
	if bool(flt.get("shakedown_active", false)) or bool(flt.get("hold_station", false)) or bool(flt.get("qship_disguised", false)):
		return false
	if str(flt.get("sync_op_id", "")) != "" or float(flt.get("sync_hold_days", 0.0)) > 0.01:
		return false
	if PatrolOpsType.is_investigating(flt):
		return false
	var cur_sid: String = str(flt.get("system_id", ""))
	if cur_sid == "" or not state.systems.has(cur_sid):
		return false
	if _system_has_hostile_fleet(state, str(state.player_faction), cur_sid):
		return false
	return (flt.get("ships", []) as Array).size() >= 3


static func _launch_detachment(state, parent_flt: Dictionary, parent_fid: String, chosen_uids: Array, target_sid: String, mission: String, roe_code: String, dwell_days: float, det_label: String) -> Dictionary:
	var fid: String = str(parent_flt.get("faction", state.player_faction))
	var split_res: Dictionary = FleetOpsType.split_fleet(state, fid, parent_fid, chosen_uids, det_label)
	if not bool(split_res.get("ok", false)):
		return {}
	var det_flt: Dictionary = split_res["fleet"] as Dictionary
	det_flt["role"] = "patrol"
	det_flt["roe"] = roe_code
	det_flt["auto_detach_enabled"] = false
	var p_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, parent_flt)
	det_flt["sys_pos"] = p_pos + Vector2(16.0, -12.0)
	det_flt["sys_vel_dir"] = Vector2.RIGHT
	det_flt["sys_order"] = {}
	var tgt_name: String = str((state.systems[target_sid] as Dictionary).get("name", target_sid))
	det_flt["detachment"] = {
		"active": true,
		"mission": mission,
		"phase": "outbound",
		"parent_fleet_id": parent_fid,
		"parent_name": str(parent_flt.get("name", parent_fid)),
		"origin_sys_id": str(parent_flt.get("system_id", "")),
		"target_sys_id": target_sid,
		"target_sys_name": tgt_name,
		"dwell_left": dwell_days,
	}
	det_flt["route"] = [target_sid]
	state._begin_next_leg(det_flt)
	state.invalidate_fleet_cache()
	return det_flt


static func _evaluate_parent_fleet(state, flt: Dictionary, fid_key: String, active_by_parent: Dictionary) -> bool:
	if active_by_parent.has(fid_key):
		return false
	if not _can_detach_from(state, flt):
		return false
	var fid: String = str(state.player_faction)
	var cur_sid: String = str(flt.get("system_id", ""))
	var nbrs: Array = state.neighbors_of(cur_sid)
	if nbrs.is_empty():
		return false
	var ships_arr: Array = flt.get("ships", [])
	var max_detach_cnt: int = maxi(0, ships_arr.size() - MIN_PARENT_SHIPS_LEFT)
	if max_detach_cnt <= 0:
		return false
	var cmd: Dictionary = _commander_profile(flt)
	var boldness: float = float(cmd["boldness"])
	var cmd_name: String = str(cmd["name"])
	var at_war: bool = _is_at_major_war(state, fid)

	# Priority 1: Adjoining-system Interdiction (3-rule check)
	var interdict_cands: Array = _gather_light_candidates(state, flt, true)
	if not interdict_cands.is_empty():
		var best_nb: String = ""
		var best_uids: Array = []
		var best_score: float = -1.0
		var best_note: String = ""
		for nb_item in nbrs:
			var nb_sid: String = str((nb_item as Dictionary).get("to", ""))
			if nb_sid == "" or not state.systems.has(nb_sid):
				continue
			if _system_has_friendly_fleet(state, fid, nb_sid, fid_key):
				continue
			var enemy_pwr: float = 0.0
			var pirate_only: bool = true
			for h_v in state.fleets_in_system(nb_sid):
				var hflt: Dictionary = h_v
				var hfac: String = str(hflt.get("faction", ""))
				if hfac == fid or not bool(state.is_hostile(fid, hfac)):
					continue
				if not FogOfWarType.is_fleet_visible_galaxy(state, fid, hflt) and float(hflt.get("spotted_until_day", -1.0)) < float(state.day_float):
					continue
				enemy_pwr += float(state.fleet_power(hflt))
				if hfac != "pirates" and hfac != "raiders":
					pirate_only = false
			if enemy_pwr <= 0.0:
				continue
			var nb_own: String = str((state.systems[nb_sid] as Dictionary).get("owner", ""))
			var owned_allied: bool = _is_owned_or_allied(state, fid, nb_own)
			# Rule 3: Wartime restraint on splitting fleets for pirates
			if at_war and pirate_only:
				if ships_arr.size() < 5 or interdict_cands.size() < 3 or nb_own != fid:
					continue
			# Rule 2: Owned/allied auto-interdicts; otherwise CO/Admiral traits & history decide
			if not owned_allied and boldness < 0.55:
				continue
			# Rule 1: Can available light detachment defeat the detected enemy?
			var req_mult: float = 1.05 if boldness >= 0.72 else 1.20
			var chosen_uids: Array = []
			var det_pwr: float = 0.0
			var cap_pick: int = mini(3, mini(max_detach_cnt, interdict_cands.size()))
			for ci in range(cap_pick):
				var cand: Dictionary = interdict_cands[ci]
				chosen_uids.append(str(cand["uid"]))
				det_pwr += float(cand["power"])
				if det_pwr >= enemy_pwr * req_mult:
					break
			if det_pwr < enemy_pwr * req_mult or chosen_uids.is_empty():
				continue
			var sc: float = (200.0 if owned_allied else 80.0) + (det_pwr / maxf(1.0, enemy_pwr)) * 20.0
			if sc > best_score:
				best_score = sc
				best_nb = nb_sid
				best_uids = chosen_uids
				best_note = "allied/owned defense" if owned_allied else ("%s initiative" % cmd_name)
		if best_nb != "":
			var det_n: String = "TF %s Intercept" % str((state.systems[best_nb] as Dictionary).get("name", best_nb)).substr(0, 12)
			var launched: Dictionary = _launch_detachment(state, flt, fid_key, best_uids, best_nb, "interdict", "weapons_free", INTERDICT_DWELL_DAYS, det_n)
			if not launched.is_empty():
				active_by_parent[fid_key] = true
				state.add_log("AUTONOMOUS INTERDICT: %s detached %s (%d ship(s)) from %s to engage hostiles in %s (%s)." % [
					cmd_name, str(launched["name"]), best_uids.size(), str(flt["name"]), str((state.systems[best_nb] as Dictionary).get("name", best_nb)), best_note
				], "alert")
				return true

	# Priority 2: Light Scout / Patrol Dispatch (scouting remains active even during war!)
	var scout_cands: Array = _gather_light_candidates(state, flt, false)
	if scout_cands.is_empty():
		return false
	var pick_c: Dictionary = scout_cands[0]
	var pick_hc: String = str(pick_c["hc"])
	if at_war and pick_hc != "sc" and pick_hc != "scout" and pick_hc != "pathfinder" and pick_hc != "dd" and pick_hc != "ff":
		return false
	if not at_war and (pick_hc == "cl" or pick_hc == "cl_p") and ships_arr.size() < 4:
		return false
	var best_s_nb: String = ""
	var best_s_mission: String = "scout"
	var best_s_score: float = -1.0
	for nb_item in nbrs:
		var nb_sid: String = str((nb_item as Dictionary).get("to", ""))
		if nb_sid == "" or not state.systems.has(nb_sid):
			continue
		if _system_has_friendly_fleet(state, fid, nb_sid, fid_key):
			continue
		var nb_sys: Dictionary = state.systems[nb_sid]
		var nb_own: String = str(nb_sys.get("owner", ""))
		var is_enemy_sys: bool = (nb_own != "" and bool(state.is_hostile(fid, nb_own)))
		var is_foggy: bool = not bool(FogOfWarType.system_visibility(state, fid, nb_sid).get("visible", false))
		var sc: float = 0.0
		var m_kind: String = "scout"
		if is_enemy_sys or nb_own == "" or is_foggy:
			m_kind = "scout"
			sc = 110.0 if is_enemy_sys else (90.0 if is_foggy else 65.0)
			if bool(nb_sys.get("pirate_den", false)) and not bool(nb_sys.get("den_discovered", false)):
				sc += 25.0
		elif not at_war and _is_owned_or_allied(state, fid, nb_own):
			m_kind = "patrol"
			sc = 50.0
		else:
			continue
		if boldness < 0.32 and is_enemy_sys:
			sc -= 35.0
		if sc > best_s_score:
			best_s_score = sc
			best_s_nb = nb_sid
			best_s_mission = m_kind
	if best_s_nb != "" and best_s_score > 0.0:
		var det_sn: String = "%s %s" % ["Scout" if best_s_mission == "scout" else "Patrol", str(pick_c["name"]).replace("HMS ", "").replace("PNS ", "").replace("SMS ", "").replace("SCS ", "").substr(0, 12)]
		var s_roe: String = "shadow" if best_s_mission == "scout" else "defensive"
		var s_dwell: float = SCOUT_DWELL_DAYS if best_s_mission == "scout" else PATROL_DWELL_DAYS
		var s_launched: Dictionary = _launch_detachment(state, flt, fid_key, [str(pick_c["uid"])], best_s_nb, best_s_mission, s_roe, s_dwell, det_sn)
		if not s_launched.is_empty():
			active_by_parent[fid_key] = true
			var verb: String = "scout" if best_s_mission == "scout" else "patrol"
			state.add_log("AUTONOMOUS %s: %s detached %s from %s to %s %s." % [
				verb.to_upper(), cmd_name, str(pick_c["name"]), str(flt["name"]), verb, str((state.systems[best_s_nb] as Dictionary).get("name", best_s_nb))
			], "intel" if best_s_mission == "scout" else "move")
			return true
	return false


static func _step_detachment(state, flt: Dictionary, det_fid: String, dt_days: float) -> void:
	var det: Dictionary = flt["detachment"] as Dictionary
	var fid: String = str(flt.get("faction", state.player_faction))
	var parent_fid: String = str(det.get("parent_fleet_id", ""))
	var parent_name: String = str(det.get("parent_name", "Parent Fleet"))
	var phase: String = str(det.get("phase", "outbound"))
	var target_sid: String = str(det.get("target_sys_id", ""))
	var cur_sid: String = str(flt.get("system_id", ""))
	var in_transit: bool = str(flt.get("transit_to", "")) != ""

	if phase == "outbound":
		if not in_transit and cur_sid == target_sid:
			det["phase"] = "on_station"
			phase = "on_station"
		elif not in_transit and (flt.get("route", []) as Array).is_empty() and target_sid != "" and state.systems.has(target_sid):
			var p_out: Array = state.shortest_path(cur_sid, target_sid, fid)
			if not p_out.is_empty():
				flt["route"] = p_out
				state._begin_next_leg(flt)
			else:
				det["phase"] = "returning"
		return

	if phase == "on_station":
		var mission: String = str(det.get("mission", "scout"))
		var hostiles_here: bool = _system_has_hostile_fleet(state, fid, cur_sid)
		if mission == "scout":
			if hostiles_here:
				for h_v in state.fleets_in_system(cur_sid):
					var hd: Dictionary = h_v
					if str(hd.get("faction", "")) != fid and bool(state.is_hostile(fid, str(hd.get("faction", "")))):
						hd["spotted_until_day"] = maxf(float(hd.get("spotted_until_day", -1.0)), float(state.day_float) + 10.0)
				state.add_log("SCOUT REPORT: %s spotted enemy forces in %s — returning to %s." % [
					str(flt.get("name", det_fid)), str((state.systems[cur_sid] as Dictionary).get("name", cur_sid)), parent_name
				], "intel")
				det["phase"] = "returning"
				return
			det["dwell_left"] = float(det.get("dwell_left", SCOUT_DWELL_DAYS)) - dt_days
			if float(det["dwell_left"]) <= 0.0:
				det["phase"] = "returning"
			return
		if mission == "interdict":
			if hostiles_here and _avg_hull_pct(flt) >= 60.0:
				return
			det["dwell_left"] = float(det.get("dwell_left", INTERDICT_DWELL_DAYS)) - dt_days
			if not hostiles_here or _avg_hull_pct(flt) < 60.0 or float(det["dwell_left"]) <= 0.0:
				det["phase"] = "returning"
			return
		# patrol
		if hostiles_here and _avg_hull_pct(flt) >= 65.0:
			return
		det["dwell_left"] = float(det.get("dwell_left", PATROL_DWELL_DAYS)) - dt_days
		if float(det["dwell_left"]) <= 0.0:
			det["phase"] = "returning"
		return

	# phase == "returning"
	if parent_fid == "" or not state.fleets.has(parent_fid):
		clear_detachment_tag(flt)
		state.add_log("%s detached squadron became an independent task force (parent fleet disbanded)." % str(flt.get("name", det_fid)), "info")
		return
	var parent_flt: Dictionary = state.fleets[parent_fid]
	var p_transit_to: String = str(parent_flt.get("transit_to", ""))
	var p_sys: String = p_transit_to if p_transit_to != "" else str(parent_flt.get("system_id", ""))
	if not in_transit and p_transit_to == "" and cur_sid == str(parent_flt.get("system_id", "")):
		var det_n_log: String = str(flt.get("name", det_fid))
		var p_n_log: String = str(parent_flt.get("name", parent_fid))
		var m_res: Dictionary = FleetOpsType.merge_fleets(state, fid, parent_fid, det_fid)
		if bool(m_res.get("ok", false)):
			var sname: String = str((state.systems[cur_sid] as Dictionary).get("name", cur_sid))
			state.add_log("DETACHMENT REJOINED: %s returned and merged into %s in %s." % [det_n_log, p_n_log, sname], "move")
			state.invalidate_fleet_cache()
		else:
			clear_detachment_tag(flt)
		return
	if not in_transit and (flt.get("route", []) as Array).is_empty() and p_sys != "" and p_sys != cur_sid:
		var r_path: Array = state.shortest_path(cur_sid, p_sys, fid)
		if not r_path.is_empty():
			flt["route"] = r_path
			state._begin_next_leg(flt)


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0 or not state.pending_encounter.is_empty():
		return
	var pf: String = str(state.player_faction)
	var active_by_parent: Dictionary = {}
	var det_fids: Array = []
	for raw_fid in state.fleets.keys():
		var fid_k: String = str(raw_fid)
		var flt: Dictionary = state.fleets[fid_k]
		if str(flt.get("faction", "")) == pf and is_detachment(flt):
			det_fids.append(fid_k)
			var pfid: String = str((flt["detachment"] as Dictionary).get("parent_fleet_id", ""))
			if pfid != "":
				active_by_parent[pfid] = true
	for det_fid in det_fids:
		if not state.fleets.has(det_fid):
			continue
		_step_detachment(state, state.fleets[det_fid] as Dictionary, det_fid, dt_days)
	var parent_fids: Array = []
	for raw_pfid in state.fleets.keys():
		var p_k: String = str(raw_pfid)
		var p_f: Dictionary = state.fleets[p_k]
		if str(p_f.get("faction", "")) == pf and not is_detachment(p_f):
			parent_fids.append(p_k)
	for parent_fid in parent_fids:
		if not state.fleets.has(parent_fid):
			continue
		var pflt: Dictionary = state.fleets[parent_fid]
		var cd: float = maxf(0.0, float(pflt.get("auto_detach_cooldown", 1.5)) - dt_days)
		pflt["auto_detach_cooldown"] = cd
		if cd > 0.0:
			continue
		var did_launch: bool = _evaluate_parent_fleet(state, pflt, parent_fid, active_by_parent)
		pflt["auto_detach_cooldown"] = EVAL_LAUNCH_COOLDOWN_DAYS if did_launch else EVAL_IDLE_COOLDOWN_DAYS
