# Build 109 (Slice 2): Bureau of Personnel (BuPers) — Crew Pool, Officer Reserve, Rare COs & Ship Assignments.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuPersSystem
extends RefCounted

const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const CampaignStateType = preload("res://scripts/campaign_state.gd")

const STATION_ROLES := ["TAC", "EWO", "ATO", "HELM", "ENG"]
const ALL_ROLES := ["CO", "TAC", "EWO", "ATO", "HELM", "ENG"]
const GRADE_ORDER := ["POOR", "AVG", "VETERAN", "ELITE"]

const ACADEMY_TIERS := {
	"austerity": {"label": "Austerity", "intake_mult": 0.65, "annual_cost": 40, "rare_bonus": 0.0},
	"standard": {"label": "Standard", "intake_mult": 1.00, "annual_cost": 110, "rare_bonus": 0.10},
	"expanded": {"label": "Expanded", "intake_mult": 1.45, "annual_cost": 220, "rare_bonus": 0.25},
}

const OFFICER_HIRE_COST := {"POOR": 25, "AVG": 55, "VETERAN": 110, "ELITE": 190}
const OFFICER_ANNUAL_SALARY := {"POOR": 4, "AVG": 8, "VETERAN": 14, "ELITE": 22}
const REFRESH_CANDIDATES_COST := 35
const CANDIDATE_POOL_SIZE := 5


