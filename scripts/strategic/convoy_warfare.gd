# Build 287: 4X Convoy Warfare, Commerce Raiding & Q-Ship Ambush Patrols.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
# Tracks active freighter lane traffic, raid & escort interception reports, Silesian/Havenite
# commerce-raider pressure, and automated Q-Ship Ambush Patrols along raided/high-value lanes.
class_name ConvoyWarfare
extends RefCounted

const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")

const MAX_REPORTS := 48
const REPORT_WINDOW_DAYS := 90.0
const QSHIP_AMBUSH_SURPRISE_BONUS := 0.25
const QSHIP_AMBUSH_BOUNTY_CR := 120.0
const RAIDER_PRESSURE_DECAY_PER_MONTH := 12.0


static func ensure_warfare(state) -> Dictionary:
	if state == null:
		return {}
	if typeof(state.convoy_warfare) != TYPE_DICTIONARY or (state.convoy_warfare as Dictionary).is_empty():
		init_warfare(state)
	var cw: Dictionary = state.convoy_warfare
	if not cw.has("reports") or typeof(cw["reports"]) != TYPE_ARRAY:
		cw["reports"] = []
	if not cw.has("stats") or typeof(cw["stats"]) != TYPE_DICTIONARY:
		cw["stats"] = {
			"raids_suffered": 0,
			"raids_inflicted": 0,
			"escort_interceptions": 0,
			"qship_ambushes": 0,
			"qship_raiders_sunk": 0,
			"safe_transits": 0,
			"cr_lost": 0.0,
			"cr_protected": 0.0,
		}
	if not cw.has("raider_pressure") or typeof(cw["raider_pressure"]) != TYPE_DICTIONARY:
		cw["raider_pressure"] = {}
	if not cw.has("lane_incidents") or typeof(cw["lane_incidents"]) != TYPE_DICTIONARY:
		cw["lane_incidents"] = {}
	return cw


static func init_warfare(state) -> void:
	if state == null:
		return
	state.convoy_warfare = {
		"reports": [],
		"stats": {
			"raids_suffered": 0,
			"raids_inflicted": 0,
			"escort_interceptions": 0,
			"qship_ambushes": 0,
			"qship_raiders_sunk": 0,
			"safe_transits": 0,
			"cr_lost": 0.0,
			"cr_protected": 0.0,
		},
		"raider_pressure": {},
		"lane_incidents": {},
	}


static func _faction_name(state, fac_id: String) -> String:
	if fac_id == "":
		return "Unknown"
	if state != null and typeof(state.FACTION_DEFS) == TYPE_DICTIONARY:
		var fdef: Dictionary = state.FACTION_DEFS.get(fac_id, {}) as Dictionary
		if not fdef.is_empty():
			return str(fdef.get("name", fac_id.capitalize()))
	return fac_id.capitalize()


static func _sys_name(state, sys_id: String) -> String:
	if state != null and state.systems.has(sys_id):
		return str((state.systems[sys_id] as Dictionary).get("name", sys_id))
	return sys_id


static func _push_report(state, entry: Dictionary) -> void:
	var cw: Dictionary = ensure_warfare(state)
	var reps: Array = cw["reports"] as Array
	reps.push_front(entry)
	while reps.size() > MAX_REPORTS:
		reps.pop_back()
	cw["reports"] = reps


static func _bump_lane_incident(cw: Dictionary, sys_id: String, field: String, delta: int = 1) -> void:
	var inc: Dictionary = cw["lane_incidents"] as Dictionary
	var rec: Dictionary = inc.get(sys_id, {"raids": 0, "interceptions": 0, "ambushes": 0, "last_day": 0}) as Dictionary
	rec[field] = int(rec.get(field, 0)) + delta
	inc[sys_id] = rec
	cw["lane_incidents"] = inc


