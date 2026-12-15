# Build 113 (Slice 5): Internal Politics & Admiralty-to-Government Petitions.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name PoliticsSystem
extends RefCounted

const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")

const GOV_BODIES := {
	"manticore": "Parliament & Prime Minister",
	"haven": "Committee of Public Safety",
	"andermani": "Imperial Chancellery",
	"silesia": "Confederacy Diet",
	"neutral": "Local System Council",
	"pirates": "Corsair Syndicate",
}

const PETITION_ORDER := ["accelerated_academy", "war_bonds", "trade_subsidy", "naval_triumph"]
const NAVAL_TRIUMPH_COST_CR := 90

const PETITION_DEFS := {
	"accelerated_academy": {
		"label": "Petition: Wartime Accelerated Naval Academy",
		"requires_war": true,
		"cooldown_days": 120.0,
		"deliberation_days": 45.0,
		"desc": "Ask your Government to double Naval Academy graduation frequency (every 6 months instead of yearly) during wartime, at the cost of lower starting crew & officer quality (-18 grade roll). Reverts automatically when peace returns.",
	},
	"war_bonds": {
		"label": "Petition: Emergency War Bonds (+450 Cr)",
		"requires_war": true,
		"cooldown_days": 360.0,
		"deliberation_days": 35.0,
		"desc": "Request an emergency +450 Cr wartime treasury bond issue from your Government (-6% Gov Approval; 1-year cooldown).",
	},
	"trade_subsidy": {
		"label": "Petition: Maritime Trade Protection Act (+20% Trade)",
		"requires_war": false,
		"cooldown_days": 360.0,
		"deliberation_days": 25.0,
		"desc": "Invest 120 Cr upfront to lobby for merchant convoy subsidies (+20% monthly empire trade revenue for 12 months).",
	},
	"naval_triumph": {
		"label": "Petition: Fleet Morale & Public Address (+8% Approval)",
		"requires_war": false,
		"cooldown_days": 180.0,
		"deliberation_days": 14.0,
		"desc": "Spend 90 Cr on state press coverage & fleet honors to rally public confidence (+8% Gov Approval; 6-month cooldown).",
	},
}