static func ensure_empire_bupers(state, faction_id: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {}
	var emp: Dictionary = state.empires[faction_id]
	if not emp.has("bupers") or typeof(emp["bupers"]) != TYPE_DICTIONARY:
		var start_crew := 480 if faction_id == "haven" else (420 if faction_id == "manticore" else 360)
		emp["bupers"] = {
			"crew_pool": start_crew,
			"academy_tier": "standard",
			"next_officer_id": 1,
			"officer_pool": [],
			"candidate_pool": [],
			"last_refresh_month": -1,
			"initialized": false,
		}
	var bp: Dictionary = emp["bupers"]
	bp["crew_pool"] = maxi(0, int(bp.get("crew_pool", 350)))
	var tier := str(bp.get("academy_tier", "standard"))
	if not ACADEMY_TIERS.has(tier):
		tier = "standard"
	bp["academy_tier"] = tier
	bp["next_officer_id"] = maxi(1, int(bp.get("next_officer_id", 1)))
	if not bp.has("officer_pool") or typeof(bp["officer_pool"]) != TYPE_ARRAY:
		bp["officer_pool"] = []
	if not bp.has("candidate_pool") or typeof(bp["candidate_pool"]) != TYPE_ARRAY:
		bp["candidate_pool"] = []
	bp["last_refresh_month"] = int(bp.get("last_refresh_month", -1))
	if not bp.has("initialized"):
		bp["initialized"] = (int(bp["next_officer_id"]) > 1) or (not (bp["officer_pool"] as Array).is_empty()) or (not (bp["candidate_pool"] as Array).is_empty())
	else:
		bp["initialized"] = bool(bp["initialized"])
	return bp


static func init_all_empires(state) -> void:
	for fid in state.empires.keys():
		var f_str := str(fid)
		var bp := ensure_empire_bupers(state, f_str)
		if state.PLAYABLE_FACTIONS.has(f_str) and not bool(bp.get("initialized", false)):
			if (bp["officer_pool"] as Array).is_empty():
				# Seed 3 reserve officers ready for immediate posting
				for role in ["CO", "TAC", "EWO"]:
					var g := _roll_grade(state, f_str, true)
					(bp["officer_pool"] as Array).append(_make_officer(state, f_str, role, g, ""))
			if (bp["candidate_pool"] as Array).is_empty():
				_generate_candidates(state, f_str, true)
			bp["initialized"] = true
	# Staff every existing ship across all fleets
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		var ff := str(flt.get("faction", "neutral"))
		for sh in (flt.get("ships", []) as Array):
			ensure_ship_staffing(state, sh, ff)


static func ensure_ship_staffing(state, ship: Dictionary, faction_id: String) -> void:
	if not ship.has("crew_grade") or not GRADE_ORDER.has(str(ship["crew_grade"])):
		ship["crew_grade"] = _roll_grade(state, faction_id, false)
	ship["crew_pct"] = clampf(float(ship.get("crew_pct", 100.0)), 10.0, 100.0)
	if not ship.has("captain") or typeof(ship["captain"]) != TYPE_DICTIONARY or (ship["captain"] as Dictionary).is_empty():
		var co_grade := _roll_grade(state, faction_id, false)
		ship["captain"] = _make_officer(state, faction_id, "CO", co_grade, "")
	if not ship.has("officers") or typeof(ship["officers"]) != TYPE_DICTIONARY:
		ship["officers"] = {}
	var offs: Dictionary = ship["officers"]
	for role in STATION_ROLES:
		if not offs.has(role) or typeof(offs[role]) != TYPE_DICTIONARY or (offs[role] as Dictionary).is_empty():
			var og := _roll_grade(state, faction_id, false)
			offs[role] = _make_officer(state, faction_id, role, og, "")


static func _next_officer_uid(state, faction_id: String) -> String:
	var bp := ensure_empire_bupers(state, faction_id)
	var n := int(bp.get("next_officer_id", 1))
	bp["next_officer_id"] = n + 1
	return "off_%s_%d" % [faction_id, n]


static func _roll_name(rng: RandomNumberGenerator) -> String:
	var fn := str(CampaignStateType.FIRST_NAMES[rng.randi_range(0, CampaignStateType.FIRST_NAMES.size() - 1)])
	var ln := str(CampaignStateType.LAST_NAMES[rng.randi_range(0, CampaignStateType.LAST_NAMES.size() - 1)])
	return "%s %s" % [fn, ln]


static func _roll_grade(state, faction_id: String, officer_bias: bool) -> String:
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var cbonus := float(fdef.get("crew_bonus", 1.0))
	var emp: Dictionary = state.empires.get(faction_id, {})
	var pol: Dictionary = emp.get("politics", {})
	var accel_pen := -18 if bool(pol.get("accelerated_academy", false)) else 0
	var r: int = int(state.rng.randi_range(1, 100)) + roundi((cbonus - 1.0) * 90.0) + (8 if officer_bias else 0) + accel_pen
	if r >= 94:
		return "ELITE"
	if r >= 68:
		return "VETERAN"
	if r >= 22:
		return "AVG"
	return "POOR"


static func _make_officer(state, faction_id: String, role: String, grade: String, char_id: String) -> Dictionary:
	var oid := _next_officer_uid(state, faction_id)
	if char_id != "" and OfficerTraitsType.RARE_CHARACTERS.has(char_id):
		var cdef: Dictionary = OfficerTraitsType.RARE_CHARACTERS[char_id]
		var cost_cr := 260 if str(cdef.get("rarity", "Rare")) == "Legendary" else 175
		return {
			"id": oid,
			"name": str(cdef["name"]),
			"role": "CO",
			"grade": "ELITE" if str(cdef.get("rarity", "")) == "Legendary" else "VETERAN",
			"personality": str(cdef.get("personality", "steady")),
			"character_id": char_id,
			"rarity": str(cdef.get("rarity", "Rare")),
			"perk": str(cdef.get("perk", "")),
			"drawback": str(cdef.get("drawback", "")),
			"traits": [],
			"xp": 0,
			"battles": 0,
			"casualty": "",
			"wia_months": 0,
			"hire_cost": cost_cr,
			"salary": 28 if str(cdef.get("rarity", "")) == "Legendary" else 20,
		}
	var pers := OfficerPersonalityType.pick(state.rng.randi_range(1, OfficerPersonalityType.total_weight())) if role == "CO" else ""
	var tr_arr: Array = [] if role == "CO" else OfficerTraitsType.roll_starting_traits(role, grade, state.rng)
	var base_hire := int(OFFICER_HIRE_COST.get(grade, 55))
	if not tr_arr.is_empty():
		var tinfo: Dictionary = OfficerTraitsType.trait_info(str(tr_arr[0]))
		if bool(tinfo.get("good", false)):
			base_hire += 25
		else:
			base_hire = maxi(20, base_hire - 15)
	return {
		"id": oid,
		"name": _roll_name(state.rng),
		"role": role,
		"grade": grade,
		"personality": pers,
		"character_id": "",
		"rarity": "Standard",
		"perk": "",
		"drawback": "",
		"traits": tr_arr,
		"xp": 0,
		"battles": 0,
		"casualty": "",
		"wia_months": 0,
		"hire_cost": base_hire,
		"salary": int(OFFICER_ANNUAL_SALARY.get(grade, 8)),
	}


static func _unclaimed_rare_ids(state) -> Array:
	var out: Array = []
	for cid in OfficerTraitsType.RARE_ORDER:
		if not state.claimed_characters.has(cid):
			out.append(str(cid))
	return out


static func _generate_candidates(state, faction_id: String, guarantee_rare: bool = false) -> void:
	var bp := ensure_empire_bupers(state, faction_id)
	var cands: Array = []
	var tier_def: Dictionary = ACADEMY_TIERS.get(str(bp["academy_tier"]), ACADEMY_TIERS["standard"])
	var rare_chance := 0.35 + float(tier_def.get("rare_bonus", 0.0))
	var unclaimed := _unclaimed_rare_ids(state)
	# Also exclude Rare COs already sitting in another empire's candidate desk? No, claiming happens on hire!
	if not unclaimed.is_empty() and (guarantee_rare or state.rng.randf() <= rare_chance):
		var pick_cid := str(unclaimed[state.rng.randi_range(0, unclaimed.size() - 1)])
		cands.append(_make_officer(state, faction_id, "CO", "VETERAN", pick_cid))
	while cands.size() < CANDIDATE_POOL_SIZE:
		var role := str(ALL_ROLES[state.rng.randi_range(0, ALL_ROLES.size() - 1)])
		var grade := _roll_grade(state, faction_id, true)
		cands.append(_make_officer(state, faction_id, role, grade, ""))
	bp["candidate_pool"] = cands
	bp["last_refresh_month"] = state.last_month_tick


static func refresh_candidates(state, faction_id: String, paid: bool = true) -> Dictionary:
	if not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	if paid:
		if float(emp["treasury"]) < float(REFRESH_CANDIDATES_COST):
			return {"ok": false, "msg": "Need %d Cr to post fresh Academy billets." % REFRESH_CANDIDATES_COST}
		emp["treasury"] = float(emp["treasury"]) - float(REFRESH_CANDIDATES_COST)
	_generate_candidates(state, faction_id, false)
	return {"ok": true, "msg": "Fresh Naval Academy officer candidates posted."}


static func recruit_candidate(state, faction_id: String, cand_id: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	var bp := ensure_empire_bupers(state, faction_id)
	var cands: Array = bp["candidate_pool"]
	var found_idx := -1
	for i in range(cands.size()):
		if str((cands[i] as Dictionary).get("id", "")) == cand_id:
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "msg": "Candidate no longer available."}
	var cand: Dictionary = cands[found_idx]
	var cid := str(cand.get("character_id", ""))
	if cid != "" and state.claimed_characters.has(cid):
		cands.remove_at(found_idx)
		return {"ok": false, "msg": "%s was already commissioned by another navy." % str(cand["name"])}
	var cost := float(cand.get("hire_cost", 55))
	if float(emp["treasury"]) < cost:
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr needed)." % roundi(cost)}
	emp["treasury"] = float(emp["treasury"]) - cost
	cands.remove_at(found_idx)
	if cid != "":
		state.claimed_characters[cid] = faction_id
	(bp["officer_pool"] as Array).append(cand)
	if faction_id == state.player_faction:
		var tag := " [%s CO]" % str(cand["rarity"]) if cid != "" else " (%s %s)" % [str(cand["grade"]), str(cand["role"])]
		state.add_log("BuPers: Recruited %s%s for %d Cr." % [str(cand["name"]), tag, roundi(cost)], "info")
	return {"ok": true, "officer": cand, "msg": "Recruited %s into BuPers reserve." % str(cand["name"])}


