# Build 136: Smarter Pirates, Officer Ransoms, ONI Rescue Ops & Escalating Black Market.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name PirateOps
extends RefCounted

const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")

const MAX_ESCALATION := 100.0
const RANSOM_DURATION_DAYS := 60.0
const RESCUE_OP_DAYS := 14.0
const RESCUE_OP_COST_CR := 90
const BM_LOT_EXPIRY_DAYS := 90.0
const MAX_BM_LOTS := 12
const INTERROGATE_COST_CR := 75

const TIER_DEFS := [
	{
		"tier": 0,
		"min_score": 0.0,
		"name": "Ragtag Corsairs",
		"hulls": ["gryf", "cheslav"],
		"crew_grade": "regular",
		"ext_share": 0.0,
		"ew_share": 0.0,
		"stealth_share": 0.0,
	},
	{
		"tier": 1,
		"min_score": 20.0,
		"name": "Funded Privateers",
		"hulls": ["liberator", "gryf", "cheslav"],
		"crew_grade": "regular",
		"ext_share": 0.16,
		"ew_share": 0.08,
		"stealth_share": 0.0,
	},
	{
		"tier": 2,
		"min_score": 45.0,
		"name": "Syndicate Heavy Raiders",
		"hulls": ["telmach", "wroclaw", "liberator", "gryf"],
		"crew_grade": "veteran",
		"ext_share": 0.28,
		"ew_share": 0.14,
		"stealth_share": 0.08,
	},
	{
		"tier": 3,
		"min_score": 75.0,
		"name": "Silesian Dreadnought Cartel",
		"hulls": ["jarmon", "telmach", "wroclaw", "liberator"],
		"crew_grade": "crack",
		"ext_share": 0.36,
		"ew_share": 0.18,
		"stealth_share": 0.14,
	},
]


static func ensure_state(state) -> Dictionary:
	if state == null:
		return {}
	if typeof(state.pirate_ops) != TYPE_DICTIONARY:
		state.pirate_ops = {}
	var po: Dictionary = state.pirate_ops
	if not po.has("ransoms") or typeof(po["ransoms"]) != TYPE_ARRAY:
		po["ransoms"] = []
	if not po.has("black_market") or typeof(po["black_market"]) != TYPE_ARRAY:
		po["black_market"] = []
	if not po.has("escalation_score"):
		po["escalation_score"] = 0.0
	if not po.has("escalation_tier"):
		po["escalation_tier"] = tier_for_score(float(po["escalation_score"]))
	if not po.has("next_ransom_id"):
		po["next_ransom_id"] = 1
	if not po.has("next_bm_id"):
		po["next_bm_id"] = 1
	if not po.has("total_bm_spent"):
		po["total_bm_spent"] = 0
	if not po.has("total_ransoms_paid"):
		po["total_ransoms_paid"] = 0
	if not po.has("rescues_succeeded"):
		po["rescues_succeeded"] = 0
	if not po.has("rescues_failed"):
		po["rescues_failed"] = 0
	if not po.has("pirate_ships_captured"):
		po["pirate_ships_captured"] = 0
	if not po.has("trade_wealth_score"):
		po["trade_wealth_score"] = 0.0
	if not po.has("target_fleet_cap"):
		po["target_fleet_cap"] = 1
	if not po.has("den_hunts") or typeof(po["den_hunts"]) != TYPE_DICTIONARY:
		po["den_hunts"] = {}
	return po


static func init_pirate_ops(state) -> void:
	var po: Dictionary = ensure_state(state)
	po["escalation_tier"] = tier_for_score(float(po.get("escalation_score", 0.0)))


static func tier_for_score(score: float) -> int:
	var s: float = clampf(score, 0.0, MAX_ESCALATION)
	var out: int = 0
	for i in range(TIER_DEFS.size()):
		var td: Dictionary = TIER_DEFS[i]
		if s >= float(td["min_score"]):
			out = int(td["tier"])
	return out


static func tier_def(tier: int) -> Dictionary:
	var idx: int = clampi(tier, 0, TIER_DEFS.size() - 1)
	return TIER_DEFS[idx]


static func current_tier_info(state) -> Dictionary:
	var po: Dictionary = ensure_state(state)
	var score: float = clampf(float(po.get("escalation_score", 0.0)), 0.0, MAX_ESCALATION)
	var t: int = tier_for_score(score)
	po["escalation_tier"] = t
	var td: Dictionary = (tier_def(t)).duplicate(true)
	td["score"] = score
	return td


static func add_escalation(state, delta: float, reason_note: String = "") -> void:
	var po: Dictionary = ensure_state(state)
	var old_score: float = float(po.get("escalation_score", 0.0))
	var old_tier: int = tier_for_score(old_score)
	var new_score: float = clampf(old_score + delta, 0.0, MAX_ESCALATION)
	var new_tier: int = tier_for_score(new_score)
	po["escalation_score"] = new_score
	po["escalation_tier"] = new_tier
	if new_tier > old_tier:
		var td: Dictionary = tier_def(new_tier)
		var suffix: String = (" (%s)" % reason_note) if reason_note != "" else ""
		state.add_log("ONI PIRATE ESCALATION [Tier %d — %s]: Syndicate wealth has upgraded pirate hulls, missiles, and crews%s!" % [
			new_tier, str(td["name"]), suffix], "alert")


static func spawn_tier_hulls(state) -> Array:
	var info: Dictionary = current_tier_info(state)
	var hulls: Array = (info.get("hulls", ["gryf", "cheslav"]) as Array).duplicate()
	return hulls


# --- Build 333: Galactic Trade-Wealth Index & Dynamic Pirate Escalation ---
static func galactic_trade_wealth_index(state) -> Dictionary:
	if state == null:
		return {"wealth_score": 0.0, "active_lanes": 0, "rich_lanes": 0}
	var raw_w: float = 0.0
	var active_n: int = 0
	var rich_n: int = 0
	var lanes_v: Variant = state.get("trade_lanes")
	if lanes_v is Dictionary:
		for lane_raw in (lanes_v as Dictionary).values():
			if typeof(lane_raw) != TYPE_DICTIONARY:
				continue
			var ld: Dictionary = lane_raw as Dictionary
			var stg: int = TradeLanesType.stage_for_value(float(ld.get("value", 0.0)))
			if stg >= 1:
				active_n += 1
			if stg >= 2:
				rich_n += 1
			match stg:
				1:
					raw_w += 2.5
				2:
					raw_w += 7.0
				3:
					raw_w += 13.0
				4:
					raw_w += 20.0
	return {
		"wealth_score": clampf(raw_w, 0.0, 100.0),
		"active_lanes": active_n,
		"rich_lanes": rich_n,
	}


