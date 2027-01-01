# Build 109 (Slice 2): Bureau of Personnel (BuPers) — Crew Pool, Officer Reserve, Rare COs & Ship Assignments.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuPersSystem
extends RefCounted

const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const CampaignStateType = preload("res://scripts/campaign_state.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")
const CharacterNamesType = preload("res://scripts/combat/character_names.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

const CAPITAL_MAP := {
	"manticore": "manticore",
	"haven": "haven",
	"andermani": "new_berlin",
	"silesia": "silesia",
}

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
const ADMIRAL_PROMOTION_COST_CR := 100
const MAX_BATTLE_RECORD_ENTRIES := 8
const FAST_LEARNER_TRAIT_CHANCE := 0.38
const STANDARD_TRAIT_CHANCE := 0.20
const FAST_LEARNER_BONUS_XP := 1


static var _lc_cache: Script = null


static func _logistics_convoys(state):
	if state != null and "LogisticsConvoysType" in state:
		return state.LogisticsConvoysType
	if _lc_cache == null:
		_lc_cache = load("res://scripts/strategic/logistics_convoys.gd") as Script
	return _lc_cache


static func capital_of(state, faction_id: String) -> String:
	var pref := str(CAPITAL_MAP.get(faction_id, ""))
	if pref != "" and state.systems.has(pref) and str((state.systems[pref] as Dictionary).get("owner", "")) == faction_id:
		return pref
	var first_owned := ""
	for sid in state.systems.keys():
		var s_str := str(sid)
		var s: Dictionary = state.systems[s_str]
		if str(s.get("owner", "")) == faction_id:
			if bool(s.get("shipyard", false)):
				return s_str
			if first_owned == "":
				first_owned = s_str
	if first_owned != "":
		return first_owned
	if pref != "" and state.systems.has(pref):
		return pref
	return str(state.systems.keys()[0]) if not state.systems.is_empty() else ""


static func nearest_supply_origin(state, faction_id: String, target_sys_id: String) -> String:
	var cap := capital_of(state, faction_id)
	var hubs: Array = []
	for sid in state.systems.keys():
		var s_str := str(sid)
		var s: Dictionary = state.systems[s_str]
		if str(s.get("owner", "")) == faction_id and (bool(s.get("shipyard", false)) or s_str == cap):
			hubs.append(s_str)
	if hubs.is_empty():
		return cap
	if hubs.has(target_sys_id):
		return target_sys_id
	var best_sid := str(hubs[0])
	var best_days := INF
	for h in hubs:
		var h_str := str(h)
		var path: Array = state.shortest_path(h_str, target_sys_id, faction_id)
		if path.is_empty():
			continue
		var tot_d := 0.0
		var cur := h_str
		for hop in path:
			var nxt := str(hop)
			var leg: Dictionary = state.leg_travel_days(cur, nxt, faction_id)
			tot_d += float(leg.get("days", 10.0))
			cur = nxt
		if tot_d < best_days:
			best_days = tot_d
			best_sid = h_str
	return best_sid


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
	for pool_k in ["officer_pool", "candidate_pool"]:
		for o_raw in (bp.get(pool_k, []) as Array):
			if typeof(o_raw) == TYPE_DICTIONARY:
				_ensure_officer_gender_and_portrait(o_raw as Dictionary, faction_id)
				OfficerMoraleType.ensure_officer_fields(state, o_raw as Dictionary, faction_id, false)
	if not bp.has("officer_pool") or typeof(bp["officer_pool"]) != TYPE_ARRAY:
		bp["officer_pool"] = []
	if not bp.has("candidate_pool") or typeof(bp["candidate_pool"]) != TYPE_ARRAY:
		bp["candidate_pool"] = []
	bp["last_refresh_month"] = int(bp.get("last_refresh_month", -1))
	if not bp.has("initialized"):
		bp["initialized"] = (int(bp["next_officer_id"]) > 1) or (not (bp["officer_pool"] as Array).is_empty()) or (not (bp["candidate_pool"] as Array).is_empty())
	else:
		bp["initialized"] = bool(bp["initialized"])
	var def_loc := capital_of(state, faction_id)
	for o_item in (bp["officer_pool"] as Array):
		if typeof(o_item) == TYPE_DICTIONARY:
			var od: Dictionary = o_item
			var lsid := str(od.get("location_sys_id", ""))
			if lsid == "" or not state.systems.has(lsid):
				od["location_sys_id"] = def_loc
			if str(od.get("role", "")) == "ADM" and str(od.get("doctrine", "")) == "":
				build_admiral_doctrine(od)
	for c_item in (bp["candidate_pool"] as Array):
		if typeof(c_item) == TYPE_DICTIONARY:
			var cd: Dictionary = c_item
			var csid := str(cd.get("location_sys_id", ""))
			if csid == "" or not state.systems.has(csid):
				cd["location_sys_id"] = def_loc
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
		var raw_adm: Variant = flt.get("admiral", {})
		if typeof(raw_adm) == TYPE_DICTIONARY and not (raw_adm as Dictionary).is_empty():
			_ensure_officer_gender_and_portrait(raw_adm as Dictionary, ff)
			OfficerMoraleType.ensure_officer_fields(state, raw_adm as Dictionary, ff, false)
		for sh in (flt.get("ships", []) as Array):
			ensure_ship_staffing(state, sh, ff)


static func _ensure_officer_gender_and_portrait(off: Dictionary, faction_id: String) -> void:
	if off.is_empty() or bool(off.get("acting", false)):
		return
	var g := CharacterNamesType.normalize_gender(str(off.get("gender", "")))
	var cid := str(off.get("character_id", ""))
	if g == "" and cid != "" and OfficerTraitsType.RARE_CHARACTERS.has(cid):
		g = CharacterNamesType.normalize_gender(str((OfficerTraitsType.RARE_CHARACTERS[cid] as Dictionary).get("gender", "")))
	if g == "":
		g = CharacterNamesType.infer_gender_from_name(str(off.get("name", "")))
	if g == "":
		g = PortraitLibraryType.portrait_gender(str(off.get("portrait_id", "")))
	if g == "":
		g = "m"
	off["gender"] = g
	var pid := str(off.get("portrait_id", ""))
	if pid == "" or not PortraitLibraryType.is_portrait_gender_match(pid, g):
		off["portrait_id"] = PortraitLibraryType.assign_officer_portrait_id(faction_id, str(off.get("role", "CO")), cid, str(off.get("id", off.get("name", ""))), {}, g)


static func ensure_ship_staffing(state, ship: Dictionary, faction_id: String) -> void:
	if not ship.has("crew_grade") or not GRADE_ORDER.has(str(ship["crew_grade"])):
		ship["crew_grade"] = _roll_grade(state, faction_id, false)
	ship["crew_pct"] = clampf(float(ship.get("crew_pct", 100.0)), 10.0, 100.0)
	if not ship.has("captain") or typeof(ship["captain"]) != TYPE_DICTIONARY or (ship["captain"] as Dictionary).is_empty():
		var co_grade := _roll_grade(state, faction_id, false)
		ship["captain"] = _make_officer(state, faction_id, "CO", co_grade, "")
	else:
		_ensure_officer_gender_and_portrait(ship["captain"] as Dictionary, faction_id)
		OfficerMoraleType.ensure_officer_fields(state, ship["captain"] as Dictionary, faction_id, false)
	if not ship.has("officers") or typeof(ship["officers"]) != TYPE_DICTIONARY:
		ship["officers"] = {}
	var offs: Dictionary = ship["officers"]
	for role in STATION_ROLES:
		if not offs.has(role) or typeof(offs[role]) != TYPE_DICTIONARY or (offs[role] as Dictionary).is_empty():
			var og := _roll_grade(state, faction_id, false)
			offs[role] = _make_officer(state, faction_id, role, og, "")
		else:
			_ensure_officer_gender_and_portrait(offs[role] as Dictionary, faction_id)
			OfficerMoraleType.ensure_officer_fields(state, offs[role] as Dictionary, faction_id, false)


static func _next_officer_uid(state, faction_id: String) -> String:
	var bp := ensure_empire_bupers(state, faction_id)
	var n := int(bp.get("next_officer_id", 1))
	bp["next_officer_id"] = n + 1
	return "off_%s_%d" % [faction_id, n]


static func _existing_names_map(state, faction_id: String) -> Dictionary:
	var out := {}
	if state == null:
		return out
	var bp := ensure_empire_bupers(state, faction_id)
	for bucket_k in ["officer_pool", "candidate_pool", "kia", "retired"]:
		var arr: Array = bp.get(bucket_k, []) as Array
		for raw_o in arr:
			if typeof(raw_o) == TYPE_DICTIONARY:
				var nm := str((raw_o as Dictionary).get("name", ""))
				if nm != "":
					out[nm] = true
	for raw_f in state.fleets.values():
		if typeof(raw_f) != TYPE_DICTIONARY:
			continue
		var flt: Dictionary = raw_f
		if str(flt.get("faction", "")) != faction_id:
			continue
		var fadm = flt.get("admiral", {})
		if typeof(fadm) == TYPE_DICTIONARY:
			var anm := str((fadm as Dictionary).get("name", ""))
			if anm != "":
				out[anm] = true
		for raw_s in flt.get("ships", []):
			if typeof(raw_s) != TYPE_DICTIONARY:
				continue
			var sh: Dictionary = raw_s
			var cap = sh.get("captain", {})
			if typeof(cap) == TYPE_DICTIONARY:
				var cnm := str((cap as Dictionary).get("name", ""))
				if cnm != "":
					out[cnm] = true
			var offs = sh.get("officers", {})
			if typeof(offs) == TYPE_DICTIONARY:
				for rk in (offs as Dictionary).keys():
					var ro = (offs as Dictionary)[rk]
					if typeof(ro) == TYPE_DICTIONARY:
						var rnm := str((ro as Dictionary).get("name", ""))
						if rnm != "":
							out[rnm] = true
	return out


static func _existing_portraits_map(state, faction_id: String) -> Dictionary:
	var out: Dictionary = {}
	if state == null:
		return out
	var bp := ensure_empire_bupers(state, faction_id)
	for bucket_k in ["officer_pool", "candidate_pool"]:
		var arr: Array = bp.get(bucket_k, []) as Array
		for raw_o in arr:
			if typeof(raw_o) == TYPE_DICTIONARY:
				var pid := str((raw_o as Dictionary).get("portrait_id", "")).strip_edges()
				if not pid.is_empty():
					out[pid] = true
	for raw_f in state.fleets.values():
		if typeof(raw_f) != TYPE_DICTIONARY:
			continue
		var flt: Dictionary = raw_f
		if str(flt.get("faction", "")) != faction_id:
			continue
		var fadm = flt.get("admiral", {})
		if typeof(fadm) == TYPE_DICTIONARY:
			var apid := str((fadm as Dictionary).get("portrait_id", "")).strip_edges()
			if not apid.is_empty():
				out[apid] = true
		for raw_s in flt.get("ships", []):
			if typeof(raw_s) != TYPE_DICTIONARY:
				continue
			var sh: Dictionary = raw_s
			var cap = sh.get("captain", {})
			if typeof(cap) == TYPE_DICTIONARY:
				var cpid := str((cap as Dictionary).get("portrait_id", "")).strip_edges()
				if not cpid.is_empty():
					out[cpid] = true
			var offs = sh.get("officers", {})
			if typeof(offs) == TYPE_DICTIONARY:
				for rk in (offs as Dictionary).keys():
					var ro = (offs as Dictionary)[rk]
					if typeof(ro) == TYPE_DICTIONARY:
						var rpid := str((ro as Dictionary).get("portrait_id", "")).strip_edges()
						if not rpid.is_empty():
							out[rpid] = true
	return out


static func _roll_name(rng: RandomNumberGenerator, faction_id: String = "", used_names: Dictionary = {}) -> String:
	return CharacterNamesType.roll_name(faction_id, rng, used_names)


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


static func officer_alignment(off: Dictionary) -> String:
	if off.is_empty() or bool(off.get("acting", false)):
		return ""
	if off.has("alignment"):
		return str(off.get("alignment", ""))
	var role_s: String = str(off.get("role", "")).to_upper()
	if role_s != "CO" and role_s != "ADM":
		return ""
	var seed_str: String = str(off.get("character_id", "")) if str(off.get("character_id", "")) != "" else str(off.get("id", off.get("name", "")))
	var h: int = absi(seed_str.hash()) % 10
	if h < 3:
		return "conservative"
	if h < 6:
		return "modernizer"
	return ""


static func alignment_badge(off: Dictionary) -> String:
	var al: String = officer_alignment(off)
	if al == "conservative":
		return " [Old Guard]"
	if al == "modernizer":
		return " [Modernizer]"
	return ""


static func _apply_political_replacement(state, faction_id: String, prev_align: String, new_align: String, slot_label: String, is_admiral: bool) -> String:
	if state == null or prev_align == "" or new_align == "" or prev_align == new_align:
		return ""
	var bp := ensure_empire_bupers(state, faction_id)
	if typeof(bp.get("political_snubs", null)) != TYPE_DICTIONARY:
		bp["political_snubs"] = {"conservative": 0, "modernizer": 0}
	var snubs: Dictionary = bp["political_snubs"]
	var cnt: int = int(snubs.get(prev_align, 0)) + 1
	snubs[prev_align] = cnt
	bp["political_snubs"] = snubs
	var lean_delta: float = (14.0 if is_admiral else 8.0) * (1.0 if new_align == "modernizer" else -1.0)
	DomesticFactionsType.nudge_bloc_lean(state, faction_id, "admiralty", lean_delta)
	DomesticFactionsType.nudge_bloc_lean(state, faction_id, "nobility", lean_delta * 0.8)
	var snub_lbl: String = "Old Guard / Conservatives" if prev_align == "conservative" else "Modernizers / Reformers"
	var new_lbl: String = "Modernizer" if new_align == "modernizer" else "Old Guard"
	var ire_hit: float = 0.0
	if cnt >= 2:
		ire_hit = -8.0 if is_admiral else -5.0
		DomesticFactionsType.adjust_bloc(state, faction_id, "nobility", ire_hit)
		DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", ire_hit * 0.7)
	else:
		ire_hit = -3.0 if is_admiral else -2.0
		DomesticFactionsType.adjust_bloc(state, faction_id, "nobility", ire_hit)
	DomesticFactionsType.sync_empire_approval(state, faction_id)
	if faction_id == str(state.player_faction):
		if cnt >= 2:
			state.add_log("FACTION IRE (%s): Replacing an aligned officer on %s with a %s provoked %s (%+.0f%% Loyalty, Tug-of-War shifted)!" % [
				snub_lbl, slot_label, new_lbl, snub_lbl, ire_hit], "politics")
		else:
			state.add_log("POLITICAL SHIFT: Installing a %s on %s shifted the Admiralty & Nobility Tug-of-War (%s displeased, %+.0f%%)." % [
				new_lbl, slot_label, snub_lbl, ire_hit], "politics")
	return " [%s %+.0f%%]" % [snub_lbl, ire_hit]


static func _make_officer(state, faction_id: String, role: String, grade: String, char_id: String) -> Dictionary:
	var oid := _next_officer_uid(state, faction_id)
	var def_loc := capital_of(state, faction_id)
	if char_id != "" and OfficerTraitsType.RARE_CHARACTERS.has(char_id):
		var cdef: Dictionary = OfficerTraitsType.RARE_CHARACTERS[char_id]
		var cost_cr := 260 if str(cdef.get("rarity", "Rare")) == "Legendary" else 175
		var r_align := "conservative" if (absi(char_id.hash()) % 2) == 0 else "modernizer"
		var r_gender := CharacterNamesType.normalize_gender(str(cdef.get("gender", "m")))
		var r_off := {
			"id": oid,
			"name": str(cdef["name"]),
			"gender": r_gender,
			"role": "CO",
			"grade": "ELITE" if str(cdef.get("rarity", "")) == "Legendary" else "VETERAN",
			"personality": str(cdef.get("personality", "steady")),
			"alignment": r_align,
			"character_id": char_id,
			"portrait_id": PortraitLibraryType.assign_officer_portrait_id(faction_id, "CO", char_id, oid, {}, r_gender),
			"rarity": str(cdef.get("rarity", "Rare")),
			"perk": str(cdef.get("perk", "")),
			"drawback": str(cdef.get("drawback", "")),
			"bio": str(cdef.get("bio", "")),
			"preferred_flagship": str(cdef.get("preferred_flagship", "")),
			"traits": ["treecat_bond"] if char_id == "honor_harrington" else [],
			"xp": 0,
			"battles": 0,
			"battle_record": [],
			"casualty": "",
			"wia_months": 0,
			"hire_cost": cost_cr,
			"salary": 28 if str(cdef.get("rarity", "")) == "Legendary" else 20,
			"location_sys_id": def_loc,
		}
		OfficerMoraleType.ensure_officer_fields(state, r_off, faction_id, false)
		return r_off
	var pers := OfficerPersonalityType.pick(state.rng.randi_range(1, OfficerPersonalityType.total_weight())) if role == "CO" else ""
	var tr_arr: Array = [] if role == "CO" else OfficerTraitsType.roll_starting_traits(role, grade, state.rng)
	if role == "CO" and faction_id == "manticore" and state != null and state.rng.randf() < 0.06:
		tr_arr = ["treecat_bond"]
	var o_align := ""
	if role == "CO" or role == "ADM":
		var a_roll: int = int(state.rng.randi_range(0, 9))
		if a_roll < 3:
			o_align = "conservative"
		elif a_roll < 6:
			o_align = "modernizer"
	var base_hire := int(OFFICER_HIRE_COST.get(grade, 55))
	if not tr_arr.is_empty():
		var tinfo: Dictionary = OfficerTraitsType.trait_info(str(tr_arr[0]))
		if bool(tinfo.get("good", false)):
			base_hire += 25
		else:
			base_hire = maxi(20, base_hire - 15)
	var used_map := _existing_names_map(state, faction_id)
	var rolled: Dictionary = CharacterNamesType.roll_name_with_gender(faction_id, state.rng, used_map)
	var o_name := str(rolled.get("name", "Alys Abernethy"))
	var o_gender := str(rolled.get("gender", "f"))
	var used_pids: Dictionary = _existing_portraits_map(state, faction_id)
	var s_off := {
		"id": oid,
		"name": o_name,
		"gender": o_gender,
		"role": role,
		"grade": grade,
		"personality": pers,
		"alignment": o_align,
		"character_id": "",
		"portrait_id": PortraitLibraryType.assign_officer_portrait_id(faction_id, role, "", oid, used_pids, o_gender),
		"rarity": "Standard",
		"perk": "",
		"drawback": "",
		"traits": tr_arr,
		"xp": 0,
		"battles": 0,
		"battle_record": [],
		"casualty": "",
		"wia_months": 0,
		"hire_cost": base_hire,
		"salary": int(OFFICER_ANNUAL_SALARY.get(grade, 8)),
		"location_sys_id": def_loc,
	}
	OfficerMoraleType.ensure_officer_fields(state, s_off, faction_id, true)
	return s_off


static func _unclaimed_rare_ids(state, faction_id: String = "") -> Array:
	var fac_matches: Array = []
	var generic_matches: Array = []
	for cid in OfficerTraitsType.RARE_ORDER:
		if state.claimed_characters.has(cid):
			continue
		var cdef: Dictionary = OfficerTraitsType.RARE_CHARACTERS.get(cid, {})
		var cfac: String = str(cdef.get("faction", ""))
		if cfac != "":
			if faction_id == "" or cfac == faction_id:
				fac_matches.append(str(cid))
		else:
			generic_matches.append(str(cid))
	return fac_matches if not fac_matches.is_empty() else generic_matches


static func _generate_candidates(state, faction_id: String, guarantee_rare: bool = false) -> void:
	var bp := ensure_empire_bupers(state, faction_id)
	var cands: Array = []
	var tier_def: Dictionary = ACADEMY_TIERS.get(str(bp["academy_tier"]), ACADEMY_TIERS["standard"])
	var rare_chance := 0.45 + float(tier_def.get("rare_bonus", 0.0))
	var unclaimed := _unclaimed_rare_ids(state, faction_id)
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
	var c_loc := str(cand.get("location_sys_id", ""))
	if c_loc == "" or not state.systems.has(c_loc):
		cand["location_sys_id"] = capital_of(state, faction_id)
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


static func _install_officer_on_ship(state, faction_id: String, ship: Dictionary, off: Dictionary, arrival_sys_id: String) -> void:
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	ensure_ship_staffing(state, ship, faction_id)
	var loc_sys := arrival_sys_id if (arrival_sys_id != "" and state.systems.has(arrival_sys_id)) else capital_of(state, faction_id)
	off["location_sys_id"] = loc_sys
	var role := str(off.get("role", "TAC"))
	if role == "CO":
		var prev_co: Dictionary = ship.get("captain", {})
		var prev_al: String = officer_alignment(prev_co)
		if prev_al == "":
			prev_al = str(ship.get("last_relieved_co_align", ""))
		if not prev_co.is_empty() and str(prev_co.get("casualty", "")) != "kia" and not bool(prev_co.get("acting", false)) and not bool(prev_co.get("entourage", false)):
			prev_co["location_sys_id"] = loc_sys
			OfficerMoraleType.on_officer_relieved(state, faction_id, prev_co, str(ship.get("name", "Warship")))
			pool.append(prev_co)
		ship["captain"] = off
		ship["last_relieved_co_align"] = ""
		_apply_political_replacement(state, faction_id, prev_al, officer_alignment(off), str(ship.get("name", "Warship")), false)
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
						prev_st["location_sys_id"] = loc_sys
						OfficerMoraleType.on_officer_relieved(state, faction_id, prev_st, str(ship.get("name", "Warship")))
						pool.append(prev_st)
					var ent_off := _make_officer(state, faction_id, er, str(ent[e_role]), "")
					ent_off["entourage"] = true
					ent_off["salary"] = 0
					ent_off["location_sys_id"] = loc_sys
					offs_map[er] = ent_off
				if faction_id == state.player_faction:
					state.add_log("BuPers: %s assumed command of %s (entourage staff installed on %s)." % [str(off["name"]), str(ship["name"]), ", ".join(PackedStringArray(ent.keys()))], "info")
	else:
		var offs_map: Dictionary = ship["officers"]
		var prev_o: Dictionary = offs_map.get(role, {})
		if not prev_o.is_empty() and str(prev_o.get("casualty", "")) != "kia" and not bool(prev_o.get("acting", false)) and not bool(prev_o.get("entourage", false)):
			prev_o["location_sys_id"] = loc_sys
			OfficerMoraleType.on_officer_relieved(state, faction_id, prev_o, str(ship.get("name", "Warship")))
			pool.append(prev_o)
		offs_map[role] = off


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
	if str(off.get("role", "")) == "ADM":
		return {"ok": false, "msg": "Rear Admirals command fleets rather than individual warships — assign them as Fleet Admiral."}
	if str(off.get("casualty", "")) != "":
		return {"ok": false, "msg": "%s is currently %s and unfit for duty." % [str(off["name"]), str(off["casualty"]).to_upper()]}
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found in active fleets."}
	var flt: Dictionary = loc["fleet"]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Cannot transfer officers while fleet is in hyperspace transit."}
	var ship: Dictionary = loc["ship"]
	var off_sys := str(off.get("location_sys_id", ""))
	if off_sys == "" or not state.systems.has(off_sys):
		off_sys = capital_of(state, faction_id)
		off["location_sys_id"] = off_sys
	var ship_sys := str(flt.get("system_id", ""))
	var role := str(off.get("role", "TAC"))
	if off_sys == ship_sys:
		pool.remove_at(off_idx)
		_install_officer_on_ship(state, faction_id, ship, off, ship_sys)
		return {"ok": true, "in_transit": false, "msg": "Assigned %s (%s) to %s." % [str(off["name"]), role, str(ship["name"])]}
	# Cross-system posting: dispatch a physical Pegasus PAX shuttle!
	var lct = _logistics_convoys(state)
	var disp: Dictionary = lct.dispatch_personnel_transport(state, faction_id, off_sys, "officer_transfer", str(flt["id"]), ship_uid, off, 0)
	if not bool(disp.get("ok", false)):
		return disp
	pool.remove_at(off_idx)
	var cid := str(disp.get("convoy_id", ""))
	var eta := float(disp.get("eta_days", 0.0))
	var orig_n := str((state.systems.get(off_sys, {}) as Dictionary).get("name", off_sys))
	var dst_n := str((state.systems.get(ship_sys, {}) as Dictionary).get("name", ship_sys))
	return {
		"ok": true,
		"in_transit": true,
		"convoy_id": cid,
		"eta_days": eta,
		"msg": "Dispatched %s (%s) aboard PAX shuttle from %s to %s (~%.1fd)." % [str(off["name"]), role, orig_n, dst_n, eta],
	}


static func unassign_officer(state, faction_id: String, ship_uid: String, role: String) -> Dictionary:
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var flt: Dictionary = loc["fleet"]
	var ship: Dictionary = loc["ship"]
	var cur_sys := str(flt.get("system_id", ""))
	if cur_sys == "" or not state.systems.has(cur_sys):
		cur_sys = capital_of(state, faction_id)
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
		"location_sys_id": cur_sys,
	}
	if role == "CO":
		var cur_co: Dictionary = ship.get("captain", {})
		if cur_co.is_empty() or bool(cur_co.get("acting", false)):
			return {"ok": false, "msg": "No commissioned CO assigned."}
		ship["last_relieved_co_align"] = officer_alignment(cur_co)
		if str(cur_co.get("casualty", "")) != "kia" and not bool(cur_co.get("entourage", false)):
			cur_co["location_sys_id"] = cur_sys
			OfficerMoraleType.on_officer_relieved(state, faction_id, cur_co, str(ship.get("name", "Warship")))
			pool.append(cur_co)
		ship["captain"] = acting
		return {"ok": true, "msg": "Relieved %s to BuPers reserve." % str(cur_co["name"])}
	var offs_map: Dictionary = ship["officers"]
	var cur_o: Dictionary = offs_map.get(role, {})
	if cur_o.is_empty() or bool(cur_o.get("acting", false)):
		return {"ok": false, "msg": "No commissioned %s assigned." % role}
	if str(cur_o.get("casualty", "")) != "kia" and not bool(cur_o.get("entourage", false)):
		cur_o["location_sys_id"] = cur_sys
		OfficerMoraleType.on_officer_relieved(state, faction_id, cur_o, str(ship.get("name", "Warship")))
		pool.append(cur_o)
	offs_map[role] = acting
	return {"ok": true, "msg": "Relieved %s (%s) to BuPers reserve." % [str(cur_o["name"]), role]}