static func find_ship_by_uid(state, faction_id: String, ship_uid: String) -> Dictionary:
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) != faction_id:
			continue
		for sh in (flt.get("ships", []) as Array):
			if str((sh as Dictionary).get("uid", "")) == ship_uid:
				return {"fleet": flt, "ship": sh}
	return {}


static func assign_officer_to_ship(state, faction_id: String, officer_id: String, ship_uid: String) -> Dictionary:
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	var off_idx := -1
	for i in range(pool.size()):
		if str((pool[i] as Dictionary).get("id", "")) == officer_id:
			off_idx = i
			break
	if off_idx < 0:
		return {"ok": false, "msg": "Officer not found in BuPers reserve."}
	var off: Dictionary = pool[off_idx]
	if str(off.get("casualty", "")) != "":
		return {"ok": false, "msg": "%s is currently %s and unfit for duty." % [str(off["name"]), str(off["casualty"]).to_upper()]}
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found in active fleets."}
	var flt: Dictionary = loc["fleet"]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Cannot transfer officers while fleet is in hyperspace transit."}
	var ship: Dictionary = loc["ship"]
	ensure_ship_staffing(state, ship, faction_id)
	var role := str(off.get("role", "TAC"))
	pool.remove_at(off_idx)
	if role == "CO":
		var prev_co: Dictionary = ship.get("captain", {})
		if not prev_co.is_empty() and str(prev_co.get("casualty", "")) != "kia" and not bool(prev_co.get("acting", false)) and not bool(prev_co.get("entourage", false)):
			pool.append(prev_co)
		ship["captain"] = off
		# Apply Rare CO entourage drawback if present (e.g. Iron Duke's Poor HELM & ATO)
		var cid := str(off.get("character_id", ""))
		if cid != "":
			var cinfo: Dictionary = OfficerTraitsType.character_info(cid)
			var ent: Dictionary = cinfo.get("entourage", {})
			if not ent.is_empty():
				var offs_map: Dictionary = ship["officers"]
				for e_role in ent.keys():
					var er := str(e_role)
					var prev_st: Dictionary = offs_map.get(er, {})
					if not prev_st.is_empty() and str(prev_st.get("casualty", "")) != "kia" and not bool(prev_st.get("acting", false)) and not bool(prev_st.get("entourage", false)):
						pool.append(prev_st)
					var ent_off := _make_officer(state, faction_id, er, str(ent[e_role]), "")
					ent_off["entourage"] = true
					ent_off["salary"] = 0
					offs_map[er] = ent_off
				if faction_id == state.player_faction:
					state.add_log("BuPers: %s assumed command of %s (entourage staff installed on %s)." % [str(off["name"]), str(ship["name"]), ", ".join(PackedStringArray(ent.keys()))], "info")
	else:
		var offs_map: Dictionary = ship["officers"]
		var prev_o: Dictionary = offs_map.get(role, {})
		if not prev_o.is_empty() and str(prev_o.get("casualty", "")) != "kia" and not bool(prev_o.get("acting", false)) and not bool(prev_o.get("entourage", false)):
			pool.append(prev_o)
		offs_map[role] = off
	return {"ok": true, "msg": "Assigned %s (%s) to %s." % [str(off["name"]), role, str(ship["name"])]}