static func target_pirate_fleet_cap(state, alive_dens: int) -> int:
	if alive_dens <= 0:
		return 0
	var w: float = float(galactic_trade_wealth_index(state)["wealth_score"])
	if w < 18.0:
		return 1
	if w < 42.0:
		return mini(2, alive_dens + 1)
	if w < 70.0:
		return mini(3, alive_dens * 2)
	return mini(5, alive_dens * 2 + 1)


static func pirate_spawn_interval(state) -> float:
	var w: float = float(galactic_trade_wealth_index(state)["wealth_score"])
	var t: float = clampf((w - 15.0) / 65.0, 0.0, 1.0)
	return lerpf(125.0, 55.0, t)


static func monthly_tick(state) -> void:
	if state == null:
		return
	var po: Dictionary = ensure_state(state)
	var alive_dens: int = 0
	for d_sid in state.systems.keys():
		if bool((state.systems[d_sid] as Dictionary).get("pirate_base_alive", false)):
			alive_dens += 1
	var tw: Dictionary = galactic_trade_wealth_index(state)
	var w_score: float = float(tw["wealth_score"])
	po["trade_wealth_score"] = w_score
	po["target_fleet_cap"] = target_pirate_fleet_cap(state, alive_dens)
	if alive_dens > 0 and w_score >= 15.0:
		var delta: float = clampf((w_score - 10.0) * 0.022 * float(maxi(1, alive_dens)), 0.35, 2.2)
		add_escalation(state, delta, "booming trade lanes")


# --- Build 333: Capture-for-Intel Pirate Den Hunt ---
static func has_undiscovered_den(state) -> bool:
	if state == null:
		return false
	for sid in state.systems.keys():
		var sd: Dictionary = state.systems[sid] as Dictionary
		if bool(sd.get("pirate_den", false)) and bool(sd.get("pirate_base_alive", false)) and not bool(sd.get("den_discovered", false)):
			return true
	return false


static func can_unmask_den(state, sys_id: String) -> bool:
	if state == null or sys_id == "":
		return false
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	if not hunts.has(sys_id):
		return false
	var h: Dictionary = hunts[sys_id] as Dictionary
	if bool(h.get("unmasked", false)):
		return true
	if int(h.get("stage", 0)) < 1:
		return false
	var cands: Array = h.get("candidates", []) as Array
	return cands.has(sys_id)


static func is_hunt_candidate(state, sys_id: String) -> bool:
	if state == null or sys_id == "":
		return false
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	for h_raw in hunts.values():
		if typeof(h_raw) != TYPE_DICTIONARY:
			continue
		var h: Dictionary = h_raw as Dictionary
		if bool(h.get("unmasked", false)) or int(h.get("stage", 0)) < 1:
			continue
		var den_id: String = str(h.get("den_sys_id", ""))
		if not state.systems.has(den_id) or not bool((state.systems[den_id] as Dictionary).get("pirate_base_alive", false)):
			continue
		var cands: Array = h.get("candidates", []) as Array
		if cands.has(sys_id):
			return true
	return false


static func active_den_hunts(state) -> Array:
	var out: Array = []
	if state == null:
		return out
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	for den_id_raw in hunts.keys():
		var den_id: String = str(den_id_raw)
		if not state.systems.has(den_id):
			continue
		var sd: Dictionary = state.systems[den_id] as Dictionary
		if not bool(sd.get("pirate_base_alive", false)):
			continue
		var h: Dictionary = hunts[den_id] as Dictionary
		out.append(h)
	return out


static func _candidate_names(state, cand_ids: Array) -> String:
	var names := PackedStringArray()
	for cid_raw in cand_ids:
		var cid: String = str(cid_raw)
		if state.systems.has(cid):
			names.append(str((state.systems[cid] as Dictionary).get("name", cid)))
		else:
			names.append(cid)
	return ", ".join(names)


static func _pick_decoy_candidates(state, den_sys_id: String, count: int) -> Array:
	var den_pos: Vector2 = Vector2((state.systems[den_sys_id] as Dictionary).get("pos", Vector2.ZERO)) if state.systems.has(den_sys_id) else Vector2.ZERO
	var scored: Array = []
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		if sid == den_sys_id:
			continue
		var sd: Dictionary = state.systems[sid] as Dictionary
		if bool(sd.get("pirate_base_alive", false)):
			continue
		var ow: String = str(sd.get("owner", ""))
		var terr: String = str(sd.get("terrain", "open"))
		var dist: float = Vector2(sd.get("pos", Vector2.ZERO)).distance_to(den_pos)
		var score: float = -dist * 0.15
		if ow == "":
			score += 60.0
		elif ow == "neutral":
			score += 20.0
		else:
			continue
		if terr == "nebula" or terr == "asteroid":
			score += 25.0
		scored.append({"sid": sid, "score": score})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var out: Array = []
	for i in range(mini(count, scored.size())):
		out.append(str((scored[i] as Dictionary)["sid"]))
	# Fallback to any non-den system if galaxy has very few unclaimed worlds
	if out.size() < count:
		for sid_raw2 in state.systems.keys():
			var sid2: String = str(sid_raw2)
			if sid2 == den_sys_id or out.has(sid2):
				continue
			if not bool((state.systems[sid2] as Dictionary).get("pirate_base_alive", false)):
				out.append(sid2)
				if out.size() >= count:
					break
	return out


