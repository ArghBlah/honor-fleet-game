# Build 113 (Slice 5): Internal Politics & Admiralty-to-Government Petitions.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name PoliticsSystem
extends RefCounted

const GOV_BODIES := {
	"manticore": "Parliament & Prime Minister",
	"haven": "Committee of Public Safety",
	"andermani": "Imperial Chancellery",
	"silesia": "Confederacy Diet",
	"neutral": "Local System Council",
	"pirates": "Corsair Syndicate",
}

const PETITION_ORDER := ["accelerated_academy", "war_bonds", "trade_subsidy", "naval_triumph"]

const PETITION_DEFS := {
	"accelerated_academy": {
		"label": "Petition: Wartime Accelerated Naval Academy",
		"requires_war": true,
		"cooldown_days": 120.0,
		"desc": "Ask your Government to double Naval Academy graduation frequency (every 6 months instead of yearly) during wartime, at the cost of lower starting crew & officer quality (-18 grade roll). Reverts automatically when peace returns.",
	},
	"war_bonds": {
		"label": "Petition: Emergency War Bonds (+450 Cr)",
		"requires_war": true,
		"cooldown_days": 360.0,
		"desc": "Request an emergency +450 Cr wartime treasury bond issue from your Government (-6% Gov Approval; 1-year cooldown).",
	},
	"trade_subsidy": {
		"label": "Petition: Maritime Trade Protection Act (+20% Trade)",
		"requires_war": false,
		"cooldown_days": 360.0,
		"desc": "Invest 120 Cr upfront to lobby for merchant convoy subsidies (+20% monthly empire trade revenue for 12 months).",
	},
	"naval_triumph": {
		"label": "Petition: Fleet Morale & Public Address (+8% Approval)",
		"requires_war": false,
		"cooldown_days": 180.0,
		"desc": "Request state press coverage & fleet honors to rally public confidence (+8% Gov Approval; 6-month cooldown).",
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
			"last_decision": "",
		}
	var pol: Dictionary = emp["politics"]
	pol["accelerated_academy"] = bool(pol.get("accelerated_academy", false))
	pol["trade_subsidy_months"] = clampi(int(pol.get("trade_subsidy_months", 0)), 0, 24)
	if not pol.has("petition_cooldowns") or typeof(pol["petition_cooldowns"]) != TYPE_DICTIONARY:
		pol["petition_cooldowns"] = {}
	pol["last_decision"] = str(pol.get("last_decision", ""))
	return pol


static func init_all(state) -> void:
	for fid in state.empires.keys():
		ensure_empire_politics(state, str(fid))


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
	var cd := petition_cooldown_left(state, faction_id, petition_id)
	if cd > 0.5:
		return {"ok": false, "chance": 0, "reason": "%s will not reconsider for %d more days." % [gov_body_name(faction_id), ceili(cd)]}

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
		return {"ok": false, "approved": false, "msg": str(est["reason"])}
	var pdef: Dictionary = PETITION_DEFS[petition_id]
	var pol := ensure_empire_politics(state, faction_id)
	var emp: Dictionary = state.empires[faction_id]
	var cds: Dictionary = pol["petition_cooldowns"]
	var chance := int(est["chance"])
	var roll := force_roll if force_roll >= 0 else int(state.rng.randi_range(1, 100))
	var gov_n := gov_body_name(faction_id)
	if roll > chance:
		# Government denied the Admiralty's petition (short 60-day cooloff before re-petitioning)
		cds[petition_id] = float(state.day_float) + 60.0
		pol["last_decision"] = "%s DENIED '%s' (%d%% odds)." % [gov_n, str(pdef["label"]), chance]
		if faction_id == str(state.player_faction):
			state.add_log("POLITICS: %s DENIED our request for %s (may re-petition in 60d)." % [gov_n, str(pdef["label"])], "alert")
		return {"ok": true, "approved": false, "msg": "%s DENIED the petition (%d%% odds). Re-petition available in 60d." % [gov_n, chance]}

	# Government APPROVED!
	cds[petition_id] = float(state.day_float) + float(pdef["cooldown_days"])
	var effect_msg := ""
	if petition_id == "accelerated_academy":
		pol["accelerated_academy"] = true
		effect_msg = "%s AUTHORIZED Wartime Accelerated Naval Academy (6-month graduations active; greener starting crews)." % gov_n
	elif petition_id == "war_bonds":
		emp["treasury"] = float(emp["treasury"]) + 450.0
		emp["approval"] = clampf(float(emp["approval"]) - 6.0, 5.0, 100.0)
		effect_msg = "%s APPROVED Emergency War Bonds (+450 Cr Treasury, -6%% Gov Approval)." % gov_n
	elif petition_id == "trade_subsidy":
		emp["treasury"] = maxf(0.0, float(emp["treasury"]) - 120.0)
		pol["trade_subsidy_months"] = 12
		effect_msg = "%s PASSED Maritime Trade Protection Act (+20%% trade revenue for 12 months)." % gov_n
	elif petition_id == "naval_triumph":
		emp["approval"] = clampf(float(emp["approval"]) + 8.0, 5.0, 100.0)
		effect_msg = "%s APPROVED Naval Triumph & Public Address (+8%% Gov Approval)!" % gov_n
	pol["last_decision"] = effect_msg
	if faction_id == str(state.player_faction):
		state.add_log("POLITICS: %s" % effect_msg, "econ")
	return {"ok": true, "approved": true, "msg": effect_msg}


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