static func unassign_officer(state, faction_id: String, ship_uid: String, role: String) -> Dictionary:
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var ship: Dictionary = loc["ship"]
	ensure_ship_staffing(state, ship, faction_id)
	var acting := {
		"id": _next_officer_uid(state, faction_id),
		"name": "Acting %s" % role,
		"role": role,
		"grade": "POOR",
		"personality": "steady" if role == "CO" else "",
		"character_id": "",
		"rarity": "Acting",
		"perk": "",
		"drawback": "",
		"traits": [],
		"xp": 0,
		"battles": 0,
		"casualty": "",
		"wia_months": 0,
		"hire_cost": 0,
		"salary": 0,
		"acting": true,
	}
	if role == "CO":
		var cur_co: Dictionary = ship.get("captain", {})
		if cur_co.is_empty() or bool(cur_co.get("acting", false)):
			return {"ok": false, "msg": "No commissioned CO assigned."}
		if str(cur_co.get("casualty", "")) != "kia" and not bool(cur_co.get("entourage", false)):
			pool.append(cur_co)
		ship["captain"] = acting
		return {"ok": true, "msg": "Relieved %s to BuPers reserve." % str(cur_co["name"])}
	var offs_map: Dictionary = ship["officers"]
	var cur_o: Dictionary = offs_map.get(role, {})
	if cur_o.is_empty() or bool(cur_o.get("acting", false)):
		return {"ok": false, "msg": "No commissioned %s assigned." % role}
	if str(cur_o.get("casualty", "")) != "kia" and not bool(cur_o.get("entourage", false)):
		pool.append(cur_o)
	offs_map[role] = acting
	return {"ok": true, "msg": "Relieved %s (%s) to BuPers reserve." % [str(cur_o["name"]), role]}