static func _eliminate_one_decoy(state, h: Dictionary) -> String:
	var den_id: String = str(h.get("den_sys_id", ""))
	var cands: Array = h.get("candidates", []) as Array
	var searched: Array = h.get("searched", []) as Array
	for i in range(cands.size() - 1, -1, -1):
		var cid: String = str(cands[i])
		if cid != den_id:
			cands.remove_at(i)
			if not searched.has(cid):
				searched.append(cid)
			h["candidates"] = cands
			h["searched"] = searched
			return cid
	return ""


static func on_pirate_ship_captured(state, ship_name: String, battle_sys_id: String) -> String:
	if state == null:
		return ""
	var po: Dictionary = ensure_state(state)
	po["pirate_ships_captured"] = int(po.get("pirate_ships_captured", 0)) + 1
	var hunts: Dictionary = po["den_hunts"] as Dictionary

	# 1. Advance an existing active non-unmasked hunt first
	for den_id_raw in hunts.keys():
		var den_id: String = str(den_id_raw)
		if not state.systems.has(den_id):
			continue
		var dsys: Dictionary = state.systems[den_id] as Dictionary
		if not bool(dsys.get("pirate_base_alive", false)) or bool(dsys.get("den_discovered", false)):
			continue
		var h: Dictionary = hunts[den_id] as Dictionary
		if int(h.get("stage", 0)) >= 1 and not bool(h.get("unmasked", false)):
			var cands: Array = h.get("candidates", []) as Array
			h["clues"] = int(h.get("clues", 1)) + 1
			if cands.size() > 1:
				var elim_id: String = _eliminate_one_decoy(state, h)
				var elim_name: String = str((state.systems.get(elim_id, {}) as Dictionary).get("name", elim_id))
				var rem_names: String = _candidate_names(state, h.get("candidates", []) as Array)
				h["stage"] = 2
				var msg2: String = "ONI CROSS-TRIANGULATION: Second nav-core from %s eliminated %s! Remaining candidate(s): %s." % [ship_name, elim_name, rem_names]
				h["last_clue_note"] = msg2
				state.add_log(msg2, "intel")
				return " Nav-log from %s eliminated %s (suspects: %s)." % [ship_name, elim_name, rem_names]
			else:
				dsys["den_discovered"] = true
				h["unmasked"] = true
				h["stage"] = 3
				var den_name: String = str(dsys.get("name", den_id))
				var msg3: String = "ONI DEN PINPOINTED: Captured nav-core from %s locked onto the hidden Pirate Base in %s!" % [ship_name, den_name]
				h["last_clue_note"] = msg3
				state.add_log(msg3, "alert")
				return " Nav-log from %s PINPOINTED Pirate Base in %s!" % [ship_name, den_name]

	# 2. Start a new hunt for the nearest undiscovered living pirate den
	var battle_pos: Vector2 = Vector2((state.systems.get(battle_sys_id, {}) as Dictionary).get("pos", Vector2.ZERO))
	var pick_den: String = ""
	var best_d: float = INF
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var sd: Dictionary = state.systems[sid] as Dictionary
		if not bool(sd.get("pirate_den", false)) or not bool(sd.get("pirate_base_alive", false)) or bool(sd.get("den_discovered", false)):
			continue
		if hunts.has(sid) and bool((hunts[sid] as Dictionary).get("unmasked", false)):
			continue
		var d: float = Vector2(sd.get("pos", Vector2.ZERO)).distance_to(battle_pos)
		if d < best_d:
			best_d = d
			pick_den = sid
	if pick_den == "":
		var bonus_msg: String = "No active hidden Pirate Dens remain — decrypted transponder data from %s (-6 pirate escalation)." % ship_name
		add_escalation(state, -6.0, "prize intel")
		state.add_log("ONI PRIZE INTEL: %s" % bonus_msg, "intel")
		return " %s" % bonus_msg

	var decoys: Array = _pick_decoy_candidates(state, pick_den, 2)
	var cand_list: Array = [pick_den]
	for dc in decoys:
		cand_list.append(str(dc))
	# Deterministic shuffle so real den is not always first
	var sh_rng := RandomNumberGenerator.new()
	sh_rng.seed = absi(hash("%s|%d" % [pick_den, int(po["pirate_ships_captured"])]))
	for si in range(cand_list.size() - 1, 0, -1):
		var sj: int = sh_rng.randi_range(0, si)
		var tmp = cand_list[si]
		cand_list[si] = cand_list[sj]
		cand_list[sj] = tmp
	var c_names: String = _candidate_names(state, cand_list)
	var clue_txt: String = "ONI NAV-LOG EXTRACTED: Seized %s's encrypted astrogation core! Triangulated hidden Pirate Den to %d candidate systems: %s. Dispatch a fleet with 'Investigate System' to sweep suspects, or interrogate prisoners in ONI!" % [
		ship_name, cand_list.size(), c_names]
	hunts[pick_den] = {
		"den_sys_id": pick_den,
		"stage": 1,
		"candidates": cand_list,
		"searched": [],
		"clues": 1,
		"unmasked": false,
		"interrogated": false,
		"last_clue_note": clue_txt,
	}
	state.add_log(clue_txt, "alert")
	return " Encrypted nav-logs from %s triangulated Pirate Den to: %s!" % [ship_name, c_names]


static func mark_candidate_searched(state, sys_id: String) -> Dictionary:
	if state == null or sys_id == "":
		return {"result": "none", "msg": ""}
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	for den_id_raw in hunts.keys():
		var den_id: String = str(den_id_raw)
		var h: Dictionary = hunts[den_id] as Dictionary
		if bool(h.get("unmasked", false)) or int(h.get("stage", 0)) < 1:
			continue
		var cands: Array = h.get("candidates", []) as Array
		if not cands.has(sys_id):
			continue
		if sys_id == den_id:
			var dsys: Dictionary = state.systems.get(den_id, {}) as Dictionary
			if not dsys.is_empty():
				dsys["den_discovered"] = true
			h["unmasked"] = true
			h["stage"] = 3
			var dname: String = str(dsys.get("name", den_id))
			var um_msg: String = "SWEEP DISCOVERY: Pinpointed the hidden Pirate Base in %s!" % dname
			h["last_clue_note"] = um_msg
			state.add_log(um_msg, "alert")
			return {"result": "unmasked", "den_sys_id": den_id, "msg": um_msg}
		else:
			cands.erase(sys_id)
			var searched: Array = h.get("searched", []) as Array
			if not searched.has(sys_id):
				searched.append(sys_id)
			h["candidates"] = cands
			h["searched"] = searched
			if cands.size() <= 2:
				h["stage"] = 2
			var cname: String = str((state.systems.get(sys_id, {}) as Dictionary).get("name", sys_id))
			var rem_n: String = _candidate_names(state, cands)
			var cl_msg: String = "SWEEP CLEAR: %s is clean — no pirate base present. Remaining suspect(s): %s." % [cname, rem_n]
			h["last_clue_note"] = cl_msg
			state.add_log(cl_msg, "intel")
			return {"result": "cleared", "remaining": cands.duplicate(), "msg": cl_msg}
	return {"result": "none", "msg": ""}