static func pending_transfers_for_ship(state, ship_uid: String) -> Array:
	var out: Array = []
	if state == null or typeof(state.convoys) != TYPE_DICTIONARY:
		return out
	var lct = _logistics_convoys(state)
	for raw_cid in state.convoys.keys():
		var cid := str(raw_cid)
		var cnv: Dictionary = state.convoys[cid]
		if str(cnv.get("target_ship_uid", "")) != ship_uid:
			continue
		var kind := str(cnv.get("cargo_kind", ""))
		if kind != "officer_transfer" and kind != "crew_transfer":
			continue
		var od: Dictionary = cnv.get("officer_data", {})
		var orig_id := str(cnv.get("origin_sys_id", ""))
		var orig_n := str((state.systems.get(orig_id, {}) as Dictionary).get("name", orig_id))
		var eta := float(lct.remaining_convoy_eta_days(state, cnv))
		out.append({
			"convoy_id": cid,
			"kind": kind,
			"officer_name": str(od.get("name", "")),
			"role": str(od.get("role", "")),
			"crew": int(cnv.get("crew", 0)),
			"eta_days": eta,
			"status": str(cnv.get("status", "transit")),
			"origin_name": orig_n,
		})
	return out


static func complete_officer_delivery(state, faction_id: String, ship_uid: String, off: Dictionary, arrival_sys_id: String) -> void:
	if off.is_empty() or not state.empires.has(faction_id):
		return
	var clean_off: Dictionary = off.duplicate(true)
	var loc_sys := arrival_sys_id if (arrival_sys_id != "" and state.systems.has(arrival_sys_id)) else capital_of(state, faction_id)
	clean_off["location_sys_id"] = loc_sys
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		var bp := ensure_empire_bupers(state, faction_id)
		(bp["officer_pool"] as Array).append(clean_off)
		if faction_id == str(state.player_faction):
			var s_n := str((state.systems.get(loc_sys, {}) as Dictionary).get("name", loc_sys))
			state.add_log("BuPers PAX DIVERTED: %s (%s) safely diverted to reserve at %s (target warship lost)." % [
				str(clean_off.get("name", "Officer")), str(clean_off.get("role", "")), s_n], "info")
		return
	var ship: Dictionary = loc["ship"]
	_install_officer_on_ship(state, faction_id, ship, clean_off, loc_sys)
	if faction_id == str(state.player_faction):
		state.add_log("BuPers PAX ARRIVED: %s assumed %s duties aboard %s!" % [
			str(clean_off.get("name", "Officer")), str(clean_off.get("role", "")), str(ship["name"])], "info")