static func train_or_replenish_crew(state, faction_id: String, ship_uid: String, mode: String) -> Dictionary:
	var emp: Dictionary = state.empires.get(faction_id, {})
	if emp.is_empty():
		return {"ok": false, "msg": "Unknown empire."}
	var bp := ensure_empire_bupers(state, faction_id)
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var flt: Dictionary = loc["fleet"]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Fleet must be stationary in a friendly star system to train or replenish crew."}
	var sys: Dictionary = state.systems.get(str(flt.get("system_id", "")), {})
	if sys.is_empty() or str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Fleet must orbit a friendly star system to train or replenish crew."}
	var ship: Dictionary = loc["ship"]
	ensure_ship_staffing(state, ship, faction_id)
	if mode == "replenish":
		var missing_pct := maxf(0.0, 100.0 - float(ship.get("crew_pct", 100.0)))
		if missing_pct <= 0.5:
			return {"ok": false, "msg": "%s already has a full ship's company." % str(ship["name"])}
		var crew_needed := maxi(5, roundi(missing_pct * 0.8))
		var cr_cost := maxi(10, roundi(missing_pct * 0.6))
		if int(bp["crew_pool"]) < crew_needed:
			return {"ok": false, "msg": "Need %d ratings in Crew Pool (have %d)." % [crew_needed, int(bp["crew_pool"])]}
		if float(emp["treasury"]) < float(cr_cost):
			return {"ok": false, "msg": "Need %d Cr for replacement draft." % cr_cost}
		bp["crew_pool"] = int(bp["crew_pool"]) - crew_needed
		emp["treasury"] = float(emp["treasury"]) - float(cr_cost)
		ship["crew_pct"] = 100.0
		return {"ok": true, "msg": "Drafted %d ratings aboard %s (%d Cr)." % [crew_needed, str(ship["name"]), cr_cost]}
	# Mode == "drill": upgrade POOR -> AVG -> VETERAN (ELITE is earned in combat)
	var cur_g := str(ship.get("crew_grade", "AVG"))
	if cur_g == "VETERAN" or cur_g == "ELITE":
		return {"ok": false, "msg": "%s crew is already %s (ELITE is earned through combat)." % [str(ship["name"]), cur_g]}
	var next_g := "AVG" if cur_g == "POOR" else "VETERAN"
	var cr_drill := 55 if next_g == "AVG" else 115
	var crew_drill := 20 if next_g == "AVG" else 35
	if int(bp["crew_pool"]) < crew_drill:
		return {"ok": false, "msg": "Need %d ratings in Crew Pool for work-up drills." % crew_drill}
	if float(emp["treasury"]) < float(cr_drill):
		return {"ok": false, "msg": "Need %d Cr for fleet work-up drills." % cr_drill}
	bp["crew_pool"] = int(bp["crew_pool"]) - crew_drill
	emp["treasury"] = float(emp["treasury"]) - float(cr_drill)
	ship["crew_grade"] = next_g
	return {"ok": true, "msg": "%s crew drilled up to %s (%d Cr, %d ratings)." % [str(ship["name"]), next_g, cr_drill, crew_drill]}