static func interrogate_pirate_crew(state, faction_id: String, den_sys_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	if not hunts.has(den_sys_id):
		return {"ok": false, "msg": "No active pirate den hunt found."}
	var h: Dictionary = hunts[den_sys_id] as Dictionary
	if bool(h.get("unmasked", false)) or int(h.get("stage", 0)) < 1:
		return {"ok": false, "msg": "Pirate base is already located or no prisoners are available."}
	if bool(h.get("interrogated", false)):
		return {"ok": false, "msg": "Captured pirate crew has already been interrogated for this hunt."}
	var cands: Array = h.get("candidates", []) as Array
	if cands.size() <= 1:
		return {"ok": false, "msg": "Only one suspect system remains — send a fleet to sweep it!"}
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	if float(emp.get("treasury", 0.0)) < float(INTERROGATE_COST_CR):
		return {"ok": false, "msg": "Need %d Cr to fund ONI interrogation." % INTERROGATE_COST_CR}
	emp["treasury"] = float(emp["treasury"]) - float(INTERROGATE_COST_CR)
	h["interrogated"] = true
	var elim_id: String = _eliminate_one_decoy(state, h)
	h["stage"] = 2
	var elim_name: String = str((state.systems.get(elim_id, {}) as Dictionary).get("name", elim_id))
	var rem_names: String = _candidate_names(state, h.get("candidates", []) as Array)
	var msg: String = "ONI INTERROGATION: Captured pirate crew broke under questioning — eliminated %s. Remaining suspect(s): %s!" % [elim_name, rem_names]
	h["last_clue_note"] = msg
	state.add_log(msg, "intel")
	return {"ok": true, "eliminated": elim_id, "msg": msg}


static func eliminate_decoy_or_unmask(state) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": ""}
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	for den_id_raw in hunts.keys():
		var den_id: String = str(den_id_raw)
		if not state.systems.has(den_id):
			continue
		var dsys: Dictionary = state.systems[den_id] as Dictionary
		if not bool(dsys.get("pirate_base_alive", false)) or bool(dsys.get("den_discovered", false)):
			continue
		var h: Dictionary = hunts[den_id] as Dictionary
		if int(h.get("stage", 0)) < 1 or bool(h.get("unmasked", false)):
			continue
		var cands: Array = h.get("candidates", []) as Array
		if cands.size() > 1:
			var elim_id: String = _eliminate_one_decoy(state, h)
			h["stage"] = 2
			var elim_name: String = str((state.systems.get(elim_id, {}) as Dictionary).get("name", elim_id))
			var rem_names: String = _candidate_names(state, h.get("candidates", []) as Array)
			var msg: String = "ONI Syndicate Sweep eliminated false lead %s! Remaining suspect(s): %s." % [elim_name, rem_names]
			h["last_clue_note"] = msg
			return {"ok": true, "result": "eliminated", "msg": msg}
		dsys["den_discovered"] = true
		h["unmasked"] = true
		h["stage"] = 3
		var dname: String = str(dsys.get("name", den_id))
		var um_msg: String = "ONI Syndicate Sweep unmasked the hidden Pirate Base in %s!" % dname
		h["last_clue_note"] = um_msg
		return {"ok": true, "result": "unmasked", "den_sys_id": den_id, "msg": um_msg}
	return {"ok": false, "msg": ""}


static func on_pirate_base_destroyed(state, sys_id: String) -> void:
	if state == null or sys_id == "":
		return
	var po: Dictionary = ensure_state(state)
	var hunts: Dictionary = po["den_hunts"] as Dictionary
	if hunts.has(sys_id):
		hunts.erase(sys_id)


static func apply_escalation_to_fleet(state, flt: Dictionary) -> void:
	if state == null or flt.is_empty():
		return
	var info: Dictionary = current_tier_info(state)
	var tier: int = int(info.get("tier", 0))
	var cgrade: String = str(info.get("crew_grade", "regular"))
	var ext_share: float = float(info.get("ext_share", 0.0))
	var ew_share: float = float(info.get("ew_share", 0.0))
	var stl_share: float = float(info.get("stealth_share", 0.0))
	var ships_arr: Array = flt.get("ships", []) as Array
	for sh_item in ships_arr:
		var sh: Dictionary = sh_item
		if tier >= 1:
			sh["crew_grade"] = cgrade
			var ord: Dictionary = sh.get("ordnance", {}) as Dictionary
			if not ord.is_empty():
				var cur_std: int = int(ord.get("standard", 0))
				if cur_std > 10 and (ext_share > 0.0 or ew_share > 0.0 or stl_share > 0.0):
					var move_ext: int = roundi(float(cur_std) * ext_share)
					var move_ew: int = roundi(float(cur_std) * ew_share)
					var move_stl: int = roundi(float(cur_std) * stl_share)
					var left_std: int = maxi(4, cur_std - move_ext - move_ew - move_stl)
					ord["standard"] = left_std
					ord["extended"] = int(ord.get("extended", 0)) + move_ext
					ord["ew"] = int(ord.get("ew", 0)) + move_ew
					ord["stealth"] = int(ord.get("stealth", 0)) + move_stl
				sh["ordnance"] = ord
				sh["missiles"] = int(ord.get("standard", 0)) + int(ord.get("extended", 0)) + int(ord.get("stealth", 0)) + int(ord.get("ew", 0)) + int(ord.get("probe", 0))


# --- 1. SMARTER PIRATE TARGET SCORING ---
static func pick_pirate_target(state, flt: Dictionary, nbs: Array) -> String:
	if nbs.is_empty():
		return ""
	var pir_pwr: float = float(state.fleet_power(flt))
	var best_score: float = -9999.0
	var scored: Array = []
	for nb_item in nbs:
		var nb: Dictionary = nb_item
		var tid: String = str(nb.get("to", ""))
		if tid == "" or not state.systems.has(tid):
			continue
		var ts: Dictionary = state.systems[tid]
		var towner: String = str(ts.get("owner", ""))
		var score: float = 0.0

		# Check orbital defenders & weak targets
		var enemy_pwr: float = 0.0
		var weak_naval_present: bool = false
		var orb_flts: Array = state.fleets_in_system(tid)
		for oflt_i in orb_flts:
			var ofd: Dictionary = oflt_i
			if str(ofd.get("faction", "")) == "pirates":
				continue
			var fp: float = float(state.fleet_power(ofd))
			enemy_pwr += fp
			if fp > 0.0 and fp < pir_pwr * 0.65:
				weak_naval_present = true

		# Fortified major shipyards & core capitals strongly deter frontier corsairs
		if bool(ts.get("shipyard", false)):
			score -= 35.0
		if towner != "" and state.empires.has(towner) and str((state.empires[towner] as Dictionary).get("capital", "")) == tid:
			score -= 55.0
		# Anti-dogpile: spread pirate pressure across frontier lanes instead of clumping in one system
		var my_flt_id: String = str(flt.get("id", ""))
		for pf_k in state.fleets.keys():
			if str(pf_k) == my_flt_id:
				continue
			var pfd: Dictionary = state.fleets[pf_k] as Dictionary
			if str(pfd.get("faction", "")) != "pirates":
				continue
			if str(pfd.get("system_id", "")) == tid or str(pfd.get("transit_to", "")) == tid:
				score -= 28.0
				break
		if enemy_pwr > pir_pwr * 0.72:
			score -= 85.0
		elif weak_naval_present and enemy_pwr <= pir_pwr * 0.65:
			score += 22.0

		# Hit-and-fade: after raiding, pirates duck back toward frontier nebula/asteroid dens
		var is_fading: bool = bool(flt.get("raider_fading", false))
		if is_fading:
			var t_terr: String = str(ts.get("terrain", "open"))
			if towner == "":
				score += 48.0
				if t_terr == "nebula" or t_terr == "asteroid":
					score += 22.0
				if bool(ts.get("pirate_base_alive", false)):
					score += 28.0
			else:
				score -= 80.0

		# Hunt rich Stage 2+ trade lanes
		var tb: Dictionary = TradeLanesType.system_trade_bonus(state, tid, "")
		var best_stg: int = int(tb.get("best_stage", 0))
		if best_stg >= 2:
			score += 18.0 * float(best_stg)
		elif best_stg == 1:
			score += 6.0

		# Opportunistic ambush of logistics convoys, PAX shuttles & Build 139 Colony Convoys
		for cid in state.convoys.keys():
			var cnv: Dictionary = state.convoys[cid]
			var c_sys: String = str(cnv.get("system_id", ""))
			var c_to: String = str(cnv.get("transit_to", ""))
			if c_sys == tid or c_to == tid:
				var is_pax: bool = bool(cnv.get("is_pax", false))
				score += (48.0 if is_pax else 34.0)
				if enemy_pwr > pir_pwr * 0.9:
					score -= 22.0
		for civ_i in (state.civilian_ships as Array):
			if typeof(civ_i) != TYPE_DICTIONARY:
				continue
			var cd: Dictionary = civ_i
			if str(cd.get("kind", "")) != "colony":
				continue
			if str(cd.get("system_id", "")) == tid or str(cd.get("transit_to", "")) == tid:
				score += 42.0
				if enemy_pwr > pir_pwr * 0.9:
					score -= 20.0
		if state.claim_projects.has(tid) and enemy_pwr < pir_pwr * 0.85:
			score += 25.0

		# Raid poorly defended depots & blockade vulnerable owned worlds
		if towner != "" and enemy_pwr < pir_pwr * 0.50:
			score += 20.0
			if str(ts.get("blockaded_by", "")) == "":
				score += 8.0

		# Slight jitter so pirate movement stays organic
		score += float(state.rng.randf_range(0.0, 9.0))
		scored.append({"tid": tid, "score": score})
		if score > best_score:
			best_score = score

	var top_cands: Array = []
	for sc_item in scored:
		var sc: Dictionary = sc_item
		if float(sc["score"]) >= best_score - 8.0:
			top_cands.append(str(sc["tid"]))
	if top_cands.is_empty():
		return str((nbs[0] as Dictionary).get("to", ""))
	var chosen_tid: String = str(top_cands[int(state.rng.randi_range(0, top_cands.size() - 1))])
	# ONI early warning when a pirate raider vectors toward a player convoy or unescorted player system
	if chosen_tid != "" and state.systems.has(chosen_tid) and str(flt.get("oni_warn_sys", "")) != chosen_tid:
		var c_sys: Dictionary = state.systems[chosen_tid] as Dictionary
		var p_fac: String = str(state.player_faction)
		var threatens_p_convoy: bool = false
		for cid_w in state.convoys.keys():
			var cw: Dictionary = state.convoys[cid_w] as Dictionary
			if str(cw.get("faction", "")) == p_fac and (str(cw.get("system_id", "")) == chosen_tid or str(cw.get("transit_to", "")) == chosen_tid):
				threatens_p_convoy = true
				break
		var threatens_p_sys: bool = (str(c_sys.get("owner", "")) == p_fac)
		if threatens_p_convoy or threatens_p_sys:
			flt["oni_warn_sys"] = chosen_tid
			var reason_w: String = "convoy lane" if threatens_p_convoy else "frontier depot"
			state.add_log("ONI PIRATE WARNING: Raider %s vectoring toward %s (threatens %s)!" % [str(flt.get("name", "Corsair Pack")), str(c_sys.get("name", chosen_tid)), reason_w], "alert")
	return chosen_tid


# --- 2. BLACK MARKET BOOTY & PURCHASES ---
static func record_pirate_booty(state, kind: String, qty: int, source_note: String, missile_type: String = "standard") -> void:
	if state == null or qty <= 0:
		return
	var po: Dictionary = ensure_state(state)
	var lots: Array = po["black_market"] as Array
	var nid: int = int(po.get("next_bm_id", 1))
	po["next_bm_id"] = nid + 1

	var unit_cr: float = 1.6 if kind == "spares" else 0.72
	if kind == "missiles" and missile_type == "extended":
		unit_cr = 1.15
	elif kind == "missiles" and (missile_type == "stealth" or missile_type == "ew"):
		unit_cr = 0.95
	var price_cr: int = maxi(35, roundi(float(qty) * unit_cr))

	var lot: Dictionary = {
		"id": "bm_%d" % nid,
		"kind": kind,
		"missile_type": missile_type if kind == "missiles" else "",
		"qty": qty,
		"price_cr": price_cr,
		"source_note": source_note,
		"expires_day": float(state.day_float) + BM_LOT_EXPIRY_DAYS,
	}
	lots.append(lot)
	while lots.size() > MAX_BM_LOTS:
		lots.pop_front()
	add_escalation(state, 1.5, "pirate raid loot")


static func buy_black_market_lot(state, faction_id: String, lot_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	var po: Dictionary = ensure_state(state)
	var lots: Array = po["black_market"] as Array
	var found_idx: int = -1
	for i in range(lots.size()):
		var l: Dictionary = lots[i]
		if str(l.get("id", "")) == lot_id:
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "msg": "Black Market lot is no longer available."}
	var lot: Dictionary = lots[found_idx]
	var price: int = int(lot.get("price_cr", 50))
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(price):
		return {"ok": false, "msg": "Insufficient treasury (%d Cr required)." % price}
	emp["treasury"] = float(emp["treasury"]) - float(price)
	var kind: String = str(lot.get("kind", "spares"))
	var qty: int = int(lot.get("qty", 0))
	var item_lbl: String = ""
	if kind == "missiles":
		var mt: String = str(lot.get("missile_type", "standard"))
		if not MissileTypesType.ORDER.has(mt):
			mt = "standard"
		BuLogType.add_empire_missiles(emp, mt, qty)
		var mspec: Dictionary = MissileTypesType.SPECS.get(mt, {}) as Dictionary
		item_lbl = "%d %s missiles" % [qty, str(mspec.get("name", mt))]
	else:
		emp["spares"] = int(emp.get("spares", 0)) + qty
		item_lbl = "%d spares" % qty
	lots.remove_at(found_idx)
	po["total_bm_spent"] = int(po.get("total_bm_spent", 0)) + price
	var esc_gain: float = clampf(float(price) / 20.0, 4.5, 18.0)
	add_escalation(state, esc_gain, "Black Market purchase")
	var msg: String = "Black Market: Acquired %s for %d Cr (pirate syndicate enriched +%.1f)." % [item_lbl, price, esc_gain]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {"ok": true, "msg": msg}


# --- 3. OFFICER CAPTURE, RANSOM COMMUNIQUES & ONI RESCUE OPS ---
static func _pick_holding_den(state, fallback_sys_id: String) -> String:
	var dens: Array = []
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if bool(s.get("pirate_base_alive", false)):
			dens.append(str(sid))
	if not dens.is_empty():
		return str(dens[int(state.rng.randi_range(0, dens.size() - 1))])
	return fallback_sys_id


static func try_capture_pax_officer(state, convoy: Dictionary, by_pirates: bool) -> bool:
	if state == null or not by_pirates:
		return false
	var fid: String = str(convoy.get("faction", ""))
	if fid != str(state.player_faction) or not state.empires.has(fid):
		return false
	var ckind: String = str(convoy.get("cargo_kind", ""))
	if ckind != "officer_transfer" and ckind != "admiral_transfer":
		return false
	var off: Dictionary = (convoy.get("officer_data", {}) as Dictionary).duplicate(true)
	if off.is_empty():
		return false
	var is_admiral: bool = (ckind == "admiral_transfer")
	var is_rare: bool = str(off.get("character_id", "")) != ""
	var cap_chance: float = 1.0 if (is_admiral or is_rare) else 0.78
	if float(state.rng.randf()) > cap_chance:
		return false

	var cap_sys: String = str(convoy.get("system_id", ""))
	var den_sys: String = _pick_holding_den(state, cap_sys)
	var po: Dictionary = ensure_state(state)
	var nid: int = int(po.get("next_ransom_id", 1))
	po["next_ransom_id"] = nid + 1

	var grade: String = str(off.get("grade", "regular"))
	var base_cr: int = 240
	if is_admiral:
		base_cr = 460
	elif is_rare:
		base_cr = 390
	elif grade == "crack" or grade == "veteran":
		base_cr = 310

	var rec: Dictionary = {
		"id": "rn_%d" % nid,
		"faction": fid,
		"officer_kind": "admiral" if is_admiral else "officer",
		"officer_data": off,
		"den_sys_id": den_sys,
		"capture_sys_id": cap_sys,
		"ransom_cr": base_cr,
		"deadline_day": float(state.day_float) + RANSOM_DURATION_DAYS,
		"status": "pending",
		"rescue_days_left": 0.0,
	}
	(po["ransoms"] as Array).append(rec)
	var off_name: String = str(off.get("name", "Naval Officer"))
	var den_name: String = str((state.systems.get(den_sys, {}) as Dictionary).get("name", den_sys))
	state.add_log("ONI RANSOM COMMUNIQUE: Pirates ambushed %s and captured %s! Holding near %s — pay %d Cr ransom or launch an ONI/Navy Rescue Op in the ONI window within %d days." % [
		str(convoy.get("name", "PAX Shuttle")), off_name, den_name, base_cr, roundi(RANSOM_DURATION_DAYS)], "alert")
	return true


static func compute_rescue_odds(state, rec: Dictionary) -> int:
	var odds: int = 58
	var fid: String = str(rec.get("faction", str(state.player_faction)))
	var den_sys: String = str(rec.get("den_sys_id", ""))
	# Navy fleet presence at holding den gives +18% extraction cover; adjacent gives +8%
	var at_den: bool = false
	var adj_den: bool = false
	if den_sys != "" and state.systems.has(den_sys):
		for flt_i in state.fleets_in_system(den_sys):
			var fd: Dictionary = flt_i
			if str(fd.get("faction", "")) == fid:
				at_den = true
				break
		if not at_den:
			var nbs: Array = state.neighbors_of(den_sys)
			for nb_i in nbs:
				var nb_id: String = str((nb_i as Dictionary).get("to", ""))
				for flt_j in state.fleets_in_system(nb_id):
					var fd2: Dictionary = flt_j
					if str(fd2.get("faction", "")) == fid:
						adj_den = true
						break
				if adj_den:
					break
	if at_den:
		odds += 18
	elif adj_den:
		odds += 8
	var emp: Dictionary = state.empires.get(fid, {})
	var sens_lv: int = maxi(1, int(BuResType.field_level(emp, "sensors")))
	odds += mini(14, sens_lv * 3)
	return clampi(odds, 35, 92)


static func pay_ransom(state, faction_id: String, ransom_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	var po: Dictionary = ensure_state(state)
	var ransoms: Array = po["ransoms"] as Array
	var idx: int = -1
	for i in range(ransoms.size()):
		var r: Dictionary = ransoms[i]
		if str(r.get("id", "")) == ransom_id and str(r.get("faction", "")) == faction_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "msg": "Ransom communiqué not found."}
	var rec: Dictionary = ransoms[idx]
	if str(rec.get("status", "pending")) != "pending":
		return {"ok": false, "msg": "A rescue operation is already underway."}
	var cost: int = int(rec.get("ransom_cr", 250))
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost):
		return {"ok": false, "msg": "Insufficient treasury (%d Cr required)." % cost}
	emp["treasury"] = float(emp["treasury"]) - float(cost)
	_return_officer_to_pool(state, faction_id, rec, 1)
	ransoms.remove_at(idx)
	po["total_ransoms_paid"] = int(po.get("total_ransoms_paid", 0)) + cost
	add_escalation(state, 10.0, "ransom payment")
	var off_n: String = str((rec.get("officer_data", {}) as Dictionary).get("name", "Officer"))
	var msg: String = "Ransom Paid (%d Cr): %s released safely to BuPers (1 mo recovery). Pirate syndicate enriched (+10)." % [cost, off_n]
	state.add_log(msg, "econ")
	return {"ok": true, "msg": msg}