static func complete_crew_delivery(state, faction_id: String, ship_uid: String, crew_cnt: int) -> void:
	if crew_cnt <= 0 or not state.empires.has(faction_id):
		return
	var loc := find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		var bp := ensure_empire_bupers(state, faction_id)
		bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + crew_cnt)
		if faction_id == str(state.player_faction):
			state.add_log("BuPers PAX DIVERTED: %d replacement ratings returned to Crew Pool (target warship lost)." % crew_cnt, "info")
		return
	var ship: Dictionary = loc["ship"]
	var new_pct := minf(100.0, float(ship.get("crew_pct", 100.0)) + float(crew_cnt) / 0.8)
	ship["crew_pct"] = new_pct
	if faction_id == str(state.player_faction):
		state.add_log("BuPers PAX ARRIVED: +%d replacement ratings reported aboard %s (crew now %d%%)." % [
			crew_cnt, str(ship["name"]), roundi(new_pct)], "info")


static func handle_pax_ambush_loss(state, convoy: Dictionary) -> void:
	var fid := str(convoy.get("faction", ""))
	if fid == "" or not state.empires.has(fid):
		return
	var kind := str(convoy.get("cargo_kind", ""))
	var cname := str(convoy.get("name", "PAX Shuttle"))
	if kind == "officer_transfer":
		var off: Dictionary = (convoy.get("officer_data", {}) as Dictionary).duplicate(true)
		if off.is_empty():
			return
		var is_rare := str(off.get("character_id", "")) != ""
		var cap_sys := capital_of(state, fid)
		off["location_sys_id"] = cap_sys
		if not is_rare and float(state.rng.randf()) < 0.35:
			off["casualty"] = "kia"
			off["wia_months"] = 0
			if fid == str(state.player_faction):
				state.add_log("BuPers PAX LOST: %s was destroyed in ambush — %s (%s) KILLED IN ACTION!" % [
					cname, str(off.get("name", "Officer")), str(off.get("role", ""))], "alert")
		else:
			off["casualty"] = "wia"
			off["wia_months"] = 4
			var bp := ensure_empire_bupers(state, fid)
			(bp["officer_pool"] as Array).append(off)
			if fid == str(state.player_faction):
				var cap_n := str((state.systems.get(cap_sys, {}) as Dictionary).get("name", cap_sys))
				state.add_log("BuPers PAX AMBUSHED: %s destroyed — %s (%s) rescued via escape pod WIA (4 mo recovery at %s)!" % [
					cname, str(off.get("name", "Officer")), str(off.get("role", "")), cap_n], "alert")
	elif kind == "admiral_transfer":
		var adm: Dictionary = (convoy.get("officer_data", {}) as Dictionary).duplicate(true)
		if adm.is_empty():
			return
		var cap_sys_a := capital_of(state, fid)
		build_admiral_doctrine(adm)
		adm["location_sys_id"] = cap_sys_a
		adm["casualty"] = "wia"
		adm["wia_months"] = 4
		var bp_a := ensure_empire_bupers(state, fid)
		(bp_a["officer_pool"] as Array).append(adm)
		if fid == str(state.player_faction):
			var cap_na := str((state.systems.get(cap_sys_a, {}) as Dictionary).get("name", cap_sys_a))
			state.add_log("BuPers PAX AMBUSHED: %s destroyed — RADM %s rescued via escape pod WIA (4 mo recovery at %s)!" % [
				cname, str(adm.get("name", "Admiral")), cap_na], "alert")
	elif kind == "crew_transfer":
		var lost_c := int(convoy.get("crew", 0))
		var emp: Dictionary = state.empires[fid]
		emp["approval"] = clampf(float(emp.get("approval", 60.0)) - 1.5, 5.0, 100.0)
		if fid == str(state.player_faction):
			state.add_log("BuPers PAX LOST: %s destroyed in ambush with %d replacement ratings aboard (-1.5%% Gov Approval)!" % [
				cname, lost_c], "alert")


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
		return {"ok": false, "msg": "Fleet must be stationary in a star system to train or replenish crew."}
	var ship_sys := str(flt.get("system_id", ""))
	var sys: Dictionary = state.systems.get(ship_sys, {})
	if sys.is_empty():
		return {"ok": false, "msg": "Fleet must orbit a star system to train or replenish crew."}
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
		var cap_sys := capital_of(state, faction_id)
		var is_local_hub := str(sys.get("owner", "")) == faction_id and (bool(sys.get("shipyard", false)) or ship_sys == cap_sys)
		if is_local_hub:
			bp["crew_pool"] = int(bp["crew_pool"]) - crew_needed
			emp["treasury"] = float(emp["treasury"]) - float(cr_cost)
			ship["crew_pct"] = 100.0
			return {"ok": true, "in_transit": false, "msg": "Drafted %d ratings aboard %s (%d Cr)." % [crew_needed, str(ship["name"]), cr_cost]}
		var origin_sys := nearest_supply_origin(state, faction_id, ship_sys)
		if origin_sys == "" or not state.systems.has(origin_sys):
			return {"ok": false, "msg": "No friendly naval shipyard or capital available to dispatch replacement crew."}
		var lct = _logistics_convoys(state)
		var disp: Dictionary = lct.dispatch_personnel_transport(state, faction_id, origin_sys, "crew_transfer", str(flt["id"]), ship_uid, {}, crew_needed)
		if not bool(disp.get("ok", false)):
			return disp
		bp["crew_pool"] = int(bp["crew_pool"]) - crew_needed
		emp["treasury"] = float(emp["treasury"]) - float(cr_cost)
		var cid := str(disp.get("convoy_id", ""))
		var eta := float(disp.get("eta_days", 0.0))
		var orig_n := str((state.systems[origin_sys] as Dictionary)["name"])
		return {
			"ok": true,
			"in_transit": true,
			"convoy_id": cid,
			"eta_days": eta,
			"msg": "Dispatched %d ratings aboard Pegasus PAX shuttle from %s to %s (~%.1fd, %d Cr)." % [crew_needed, orig_n, str(ship["name"]), eta, cr_cost],
		}
	# Mode == "drill": requires stationary friendly owned system; upgrade POOR -> AVG -> VETERAN (ELITE is earned in combat)
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Fleet must orbit a friendly star system to conduct work-up drills."}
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
	var boons: Dictionary = MinorPolitiesType.boons_for(state, faction_id)
	var polity_bonus := int(boons.get("acad_grads_bonus", 0))
	var doc_m: Dictionary = DomesticFactionsType.empire_doctrine_modifiers(state, faction_id)
	var crew_doc_m: float = float(doc_m.get("crew_mult", 1.0))
	return maxi(60, roundi(float(base) * float(tier_def.get("intake_mult", 1.0)) * crew_doc_m) + polity_bonus)