# Record a successful merchant or colony-convoy raid by a hostile commerce raider.
static func record_raid(state, sys_id: String, victim_name: String, victim_kind: String, victim_fac: String, raider_name: String, raider_fac: String, cr_value: float) -> void:
	if state == null:
		return
	var cw: Dictionary = ensure_warfare(state)
	var st: Dictionary = cw["stats"] as Dictionary
	var pf: String = str(state.player_faction)
	var day_i: int = int(floor(float(state.day_float)))
	if victim_fac == pf:
		st["raids_suffered"] = int(st.get("raids_suffered", 0)) + 1
		st["cr_lost"] = float(st.get("cr_lost", 0.0)) + maxf(0.0, cr_value)
	elif raider_fac == pf:
		st["raids_inflicted"] = int(st.get("raids_inflicted", 0)) + 1
	var press: Dictionary = cw["raider_pressure"] as Dictionary
	if raider_fac != "" and raider_fac != pf:
		press[raider_fac] = clampf(float(press.get(raider_fac, 0.0)) + 14.0, 0.0, 100.0)
	cw["raider_pressure"] = press
	_bump_lane_incident(cw, sys_id, "raids", 1)
	var inc_rec: Dictionary = (cw["lane_incidents"] as Dictionary)[sys_id] as Dictionary
	inc_rec["last_day"] = day_i
	if victim_fac == pf or raider_fac == pf:
		var sys_n: String = _sys_name(state, sys_id)
		var r_fac_n: String = _faction_name(state, raider_fac)
		var outcome: String = "RAIDED" if victim_fac == pf else "PRIZE TAKEN"
		var summary: String = "%s (%s) intercepted %s in %s (-%d Cr trade loss)" % [raider_name, r_fac_n, victim_name, sys_n, roundi(cr_value)] if victim_fac == pf else "%s captured %s in %s (+%d Cr prize)" % [raider_name, victim_name, sys_n, roundi(cr_value)]
		_push_report(state, {
			"day": day_i,
			"date": str(state.date_string()),
			"kind": "raid_loss" if victim_fac == pf else "raid_gain",
			"outcome": outcome,
			"sys_id": sys_id,
			"sys_name": sys_n,
			"victim": victim_name,
			"victim_kind": victim_kind,
			"raider": raider_name,
			"raider_faction": raider_fac,
			"escort": "",
			"cr": roundi(cr_value),
			"summary": summary,
		})


# Record an escort or Q-Ship interception that protected a merchant/convoy from a raider in-system.
static func record_interception(state, sys_id: String, merchant_name: String, merchant_fac: String, escort_name: String, raider_name: String, raider_fac: String, is_qship: bool, cr_saved: float) -> void:
	if state == null:
		return
	var cw: Dictionary = ensure_warfare(state)
	var st: Dictionary = cw["stats"] as Dictionary
	var pf: String = str(state.player_faction)
	var day_i: int = int(floor(float(state.day_float)))
	if merchant_fac == pf:
		st["escort_interceptions"] = int(st.get("escort_interceptions", 0)) + 1
		st["cr_protected"] = float(st.get("cr_protected", 0.0)) + maxf(0.0, cr_saved)
	var press: Dictionary = cw["raider_pressure"] as Dictionary
	if raider_fac != "" and press.has(raider_fac):
		press[raider_fac] = clampf(float(press.get(raider_fac, 0.0)) - (10.0 if is_qship else 5.0), 0.0, 100.0)
	cw["raider_pressure"] = press
	_bump_lane_incident(cw, sys_id, "interceptions", 1)
	var inc_rec: Dictionary = (cw["lane_incidents"] as Dictionary)[sys_id] as Dictionary
	inc_rec["last_day"] = day_i
	if merchant_fac == pf:
		var sys_n: String = _sys_name(state, sys_id)
		var r_fac_n: String = _faction_name(state, raider_fac)
		var tag: String = "Q-SHIP SCREEN" if is_qship else "ESCORT INTERCEPT"
		var summary: String = "%s drove off %s (%s) attempting to raid %s in %s (+%d Cr saved)" % [escort_name, raider_name, r_fac_n, merchant_name, sys_n, roundi(cr_saved)]
		_push_report(state, {
			"day": day_i,
			"date": str(state.date_string()),
			"kind": "escort_intercept",
			"outcome": tag,
			"sys_id": sys_id,
			"sys_name": sys_n,
			"victim": merchant_name,
			"victim_kind": "trader",
			"raider": raider_name,
			"raider_faction": raider_fac,
			"escort": escort_name,
			"cr": roundi(cr_saved),
			"summary": summary,
		})