static func set_academy_tier(state, faction_id: String, tier: String) -> bool:
	if not ACADEMY_TIERS.has(tier) or not state.empires.has(faction_id):
		return false
	var bp := ensure_empire_bupers(state, faction_id)
	bp["academy_tier"] = tier
	return true


static func annual_crew_graduation(state, faction_id: String) -> int:
	if not state.empires.has(faction_id):
		return 0
	var bp := ensure_empire_bupers(state, faction_id)
	var tier_def: Dictionary = ACADEMY_TIERS.get(str(bp["academy_tier"]), ACADEMY_TIERS["standard"])
	var owned_systems := 0
	for sid in state.systems.keys():
		if str((state.systems[sid] as Dictionary).get("owner", "")) == faction_id:
			owned_systems += 1
	var base := 160 + owned_systems * 90
	return maxi(60, roundi(float(base) * float(tier_def.get("intake_mult", 1.0))))


# Monthly BuPers tick now handles medical recovery of WIA officers;
# Naval Academy graduation (crew intake + fresh officer recruitment desk) runs once per year!
static func monthly_tick(state) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var bp := ensure_empire_bupers(state, fid)
		# Heal WIA officers in reserve & on ships
		_tick_wia_array(bp["officer_pool"] as Array, state, fid)
		for flt_id in state.fleets.keys():
			var flt: Dictionary = state.fleets[flt_id]
			if str(flt.get("faction", "")) != fid:
				continue
			for sh in (flt.get("ships", []) as Array):
				_tick_wia_officer((sh as Dictionary).get("captain", {}), state, fid, str(sh["name"]))
				var offs: Dictionary = (sh as Dictionary).get("officers", {})
				for r in offs.keys():
					_tick_wia_officer(offs[r], state, fid, str(sh["name"]))


# Annual Naval Academy Graduation: graduates new enlisted ratings into Crew Pool
# and refreshes the Officer Recruitment Desk once per year!
static func annual_graduation_tick(state, year_num: int) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var bp := ensure_empire_bupers(state, fid)
		var grads := annual_crew_graduation(state, fid)
		bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + grads)
		_generate_candidates(state, fid, false)
		if fid == state.player_faction:
			state.add_log("NAVAL ACADEMY GRADUATION (%d PD): +%d newly trained ratings joined Crew Pool and a fresh graduating class reported to the BuPers Recruitment Desk." % [year_num, grads], "info")


# Build 113: Mid-year (Month 6) accelerated wartime graduation when authorized by the Government!
static func semi_annual_accelerated_tick(state, year_num: int) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var pol: Dictionary = emp.get("politics", {})
		if not bool(pol.get("accelerated_academy", false)):
			continue
		var bp := ensure_empire_bupers(state, fid)
		var grads := annual_crew_graduation(state, fid)
		bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + grads)
		_generate_candidates(state, fid, false)
		if fid == state.player_faction:
			state.add_log("ACCELERATED WARTIME GRADUATION (%d PD · Mid-Year): +%d green ratings graduated into Crew Pool & fresh officer candidates reported to BuPers." % [year_num, grads], "info")


