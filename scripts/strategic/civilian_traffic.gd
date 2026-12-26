# Build 112 (Slice 4): Autonomous Civilian Traders & Frontier Prospectors.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name CivilianTraffic
extends RefCounted

const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const ConvoyWarfareType = preload("res://scripts/strategic/convoy_warfare.gd")

const TARGET_TRADER_COUNT := 7
const TARGET_PROSPECTOR_COUNT := 3
const TRADER_SPEED_MULT := 0.48
const PROSPECTOR_SPEED_MULT := 0.58
const COLONY_SPEED_MULT := 0.42
const COLONY_NAMES := [
	"CS Pioneer Spirit", "CS Frontier Ark", "CS New Horizon",
	"CS Star Settler", "CS Colony Runner", "CS Venture Dawn",
]
const SURVEY_DAYS := 24.0
const TRADER_NAMES := [
	"MV Starhauler", "MV Golden Hind", "MV Silverbird", "MV Manticore Dawn",
	"MV Silesian Venture", "MV Pegasus Belle", "MV Grayson Pride", "MV Erewhon Star",
	"MV Junction Runner", "MV Solarian Queen", "MV Basilisk Crown", "MV Alizon Trader",
]
const PROSPECTOR_NAMES := [
	"SV Horizon Seeker", "SV Frontier Probe", "SV Deep Survey",
	"SV Belt Runner", "SV Starfarer", "SV Rift Scout",
]