# Record a sprung Q-Ship Ambush battle (auto-resolved or tactical) against any commerce raider.
static func record_qship_ambush(state, sys_id: String, qship_name: String, raider_name: String, raider_fac: String, won: bool, bounty_cr: float) -> void:
	if state == null:
		return
	var cw: Dictionary = ensure_warfare(state)
	var st: Dictionary = cw["stats"] as Dictionary
	var day_i: int = int(floor(float(state.day_float)))
	st["qship_ambushes"] = int(st.get("qship_ambushes", 0)) + 1
	if won:
		st["qship_raiders_sunk"] = int(st.get("qship_raiders_sunk", 0)) + 1
	var press: Dictionary = cw["raider_pressure"] as Dictionary
	if raider_fac != "":
		press[raider_fac] = clampf(float(press.get(raider_fac, 0.0)) - (22.0 if won else 6.0), 0.0, 100.0)
	cw["raider_pressure"] = press
	_bump_lane_incident(cw, sys_id, "ambushes", 1)
	var inc_rec: Dictionary = (cw["lane_incidents"] as Dictionary)[sys_id] as Dictionary
	inc_rec["last_day"] = day_i
	var sys_n: String = _sys_name(state, sys_id)
	var r_fac_n: String = _faction_name(state, raider_fac)
	var summary: String = "%s dropped merchant disguise in %s and ambushed %s (%s) — %s%s" % [
		qship_name, sys_n, raider_name, r_fac_n,
		"RAIDER DESTROYED" if won else "RAIDER ESCAPED",
		(" (+%d Cr prize bounty)" % roundi(bounty_cr)) if (won and bounty_cr > 0.0) else "",
	]
	_push_report(state, {
		"day": day_i,
		"date": str(state.date_string()),
		"kind": "qship_ambush",
		"outcome": "Q-SHIP AMBUSH WON" if won else "Q-SHIP AMBUSH",
		"sys_id": sys_id,
		"sys_name": sys_n,
		"victim": qship_name,
		"victim_kind": "qship",
		"raider": raider_name,
		"raider_faction": raider_fac,
		"escort": qship_name,
		"cr": roundi(bounty_cr) if won else 0,
		"summary": summary,
	})


static func record_safe_transit(state, sys_id: String, sponsor_fac: String, cr_gain: float) -> void:
	if state == null or sponsor_fac != str(state.player_faction):
		return
	var cw: Dictionary = ensure_warfare(state)
	var st: Dictionary = cw["stats"] as Dictionary
	st["safe_transits"] = int(st.get("safe_transits", 0)) + 1
	st["cr_protected"] = float(st.get("cr_protected", 0.0)) + maxf(0.0, cr_gain)


# Monthly commerce-raider pressure & escalation evaluation (Silesian Confederacy, Haven, Pirates).
static func monthly_tick(state) -> void:
	if state == null:
		return
	var cw: Dictionary = ensure_warfare(state)
	var pf: String = str(state.player_faction)
	var press: Dictionary = cw["raider_pressure"] as Dictionary
	var active_raiders_by_fac: Dictionary = {}
	for fid_k in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_k]
		var ff: String = str(flt.get("faction", ""))
		if ff == pf or ff == "":
			continue
		if not state.is_hostile(pf, ff):
			continue
		if PatrolOpsType.is_raider_fleet(state, flt):
			active_raiders_by_fac[ff] = int(active_raiders_by_fac.get(ff, 0)) + 1
	# Escalate pressure from hostile commerce raiders (especially Silesian & Havenite raiders + Pirates)
	var tracked_facs: Array = ["pirates", "haven", "silesia"]
	for fk in active_raiders_by_fac.keys():
		if not tracked_facs.has(str(fk)):
			tracked_facs.append(str(fk))
	for fac_id_v in tracked_facs:
		var fac_id: String = str(fac_id_v)
		if fac_id == pf:
			continue
		var r_cnt: int = int(active_raiders_by_fac.get(fac_id, 0))
		var cur_p: float = float(press.get(fac_id, 0.0))
		if r_cnt > 0 and state.is_hostile(pf, fac_id):
			var fac_mult: float = 1.35 if (fac_id == "silesia" or fac_id == "haven" or fac_id == "pirates") else 1.0
			cur_p = clampf(cur_p + float(r_cnt) * 6.5 * fac_mult, 0.0, 100.0)
		else:
			cur_p = maxf(0.0, cur_p - RAIDER_PRESSURE_DECAY_PER_MONTH)
		if cur_p > 0.5:
			press[fac_id] = cur_p
		else:
			press.erase(fac_id)
	cw["raider_pressure"] = press