# Build 142: Population-scaled Manpower Cap, War Weariness & Enlistment / Retirement Attrition.
static func manpower_status(state, faction_id: String) -> Dictionary:
	var owned_systems := 0
	var yard_count := 0
	if state != null:
		for sid in state.systems.keys():
			var sys: Dictionary = state.systems[sid]
			if str(sys.get("owner", "")) == faction_id:
				owned_systems += 1
				if bool(sys.get("has_shipyard", false)):
					yard_count += 1
	var cap := 600 + owned_systems * 420 + yard_count * 180
	var active_ships_crew := 0
	if state != null:
		for flt_item in state.fleets.values():
			var flt: Dictionary = flt_item
			if str(flt.get("faction", "")) != faction_id:
				continue
			for sh_item in (flt.get("ships", []) as Array):
				var sh: Dictionary = sh_item
				active_ships_crew += maxi(0, int(sh.get("crew_cur", sh.get("crew_max", 45))))
	var bp := ensure_empire_bupers(state, faction_id)
	var pool := maxi(0, int(bp.get("crew_pool", 0)))
	var total_used := active_ships_crew + pool
	var ww := clampf(float(bp.get("war_weariness", 0.0)), 0.0, 1.0)
	var enlist_mult := clampf(1.10 - ww * 0.55, 0.50, 1.15)
	return {
		"manpower_cap": cap,
		"active_crew": active_ships_crew,
		"crew_pool": pool,
		"total_manpower": total_used,
		"headroom": maxi(0, cap - total_used),
		"war_weariness": ww,
		"enlistment_mult": enlist_mult,
	}


static func _is_at_war_with_major(state, faction_id: String) -> bool:
	if state == null:
		return false
	for other in state.PLAYABLE_FACTIONS:
		if str(other) != faction_id and bool(state.is_hostile(faction_id, str(other))):
			return true
	return false


# Monthly BuPers tick: medical recovery of WIA officers + Build 142 war weariness, retirement attrition & volunteer enlistments.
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
			var flt_adm: Dictionary = flt.get("admiral", {})
			if not flt_adm.is_empty():
				_tick_wia_officer(flt_adm, state, fid, str(flt.get("name", "Fleet")))
			for sh in (flt.get("ships", []) as Array):
				_tick_wia_officer((sh as Dictionary).get("captain", {}), state, fid, str(sh["name"]))
				var offs: Dictionary = (sh as Dictionary).get("officers", {})
				for r in offs.keys():
					_tick_wia_officer(offs[r], state, fid, str(sh["name"]))
		# Build 142: War weariness drift, retirement attrition, and capped volunteer enlistment trickle
		var ww := clampf(float(bp.get("war_weariness", 0.0)), 0.0, 1.0)
		if _is_at_war_with_major(state, fid):
			ww = minf(1.0, ww + 0.025)
		else:
			ww = maxf(0.0, ww - 0.035)
		bp["war_weariness"] = ww
		var cur_pool := maxi(0, int(bp.get("crew_pool", 0)))
		if cur_pool > 60:
			var retired := maxi(1, roundi(float(cur_pool) * 0.008))
			cur_pool = maxi(60, cur_pool - retired)
		bp["crew_pool"] = cur_pool
		var mp := manpower_status(state, fid)
		var headroom := int(mp["headroom"])
		if headroom > 0:
			var volunteers := mini(headroom, maxi(2, roundi(14.0 * float(mp["enlistment_mult"]))))
			bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + volunteers)
	OfficerMoraleType.monthly_tick(state)


# Annual Naval Academy Graduation: graduates new enlisted ratings into Crew Pool
# and refreshes the Officer Recruitment Desk once per year!
static func annual_graduation_tick(state, year_num: int) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var bp := ensure_empire_bupers(state, fid)
		var mp := manpower_status(state, fid)
		var raw_grads := roundi(float(annual_crew_graduation(state, fid)) * float(mp["enlistment_mult"]))
		var grads := mini(int(mp["headroom"]), maxi(0, raw_grads))
		bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + grads)
		_generate_candidates(state, fid, false)
		var boons: Dictionary = MinorPolitiesType.boons_for(state, fid)
		if bool(boons.get("grayson_annual_officer", false)):
			var g_role := str(ALL_ROLES[state.rng.randi_range(0, ALL_ROLES.size() - 1)])
			var g_off := _make_officer(state, fid, g_role, "VETERAN", "")
			g_off["name"] = "%s (Grayson)" % str(g_off["name"])
			g_off["hire_cost"] = 0
			g_off["grayson_exchange"] = true
			g_off["location_sys_id"] = "grayson" if state.systems.has("grayson") else capital_of(state, fid)
			(bp["candidate_pool"] as Array).push_front(g_off)
			if fid == state.player_faction:
				state.add_log("GRAYSON EXCHANGE (%d PD): Free Veteran %s candidate %s reported to BuPers Recruitment Desk (0 Cr)!" % [
					year_num, g_role, str(g_off["name"])], "econ")
		if fid == state.player_faction:
			var cap_note := " (Manpower cap %d reached)" % int(mp["manpower_cap"]) if grads < raw_grads else ""
			state.add_log("NAVAL ACADEMY GRADUATION (%d PD): +%d newly trained ratings joined Crew Pool%s and a fresh graduating class reported to BuPers." % [year_num, grads, cap_note], "info")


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
		var mp := manpower_status(state, fid)
		var raw_grads := roundi(float(annual_crew_graduation(state, fid)) * float(mp["enlistment_mult"]))
		var grads := mini(int(mp["headroom"]), maxi(0, raw_grads))
		bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + grads)
		_generate_candidates(state, fid, false)
		if fid == state.player_faction:
			var cap_note := " (Manpower cap %d reached)" % int(mp["manpower_cap"]) if grads < raw_grads else ""
			state.add_log("ACCELERATED WARTIME GRADUATION (%d PD · Mid-Year): +%d green ratings graduated into Crew Pool%s & fresh officer candidates reported to BuPers." % [year_num, grads, cap_note], "info")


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


static func ship_crew_power_mult(ship: Dictionary, state = null, faction_id: String = "") -> float:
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
	var base_m := clampf((g_mult + co_bonus + o_sum) * pct_m, 0.72, 1.32)
	if state != null and faction_id != "":
		var boons: Dictionary = MinorPolitiesType.boons_for(state, faction_id)
		var c_boon := float(boons.get("crew_power_mult", 1.0))
		if c_boon > 1.001:
			return clampf(base_m * c_boon, 0.72, 1.55)
	return base_m


const UNDERCREWED_WARN_PCT: float = 85.0
const UNDERCREWED_CRIT_PCT: float = 65.0


static func ship_crew_status(ship: Dictionary) -> Dictionary:
	var pct: float = clampf(float(ship.get("crew_pct", 100.0)), 0.0, 100.0)
	var pct_i: int = roundi(pct)
	if bool(ship.get("mothballed", false)):
		return {
			"crew_pct": pct,
			"severity": "ok",
			"undercrewed": false,
			"tag": "",
			"color": Color(0.55, 0.88, 0.72),
		}
	if pct < UNDERCREWED_CRIT_PCT:
		return {
			"crew_pct": pct,
			"severity": "crit",
			"undercrewed": true,
			"tag": "[!CREW %d%%]" % pct_i,
			"color": Color(1.0, 0.40, 0.36),
		}
	if pct < UNDERCREWED_WARN_PCT:
		return {
			"crew_pct": pct,
			"severity": "warn",
			"undercrewed": true,
			"tag": "[LOW CREW %d%%]" % pct_i,
			"color": Color(1.0, 0.78, 0.30),
		}
	return {
		"crew_pct": pct,
		"severity": "ok",
		"undercrewed": false,
		"tag": "",
		"color": Color(0.55, 0.88, 0.72),
	}


static func fleet_crew_status(flt: Dictionary) -> Dictionary:
	var ships_a: Array = flt.get("ships", []) as Array
	var active_n: int = 0
	var under_n: int = 0
	var crit_n: int = 0
	var min_p: float = 100.0
	var sum_p: float = 0.0
	for sh in ships_a:
		var sd: Dictionary = sh
		if bool(sd.get("mothballed", false)):
			continue
		active_n += 1
		var sc: Dictionary = ship_crew_status(sd)
		var cp: float = float(sc.get("crew_pct", 100.0))
		sum_p += cp
		if cp < min_p:
			min_p = cp
		var sev: String = str(sc.get("severity", "ok"))
		if sev == "crit":
			crit_n += 1
			under_n += 1
		elif sev == "warn":
			under_n += 1
	var avg_p: float = sum_p / maxf(1.0, float(active_n)) if active_n > 0 else 100.0
	var f_sev: String = "crit" if crit_n > 0 else ("warn" if under_n > 0 else "ok")
	var f_col: Color = Color(1.0, 0.40, 0.36) if f_sev == "crit" else (Color(1.0, 0.78, 0.30) if f_sev == "warn" else Color(0.55, 0.88, 0.72))
	var f_badge: String = "!CREW" if f_sev == "crit" else ("CREW" if f_sev == "warn" else "")
	return {
		"active_count": active_n,
		"undercrewed_count": under_n,
		"crit_count": crit_n,
		"min_pct": min_p,
		"avg_pct": avg_p,
		"severity": f_sev,
		"undercrewed": under_n > 0,
		"badge": f_badge,
		"color": f_col,
	}


static func rename_officer(state, faction_id: String, officer_id: String, raw_name: String) -> Dictionary:
	var clean_name: String = raw_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "msg": "Officer name cannot be empty."}
	if clean_name.length() > 40:
		clean_name = clean_name.substr(0, 40).strip_edges()
	var target_off: Dictionary = {}
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) != faction_id:
			continue
		var adm: Dictionary = flt.get("admiral", {})
		if not adm.is_empty() and str(adm.get("id", "")) == officer_id:
			target_off = adm
			break
		for sh in (flt.get("ships", []) as Array):
			var sd: Dictionary = sh
			var cap: Dictionary = sd.get("captain", {})
			if not cap.is_empty() and str(cap.get("id", "")) == officer_id:
				target_off = cap
				break
			var offs: Dictionary = sd.get("officers", {})
			for r in STATION_ROLES:
				if offs.has(r):
					var o_d: Dictionary = offs[r]
					if str(o_d.get("id", "")) == officer_id:
						target_off = o_d
						break
			if not target_off.is_empty():
				break
		if not target_off.is_empty():
			break
	if target_off.is_empty():
		var bp: Dictionary = ensure_empire_bupers(state, faction_id)
		for o_raw in (bp.get("officer_pool", []) as Array):
			var o_p: Dictionary = o_raw
			if str(o_p.get("id", "")) == officer_id:
				target_off = o_p
				break
	if target_off.is_empty():
		return {"ok": false, "msg": "Officer not found."}
	var old_name: String = str(target_off.get("name", "Officer"))
	if old_name == clean_name:
		return {"ok": true, "msg": "Officer name unchanged."}
	target_off["name"] = clean_name
	var sp_rec: Dictionary = SpotlightChronicleType.get_spotlight_officer(state, officer_id)
	if not sp_rec.is_empty():
		sp_rec["name"] = clean_name
	if faction_id == state.player_faction:
		state.add_log("BuPers ROSTER: Officer %s renamed to %s." % [old_name, clean_name], "info")
	return {"ok": true, "msg": "Renamed %s -> %s." % [old_name, clean_name]}