static func init_traffic(state) -> void:
	if typeof(state.civilian_ships) != TYPE_ARRAY:
		state.civilian_ships = []
	var traders := 0
	var prospectors := 0
	for item in (state.civilian_ships as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var kind := str((item as Dictionary).get("kind", "trader"))
		if kind == "prospector":
			prospectors += 1
		else:
			traders += 1
	var tries := 0
	while traders < TARGET_TRADER_COUNT and tries < 24:
		tries += 1
		if _spawn_trader(state):
			traders += 1
	tries = 0
	while prospectors < TARGET_PROSPECTOR_COUNT and tries < 16:
		tries += 1
		if _spawn_prospector(state):
			prospectors += 1


static func _pick_unclaimed_systems(state) -> Array:
	var out: Array = []
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == "":
			out.append(str(sid))
	return out


static func _spawn_trader(state) -> bool:
	var playable: Array = state.PLAYABLE_FACTIONS
	var sponsor := str(playable[int(state.rng.randi_range(0, playable.size() - 1))])
	# Give the player's empire slightly higher visible merchant representation
	if float(state.rng.randf()) < 0.42:
		sponsor = str(state.player_faction)
	var home_cands: Array = []
	var dst_cands: Array = []
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var ow := str(s.get("owner", ""))
		if ow == sponsor:
			home_cands.append(str(sid))
		elif ow == "neutral" or (ow != "" and not state.is_hostile(sponsor, ow)):
			dst_cands.append(str(sid))
	if home_cands.is_empty():
		return false
	if dst_cands.is_empty():
		dst_cands = home_cands.duplicate()
	var origin := str(home_cands[int(state.rng.randi_range(0, home_cands.size() - 1))])
	var dest := str(dst_cands[int(state.rng.randi_range(0, dst_cands.size() - 1))])
	if dest == origin and dst_cands.size() > 1:
		dest = str(dst_cands[(dst_cands.find(origin) + 1) % dst_cands.size()])
	if dest == origin:
		return false
	var path: Array = state.shortest_path(origin, dest, "")
	if path.is_empty():
		return false
	var cid_num := int(state.next_civ_id)
	state.next_civ_id = cid_num + 1
	var ship_class := "pegasus" if (cid_num % 3 == 0) else "starhauler"
	var base_n := str(TRADER_NAMES[cid_num % TRADER_NAMES.size()])
	var origin_pos := Vector2((state.systems[origin] as Dictionary)["pos"])
	var trade_val := int(state.rng.randi_range(20, 44))
	if bool((state.systems[origin] as Dictionary).get("wormhole_hub", false)) or bool((state.systems[dest] as Dictionary).get("wormhole_hub", false)):
		trade_val += 12
	var rec := {
		"id": "civ_%d" % cid_num,
		"kind": "trader",
		"name": "%s #%d" % [base_n, cid_num],
		"class_id": ship_class,
		"faction": sponsor,
		"system_id": origin,
		"home_sys_id": origin,
		"dest_sys_id": dest,
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": origin_pos,
		"trade_cr": trade_val,
		"survey_days": 0.0,
		"wait_days": float(state.rng.randf_range(0.5, 4.0)),
	}
	_begin_civ_leg(state, rec, TRADER_SPEED_MULT)
	(state.civilian_ships as Array).append(rec)
	return true


static func _spawn_prospector(state) -> bool:
	var unclaimed := _pick_unclaimed_systems(state)
	if unclaimed.is_empty():
		return false
	var home_cands: Array = []
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == str(state.player_faction) or str(s.get("owner", "")) == "neutral":
			home_cands.append(str(sid))
	if home_cands.is_empty():
		return false
	var origin := str(home_cands[int(state.rng.randi_range(0, home_cands.size() - 1))])
	var target := _pick_best_survey_target(state, unclaimed)
	var path: Array = state.shortest_path(origin, target, "")
	if path.is_empty():
		return false
	var cid_num := int(state.next_civ_id)
	state.next_civ_id = cid_num + 1
	var base_n := str(PROSPECTOR_NAMES[cid_num % PROSPECTOR_NAMES.size()])
	var origin_pos := Vector2((state.systems[origin] as Dictionary)["pos"])
	var rec := {
		"id": "civ_%d" % cid_num,
		"kind": "prospector",
		"name": "%s #%d" % [base_n, cid_num],
		"class_id": "pegasus",
		"faction": "neutral",
		"system_id": origin,
		"home_sys_id": origin,
		"dest_sys_id": target,
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": origin_pos,
		"trade_cr": 0,
		"survey_days": 0.0,
		"wait_days": float(state.rng.randf_range(0.5, 3.0)),
	}
	_begin_civ_leg(state, rec, PROSPECTOR_SPEED_MULT)
	(state.civilian_ships as Array).append(rec)
	return true


static func _pick_best_survey_target(state, unclaimed: Array) -> String:
	var unsurveyed: Array = []
	for sid in unclaimed:
		var s: Dictionary = state.systems[str(sid)]
		if not bool(s.get("surveyed", false)):
			unsurveyed.append(str(sid))
	var pool: Array = unsurveyed if not unsurveyed.is_empty() else unclaimed
	return str(pool[int(state.rng.randi_range(0, pool.size() - 1))])


static func _begin_civ_leg(state, rec: Dictionary, speed_mult: float) -> void:
	var route: Array = rec.get("route", [])
	if route.is_empty():
		return
	var from_s := str(rec.get("system_id", ""))
	var next_s := str(route.pop_front())
	if not state.systems.has(from_s) or not state.systems.has(next_s):
		rec["route"] = []
		return
	var leg: Dictionary = state.leg_travel_days(from_s, next_s, "")
	if float(leg["days"]) == INF:
		rec["route"] = []
		return
	rec["transit_from"] = from_s
	rec["transit_to"] = next_s
	rec["transit_wormhole"] = bool(leg["wormhole"])
	rec["transit_progress"] = 0.0
	var base_days := float(leg["days"])
	rec["transit_days"] = maxf(3.5, base_days + 3.2) if bool(leg["wormhole"]) else maxf(3.0, base_days / maxf(0.35, speed_mult))


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	if typeof(state.civilian_ships) != TYPE_ARRAY:
		state.civilian_ships = []
	var survivors: Array = []
	for item in (state.civilian_ships as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var rec: Dictionary = item
		var kind := str(rec.get("kind", "trader"))
		var spd := PROSPECTOR_SPEED_MULT if kind == "prospector" else (COLONY_SPEED_MULT if kind == "colony" else TRADER_SPEED_MULT)
		var destroyed := false
		if str(rec.get("transit_to", "")) != "":
			rec["transit_progress"] = float(rec.get("transit_progress", 0.0)) + dt_days
			var frac := clampf(float(rec["transit_progress"]) / maxf(0.05, float(rec.get("transit_days", 1.0))), 0.0, 1.0)
			var p0 := Vector2((state.systems[str(rec["transit_from"])] as Dictionary)["pos"])
			var p1 := Vector2((state.systems[str(rec["transit_to"])] as Dictionary)["pos"])
			rec["world_pos"] = p0.lerp(p1, frac)
			if frac >= 1.0:
				var from_s := str(rec["transit_from"])
				var arr_id := str(rec["transit_to"])
				var was_wh := bool(rec.get("transit_wormhole", false))
				rec["system_id"] = arr_id
				rec["transit_from"] = ""
				rec["transit_to"] = ""
				rec["transit_progress"] = 0.0
				rec["transit_days"] = 0.0
				rec["world_pos"] = p1
				if _check_raided_in_system(state, rec, arr_id):
					destroyed = true
				else:
					if kind == "trader" or kind == "colony":
						TradeLanesType.record_trader_transit(state, from_s, arr_id, was_wh)
					if not (rec.get("route", []) as Array).is_empty():
						_begin_civ_leg(state, rec, spd)
					elif kind == "colony":
						_complete_colony_delivery(state, rec, arr_id)
						destroyed = true
					elif kind == "trader":
						_complete_trade_run(state, rec, arr_id)
					else:
						var arr_sys: Dictionary = state.systems.get(arr_id, {})
						var needs_survey := (str(arr_sys.get("owner", "")) == "") or (bool(arr_sys.get("pirate_den", false)) and bool(arr_sys.get("pirate_base_alive", true)) and not bool(arr_sys.get("den_discovered", false)))
						if needs_survey:
							rec["survey_days"] = SURVEY_DAYS
						else:
							rec["survey_days"] = 0.0
							rec["wait_days"] = float(state.rng.randf_range(3.0, 6.0))
		else:
			var cur_id := str(rec.get("system_id", ""))
			if _check_raided_in_system(state, rec, cur_id):
				destroyed = true
			elif kind == "prospector" and float(rec.get("survey_days", 0.0)) > 0.0:
				rec["survey_days"] = float(rec["survey_days"]) - dt_days
				if float(rec["survey_days"]) <= 0.0:
					rec["survey_days"] = 0.0
					_complete_frontier_survey(state, rec, cur_id)
					_assign_next_prospector_target(state, rec)
			else:
				rec["wait_days"] = float(rec.get("wait_days", 0.0)) - dt_days
				if float(rec["wait_days"]) <= 0.0:
					if kind == "trader":
						_assign_next_trade_route(state, rec)
					elif kind == "colony":
						var claim_tgt: String = str(rec.get("claim_target_sys", ""))
						if cur_id == claim_tgt:
							_complete_colony_delivery(state, rec, cur_id)
							destroyed = true
						else:
							var repath: Array = state.shortest_path(cur_id, claim_tgt, str(rec.get("faction", "")))
							if not repath.is_empty():
								rec["route"] = repath
								_begin_civ_leg(state, rec, spd)
							else:
								destroyed = true
					else:
						_assign_next_prospector_target(state, rec)
		if not destroyed:
			survivors.append(rec)
	state.civilian_ships = survivors


static func _check_raided_in_system(state, rec: Dictionary, sys_id: String) -> bool:
	var kind := str(rec.get("kind", "trader"))
	var sponsor := str(rec.get("faction", ""))
	var orbiting: Array = state.fleets_in_system(sys_id)
	if orbiting.is_empty():
		return false
	var has_protector := false
	var protector_flt: Dictionary = {}
	var raider_flt: Dictionary = {}
	for flt_item in orbiting:
		var flt: Dictionary = flt_item
		var ff := str(flt.get("faction", ""))
		if ff == sponsor or (kind == "prospector" and sponsor == "neutral" and ff != "pirates"):
			has_protector = true
			if protector_flt.is_empty() or (bool(flt.get("qship_disguised", false)) and state.is_qship_fleet(flt)):
				protector_flt = flt
		elif state.is_hostile(sponsor, ff):
			raider_flt = flt
	if has_protector and not raider_flt.is_empty() and kind == "trader":
		var is_q_esc: bool = bool(protector_flt.get("qship_disguised", false)) and state.is_qship_fleet(protector_flt)
		ConvoyWarfareType.record_interception(state, sys_id, str(rec.get("name", "Merchant")), sponsor, str(protector_flt.get("name", "Escort")), str(raider_flt.get("name", "Raider")), str(raider_flt.get("faction", "pirates")), is_q_esc, float(rec.get("trade_cr", 24)))
	if has_protector or raider_flt.is_empty():
		return false
	# Raider intercepts unprotected merchant or prospector!
	var sys_name := str((state.systems[sys_id] as Dictionary).get("name", sys_id))
	var r_fac := str(raider_flt.get("faction", "pirates"))
	if r_fac == "pirates":
		raider_flt["raider_fading"] = true
	if kind == "prospector":
		state.add_log("[MISSING PROSPECTOR] %s last seen at %s on %s — contact lost after hostile threat!" % [
			str(rec.get("name", "SV Prospector")), sys_name, str(state.date_string())], "alert")
	elif kind == "colony":
		var tgt_claim: String = str(rec.get("claim_target_sys", ""))
		if tgt_claim != "" and state.claim_projects.has(tgt_claim):
			var cp: Dictionary = state.claim_projects[tgt_claim]
			cp["days_done"] = maxf(0.0, float(cp.get("days_done", 0.0)) - 18.0)
			cp["convoys_lost"] = int(cp.get("convoys_lost", 0)) + 1
		if r_fac == "pirates":
			PirateOpsType.record_pirate_booty(state, "spares", 45, "Plundered from colony convoy %s" % str(rec.get("name", "Colony Ship")))
			PirateOpsType.record_pirate_booty(state, "missiles", 60, "Plundered from colony convoy %s" % str(rec.get("name", "Colony Ship")))
		if sponsor == str(state.player_faction):
			var emp_c: Dictionary = state.empires[sponsor]
			emp_c["approval"] = clampf(float(emp_c["approval"]) - 2.0, 5.0, 100.0)
			state.add_log("COLONY CONVOY RAIDED: %s intercepted by %s in %s! Claim project delayed -18d (-2%% Gov Approval)." % [
				str(rec["name"]), str(raider_flt["name"]), sys_name], "alert")
		elif r_fac == str(state.player_faction):
			var p_emp_c: Dictionary = state.empires[r_fac]
			p_emp_c["treasury"] = float(p_emp_c["treasury"]) + 85.0
			p_emp_c["spares"] = int(p_emp_c["spares"]) + 25
			state.add_log("COMMERCE RAIDING: %s captured enemy colony convoy %s in %s (+85 Cr, +25 Spares, delayed enemy claim)!" % [
				str(raider_flt["name"]), str(rec["name"]), sys_name], "econ")
		ConvoyWarfareType.record_raid(state, sys_id, str(rec.get("name", "Colony Convoy")), "colony", sponsor, str(raider_flt.get("name", "Raider")), r_fac, 65.0)
		TradeLanesType.on_system_raided(state, sys_id)
	elif sponsor == str(state.player_faction):
		var emp: Dictionary = state.empires[sponsor]
		emp["approval"] = clampf(float(emp["approval"]) - 1.5, 5.0, 100.0)
		state.add_log("PIRACY / RAIDER ALERT: %s (Civilian Trader) raided by %s in %s! (-1.5%% Gov Approval)" % [
			str(rec["name"]), str(raider_flt["name"]), sys_name], "alert")
	elif r_fac == str(state.player_faction) and kind == "trader":
		var prize := maxi(15, roundi(float(rec.get("trade_cr", 24)) * 0.75))
		var p_emp: Dictionary = state.empires[r_fac]
		p_emp["treasury"] = float(p_emp["treasury"]) + float(prize)
		state.add_log("COMMERCE RAIDING: %s captured enemy merchant %s in %s (+%d Cr prize)." % [
			str(raider_flt["name"]), str(rec["name"]), sys_name, prize], "econ")
		OniSystemType.notify_trojan_capture(state, sponsor)
	if kind == "trader":
		ConvoyWarfareType.record_raid(state, sys_id, str(rec.get("name", "Merchant")), "trader", sponsor, str(raider_flt.get("name", "Raider")), r_fac, float(rec.get("trade_cr", 24)))
		TradeLanesType.on_system_raided(state, sys_id)
	return true


static func spawn_colony_convoy(state, faction_id: String, origin_sys_id: String, target_sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(origin_sys_id) or not state.systems.has(target_sys_id):
		return {}
	var path: Array = state.shortest_path(origin_sys_id, target_sys_id, faction_id)
	if path.is_empty():
		return {}
	var cid: int = int(state.next_civ_id)
	state.next_civ_id = cid + 1
	var nm: String = str(COLONY_NAMES[cid % COLONY_NAMES.size()])
	var start_pos: Vector2 = Vector2((state.systems[origin_sys_id] as Dictionary)["pos"])
	var rec: Dictionary = {
		"id": "civ_%d" % cid,
		"name": nm,
		"kind": "colony",
		"faction": faction_id,
		"system_id": origin_sys_id,
		"home_sys_id": origin_sys_id,
		"claim_target_sys": target_sys_id,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"route": path,
		"world_pos": start_pos,
		"trade_cr": 65,
		"wait_days": 0.0,
		"survey_days": 0.0,
	}
	_begin_civ_leg(state, rec, COLONY_SPEED_MULT)
	(state.civilian_ships as Array).append(rec)
	return rec


static func _complete_colony_delivery(state, rec: Dictionary, arr_id: String) -> void:
	if not state.claim_projects.has(arr_id):
		return
	var cp: Dictionary = state.claim_projects[arr_id]
	cp["days_done"] = float(cp.get("days_done", 0.0)) + 24.0
	cp["convoys_delivered"] = int(cp.get("convoys_delivered", 0)) + 1
	if str(rec.get("faction", "")) == str(state.player_faction):
		var sys_n: String = str((state.systems.get(arr_id, {}) as Dictionary).get("name", arr_id))
		state.add_log("COLONY CONVOY DELIVERED: %s reached %s Claim Station (+24d construction progress!)." % [str(rec["name"]), sys_n], "econ")


static func _complete_trade_run(state, rec: Dictionary, arr_id: String) -> void:
	var sponsor := str(rec.get("faction", ""))
	var dest_owner := str((state.systems.get(arr_id, {}) as Dictionary).get("owner", ""))
	if dest_owner != "" and state.is_hostile(sponsor, dest_owner):
		rec["wait_days"] = 0.0
		_assign_next_trade_route(state, rec)
		return
	if state.empires.has(sponsor):
		var emp: Dictionary = state.empires[sponsor]
		var fdef: Dictionary = state.FACTION_DEFS.get(sponsor, state.FACTION_DEFS["neutral"])
		var lane_b := TradeLanesType.system_trade_bonus(state, arr_id, sponsor)
		var lane_mult := 1.0 + float(lane_b.get("customs_bonus", 0.0))
		var cr_gain := roundi(float(rec.get("trade_cr", 24)) * float(fdef.get("trade_mult", 1.0)) * lane_mult)
		emp["treasury"] = float(emp["treasury"]) + float(cr_gain)
		ConvoyWarfareType.record_safe_transit(state, arr_id, sponsor, float(cr_gain))
		if sponsor == str(state.player_faction):
			var sys_name := str((state.systems[arr_id] as Dictionary).get("name", arr_id))
			state.add_log("Trade Arrival: %s docked at %s (+%d Cr customs & trade)." % [str(rec["name"]), sys_name, cr_gain], "econ")
	rec["wait_days"] = float(state.rng.randf_range(3.0, 7.0))


static func _assign_next_trade_route(state, rec: Dictionary) -> void:
	var cur := str(rec.get("system_id", ""))
	var sponsor := str(rec.get("faction", ""))
	var home_s := str(rec.get("home_sys_id", cur))
	var home_owner := str((state.systems.get(home_s, {}) as Dictionary).get("owner", ""))
	var next_dest := home_s
	if cur == home_s or not state.systems.has(home_s) or (home_owner != "" and state.is_hostile(sponsor, home_owner)):
		var cands: Array = []
		for sid in state.systems.keys():
			var s: Dictionary = state.systems[sid]
			var ow := str(s.get("owner", ""))
			if str(sid) != cur and ow != "" and not state.is_hostile(sponsor, ow):
				cands.append(str(sid))
		if cands.is_empty():
			rec["wait_days"] = 8.0
			return
		next_dest = str(cands[int(state.rng.randi_range(0, cands.size() - 1))])
	var path: Array = state.shortest_path(cur, next_dest, "")
	if path.is_empty():
		rec["wait_days"] = 8.0
		return
	rec["dest_sys_id"] = next_dest
	rec["route"] = path
	_begin_civ_leg(state, rec, TRADER_SPEED_MULT)


static func _complete_frontier_survey(state, rec: Dictionary, sys_id: String) -> void:
	if not state.systems.has(sys_id):
		return
	var sys: Dictionary = state.systems[sys_id]
	var sys_name := str(sys.get("name", sys_id))
	# Unmask hidden Pirate Base ONLY if nav-logs were captured from a pirate ship!
	if bool(sys.get("pirate_den", false)) and bool(sys.get("pirate_base_alive", true)) and not bool(sys.get("den_discovered", false)):
		if PirateOpsType.can_unmask_den(state, sys_id):
			PirateOpsType.mark_candidate_searched(state, sys_id)
			sys["surveyed"] = true
			return
		else:
			state.add_log("PROSPECTOR REPORT: %s noted shadowy pirate transponders near %s — capture a pirate ship to triangulate their hidden den." % [str(rec["name"]), sys_name], "intel")
	if not bool(sys.get("surveyed", false)) and str(sys.get("owner", "")) == "":
		sys["surveyed"] = true
		if float(state.rng.randf()) < 0.55:
			var bonus_spr := int(state.rng.randi_range(12, 20))
			sys["spares_prod"] = int(sys.get("spares_prod", 15)) + bonus_spr
			state.add_log("FRONTIER SURVEY: %s found rich asteroid ore veins in %s (+%d Spares/mo once claimed)." % [str(rec["name"]), sys_name, bonus_spr], "econ")
		else:
			var bonus_econ := int(state.rng.randi_range(16, 26))
			sys["econ"] = int(sys.get("econ", 40)) + bonus_econ
			state.add_log("FRONTIER SURVEY: %s charted prime hyper-trade relays in %s (+%d Econ once claimed)." % [str(rec["name"]), sys_name, bonus_econ], "econ")


static func _assign_next_prospector_target(state, rec: Dictionary) -> void:
	var cur := str(rec.get("system_id", ""))
	var unclaimed := _pick_unclaimed_systems(state)
	var pool: Array = []
	for sid in unclaimed:
		if str(sid) != cur:
			pool.append(str(sid))
	if pool.is_empty():
		# All frontier claimed — patrol neutral border worlds
		for sid in state.systems.keys():
			if str(sid) != cur and str((state.systems[sid] as Dictionary).get("owner", "")) == "neutral":
				pool.append(str(sid))
	if pool.is_empty():
		rec["wait_days"] = 12.0
		return
	var target := _pick_best_survey_target(state, pool)
	var path: Array = state.shortest_path(cur, target, "")
	if path.is_empty():
		rec["wait_days"] = 10.0
		return
	rec["dest_sys_id"] = target
	rec["route"] = path
	_begin_civ_leg(state, rec, PROSPECTOR_SPEED_MULT)


static func monthly_replenish(state) -> void:
	init_traffic(state)


static func sanitize_list(state, raw_list: Array) -> Array:
	var out: Array = []
	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = (item as Dictionary).duplicate(true)
		var sid := str(d.get("system_id", ""))
		if not state.systems.has(sid):
			continue
		var wp_raw = d.get("world_pos", null)
		if typeof(wp_raw) == TYPE_DICTIONARY:
			var wpd: Dictionary = wp_raw
			d["world_pos"] = Vector2(float(wpd.get("x", 0.0)), float(wpd.get("y", 0.0)))
		elif typeof(wp_raw) != TYPE_VECTOR2:
			d["world_pos"] = Vector2((state.systems[sid] as Dictionary)["pos"])
		var t_from := str(d.get("transit_from", ""))
		var t_to := str(d.get("transit_to", ""))
		if t_to != "" and (not state.systems.has(t_to) or not state.systems.has(t_from)):
			d["transit_from"] = ""
			d["transit_to"] = ""
			d["transit_progress"] = 0.0
			d["transit_days"] = 0.0
			d["world_pos"] = Vector2((state.systems[sid] as Dictionary)["pos"])
		else:
			d["transit_progress"] = maxf(0.0, float(d.get("transit_progress", 0.0)))
			d["transit_days"] = maxf(0.0, float(d.get("transit_days", 0.0)))
		var clean_route: Array = []
		if d.has("route") and typeof(d["route"]) == TYPE_ARRAY:
			for hop in (d["route"] as Array):
				var hs := str(hop)
				if state.systems.has(hs):
					clean_route.append(hs)
		d["route"] = clean_route
		if not state.systems.has(str(d.get("home_sys_id", ""))):
			d["home_sys_id"] = sid
		if not state.systems.has(str(d.get("dest_sys_id", ""))):
			d["dest_sys_id"] = sid
		d["survey_days"] = clampf(float(d.get("survey_days", 0.0)), 0.0, 60.0)
		d["wait_days"] = clampf(float(d.get("wait_days", 0.0)), 0.0, 60.0)
		d["trade_cr"] = clampi(int(d.get("trade_cr", 24)), 0, 200)
		out.append(d)
	return out