static func _tick_wia_array(arr: Array, state, faction_id: String) -> void:
	for item in arr:
		_tick_wia_officer(item, state, faction_id, "BuPers Reserve")


static func _tick_wia_officer(off, state, faction_id: String, ship_label: String) -> void:
	if typeof(off) != TYPE_DICTIONARY or (off as Dictionary).is_empty():
		return
	var d: Dictionary = off
	if str(d.get("casualty", "")) == "wia":
		var rem := int(d.get("wia_months", 2)) - 1
		if rem <= 0:
			d["casualty"] = ""
			d["wia_months"] = 0
			if faction_id == state.player_faction:
				state.add_log("BuPers Medical: %s (%s) recovered from wounds and returned to duty." % [str(d["name"]), ship_label], "info")
		else:
			d["wia_months"] = rem


static func ship_crew_power_mult(ship: Dictionary) -> float:
	var cg := str(ship.get("crew_grade", "AVG"))
	var g_mult := 1.0
	match cg:
		"POOR": g_mult = 0.88
		"AVG": g_mult = 1.00
		"VETERAN": g_mult = 1.10
		"ELITE": g_mult = 1.18
	var pct_m := clampf(0.65 + 0.35 * (float(ship.get("crew_pct", 100.0)) / 100.0), 0.65, 1.0)
	var cap: Dictionary = ship.get("captain", {})
	var co_bonus := 0.0
	if not cap.is_empty():
		var cap_cas := str(cap.get("casualty", ""))
		if cap_cas == "kia":
			co_bonus = -0.08
		elif cap_cas == "wia":
			co_bonus = -0.04
		else:
			if str(cap.get("character_id", "")) != "":
				co_bonus += 0.08
			match str(cap.get("grade", "AVG")):
				"POOR": co_bonus -= 0.04
				"VETERAN": co_bonus += 0.03
				"ELITE": co_bonus += 0.06
	var offs: Dictionary = ship.get("officers", {})
	var o_sum := 0.0
	for r in STATION_ROLES:
		if offs.has(r):
			var o: Dictionary = offs[r]
			var o_cas := str(o.get("casualty", ""))
			if o_cas == "":
				match str(o.get("grade", "AVG")):
					"POOR": o_sum -= 0.02
					"VETERAN": o_sum += 0.02
					"ELITE": o_sum += 0.04
			elif o_cas == "wia":
				o_sum -= 0.02
			elif o_cas == "kia":
				o_sum -= 0.04
	return clampf((g_mult + co_bonus + o_sum) * pct_m, 0.72, 1.32)


static func annual_payroll(state, faction_id: String) -> Dictionary:
	var bp := ensure_empire_bupers(state, faction_id)
	var tier_def: Dictionary = ACADEMY_TIERS.get(str(bp["academy_tier"]), ACADEMY_TIERS["standard"])
	var acad_cr := int(tier_def.get("annual_cost", 110))
	var off_cr := 0
	var off_cnt := 0
	for o in (bp["officer_pool"] as Array):
		var od_p: Dictionary = o
		if bool(od_p.get("acting", false)):
			continue
		off_cr += int(od_p.get("salary", 8))
		off_cnt += 1
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) != faction_id:
			continue
		for sh in (flt.get("ships", []) as Array):
			var cap: Dictionary = (sh as Dictionary).get("captain", {})
			if not cap.is_empty() and str(cap.get("casualty", "")) != "kia" and not bool(cap.get("acting", false)):
				off_cr += int(cap.get("salary", 8))
				off_cnt += 1
			var offs: Dictionary = (sh as Dictionary).get("officers", {})
			for r in offs.keys():
				var od: Dictionary = offs[r]
				if str(od.get("casualty", "")) != "kia" and not bool(od.get("acting", false)):
					off_cr += int(od.get("salary", 8))
					off_cnt += 1
	return {
		"officers_cr": off_cr,
		"academy_cr": acad_cr,
		"total_cr": off_cr + acad_cr,
		"officer_count": off_cnt,
	}