const VETERAN_RECALL_QUARTERLY_CAP: int = 2
const VETERAN_RECALL_BASE_COST := {
	"AVG": 115,
	"VETERAN": 210,
	"ELITE": 340,
}


static func veteran_recall_remaining(state, faction_id: String) -> Dictionary:
	var bp: Dictionary = ensure_empire_bupers(state, faction_id)
	var cur_q: int = int(floor(float(state.day_float) / 90.0))
	var saved_q: int = int(bp.get("recall_quarter_idx", -1))
	var used: int = int(bp.get("recalls_used_quarter", 0)) if saved_q == cur_q else 0
	var rem: int = maxi(0, VETERAN_RECALL_QUARTERLY_CAP - used)
	var next_q_day: float = float(cur_q + 1) * 90.0
	var days_left: int = maxi(1, ceili(next_q_day - float(state.day_float)))
	return {
		"used": used,
		"cap": VETERAN_RECALL_QUARTERLY_CAP,
		"remaining": rem,
		"quarter_idx": cur_q,
		"days_to_reset": days_left,
	}


static func positive_traits_for_role(role: String) -> Array:
	var out: Array = []
	for tid_raw in OfficerTraitsType.OFFICER_TRAITS.keys():
		var tid: String = str(tid_raw)
		var td: Dictionary = OfficerTraitsType.OFFICER_TRAITS[tid]
		if str(td.get("role", "")) == role and bool(td.get("good", false)):
			out.append({
				"id": tid,
				"name": str(td.get("name", tid)),
				"effect": str(td.get("effect", "")),
			})
	return out


static func veteran_recall_quote(role: String, grade: String, trait_id: String = "") -> Dictionary:
	var g_key: String = grade if VETERAN_RECALL_BASE_COST.has(grade) else "VETERAN"
	var base_c: int = int(VETERAN_RECALL_BASE_COST[g_key])
	var role_c: int = 35 if role == "CO" else 0
	var trait_c: int = 85 if (role != "CO" and trait_id != "") else 0
	var tot_c: int = base_c + role_c + trait_c
	var sal_c: int = int(OFFICER_ANNUAL_SALARY.get(g_key, 10)) + 2
	var parts := PackedStringArray(["Base %s: %d Cr" % [g_key, base_c]])
	if role_c > 0:
		parts.append("Command Billet: +%d Cr" % role_c)
	if trait_c > 0:
		parts.append("Specialist Trait: +%d Cr" % trait_c)
	return {
		"cost_cr": tot_c,
		"salary_cr": sal_c,
		"breakdown": " · ".join(parts),
	}


static func recall_custom_veteran(state, faction_id: String, role: String, grade: String, personality: String = "steady", trait_id: String = "", custom_name: String = "", alignment: String = "") -> Dictionary:
	if not ALL_ROLES.has(role):
		return {"ok": false, "msg": "Invalid officer role."}
	if not VETERAN_RECALL_BASE_COST.has(grade):
		return {"ok": false, "msg": "Invalid veteran grade."}
	var qinfo: Dictionary = veteran_recall_remaining(state, faction_id)
	if int(qinfo["remaining"]) <= 0:
		return {"ok": false, "msg": "Quarterly Veteran Recall cap (%d/%d) reached — resets in %dd." % [
			int(qinfo["used"]), int(qinfo["cap"]), int(qinfo["days_to_reset"])]}
	var clean_trait: String = ""
	if role != "CO" and trait_id != "":
		var tinfo: Dictionary = OfficerTraitsType.trait_info(trait_id)
		if tinfo.is_empty() or str(tinfo.get("role", "")) != role or not bool(tinfo.get("good", false)):
			return {"ok": false, "msg": "Selected trait does not match %s role." % role}
		clean_trait = trait_id
	var quote: Dictionary = veteran_recall_quote(role, grade, clean_trait)
	var cost_cr: int = int(quote["cost_cr"])
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required for veteran recall)." % cost_cr}
	emp["treasury"] = float(emp["treasury"]) - float(cost_cr)
	var bp: Dictionary = ensure_empire_bupers(state, faction_id)
	bp["recall_quarter_idx"] = int(qinfo["quarter_idx"])
	bp["recalls_used_quarter"] = int(qinfo["used"]) + 1
	var oid: String = _next_officer_uid(state, faction_id)
	var def_loc: String = capital_of(state, faction_id)
	var used_map: Dictionary = _existing_names_map(state, faction_id)
	var rolled: Dictionary = CharacterNamesType.roll_name_with_gender(faction_id, state.rng, used_map)
	var o_name: String = custom_name.strip_edges()
	if o_name.is_empty():
		o_name = str(rolled.get("name", "Alys Abernethy"))
	elif o_name.length() > 40:
		o_name = o_name.substr(0, 40).strip_edges()
	var o_gender: String = str(rolled.get("gender", "f"))
	var o_pers: String = personality if (role == "CO" and OfficerPersonalityType.PERSONALITIES.has(personality)) else ("steady" if role == "CO" else "")
	var o_align: String = alignment if (role == "CO" and (alignment == "" or alignment == "conservative" or alignment == "modernizer")) else ""
	var tr_arr: Array = [clean_trait] if clean_trait != "" else []
	var prior_battles: int = 1 if grade == "AVG" else (3 if grade == "VETERAN" else 6)
	var prior_xp: int = 0 if grade == "AVG" else (2 if grade == "VETERAN" else 4)
	var used_pids: Dictionary = _existing_portraits_map(state, faction_id)
	var vet_off: Dictionary = {
		"id": oid,
		"name": o_name,
		"gender": o_gender,
		"role": role,
		"grade": grade,
		"personality": o_pers,
		"alignment": o_align,
		"character_id": "",
		"portrait_id": PortraitLibraryType.assign_officer_portrait_id(faction_id, role, "", oid, used_pids, o_gender),
		"rarity": "Recalled Veteran",
		"recalled_veteran": true,
		"perk": "",
		"drawback": "",
		"traits": tr_arr,
		"xp": prior_xp,
		"battles": prior_battles,
		"battle_record": [],
		"casualty": "",
		"wia_months": 0,
		"hire_cost": cost_cr,
		"salary": int(quote["salary_cr"]),
		"location_sys_id": def_loc,
	}
	OfficerMoraleType.ensure_officer_fields(state, vet_off, faction_id, false)
	(bp["officer_pool"] as Array).append(vet_off)
	var loc_name: String = str((state.systems.get(def_loc, {}) as Dictionary).get("name", def_loc))
	if faction_id == state.player_faction:
		var spec_tag: String = ""
		if clean_trait != "":
			spec_tag = " [%s]" % str(OfficerTraitsType.trait_info(clean_trait).get("name", clean_trait))
		elif role == "CO":
			spec_tag = " [%s]" % OfficerPersonalityType.display_name(o_pers)
		state.add_log("BuPers VETERAN RECALL: %s (%s %s%s) recalled from civilian sector to %s Reserve (-%d Cr)." % [
			o_name, grade, role, spec_tag, loc_name, cost_cr], "info")
	return {
		"ok": true,
		"officer": vet_off,
		"msg": "Recalled %s (%s %s) to %s Reserve (-%d Cr)." % [o_name, grade, role, loc_name, cost_cr],
	}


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
		var flt_adm: Dictionary = flt.get("admiral", {})
		if not flt_adm.is_empty() and str(flt_adm.get("casualty", "")) != "kia" and not bool(flt_adm.get("acting", false)):
			off_cr += int(flt_adm.get("salary", 20))
			off_cnt += 1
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


static func build_admiral_doctrine(off: Dictionary) -> Dictionary:
	var pers := str(off.get("personality", "steady")).to_lower()
	var doc_id := "wall"
	match pers:
		"glory", "hardline":
			doc_id = "offensive"
		"steady", "honourable":
			doc_id = "wall"
		"cautious":
			doc_id = "maneuver"
		"compassionate":
			doc_id = "logistics"
		_:
			var existing_doc := str(off.get("doctrine", ""))
			if existing_doc == "offensive" or existing_doc == "wall" or existing_doc == "maneuver" or existing_doc == "logistics":
				doc_id = existing_doc
	var is_boosted := (str(off.get("grade", "")) == "ELITE") or (str(off.get("character_id", "")) != "")
	var doc_label := "Wall of Battle"
	var doc_summary := ""
	var mql_b := 0
	var siege_m := 1.0
	var combat_m := 1.04
	var pd_b := 0.0
	var transit_m := 1.0
	var sensor_m := 1.0
	var dc_b := 1.0
	var cas_m := 1.0
	match doc_id:
		"offensive":
			doc_label = "Offensive Strike"
			mql_b = -1
			siege_m = 1.20 if is_boosted else 1.15
			combat_m = 1.04
			doc_summary = "MQL -1 · Siege +%d%% · Fleet Power +4%%" % [20 if is_boosted else 15]
		"wall":
			doc_label = "Wall of Battle"
			combat_m = 1.16 if is_boosted else 1.12
			pd_b = 1.3 if is_boosted else 1.0
			doc_summary = "Fleet Power +%d%% · PD +%s" % [16 if is_boosted else 12, "1.3" if is_boosted else "1.0"]
		"maneuver":
			doc_label = "Maneuver Warfare"
			transit_m = 1.16 if is_boosted else 1.12
			sensor_m = 1.20 if is_boosted else 1.15
			combat_m = 1.04
			doc_summary = "Transit +%d%% · Sensors +%d%% · Fleet Power +4%%" % [16 if is_boosted else 12, 20 if is_boosted else 15]
		"logistics":
			doc_label = "Fleet Logistics"
			dc_b = 1.22 if is_boosted else 1.15
			cas_m = 0.65 if is_boosted else 0.75
			combat_m = 1.04
			doc_summary = "DC +%d%% · Casualties -%d%% · Fleet Power +4%%" % [22 if is_boosted else 15, 35 if is_boosted else 25]
	off["role"] = "ADM"
	off["rank"] = "RADM"
	off["doctrine"] = doc_id
	off["doctrine_label"] = doc_label
	off["doctrine_summary"] = doc_summary
	off["mql_bonus"] = mql_b
	off["siege_mult"] = siege_m
	off["combat_mult"] = combat_m
	off["pd_bonus"] = pd_b
	off["transit_mult"] = transit_m
	off["sensor_mult"] = sensor_m
	off["dc_bonus"] = dc_b
	off["casualty_mult"] = cas_m
	return off


static func can_promote_captain(off: Dictionary) -> bool:
	if off.is_empty():
		return false
	if str(off.get("role", "")) != "CO":
		return false
	if bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		return false
	if str(off.get("casualty", "")) != "":
		return false
	var gr := str(off.get("grade", "AVG"))
	return gr == "VETERAN" or gr == "ELITE"