# Compute live commerce-raider threat summary across hostile factions for BuLog UI.
static func raider_pressure_summary(state) -> Dictionary:
	var cw: Dictionary = ensure_warfare(state)
	var pf: String = str(state.player_faction)
	var press: Dictionary = cw.get("raider_pressure", {}) as Dictionary
	var by_faction: Array = []
	var max_p: float = 0.0
	var total_raiders: int = 0
	var raider_counts: Dictionary = {}
	for fid_k in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_k]
		var ff: String = str(flt.get("faction", ""))
		if ff == pf or ff == "" or not state.is_hostile(pf, ff):
			continue
		if PatrolOpsType.is_raider_fleet(state, flt):
			raider_counts[ff] = int(raider_counts.get(ff, 0)) + 1
			total_raiders += 1
	var seen: Dictionary = {}
	for fk in raider_counts.keys():
		seen[str(fk)] = true
	for pk in press.keys():
		seen[str(pk)] = true
	for fk_v in seen.keys():
		var fk_s: String = str(fk_v)
		var p_val: float = float(press.get(fk_s, 0.0))
		var r_n: int = int(raider_counts.get(fk_s, 0))
		if p_val <= 0.5 and r_n <= 0:
			continue
		max_p = maxf(max_p, p_val)
		by_faction.append({
			"faction": fk_s,
			"name": _faction_name(state, fk_s),
			"pressure": roundi(p_val),
			"raiders": r_n,
			"hostile": bool(state.is_hostile(pf, fk_s)),
		})
	by_faction.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["pressure"]) > int(b["pressure"]) if int(a["pressure"]) != int(b["pressure"]) else int(a["raiders"]) > int(b["raiders"])
	)
	var threat_lbl: String = "LOW"
	if max_p >= 65.0 or total_raiders >= 5:
		threat_lbl = "SEVERE"
	elif max_p >= 35.0 or total_raiders >= 3:
		threat_lbl = "ELEVATED"
	elif max_p >= 12.0 or total_raiders >= 1:
		threat_lbl = "MODERATE"
	return {
		"threat_level": threat_lbl,
		"max_pressure": roundi(max_p),
		"total_raiders": total_raiders,
		"by_faction": by_faction,
	}


# Return active freighter lanes touching the player's empire, sorted by value & raid risk.
static func active_freighter_lanes(state) -> Array:
	if state == null or typeof(state.trade_lanes) != TYPE_DICTIONARY:
		return []
	var cw: Dictionary = ensure_warfare(state)
	var inc: Dictionary = cw.get("lane_incidents", {}) as Dictionary
	var pf: String = str(state.player_faction)
	var out: Array = []
	for k in (state.trade_lanes as Dictionary).keys():
		var rec: Dictionary = state.trade_lanes[k] as Dictionary
		var a: String = str(rec.get("a", ""))
		var b: String = str(rec.get("b", ""))
		if not state.systems.has(a) or not state.systems.has(b):
			continue
		var sa: Dictionary = state.systems[a]
		var sb: Dictionary = state.systems[b]
		var oa: String = str(sa.get("owner", ""))
		var ob: String = str(sb.get("owner", ""))
		if oa != pf and ob != pf:
			continue
		var val: float = float(rec.get("value", 0.0))
		var stg: int = TradeLanesType.stage_for_value(val)
		var sdef: Dictionary = TradeLanesType.stage_def(stg)
		var ra_d: Dictionary = inc.get(a, {}) as Dictionary
		var rb_d: Dictionary = inc.get(b, {}) as Dictionary
		var raids_n: int = int(ra_d.get("raids", 0)) + int(rb_d.get("raids", 0))
		var inter_n: int = int(ra_d.get("interceptions", 0)) + int(rb_d.get("interceptions", 0))
		var amb_n: int = int(ra_d.get("ambushes", 0)) + int(rb_d.get("ambushes", 0))
		# Count active traders, raiders, patrols, and disguised Q-Ships on this corridor
		var traders_n: int = 0
		for civ_i in (state.civilian_ships as Array):
			if typeof(civ_i) != TYPE_DICTIONARY:
				continue
			var cd: Dictionary = civ_i
			if str(cd.get("kind", "trader")) != "trader":
				continue
			var cs: String = str(cd.get("system_id", ""))
			var ct: String = str(cd.get("transit_to", ""))
			if cs == a or cs == b or ct == a or ct == b:
				traders_n += 1
		var raiders_near: int = 0
		var qships_on: int = 0
		for sid_ep in [a, b]:
			for flt_i in state.fleets_in_system(str(sid_ep)):
				var flt: Dictionary = flt_i
				var ff: String = str(flt.get("faction", ""))
				if ff == pf and state.is_qship_fleet(flt):
					qships_on += 1
				elif ff != pf and state.is_hostile(pf, ff) and PatrolOpsType.is_raider_fleet(state, flt):
					raiders_near += 1
		var patrolled: bool = PatrolOpsType.system_on_active_patrol(state, a, pf) or PatrolOpsType.system_on_active_patrol(state, b, pf)
		var risk_score: float = float(raids_n) * 18.0 + float(raiders_near) * 32.0 + float(stg) * 6.0 - (14.0 if patrolled else 0.0) - float(qships_on) * 18.0
		var risk_lbl: String = "CONTESTED" if (raiders_near > 0 or raids_n >= 2) else ("EXPOSED" if (stg >= 1 and not patrolled and qships_on == 0) else "SECURED")
		out.append({
			"key": str(k),
			"a": a,
			"b": b,
			"a_name": str(sa.get("name", a)),
			"b_name": str(sb.get("name", b)),
			"stage": stg,
			"stage_name": str(sdef["name"]),
			"stage_short": str(sdef["short"]),
			"value": val,
			"cr_mo": roundi(float(sdef["cr_per_side"])),
			"transits": int(rec.get("transits", 0)),
			"traders_n": traders_n,
			"raids": raids_n,
			"interceptions": inter_n,
			"ambushes": amb_n,
			"raiders_near": raiders_near,
			"patrolled": patrolled,
			"qships_on": qships_on,
			"risk_score": risk_score,
			"risk_label": risk_lbl,
			"wormhole": bool(rec.get("wormhole", false)),
		})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["raiders_near"]) != int(y["raiders_near"]):
			return int(x["raiders_near"]) > int(y["raiders_near"])
		if int(x["raids"]) != int(y["raids"]):
			return int(x["raids"]) > int(y["raids"])
		return float(x["value"]) > float(y["value"])
	)
	return out