static func ensure_empire_politics(state, faction_id: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {}
	var emp: Dictionary = state.empires[faction_id]
	if not emp.has("politics") or typeof(emp["politics"]) != TYPE_DICTIONARY:
		emp["politics"] = {
			"accelerated_academy": false,
			"trade_subsidy_months": 0,
			"petition_cooldowns": {},
			"pending_petitions": [],
			"last_decision": "",
		}
	var pol: Dictionary = emp["politics"]
	pol["accelerated_academy"] = bool(pol.get("accelerated_academy", false))
	pol["trade_subsidy_months"] = clampi(int(pol.get("trade_subsidy_months", 0)), 0, 24)
	if not pol.has("petition_cooldowns") or typeof(pol["petition_cooldowns"]) != TYPE_DICTIONARY:
		pol["petition_cooldowns"] = {}
	if not pol.has("pending_petitions") or typeof(pol["pending_petitions"]) != TYPE_ARRAY:
		pol["pending_petitions"] = []
	pol["last_decision"] = str(pol.get("last_decision", ""))
	return pol


static func init_all(state) -> void:
	for fid in state.empires.keys():
		ensure_empire_politics(state, str(fid))


static func sanitize_loaded(state) -> void:
	for fid in state.empires.keys():
		var pol := ensure_empire_politics(state, str(fid))
		var clean_p: Array = []
		for p_item in (pol["pending_petitions"] as Array):
			if typeof(p_item) != TYPE_DICTIONARY:
				continue
			var pd: Dictionary = p_item
			pd["days_left"] = clampf(float(pd.get("days_left", 10.0)), 0.0, 120.0)
			pd["days_total"] = clampf(float(pd.get("days_total", 14.0)), 1.0, 120.0)
			pd["chance"] = clampi(int(pd.get("chance", 50)), 10, 95)
			pd["force_roll"] = -1
			clean_p.append(pd)
		pol["pending_petitions"] = clean_p


static func gov_body_name(faction_id: String) -> String:
	return str(GOV_BODIES.get(faction_id, "National Government"))


static func _is_at_war(state, faction_id: String) -> bool:
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != faction_id:
			var k: String = str(state.diplo_key(faction_id, o_str))
			if str(state.diplomacy.get(k, "peace")) == "war":
				return true
	return false


static func petition_cooldown_left(state, faction_id: String, petition_id: String) -> float:
	var pol := ensure_empire_politics(state, faction_id)
	var cds: Dictionary = pol["petition_cooldowns"]
	var until_d := float(cds.get(petition_id, -1.0))
	return maxf(0.0, until_d - float(state.day_float))


# Transparent estimate of whether the Government will approve the Admiralty's petition!
static func estimate_petition_odds(state, faction_id: String, petition_id: String) -> Dictionary:
	if not PETITION_DEFS.has(petition_id) or not state.empires.has(faction_id):
		return {"ok": false, "chance": 0, "reason": "Unknown petition."}
	var pdef: Dictionary = PETITION_DEFS[petition_id]
	var pol := ensure_empire_politics(state, faction_id)
	var emp: Dictionary = state.empires[faction_id]
	var appr := float(emp.get("approval", 55.0))
	var at_war := _is_at_war(state, faction_id)
	if bool(pdef["requires_war"]) and not at_war:
		return {"ok": false, "chance": 0, "reason": "Only available while at war with a major empire."}
	if petition_id == "accelerated_academy" and bool(pol["accelerated_academy"]):
		return {"ok": false, "chance": 100, "reason": "Already authorized by %s." % gov_body_name(faction_id)}
	if petition_id == "trade_subsidy" and float(emp["treasury"]) < 120.0:
		return {"ok": false, "chance": 0, "reason": "Need 120 Cr upfront to seed the Trade Protection Act."}
	if petition_id == "naval_triumph" and float(emp["treasury"]) < float(NAVAL_TRIUMPH_COST_CR):
		return {"ok": false, "chance": 0, "reason": "Need %d Cr upfront to fund Naval Triumph honors." % NAVAL_TRIUMPH_COST_CR}
	var cd := petition_cooldown_left(state, faction_id, petition_id)
	if cd > 0.5:
		return {"ok": false, "chance": 0, "reason": "%s will not reconsider for %d more days." % [gov_body_name(faction_id), ceili(cd)]}
	for p_item in (pol["pending_petitions"] as Array):
		var pd: Dictionary = p_item
		if str(pd.get("petition_id", "")) == petition_id:
			return {"ok": false, "chance": int(pd.get("chance", 50)), "reason": "Under debate in %s (%d days remaining)." % [gov_body_name(faction_id), ceili(maxf(0.1, float(pd.get("days_left", 1.0))))]}

	var chance := 45
	var note := ""
	if petition_id == "accelerated_academy":
		var bp: Dictionary = emp.get("bupers", {})
		var crew_pool := int(bp.get("crew_pool", 300))
		var strain_bonus := 28 if crew_pool < 180 else (15 if crew_pool < 320 else 0)
		chance = clampi(roundi(25.0 + appr * 0.55) + strain_bonus, 15, 95)
		note = "Approval %d%% + Crew Strain +%d%%" % [roundi(appr), strain_bonus]
	elif petition_id == "war_bonds":
		var low_t := 20 if float(emp["treasury"]) < 300.0 else 0
		chance = clampi(roundi(20.0 + appr * 0.65) + low_t, 15, 95)
		note = "Approval %d%% + Treasury Urgency +%d%%" % [roundi(appr), low_t]
	elif petition_id == "trade_subsidy":
		chance = clampi(roundi(35.0 + appr * 0.60), 25, 95)
		note = "Approval %d%% favors maritime commerce" % roundi(appr)
	elif petition_id == "naval_triumph":
		chance = clampi(roundi(30.0 + appr * 0.55), 25, 90)
		note = "Public morale & Parliamentary confidence"
	return {"ok": true, "chance": chance, "reason": note}


static func submit_petition(state, faction_id: String, petition_id: String, force_roll: int = -1) -> Dictionary:
	var est := estimate_petition_odds(state, faction_id, petition_id)
	if not bool(est["ok"]):
		return {"ok": false, "approved": false, "pending": false, "msg": str(est["reason"])}
	var pdef: Dictionary = PETITION_DEFS[petition_id]
	var pol := ensure_empire_politics(state, faction_id)
	var emp: Dictionary = state.empires[faction_id]
	if petition_id == "trade_subsidy":
		emp["treasury"] = maxf(0.0, float(emp["treasury"]) - 120.0)
	elif petition_id == "naval_triumph":
		emp["treasury"] = maxf(0.0, float(emp["treasury"]) - float(NAVAL_TRIUMPH_COST_CR))
	var delib_days := float(pdef.get("deliberation_days", 25.0))
	var chance := int(est["chance"])
	var gov_n := gov_body_name(faction_id)
	var rec := {
		"petition_id": petition_id,
		"label": str(pdef["label"]),
		"days_left": delib_days,
		"days_total": delib_days,
		"chance": chance,
		"force_roll": force_roll,
	}
	(pol["pending_petitions"] as Array).append(rec)
	if faction_id == str(state.player_faction):
		state.add_log("POLITICS: Submitted '%s' to %s — deliberation will take ~%d days (%d%% est. approval)." % [
			str(pdef["label"]), gov_n, roundi(delib_days), chance], "info")
	return {"ok": true, "pending": true, "days": delib_days, "msg": "Submitted to %s (~%dd deliberation, %d%% est. odds)." % [gov_n, roundi(delib_days), chance]}


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if not state.empires.has(f_str):
			continue
		var pol := ensure_empire_politics(state, f_str)
		var pend: Array = pol["pending_petitions"]
		if pend.is_empty():
			continue
		var kept: Array = []
		var resolved: Array = []
		for item in pend:
			var pd: Dictionary = item
			pd["days_left"] = float(pd.get("days_left", 0.0)) - dt_days
			if float(pd["days_left"]) <= 0.0:
				resolved.append(pd)
			else:
				kept.append(pd)
		pol["pending_petitions"] = kept
		for r_item in resolved:
			_resolve_pending_petition(state, f_str, r_item as Dictionary)


static func _resolve_pending_petition(state, faction_id: String, pd: Dictionary) -> void:
	var petition_id := str(pd.get("petition_id", ""))
	if not PETITION_DEFS.has(petition_id):
		return
	var pdef: Dictionary = PETITION_DEFS[petition_id]
	var pol := ensure_empire_politics(state, faction_id)
	var emp: Dictionary = state.empires[faction_id]
	var cds: Dictionary = pol["petition_cooldowns"]
	var gov_n := gov_body_name(faction_id)
	# If war ended before a wartime bill reached a vote, cancel cleanly
	if bool(pdef["requires_war"]) and not _is_at_war(state, faction_id):
		pol["last_decision"] = "%s shelved '%s' because hostilities ended." % [gov_n, str(pdef["label"])]
		if faction_id == str(state.player_faction):
			state.add_log("POLITICS: %s" % str(pol["last_decision"]), "info")
		return
	var chance := clampi(int(pd.get("chance", 50)), 10, 95)
	var f_roll := int(pd.get("force_roll", -1))
	var roll := f_roll if f_roll >= 0 else int(state.rng.randi_range(1, 100))
	if roll > chance:
		cds[petition_id] = float(state.day_float) + 60.0
		if petition_id == "trade_subsidy":
			emp["treasury"] = float(emp["treasury"]) + 120.0 # Refund unspent lobbying/seed budget
		elif petition_id == "naval_triumph":
			emp["treasury"] = float(emp["treasury"]) + float(NAVAL_TRIUMPH_COST_CR)
		pol["last_decision"] = "%s DENIED '%s' (%d%% odds)." % [gov_n, str(pdef["label"]), chance]
		if faction_id == str(state.player_faction):
			state.add_log("POLITICS: %s DENIED our request for %s (may re-petition in 60d)." % [gov_n, str(pdef["label"])], "alert")
		return

	cds[petition_id] = float(state.day_float) + float(pdef["cooldown_days"])
	var effect_msg := ""
	if petition_id == "accelerated_academy":
		pol["accelerated_academy"] = true
		effect_msg = "%s AUTHORIZED Wartime Accelerated Naval Academy (6-month graduations active; greener starting crews)." % gov_n
	elif petition_id == "war_bonds":
		emp["treasury"] = float(emp["treasury"]) + 450.0
		effect_msg = "%s APPROVED Emergency War Bonds (+450 Cr Treasury, -6%% Gov Approval)." % gov_n
	elif petition_id == "trade_subsidy":
		pol["trade_subsidy_months"] = 12
		effect_msg = "%s PASSED Maritime Trade Protection Act (+20%% trade revenue for 12 months)." % gov_n
	elif petition_id == "naval_triumph":
		effect_msg = "%s APPROVED Naval Triumph & Public Address (+8%% Gov Approval)!" % gov_n
	DomesticFactionsType.on_petition_passed(state, faction_id, petition_id)
	pol["last_decision"] = effect_msg
	if faction_id == str(state.player_faction):
		state.add_log("POLITICS: %s" % effect_msg, "econ")


static func rescind_accelerated_academy(state, faction_id: String) -> Dictionary:
	var pol := ensure_empire_politics(state, faction_id)
	if not bool(pol["accelerated_academy"]):
		return {"ok": false, "msg": "Accelerated Academy is not currently active."}
	pol["accelerated_academy"] = false
	if faction_id == str(state.player_faction):
		state.add_log("POLITICS: Returned Naval Academy to full peacetime curriculum (standard officer & crew quality restored).", "info")
	return {"ok": true, "msg": "Restored full peacetime Naval Academy curriculum."}


static func monthly_tick(state) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		var pol := ensure_empire_politics(state, f_str)
		if int(pol["trade_subsidy_months"]) > 0:
			pol["trade_subsidy_months"] = maxi(0, int(pol["trade_subsidy_months"]) - 1)
		# Automatically revert wartime accelerated academy once peace returns
		if bool(pol["accelerated_academy"]) and not _is_at_war(state, f_str):
			pol["accelerated_academy"] = false
			if f_str == str(state.player_faction):
				state.add_log("POLITICS: With peace restored, %s returned the Naval Academy to full peacetime standards." % gov_body_name(f_str), "info")