static func promote_to_admiral(state, faction_id: String, source_id: String, from_ship_uid: String = "") -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	if from_ship_uid != "":
		var loc := find_ship_by_uid(state, faction_id, from_ship_uid)
		if loc.is_empty():
			return {"ok": false, "msg": "Ship not found in active fleets."}
		var flt: Dictionary = loc["fleet"]
		var ship: Dictionary = loc["ship"]
		var cap: Dictionary = ship.get("captain", {})
		if cap.is_empty():
			return {"ok": false, "msg": "No Commanding Officer aboard that warship."}
		if source_id != "" and str(cap.get("id", "")) != source_id:
			return {"ok": false, "msg": "Specified Captain does not match that warship's Commanding Officer."}
		if not can_promote_captain(cap):
			return {"ok": false, "msg": "Only fit VETERAN or ELITE Commanding Officers can be promoted to Rear Admiral."}
		if float(emp.get("treasury", 0.0)) < float(ADMIRAL_PROMOTION_COST_CR):
			return {"ok": false, "msg": "Need %d Cr to commission a Rear Admiral." % ADMIRAL_PROMOTION_COST_CR}
		var cur_sys := str(flt.get("system_id", ""))
		if cur_sys == "" or not state.systems.has(cur_sys):
			cur_sys = capital_of(state, faction_id)
		emp["treasury"] = float(emp["treasury"]) - float(ADMIRAL_PROMOTION_COST_CR)
		var acting_co := {
			"id": _next_officer_uid(state, faction_id),
			"name": "Acting CO",
			"role": "CO",
			"grade": "POOR",
			"personality": "steady",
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
			"location_sys_id": cur_sys,
		}
		ship["captain"] = acting_co
		cap["salary"] = int(cap.get("salary", 14)) + 12
		cap["location_sys_id"] = cur_sys
		build_admiral_doctrine(cap)
		pool.append(cap)
		var log_msg := "ADMIRALTY PROMOTION: %s promoted to Rear Admiral (RADM) — %s!" % [str(cap["name"]), str(cap["doctrine_label"])]
		if faction_id == str(state.player_faction):
			state.add_log(log_msg, "info")
			SpotlightChronicleType.on_admiral_promoted(state, cap, str(ship.get("name", "Flagship")))
		return {"ok": true, "admiral": cap, "msg": log_msg}
	var off_idx := -1
	for i in range(pool.size()):
		if str((pool[i] as Dictionary).get("id", "")) == source_id:
			off_idx = i
			break
	if off_idx < 0:
		return {"ok": false, "msg": "Captain not found in BuPers reserve."}
	var off: Dictionary = pool[off_idx]
	if not can_promote_captain(off):
		return {"ok": false, "msg": "Only fit VETERAN or ELITE Commanding Officers can be promoted to Rear Admiral."}
	if float(emp.get("treasury", 0.0)) < float(ADMIRAL_PROMOTION_COST_CR):
		return {"ok": false, "msg": "Need %d Cr to commission a Rear Admiral." % ADMIRAL_PROMOTION_COST_CR}
	emp["treasury"] = float(emp["treasury"]) - float(ADMIRAL_PROMOTION_COST_CR)
	off["salary"] = int(off.get("salary", 14)) + 12
	var loc_sys := str(off.get("location_sys_id", ""))
	if loc_sys == "" or not state.systems.has(loc_sys):
		off["location_sys_id"] = capital_of(state, faction_id)
	build_admiral_doctrine(off)
	var log_msg2 := "ADMIRALTY PROMOTION: %s promoted to Rear Admiral (RADM) — %s!" % [str(off["name"]), str(off["doctrine_label"])]
	if faction_id == str(state.player_faction):
		state.add_log(log_msg2, "info")
		SpotlightChronicleType.on_admiral_promoted(state, off, "BuPers Reserve")
	return {"ok": true, "admiral": off, "msg": log_msg2}