# Return all player Q-Ship fleets (fleets composed of wayfarer_q Q-ships) with ambush patrol status.
static func player_qship_fleets(state) -> Array:
	var out: Array = []
	if state == null:
		return out
	var pf: String = str(state.player_faction)
	for fid_k in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_k]
		if str(flt.get("faction", "")) != pf:
			continue
		if not state.is_qship_fleet(flt):
			continue
		var p: Dictionary = PatrolOpsType.ensure_patrol(state, flt)
		var is_ambush: bool = bool(p.get("active", false)) and bool(p.get("qship_ambush", false))
		var cur_sid: String = str(flt.get("system_id", ""))
		var loc_n: String = _sys_name(state, cur_sid)
		if str(flt.get("transit_to", "")) != "":
			loc_n = "-> %s" % _sys_name(state, str(flt["transit_to"]))
		out.append({
			"fleet_id": str(fid_k),
			"name": str(flt.get("name", fid_k)),
			"ship_count": (flt.get("ships", []) as Array).size(),
			"system_id": cur_sid,
			"loc_name": loc_n,
			"disguised": bool(flt.get("qship_disguised", false)),
			"ambush_active": is_ambush,
			"patrol_summary": PatrolOpsType.patrol_status_summary(state, flt),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["name"]) < str(b["name"])
	)
	return out