static func launch_rescue_op(state, faction_id: String, ransom_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	var po: Dictionary = ensure_state(state)
	var ransoms: Array = po["ransoms"] as Array
	var rec: Dictionary = {}
	for i in range(ransoms.size()):
		var r: Dictionary = ransoms[i]
		if str(r.get("id", "")) == ransom_id and str(r.get("faction", "")) == faction_id:
			rec = r
			break
	if rec.is_empty():
		return {"ok": false, "msg": "Ransom communiqué not found."}
	if str(rec.get("status", "pending")) != "pending":
		return {"ok": false, "msg": "ONI/Navy rescue team is already en route."}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(RESCUE_OP_COST_CR):
		return {"ok": false, "msg": "Insufficient treasury (%d Cr ops funding required)." % RESCUE_OP_COST_CR}
	emp["treasury"] = float(emp["treasury"]) - float(RESCUE_OP_COST_CR)
	rec["status"] = "rescue_active"
	rec["rescue_days_left"] = RESCUE_OP_DAYS
	var off_n: String = str((rec.get("officer_data", {}) as Dictionary).get("name", "Officer"))
	var odds: int = compute_rescue_odds(state, rec)
	var msg: String = "ONI/Navy Rescue Launched (%d Cr): Extraction team dispatched for %s (~%d days, %d%% est. odds)." % [
		RESCUE_OP_COST_CR, off_n, roundi(RESCUE_OP_DAYS), odds]
	state.add_log(msg, "intel")
	return {"ok": true, "msg": msg}


static func _return_officer_to_pool(state, faction_id: String, rec: Dictionary, wia_months: int) -> void:
	var off: Dictionary = (rec.get("officer_data", {}) as Dictionary).duplicate(true)
	if off.is_empty():
		return
	var cap_sys: String = BuPersType.capital_of(state, faction_id)
	if str(rec.get("officer_kind", "officer")) == "admiral":
		BuPersType.build_admiral_doctrine(off)
	off["location_sys_id"] = cap_sys
	off["casualty"] = "wia" if wia_months > 0 else ""
	off["wia_months"] = maxi(0, wia_months)
	var bp: Dictionary = BuPersType.ensure_empire_bupers(state, faction_id)
	(bp["officer_pool"] as Array).append(off)


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var po: Dictionary = ensure_state(state)
	var now_day: float = float(state.day_float)

	# 1. Expire stale Black Market lots
	var lots: Array = po["black_market"] as Array
	for i in range(lots.size() - 1, -1, -1):
		var l: Dictionary = lots[i]
		if now_day >= float(l.get("expires_day", 0.0)):
			lots.remove_at(i)

	# 2. Progress ONI Rescue Ops & expire unanswered ransoms
	var ransoms: Array = po["ransoms"] as Array
	for i in range(ransoms.size() - 1, -1, -1):
		var rec: Dictionary = ransoms[i]
		var fid: String = str(rec.get("faction", ""))
		var off: Dictionary = rec.get("officer_data", {}) as Dictionary
		var off_n: String = str(off.get("name", "Officer"))
		var is_rare: bool = str(off.get("character_id", "")) != ""
		var st: String = str(rec.get("status", "pending"))
		if st == "rescue_active":
			rec["rescue_days_left"] = float(rec.get("rescue_days_left", 0.0)) - dt_days
			if float(rec["rescue_days_left"]) <= 0.0:
				var odds: int = compute_rescue_odds(state, rec)
				var roll: int = int(state.rng.randi_range(1, 100))
				var emp: Dictionary = state.empires.get(fid, {})
				if roll <= odds:
					_return_officer_to_pool(state, fid, rec, 1)
					po["rescues_succeeded"] = int(po.get("rescues_succeeded", 0)) + 1
					add_escalation(state, -6.0)
					if not emp.is_empty():
						emp["approval"] = clampf(float(emp.get("approval", 60.0)) + 2.0, 5.0, 100.0)
					state.add_log("ONI RESCUE SUCCESS: Extraction team freed %s from pirate captivity! (+2%% Gov Approval, -6 pirate escalation)." % off_n, "intel")
				else:
					po["rescues_failed"] = int(po.get("rescues_failed", 0)) + 1
					if is_rare or float(state.rng.randf()) < 0.55:
						_return_officer_to_pool(state, fid, rec, 4)
						if not emp.is_empty():
							emp["approval"] = clampf(float(emp.get("approval", 60.0)) - 1.5, 5.0, 100.0)
						state.add_log("ONI RESCUE COMPROMISED: Heavy firefight during extraction — %s escaped wounded (4 mo WIA, -1.5%% Gov Approval)." % off_n, "alert")
					else:
						if not emp.is_empty():
							emp["approval"] = clampf(float(emp.get("approval", 60.0)) - 3.0, 5.0, 100.0)
						state.add_log("ONI RESCUE FAILED: Pirate trap sprung — %s KILLED IN ACTION during failed extraction (-3%% Gov Approval)." % off_n, "alert")
				ransoms.remove_at(i)
		elif now_day >= float(rec.get("deadline_day", 0.0)):
			var emp_e: Dictionary = state.empires.get(fid, {})
			if is_rare:
				_return_officer_to_pool(state, fid, rec, 6)
				state.add_log("RANSOM EXPIRED: Pirates abandoned captivity of %s — escaped wounded (6 mo WIA)." % off_n, "alert")
			else:
				if not emp_e.is_empty():
					emp_e["approval"] = clampf(float(emp_e.get("approval", 60.0)) - 2.5, 5.0, 100.0)
				state.add_log("RANSOM EXPIRED: No action taken — %s lost in pirate captivity (-2.5%% Gov Approval)." % off_n, "alert")
			ransoms.remove_at(i)


static func pending_ransom_count(state, faction_id: String) -> int:
	var po: Dictionary = ensure_state(state)
	var cnt: int = 0
	for r_item in (po["ransoms"] as Array):
		var r: Dictionary = r_item
		if str(r.get("faction", "")) == faction_id:
			cnt += 1
	return cnt


static func sanitize_dict(state, raw_dict: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"ransoms": [],
		"black_market": [],
		"escalation_score": clampf(float(raw_dict.get("escalation_score", 0.0)), 0.0, MAX_ESCALATION),
		"escalation_tier": 0,
		"next_ransom_id": maxi(1, int(raw_dict.get("next_ransom_id", 1))),
		"next_bm_id": maxi(1, int(raw_dict.get("next_bm_id", 1))),
		"total_bm_spent": maxi(0, int(raw_dict.get("total_bm_spent", 0))),
		"total_ransoms_paid": maxi(0, int(raw_dict.get("total_ransoms_paid", 0))),
		"rescues_succeeded": maxi(0, int(raw_dict.get("rescues_succeeded", 0))),
		"rescues_failed": maxi(0, int(raw_dict.get("rescues_failed", 0))),
		"pirate_ships_captured": maxi(0, int(raw_dict.get("pirate_ships_captured", 0))),
		"trade_wealth_score": clampf(float(raw_dict.get("trade_wealth_score", 0.0)), 0.0, 100.0),
		"target_fleet_cap": clampi(int(raw_dict.get("target_fleet_cap", 1)), 0, 8),
		"den_hunts": {},
	}
	var raw_h = raw_dict.get("den_hunts", {})
	if typeof(raw_h) == TYPE_DICTIONARY:
		for hk_raw in (raw_h as Dictionary).keys():
			var hk: String = str(hk_raw)
			if not state.systems.has(hk):
				continue
			var hv: Variant = (raw_h as Dictionary)[hk_raw]
			if typeof(hv) != TYPE_DICTIONARY:
				continue
			var hd: Dictionary = hv as Dictionary
			var clean_cands: Array = []
			for c_raw in (hd.get("candidates", []) as Array):
				var cs: String = str(c_raw)
				if state.systems.has(cs) and not clean_cands.has(cs):
					clean_cands.append(cs)
			var clean_srch: Array = []
			for s_raw in (hd.get("searched", []) as Array):
				var ss: String = str(s_raw)
				if state.systems.has(ss) and not clean_srch.has(ss):
					clean_srch.append(ss)
			(out["den_hunts"] as Dictionary)[hk] = {
				"den_sys_id": hk,
				"stage": clampi(int(hd.get("stage", 0)), 0, 3),
				"candidates": clean_cands,
				"searched": clean_srch,
				"clues": maxi(0, int(hd.get("clues", 0))),
				"unmasked": bool(hd.get("unmasked", false)),
				"interrogated": bool(hd.get("interrogated", false)),
				"last_clue_note": str(hd.get("last_clue_note", "")),
			}
	out["escalation_tier"] = tier_for_score(float(out["escalation_score"]))
	var raw_r = raw_dict.get("ransoms", [])
	if typeof(raw_r) == TYPE_ARRAY:
		for r_item in (raw_r as Array):
			if typeof(r_item) != TYPE_DICTIONARY:
				continue
			var rd: Dictionary = (r_item as Dictionary).duplicate(true)
			if str(rd.get("id", "")) == "" or typeof(rd.get("officer_data", {})) != TYPE_DICTIONARY:
				continue
			(out["ransoms"] as Array).append(rd)
	var raw_b = raw_dict.get("black_market", [])
	if typeof(raw_b) == TYPE_ARRAY:
		for b_item in (raw_b as Array):
			if typeof(b_item) != TYPE_DICTIONARY:
				continue
			var bd: Dictionary = (b_item as Dictionary).duplicate(true)
			if str(bd.get("id", "")) == "" or int(bd.get("qty", 0)) <= 0:
				continue
			(out["black_market"] as Array).append(bd)
	return out