static func assign_admiral_to_fleet(state, faction_id: String, admiral_id: String, fleet_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	var off_idx := -1
	for i in range(pool.size()):
		if str((pool[i] as Dictionary).get("id", "")) == admiral_id:
			off_idx = i
			break
	if off_idx < 0:
		return {"ok": false, "msg": "Rear Admiral not found in BuPers reserve."}
	var off: Dictionary = pool[off_idx]
	if str(off.get("role", "")) != "ADM":
		return {"ok": false, "msg": "%s does not hold flag rank (RADM)." % str(off.get("name", "Officer"))}
	if str(off.get("casualty", "")) != "":
		return {"ok": false, "msg": "RADM %s is currently %s and unfit for command." % [str(off["name"]), str(off["casualty"]).to_upper()]}
	if fleet_id == "" or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Target fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Target fleet does not belong to your empire."}
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Cannot assign a Fleet Admiral while fleet is in hyperspace transit."}
	build_admiral_doctrine(off)
	var off_sys := str(off.get("location_sys_id", ""))
	if off_sys == "" or not state.systems.has(off_sys):
		off_sys = capital_of(state, faction_id)
		off["location_sys_id"] = off_sys
	var flt_sys := str(flt.get("system_id", ""))
	if off_sys == flt_sys:
		pool.remove_at(off_idx)
		var prev_adm: Dictionary = flt.get("admiral", {})
		var prev_al: String = officer_alignment(prev_adm)
		if prev_al == "":
			prev_al = str(flt.get("last_relieved_adm_align", ""))
		if not prev_adm.is_empty() and str(prev_adm.get("casualty", "")) != "kia":
			prev_adm["location_sys_id"] = flt_sys
			OfficerMoraleType.on_officer_relieved(state, faction_id, prev_adm, str(flt.get("name", "Fleet")))
			pool.append(prev_adm)
		off["location_sys_id"] = flt_sys
		flt["admiral"] = off
		flt["last_relieved_adm_align"] = ""
		var pol_note: String = _apply_political_replacement(state, faction_id, prev_al, officer_alignment(off), str(flt.get("name", "Fleet")), true)
		return {
			"ok": true,
			"in_transit": false,
			"msg": "RADM %s hoisted flag aboard %s (%s).%s" % [str(off["name"]), str(flt["name"]), str(off.get("doctrine_label", "")), pol_note],
		}
	var lct = _logistics_convoys(state)
	var disp: Dictionary = lct.dispatch_admiral_transport(state, faction_id, off_sys, fleet_id, off)
	if not bool(disp.get("ok", false)):
		return disp
	pool.remove_at(off_idx)
	var cid := str(disp.get("convoy_id", ""))
	var eta := float(disp.get("eta_days", 0.0))
	var orig_n := str((state.systems.get(off_sys, {}) as Dictionary).get("name", off_sys))
	var dst_n := str((state.systems.get(flt_sys, {}) as Dictionary).get("name", flt_sys))
	return {
		"ok": true,
		"in_transit": true,
		"convoy_id": cid,
		"eta_days": eta,
		"msg": "Dispatched RADM %s aboard PAX shuttle from %s to %s (~%.1fd)." % [str(off["name"]), orig_n, dst_n, eta],
	}


static func unassign_admiral(state, faction_id: String, fleet_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	if fleet_id == "" or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Fleet does not belong to your empire."}
	var adm: Dictionary = flt.get("admiral", {})
	if adm.is_empty():
		return {"ok": false, "msg": "No Flag Officer currently assigned to %s." % str(flt["name"])}
	var cur_sys := str(flt.get("system_id", ""))
	if cur_sys == "" or not state.systems.has(cur_sys):
		cur_sys = capital_of(state, faction_id)
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	flt["last_relieved_adm_align"] = officer_alignment(adm)
	flt["admiral"] = {}
	if str(adm.get("casualty", "")) != "kia":
		adm["location_sys_id"] = cur_sys
		OfficerMoraleType.on_officer_relieved(state, faction_id, adm, str(flt.get("name", "Fleet")))
		pool.append(adm)
	return {"ok": true, "msg": "Relieved RADM %s from %s to BuPers reserve." % [str(adm.get("name", "Admiral")), str(flt["name"])]}


static func complete_admiral_delivery(state, faction_id: String, fleet_id: String, adm: Dictionary, arrival_sys_id: String) -> void:
	if adm.is_empty() or not state.empires.has(faction_id):
		return
	var clean_adm: Dictionary = adm.duplicate(true)
	build_admiral_doctrine(clean_adm)
	var loc_sys := arrival_sys_id if (arrival_sys_id != "" and state.systems.has(arrival_sys_id)) else capital_of(state, faction_id)
	clean_adm["location_sys_id"] = loc_sys
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp["officer_pool"]
	if fleet_id == "" or not state.fleets.has(fleet_id) or str((state.fleets[fleet_id] as Dictionary).get("faction", "")) != faction_id:
		pool.append(clean_adm)
		if faction_id == str(state.player_faction):
			var s_n := str((state.systems.get(loc_sys, {}) as Dictionary).get("name", loc_sys))
			state.add_log("BuPers PAX DIVERTED: RADM %s safely diverted to reserve at %s (target fleet lost)." % [
				str(clean_adm.get("name", "Admiral")), s_n], "info")
		return
	var flt: Dictionary = state.fleets[fleet_id]
	var prev_adm: Dictionary = flt.get("admiral", {})
	var prev_al: String = officer_alignment(prev_adm)
	if prev_al == "":
		prev_al = str(flt.get("last_relieved_adm_align", ""))
	if not prev_adm.is_empty() and str(prev_adm.get("casualty", "")) != "kia":
		prev_adm["location_sys_id"] = loc_sys
		OfficerMoraleType.on_officer_relieved(state, faction_id, prev_adm, str(flt.get("name", "Fleet")))
		pool.append(prev_adm)
	flt["admiral"] = clean_adm
	flt["last_relieved_adm_align"] = ""
	_apply_political_replacement(state, faction_id, prev_al, officer_alignment(clean_adm), str(flt.get("name", "Fleet")), true)
	if faction_id == str(state.player_faction):
		state.add_log("BuPers PAX ARRIVED: RADM %s hoisted flag aboard %s (%s)!" % [
			str(clean_adm.get("name", "Admiral")), str(flt["name"]), str(clean_adm.get("doctrine_label", ""))], "info")


static func pending_admiral_transfer_for_fleet(state, fleet_id: String) -> Dictionary:
	if state == null or fleet_id == "" or typeof(state.convoys) != TYPE_DICTIONARY:
		return {}
	var lct = _logistics_convoys(state)
	for raw_cid in state.convoys.keys():
		var cid := str(raw_cid)
		var cnv: Dictionary = state.convoys[cid]
		if str(cnv.get("cargo_kind", "")) != "admiral_transfer":
			continue
		if str(cnv.get("target_fleet_id", "")) != fleet_id:
			continue
		var od: Dictionary = cnv.get("officer_data", {})
		var orig_id := str(cnv.get("origin_sys_id", ""))
		var orig_n := str((state.systems.get(orig_id, {}) as Dictionary).get("name", orig_id))
		var eta := float(lct.remaining_convoy_eta_days(state, cnv))
		return {
			"convoy_id": cid,
			"kind": "admiral_transfer",
			"officer_name": str(od.get("name", "Admiral")),
			"doctrine": str(od.get("doctrine", "")),
			"doctrine_label": str(od.get("doctrine_label", "Flag")),
			"eta_days": eta,
			"status": str(cnv.get("status", "transit")),
			"origin_name": orig_n,
		}
	return {}


const STANDING_ORDER_ORDER := ["standard", "wall_defense", "hunter_killer", "raider_recon"]


static func get_fleet_standing_order(flt: Dictionary) -> String:
	var raw: String = str(flt.get("standing_order", "standard")).strip_edges().to_lower()
	return raw if STANDING_ORDER_ORDER.has(raw) else "standard"


static func standing_order_def(order_id: String) -> Dictionary:
	var norm: String = order_id.strip_edges().to_lower()
	match norm:
		"wall_defense":
			return {
				"id": "wall_defense",
				"label": "Wall & Point Defense",
				"short": "Wall & PD",
				"preferred_admiral": "wall",
				"synergy_label": "Iron Wall",
				"synergy_summary": "+5% Fleet Power · +0.4 PD",
				"combat_mult": 1.05,
				"transit_mult": 0.92,
				"sensor_mult": 1.0,
				"siege_mult": 1.0,
				"pd_bonus": 0.4,
				"dc_bonus": 1.05,
				"casualty_mult": 0.92,
				"sits_ew": "jamming",
				"sits_decoy": "auto",
				"summary": "+5% Fleet Power, +0.4 PD, -8% transit speed. SITS: Escorts open in Active Jamming. Aligns with Wall of Battle.",
			}
		"hunter_killer":
			return {
				"id": "hunter_killer",
				"label": "Hunter-Killer Strike",
				"short": "Hunter-Killer",
				"preferred_admiral": "offensive",
				"synergy_label": "Shock Doctrine",
				"synergy_summary": "+5% Fleet Power · +8% Siege",
				"combat_mult": 1.06,
				"transit_mult": 1.06,
				"sensor_mult": 0.95,
				"siege_mult": 1.10,
				"pd_bonus": -0.2,
				"dc_bonus": 0.96,
				"casualty_mult": 1.06,
				"sits_ew": "burn_through",
				"sits_decoy": "heavy",
				"summary": "+6% Fleet Power, +6% Transit, +10% Siege (-5% Sensors). SITS: Lead Burn-Through & Heavy Decoys. Aligns with Offensive Strike.",
			}
		"raider_recon":
			return {
				"id": "raider_recon",
				"label": "Raider & Recon Screen",
				"short": "Raider/Recon",
				"preferred_admiral": "maneuver",
				"synergy_label": "Ghost Squadron",
				"synergy_summary": "+10% Sensors · +6% Transit",
				"combat_mult": 0.96,
				"transit_mult": 1.10,
				"sensor_mult": 1.15,
				"siege_mult": 0.92,
				"pd_bonus": 0.0,
				"dc_bonus": 1.0,
				"casualty_mult": 0.94,
				"sits_ew": "passive",
				"sits_decoy": "heavy",
				"summary": "+15% Sensors, +10% Transit (-4% Power). SITS: Heavy Decoys for raiding endurance. Aligns with Maneuver Warfare.",
			}
		_:
			return {
				"id": "standard",
				"label": "Standard Doctrine",
				"short": "Standard",
				"preferred_admiral": "logistics",
				"synergy_label": "Sustained Ops",
				"synergy_summary": "+10% DC · -10% Casualties",
				"combat_mult": 1.0,
				"transit_mult": 1.0,
				"sensor_mult": 1.0,
				"siege_mult": 1.0,
				"pd_bonus": 0.0,
				"dc_bonus": 1.0,
				"casualty_mult": 1.0,
				"sits_ew": "passive",
				"sits_decoy": "auto",
				"summary": "Balanced fleet posture. Aligns with Fleet Logistics (+10% DC, -10% casualties).",
			}


static func doctrine_alignment(flt: Dictionary) -> Dictionary:
	var order_id: String = get_fleet_standing_order(flt)
	var odef: Dictionary = standing_order_def(order_id)
	var out: Dictionary = {
		"aligned": false,
		"order_id": order_id,
		"order_label": str(odef.get("label", "Standard Doctrine")),
		"order_short": str(odef.get("short", "Standard")),
		"synergy_label": "",
		"synergy_summary": "",
		"admiral_doctrine": "",
		"admiral_doctrine_label": "",
		"admiral_name": "",
		"combat_mult": 1.0,
		"transit_mult": 1.0,
		"sensor_mult": 1.0,
		"siege_mult": 1.0,
		"pd_bonus": 0.0,
		"dc_bonus": 1.0,
		"casualty_mult": 1.0,
	}
	if flt.is_empty():
		return out
	var raw_adm = flt.get("admiral", {})
	if typeof(raw_adm) != TYPE_DICTIONARY or (raw_adm as Dictionary).is_empty():
		return out
	var adm: Dictionary = raw_adm
	if str(adm.get("casualty", "")) != "":
		return out
	if not adm.has("doctrine") or str(adm.get("doctrine", "")) == "":
		var stamped: Dictionary = adm.duplicate(true)
		build_admiral_doctrine(stamped)
		adm = stamped
	var adm_doc: String = str(adm.get("doctrine", "wall"))
	out["admiral_doctrine"] = adm_doc
	out["admiral_doctrine_label"] = str(adm.get("doctrine_label", "Wall of Battle"))
	out["admiral_name"] = str(adm.get("name", ""))
	if adm_doc == str(odef.get("preferred_admiral", "")):
		out["aligned"] = true
		out["synergy_label"] = str(odef.get("synergy_label", ""))
		out["synergy_summary"] = str(odef.get("synergy_summary", ""))
		match order_id:
			"wall_defense":
				out["combat_mult"] = 1.05
				out["pd_bonus"] = 0.4
			"hunter_killer":
				out["combat_mult"] = 1.05
				out["siege_mult"] = 1.08
			"raider_recon":
				out["sensor_mult"] = 1.10
				out["transit_mult"] = 1.06
			_:
				out["dc_bonus"] = 1.10
				out["casualty_mult"] = 0.90
	return out


static func admiral_bonuses_for_fleet(flt: Dictionary) -> Dictionary:
	var order_id: String = get_fleet_standing_order(flt)
	var odef: Dictionary = standing_order_def(order_id)
	var align: Dictionary = doctrine_alignment(flt)
	var aligned: bool = bool(align.get("aligned", false))
	var res: Dictionary = {
		"has_admiral": false,
		"name": "",
		"rank": "",
		"role": "",
		"doctrine": "",
		"doctrine_label": "",
		"doctrine_summary": "",
		"standing_order": order_id,
		"standing_order_label": str(odef.get("label", "Standard Doctrine")),
		"doctrine_aligned": aligned,
		"synergy_label": str(align.get("synergy_label", "")),
		"mql_bonus": 0,
		"siege_mult": float(odef.get("siege_mult", 1.0)),
		"combat_mult": float(odef.get("combat_mult", 1.0)),
		"pd_bonus": float(odef.get("pd_bonus", 0.0)),
		"transit_mult": float(odef.get("transit_mult", 1.0)),
		"sensor_mult": float(odef.get("sensor_mult", 1.0)),
		"dc_bonus": float(odef.get("dc_bonus", 1.0)),
		"casualty_mult": float(odef.get("casualty_mult", 1.0)),
	}
	if flt.is_empty():
		return res
	var raw_adm = flt.get("admiral", {})
	if typeof(raw_adm) != TYPE_DICTIONARY or (raw_adm as Dictionary).is_empty():
		return res
	var adm: Dictionary = raw_adm
	if str(adm.get("casualty", "")) != "":
		return res
	if not adm.has("doctrine") or str(adm.get("doctrine", "")) == "":
		var stamped: Dictionary = adm.duplicate(true)
		build_admiral_doctrine(stamped)
		adm = stamped
	res["has_admiral"] = true
	res["name"] = str(adm.get("name", ""))
	res["rank"] = str(adm.get("rank", "RADM"))
	res["role"] = "ADM"
	res["doctrine"] = str(adm.get("doctrine", "wall"))
	res["doctrine_label"] = str(adm.get("doctrine_label", "Wall of Battle"))
	res["doctrine_summary"] = str(adm.get("doctrine_summary", ""))
	res["mql_bonus"] = int(adm.get("mql_bonus", 0))
	res["siege_mult"] = float(adm.get("siege_mult", 1.0)) * float(odef.get("siege_mult", 1.0)) * float(align.get("siege_mult", 1.0))
	res["combat_mult"] = float(adm.get("combat_mult", 1.04)) * float(odef.get("combat_mult", 1.0)) * float(align.get("combat_mult", 1.0))
	res["pd_bonus"] = float(adm.get("pd_bonus", 0.0)) + float(odef.get("pd_bonus", 0.0)) + float(align.get("pd_bonus", 0.0))
	res["transit_mult"] = float(adm.get("transit_mult", 1.0)) * float(odef.get("transit_mult", 1.0)) * float(align.get("transit_mult", 1.0))
	res["sensor_mult"] = float(adm.get("sensor_mult", 1.0)) * float(odef.get("sensor_mult", 1.0)) * float(align.get("sensor_mult", 1.0))
	res["dc_bonus"] = float(adm.get("dc_bonus", 1.0)) * float(odef.get("dc_bonus", 1.0)) * float(align.get("dc_bonus", 1.0))
	res["casualty_mult"] = float(adm.get("casualty_mult", 1.0)) * float(odef.get("casualty_mult", 1.0)) * float(align.get("casualty_mult", 1.0))
	return res


static func is_fast_learner(off: Dictionary) -> bool:
	if off.is_empty():
		return false
	if bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		return false
	if str(off.get("character_id", "")) != "":
		return false
	if str(off.get("role", "")) == "ADM":
		return false
	var gr := str(off.get("grade", ""))
	if gr != "AVG" and gr != "VETERAN":
		return false
	var raw_traits: Variant = off.get("traits", [])
	if typeof(raw_traits) == TYPE_ARRAY and not (raw_traits as Array).is_empty():
		return false
	return true


static func _date_str(state) -> String:
	if state == null:
		return "1905 PD"
	var d := int(floor(float(state.day_float)))
	var yr := 1905 + int(d / 360)
	var rem := d % 360
	var mo := 1 + int(rem / 30)
	var dy := 1 + (rem % 30)
	return "%d PD M%02d D%02d" % [yr, mo, dy]


static func append_battle_record(off: Dictionary, state, sys_name: String, ship_name: String, won: bool, opponent_label: String = "") -> void:
	if off.is_empty():
		return
	if not off.has("battle_record") or typeof(off["battle_record"]) != TYPE_ARRAY:
		off["battle_record"] = []
	var arr: Array = off["battle_record"]
	arr.append({
		"date": _date_str(state),
		"system": sys_name if sys_name != "" else "Deep Space",
		"ship": ship_name if ship_name != "" else "Warship",
		"outcome": "VICTORY" if won else "DEFEAT",
		"opponent": opponent_label,
	})
	if arr.size() > MAX_BATTLE_RECORD_ENTRIES:
		off["battle_record"] = arr.slice(arr.size() - MAX_BATTLE_RECORD_ENTRIES)


static func record_fleet_admiral_battle(state, flt: Dictionary, won: bool, sys_name: String = "", opponent_label: String = "") -> void:
	if flt.is_empty():
		return
	var raw_adm: Variant = flt.get("admiral", {})
	if typeof(raw_adm) != TYPE_DICTIONARY or (raw_adm as Dictionary).is_empty():
		return
	var adm: Dictionary = raw_adm
	if str(adm.get("casualty", "")) == "kia":
		return
	adm["battles"] = int(adm.get("battles", 0)) + 1
	var flt_label := str(flt.get("name", "Fleet Flag"))
	var fuid := str(flt.get("flagship_uid", ""))
	if fuid != "":
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v
			if str(sh.get("uid", "")) == fuid:
				flt_label = str(sh.get("name", flt_label))
				break
	append_battle_record(adm, state, sys_name, flt_label, won, opponent_label)
	OfficerMoraleType.on_admiral_battle_outcome(adm, won)


static func award_post_battle_officer_growth(state, ship: Dictionary, won: bool, is_player_ship: bool, sys_name: String = "", opponent_label: String = "", faction_id: String = "") -> Array:
	var events: Array = []
	if ship.is_empty():
		return events
	var ship_name := str(ship.get("name", "Warship"))
	var eff_fac: String = faction_id if faction_id != "" else (str(state.player_faction) if (is_player_ship and state != null) else "")
	var base_xp := (3 if won else 2) + EmpireIdentityType.get_int(eff_fac, "officer_xp_bonus", 0)
	var targets: Array = []
	var raw_cap: Variant = ship.get("captain", {})
	if typeof(raw_cap) == TYPE_DICTIONARY and not (raw_cap as Dictionary).is_empty():
		targets.append({"role": "CO", "off": raw_cap as Dictionary})
	var raw_offs: Variant = ship.get("officers", {})
	if typeof(raw_offs) == TYPE_DICTIONARY:
		var offs_map: Dictionary = raw_offs
		for r in STATION_ROLES:
			var raw_o: Variant = offs_map.get(r, {})
			if typeof(raw_o) == TYPE_DICTIONARY and not (raw_o as Dictionary).is_empty():
				targets.append({"role": r, "off": raw_o as Dictionary})
	for entry_v in targets:
		var entry: Dictionary = entry_v
		var role := str(entry["role"])
		var o: Dictionary = entry["off"]
		if str(o.get("casualty", "")) != "":
			continue
		if bool(o.get("acting", false)) or bool(o.get("entourage", false)):
			continue
		var fl := is_fast_learner(o)
		var xp_gain := base_xp + (FAST_LEARNER_BONUS_XP if fl else 0)
		o["battles"] = int(o.get("battles", 0)) + 1
		append_battle_record(o, state, sys_name, ship_name, won, opponent_label)
		var change := CampaignStateType.add_xp(o, xp_gain)
		if change == "promoted":
			var new_grade := str(o.get("grade", "AVG"))
			o["salary"] = int(OFFICER_ANNUAL_SALARY.get(new_grade, 8))
			var pmsg := "BuPers Promotion: %s (%s on %s) promoted to %s!" % [str(o.get("name", "Officer")), role, ship_name, new_grade]
			events.append(pmsg)
			if is_player_ship and state != null:
				state.add_log(pmsg, "info")
				if new_grade == "ELITE" and role == "CO":
					SpotlightChronicleType.on_officer_promoted_elite(state, o, ship_name)
		if STATION_ROLES.has(role) and state != null:
			if not o.has("traits") or typeof(o["traits"]) != TYPE_ARRAY:
				o["traits"] = []
			var cur_traits: Array = o["traits"]
			if cur_traits.size() < 2:
				var role_pool: Array = OfficerTraitsType.ROLE_TRAIT_POOLS.get(role, [])
				var avail: Array = []
				for raw_tid in role_pool:
					var tid := str(raw_tid)
					var tinfo: Dictionary = OfficerTraitsType.trait_info(tid)
					if bool(tinfo.get("good", false)) and not cur_traits.has(tid):
						avail.append(tid)
				if not avail.is_empty():
					var chance := (FAST_LEARNER_TRAIT_CHANCE if fl else STANDARD_TRAIT_CHANCE) + EmpireIdentityType.get_float(eff_fac, "officer_trait_bonus", 0.0)
					if float(state.rng.randf()) < chance:
						var pick_tid := str(avail[state.rng.randi_range(0, avail.size() - 1)])
						cur_traits.append(pick_tid)
						var picked_info: Dictionary = OfficerTraitsType.trait_info(pick_tid)
						var tname := str(picked_info.get("name", pick_tid))
						var tmsg := "BuPers Distinction: %s (%s on %s) earned [%s]!" % [str(o.get("name", "Officer")), role, ship_name, tname]
						events.append(tmsg)
						if is_player_ship:
							state.add_log(tmsg, "info")
	# Build 242: Surviving warships accumulate combat XP and earn crew veterancy (POOR -> AVG -> VETERAN -> ELITE)
	var cur_cg: String = str(ship.get("crew_grade", "AVG"))
	var hull_after: float = float(ship.get("hull_pct", 100.0))
	var ship_xp_gain: int = (3 if (won and hull_after < 65.0) else (2 if won else 1))
	var new_cxp: int = int(ship.get("combat_xp", 0)) + ship_xp_gain
	ship["combat_xp"] = new_cxp
	var next_cg: String = ""
	if cur_cg == "POOR" and new_cxp >= 2:
		next_cg = "AVG"
	elif cur_cg == "AVG" and new_cxp >= 5:
		next_cg = "VETERAN"
	elif cur_cg == "VETERAN" and new_cxp >= 10:
		next_cg = "ELITE"
	if next_cg != "":
		ship["crew_grade"] = next_cg
		var cmsg := "CREW VETERANCY: %s's crew earned %s rating after the Battle of %s!" % [ship_name, next_cg, sys_name if sys_name != "" else "Deep Space"]
		events.append(cmsg)
		if is_player_ship and state != null:
			state.add_log(cmsg, "info")
	OfficerMoraleType.on_battle_outcome(state, ship, won, eff_fac)
	return events


static func preview_admiral_promotion(off: Dictionary, from_ship_name: String = "", location_name: String = "") -> Dictionary:
	var copy: Dictionary = off.duplicate(true)
	build_admiral_doctrine(copy)
	var off_name := str(off.get("name", "Captain"))
	var off_grade := str(off.get("grade", "VETERAN"))
	var pers_label := OfficerPersonalityType.display_name(str(off.get("personality", "steady")))
	var old_salary := int(off.get("salary", int(OFFICER_ANNUAL_SALARY.get(off_grade, 14))))
	var new_salary := old_salary + 12
	var is_boosted := (off_grade == "ELITE") or (str(off.get("character_id", "")) != "")
	var doc_label := str(copy.get("doctrine_label", "Wall of Battle"))
	var doc_summary := str(copy.get("doctrine_summary", ""))
	var tier_tag := " [ELITE/Rare Enhanced Tier]" if is_boosted else ""
	var loc_tag := (" @ %s" % location_name) if location_name != "" else ""
	var lines := PackedStringArray([
		"Current: Captain %s (%s CO · Personality: %s · %d Cr/yr)%s" % [off_name, off_grade, pers_label, old_salary, loc_tag],
		"After Promotion: Rear Admiral (RADM) %s · Doctrine: %s%s" % [off_name, doc_label, tier_tag],
		"Fleet-Wide Bonuses: %s" % doc_summary,
		"Commission Cost: %d Cr · Salary %d -> %d Cr/yr (+12 Cr/yr)" % [ADMIRAL_PROMOTION_COST_CR, old_salary, new_salary],
	])
	if from_ship_name != "":
		lines.append("Installs an Acting CO aboard %s and places RADM in BuPers Reserve." % from_ship_name)
	return {
		"ok": can_promote_captain(off),
		"doctrine_label": doc_label,
		"doctrine_summary": doc_summary,
		"old_salary": old_salary,
		"new_salary": new_salary,
		"cost": ADMIRAL_PROMOTION_COST_CR,
		"tooltip": "\n".join(lines),
		"admiral_preview": copy,
	}


static func preview_crew_drill(crew_grade: String) -> String:
	var cur_g := crew_grade if GRADE_ORDER.has(crew_grade) else "AVG"
	var cur_eff := OfficerTraitsType.role_grade_effect("CREW", cur_g)
	if cur_g == "VETERAN" or cur_g == "ELITE":
		return "Ship's Company Work-Up Drills\nCurrent (%s): %s\nMaximum drill grade reached (ELITE is earned through combat)." % [cur_g, cur_eff]
	var next_g := "AVG" if cur_g == "POOR" else "VETERAN"
	var next_eff := OfficerTraitsType.role_grade_effect("CREW", next_g)
	var cr_cost := 55 if next_g == "AVG" else 115
	var crew_cost := 20 if next_g == "AVG" else 35
	return "Ship's Company Work-Up Drills (%s -> %s)\nBefore (%s): %s\nAfter (%s): %s\nCost: %d Cr · %d ratings from Crew Pool (requires friendly system)." % [
		cur_g, next_g, cur_g, cur_eff, next_g, next_eff, cr_cost, crew_cost]


# Packet 16 (Build 415): Late-game Anti-Tedium QOL — Auto-Staff Reserve Officers.
# Prioritizes frontline/border stationary ships (then hull CLASS_POWER desc), filling vacant/acting/KIA
# billets first and then upgrading POOR billets with VETERAN/ELITE reserves.
static func auto_staff_reserve_officers(state, faction_id: String) -> Dictionary:
	var bp := ensure_empire_bupers(state, faction_id)
	var pool: Array = bp.get("officer_pool", []) as Array
	if pool.is_empty():
		return {"ok": false, "assigned": 0, "upgraded": 0, "msg": "No officers available in BuPers reserve."}
	# Collect stationary ships with frontline + tonnage priority.
	var ship_entries: Array = []
	for fid_raw in state.fleets.keys():
		var flt: Dictionary = state.fleets[str(fid_raw)]
		if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
			continue
		var sid: String = str(flt.get("system_id", ""))
		var frontline := false
		for nb_raw in state.neighbors_of(sid):
			var nb_to: String = str((nb_raw as Dictionary).get("to", ""))
			if state.systems.has(nb_to):
				var nown: String = str((state.systems[nb_to] as Dictionary).get("owner", ""))
				if nown != "" and nown != faction_id and bool(state.is_hostile(faction_id, nown)):
					frontline = true
					break
		for sh_raw in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_raw
			var uid: String = str(sh.get("uid", ""))
			if uid == "":
				continue
			var pwr: float = float(state.CLASS_POWER.get(str(sh.get("class_id", "")), 10.0))
			ship_entries.append({"ship": sh, "uid": uid, "prio": (1000.0 if frontline else 0.0) + pwr})
	if ship_entries.is_empty():
		return {"ok": false, "assigned": 0, "upgraded": 0, "msg": "No stationary fleets available for officer transfers."}
	ship_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["prio"]) > float(b["prio"]))
	var assigned := 0
	var upgraded := 0
	# Pass 1: Fill vacant, acting, or KIA billets.
	for entry in ship_entries:
		var sh: Dictionary = entry["ship"]
		var uid: String = str(entry["uid"])
		for role_raw in ALL_ROLES:
			var role: String = str(role_raw)
			var cur_o: Dictionary = (sh.get("captain", {}) as Dictionary) if role == "CO" else ((sh.get("officers", {}) as Dictionary).get(role, {}) as Dictionary)
			var needs_fill: bool = cur_o.is_empty() or bool(cur_o.get("acting", false)) or str(cur_o.get("casualty", "")) != ""
			if not needs_fill:
				continue
			var best_id := ""
			var best_g := -1
			for off_raw in (bp.get("officer_pool", []) as Array):
				var off: Dictionary = off_raw
				if str(off.get("role", "")) != role or str(off.get("casualty", "")) != "":
					continue
				var gi: int = GRADE_ORDER.find(str(off.get("grade", "AVG")))
				if gi > best_g:
					best_g = gi
					best_id = str(off.get("id", ""))
			if best_id != "":
				var res := assign_officer_to_ship(state, faction_id, best_id, uid)
				if bool(res.get("ok", false)):
					assigned += 1
	# Pass 2: Upgrade POOR billets with VETERAN or ELITE reserves.
	for entry in ship_entries:
		var sh: Dictionary = entry["ship"]
		var uid: String = str(entry["uid"])
		for role_raw in ALL_ROLES:
			var role: String = str(role_raw)
			var cur_o: Dictionary = (sh.get("captain", {}) as Dictionary) if role == "CO" else ((sh.get("officers", {}) as Dictionary).get(role, {}) as Dictionary)
			if cur_o.is_empty() or bool(cur_o.get("entourage", false)) or str(cur_o.get("grade", "AVG")) != "POOR":
				continue
			var best_id := ""
			var best_g := 1
			for off_raw in (bp.get("officer_pool", []) as Array):
				var off: Dictionary = off_raw
				if str(off.get("role", "")) != role or str(off.get("casualty", "")) != "":
					continue
				var gi: int = GRADE_ORDER.find(str(off.get("grade", "AVG")))
				if gi > best_g:
					best_g = gi
					best_id = str(off.get("id", ""))
			if best_id != "":
				var res := assign_officer_to_ship(state, faction_id, best_id, uid)
				if bool(res.get("ok", false)):
					assigned += 1
					upgraded += 1
	if assigned <= 0:
		return {"ok": false, "assigned": 0, "upgraded": 0, "msg": "All stationary billets are already staffed with matching or higher-grade officers."}
	var msg := "Auto-Staffed %d reserve officer(s) across stationary warships (%d POOR billets upgraded)." % [assigned, upgraded]
	if faction_id == state.player_faction:
		state.add_log("BuPers AUTO-STAFF: %s" % msg, "info")
	return {"ok": true, "assigned": assigned, "upgraded": upgraded, "msg": msg}