# Automatically chart a 2-to-4 stop Q-Ship Ambush Patrol along the player's highest-risk / highest-value freighter lanes.
static func start_qship_ambush_patrol(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Q-Ship fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var pf: String = str(state.player_faction)
	if str(flt.get("faction", "")) != pf:
		return {"ok": false, "msg": "Only friendly Q-Ship fleets can be assigned to Ambush Patrol."}
	if not state.is_qship_fleet(flt):
		return {"ok": false, "msg": "%s is not a pure Q-Ship squadron (requires Wayfarer Q-Ships)." % str(flt.get("name", fleet_id))}
	var lanes: Array = active_freighter_lanes(state)
	var stops: Array = []
	for lane_i in lanes:
		var ld: Dictionary = lane_i
		for ep in [str(ld["a"]), str(ld["b"])]:
			if stops.size() >= 4:
				break
			if ep != "" and state.systems.has(ep) and not stops.has(ep):
				var ow: String = str((state.systems[ep] as Dictionary).get("owner", ""))
				if ow == pf or ow == "neutral" or ow == "" or not state.is_hostile(pf, ow):
					stops.append(ep)
		if stops.size() >= 4:
			break
	var cur_sid: String = str(flt.get("system_id", ""))
	if stops.size() < 2:
		if cur_sid != "" and not stops.has(cur_sid):
			stops.append(cur_sid)
		for nb_i in state.neighbors_of(cur_sid):
			var nxt: String = str((nb_i as Dictionary).get("to", ""))
			if nxt != "" and state.systems.has(nxt) and not stops.has(nxt):
				stops.append(nxt)
				if stops.size() >= 3:
					break
	if stops.size() < 2:
		return {"ok": false, "msg": "Not enough reachable freighter lane systems to chart a Q-Ship Ambush Patrol."}
	var p: Dictionary = PatrolOpsType.ensure_patrol(state, flt)
	p["waypoints"] = stops
	p["active"] = true
	p["paused"] = false
	p["pause_reason"] = ""
	p["mode"] = "loop"
	p["idx"] = 0
	p["dir"] = 1
	p["dwell_days"] = 12.0
	p["dwell_left"] = 12.0
	p["qship_ambush"] = true
	flt["patrol"] = p
	flt["qship_disguised"] = true
	PatrolOpsType.cancel_investigate(flt)
	var first_stop: String = str(stops[0])
	if str(flt.get("transit_to", "")) == "" and cur_sid != first_stop:
		state.order_fleet_move(fleet_id, first_stop, true)
	var names := PackedStringArray()
	for s_id in stops:
		names.append(_sys_name(state, str(s_id)))
	var fname: String = str(flt.get("name", fleet_id))
	var msg: String = "Q-SHIP AMBUSH PATROL: %s deployed disguised along %s to lure commerce raiders!" % [fname, " -> ".join(names)]
	state.add_log(msg, "move")
	return {"ok": true, "msg": msg, "stops": stops}


static func stop_qship_ambush_patrol(state, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	var p: Dictionary = PatrolOpsType.ensure_patrol(state, flt)
	p["qship_ambush"] = false
	flt["patrol"] = p
	var res: Dictionary = PatrolOpsType.clear_patrol(state, fleet_id)
	return {"ok": true, "msg": "%s stood down from Q-Ship Ambush Patrol." % str(flt.get("name", fleet_id)), "inner": res}


static func sanitize_dict(state, raw_dict: Variant) -> Dictionary:
	init_warfare(state)
	if typeof(raw_dict) != TYPE_DICTIONARY:
		return state.convoy_warfare
	var src: Dictionary = raw_dict as Dictionary
	var cw: Dictionary = state.convoy_warfare
	var clean_reps: Array = []
	var raw_reps: Variant = src.get("reports", [])
	if typeof(raw_reps) == TYPE_ARRAY:
		for r_i in (raw_reps as Array):
			if typeof(r_i) != TYPE_DICTIONARY:
				continue
			clean_reps.append((r_i as Dictionary).duplicate(true))
			if clean_reps.size() >= MAX_REPORTS:
				break
	cw["reports"] = clean_reps
	if typeof(src.get("stats", null)) == TYPE_DICTIONARY:
		var sst: Dictionary = src["stats"] as Dictionary
		var dst: Dictionary = cw["stats"] as Dictionary
		for sk in dst.keys():
			if sst.has(sk):
				if typeof(dst[sk]) == TYPE_FLOAT:
					dst[sk] = maxf(0.0, float(sst[sk]))
				else:
					dst[sk] = maxi(0, int(sst[sk]))
	if typeof(src.get("raider_pressure", null)) == TYPE_DICTIONARY:
		var sp: Dictionary = src["raider_pressure"] as Dictionary
		var dp: Dictionary = {}
		for pk in sp.keys():
			var pv: float = clampf(float(sp[pk]), 0.0, 100.0)
			if pv > 0.5:
				dp[str(pk)] = pv
		cw["raider_pressure"] = dp
	if typeof(src.get("lane_incidents", null)) == TYPE_DICTIONARY:
		var si: Dictionary = src["lane_incidents"] as Dictionary
		var di: Dictionary = {}
		for ik in si.keys():
			if state.systems.has(str(ik)) and typeof(si[ik]) == TYPE_DICTIONARY:
				var rec: Dictionary = si[ik] as Dictionary
				di[str(ik)] = {
					"raids": maxi(0, int(rec.get("raids", 0))),
					"interceptions": maxi(0, int(rec.get("interceptions", 0))),
					"ambushes": maxi(0, int(rec.get("ambushes", 0))),
					"last_day": maxi(0, int(rec.get("last_day", 0))),
				}
		cw["lane_incidents"] = di
	return cw
