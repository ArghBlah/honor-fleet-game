# Build 307: Solarian League & Late-War Endgame — OFS Escalation, Talbott Cluster Annexation
# & Grand Alliance Coalition Diplomacy (1919 / 1921 PD and late-campaign endgame).
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name SolarianCrisis
extends RefCounted

const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")

const ENVOY_COST_CR := 120.0
const ENVOY_COOLDOWN_DAYS := 90.0
const OFS_SANCTIONS_TRADE_DRAG := 0.08
const ALLIANCE_RD_BONUS_PER_ALLY := 0.06
const TALBOTT_ANNEX_COST_CR := 150.0
const TALBOTT_PROTECTORATE_COST_CR := 90.0

const TIER_DEFS := {
	0: {
		"label": "Monitoring",
		"short": "T0 Monitor",
		"color": Color(0.55, 0.88, 1.0),
		"desc": "Old Chicago mandarins view rim star nations as minor neobarb powers. No OFS sanctions active.",
	},
	1: {
		"label": "OFS Sanctions",
		"short": "T1 Sanctions",
		"color": Color(1.0, 0.82, 0.34),
		"desc": "Office of Frontier Security imposes punitive League transit tariffs (-8% monthly trade revenue unless offset by Grand Alliance partners).",
	},
	2: {
		"label": "Frontier Fleet Mobilized",
		"short": "T2 Frontier",
		"color": Color(1.0, 0.56, 0.28),
		"desc": "SLN Frontier Fleet battlecruiser squadrons mass along the Verge. OFS transit tariffs active (-8% trade) and League ultimata escalate.",
	},
	3: {
		"label": "SLN Intervention",
		"short": "T3 SLN Crisis",
		"color": Color(1.0, 0.34, 0.30),
		"desc": "Full Solarian League crisis! SLN Frontier Fleet task groups challenge rim sovereignty (-10% trade drag without Grand Alliance) and issue direct ultimata.",
	},
}

const TALBOTT_LABELS := {
	"unclaimed": "Unclaimed",
	"plebiscite": "Plebiscite!",
	"protectorate": "Protectorate",
	"annexed": "Annexed",
	"ofs_seized": "OFS Seized",
}


static func make_default(bookmark_id: String = "1905_haven_war") -> Dictionary:
	var pressure: float = 14.0
	var talbott_s: String = "unclaimed"
	if bookmark_id == "1900_basilisk":
		pressure = 8.0
	elif bookmark_id == "1919_thunderbolt":
		pressure = 38.0
		talbott_s = "plebiscite"
	elif bookmark_id == "1921_solarian_crisis":
		pressure = 68.0
		talbott_s = "plebiscite"
	return {
		"ofs_pressure": pressure,
		"alert_tier": tier_for_pressure(pressure),
		"talbott_status": talbott_s,
		"grand_alliance": [],
		"kowtowed_factions": [],
		"invasion_active": false,
		"sln_spawn_cooldown_months": 0,
		"sln_expedition_seq": 1,
		"envoy_cooldown_until": 0.0,
		"ultimatum_cooldown_months": 2,
		"sln_incursions_repelled": 0,
	}


static func tier_for_pressure(pressure: float) -> int:
	if pressure >= 80.0:
		return 3
	if pressure >= 55.0:
		return 2
	if pressure >= 25.0:
		return 1
	return 0


static func ensure_crisis(state) -> Dictionary:
	if state == null:
		return make_default()
	if typeof(state.solarian_crisis) != TYPE_DICTIONARY or (state.solarian_crisis as Dictionary).is_empty():
		state.solarian_crisis = make_default(str(state.start_bookmark))
	var sc: Dictionary = state.solarian_crisis
	var p: float = clampf(float(sc.get("ofs_pressure", 14.0)), 0.0, 100.0)
	sc["ofs_pressure"] = p
	sc["alert_tier"] = tier_for_pressure(p)
	var ts: String = str(sc.get("talbott_status", "unclaimed"))
	sc["talbott_status"] = ts if TALBOTT_LABELS.has(ts) else "unclaimed"
	var ga_raw: Variant = sc.get("grand_alliance", [])
	var ga_clean: Array = []
	if typeof(ga_raw) == TYPE_ARRAY:
		for f_v in (ga_raw as Array):
			var fs: String = str(f_v)
			if state.PLAYABLE_FACTIONS.has(fs) and fs != str(state.player_faction) and not ga_clean.has(fs):
				ga_clean.append(fs)
	sc["grand_alliance"] = ga_clean
	var kt_raw: Variant = sc.get("kowtowed_factions", [])
	var kt_clean: Array = []
	if typeof(kt_raw) == TYPE_ARRAY:
		for k_v in (kt_raw as Array):
			var ks: String = str(k_v)
			if state.PLAYABLE_FACTIONS.has(ks) and not kt_clean.has(ks):
				kt_clean.append(ks)
	sc["kowtowed_factions"] = kt_clean
	sc["invasion_active"] = bool(sc.get("invasion_active", false))
	sc["sln_spawn_cooldown_months"] = maxi(0, int(sc.get("sln_spawn_cooldown_months", 0)))
	sc["sln_expedition_seq"] = maxi(1, int(sc.get("sln_expedition_seq", 1)))
	sc["envoy_cooldown_until"] = maxf(0.0, float(sc.get("envoy_cooldown_until", 0.0)))
	sc["ultimatum_cooldown_months"] = maxi(0, int(sc.get("ultimatum_cooldown_months", 0)))
	sc["sln_incursions_repelled"] = maxi(0, int(sc.get("sln_incursions_repelled", 0)))
	return sc


static func init_crisis(state) -> void:
	if state == null:
		return
	var sc: Dictionary = ensure_crisis(state)
	var bm: String = str(state.start_bookmark)
	if bm == "1921_solarian_crisis":
		# Seed Andermani warm inclination toward coalition talks in 1921 PD
		var pf: String = str(state.player_faction)
		if pf != "andermani" and state.empires.has("andermani"):
			var dk: String = str(state.diplo_key(pf, "andermani"))
			if int(state.relations.get(dk, 0)) < 25:
				state.relations[dk] = 28
		sc["ofs_pressure"] = maxf(float(sc.get("ofs_pressure", 68.0)), 68.0)
		sc["alert_tier"] = tier_for_pressure(float(sc["ofs_pressure"]))
		if str(sc.get("talbott_status", "unclaimed")) == "unclaimed":
			sc["talbott_status"] = "plebiscite"
	elif bm == "1919_thunderbolt":
		sc["ofs_pressure"] = maxf(float(sc.get("ofs_pressure", 38.0)), 38.0)
		sc["alert_tier"] = tier_for_pressure(float(sc["ofs_pressure"]))
		if str(sc.get("talbott_status", "unclaimed")) == "unclaimed":
			sc["talbott_status"] = "plebiscite"


static func sanitize_state(state, d: Dictionary) -> void:
	if state == null:
		return
	var raw_sc: Variant = d.get("solarian_crisis", {})
	if typeof(raw_sc) == TYPE_DICTIONARY and not (raw_sc as Dictionary).is_empty():
		state.solarian_crisis = (raw_sc as Dictionary).duplicate(true)
	else:
		state.solarian_crisis = make_default(str(state.start_bookmark))
	ensure_crisis(state)


static func get_pressure(state) -> float:
	if state == null:
		return 0.0
	return float(ensure_crisis(state).get("ofs_pressure", 0.0))


static func get_tier(state) -> int:
	if state == null:
		return 0
	return int(ensure_crisis(state).get("alert_tier", 0))


static func tier_info(tier: int) -> Dictionary:
	return TIER_DEFS.get(clampi(tier, 0, 3), TIER_DEFS[0]) as Dictionary


static func adjust_pressure(state, delta: float) -> float:
	if state == null:
		return 0.0
	var sc: Dictionary = ensure_crisis(state)
	var old_tier: int = int(sc["alert_tier"])
	var np: float = clampf(float(sc["ofs_pressure"]) + delta, 0.0, 100.0)
	var new_tier: int = tier_for_pressure(np)
	sc["ofs_pressure"] = np
	sc["alert_tier"] = new_tier
	if new_tier > old_tier:
		var t_lbl: String = str(tier_info(new_tier).get("label", "Escalation"))
		state.add_log("SOLARIAN LEAGUE ESCALATION [Tier %d — %s]: OFS tension reached %d%%!" % [new_tier, t_lbl, roundi(np)], "alert")
	elif new_tier < old_tier:
		var t_lbl2: String = str(tier_info(new_tier).get("label", "De-escalation"))
		state.add_log("SOLARIAN LEAGUE DE-ESCALATION [Tier %d — %s]: OFS tension eased to %d%%." % [new_tier, t_lbl2, roundi(np)], "info")
	return np


static func set_talbott_status(state, new_status: String) -> void:
	if state == null or not TALBOTT_LABELS.has(new_status):
		return
	var sc: Dictionary = ensure_crisis(state)
	sc["talbott_status"] = new_status


static func record_incursion_repelled(state) -> void:
	if state == null:
		return
	var sc: Dictionary = ensure_crisis(state)
	sc["sln_incursions_repelled"] = int(sc.get("sln_incursions_repelled", 0)) + 1


static func grand_alliance_members(state) -> Array:
	if state == null:
		return []
	var sc: Dictionary = ensure_crisis(state)
	return (sc.get("grand_alliance", []) as Array).duplicate()


static func is_in_grand_alliance(state, faction_id: String) -> bool:
	if state == null or faction_id == "":
		return false
	if faction_id == str(state.player_faction):
		return not grand_alliance_members(state).is_empty()
	return grand_alliance_members(state).has(faction_id)


static func remove_from_grand_alliance(state, faction_id: String) -> void:
	if state == null:
		return
	var sc: Dictionary = ensure_crisis(state)
	var ga: Array = sc.get("grand_alliance", []) as Array
	if ga.has(faction_id):
		ga.erase(faction_id)
		sc["grand_alliance"] = ga


static func is_kowtowed(state, faction_id: String) -> bool:
	if state == null or faction_id == "":
		return false
	var sc: Dictionary = ensure_crisis(state)
	return (sc.get("kowtowed_factions", []) as Array).has(faction_id)


static func is_hostile_to_solarian(state, faction_id: String) -> bool:
	if state == null or not state.PLAYABLE_FACTIONS.has(faction_id):
		return false
	return not is_kowtowed(state, faction_id)


static func active_sln_fleets(state) -> Array:
	var out: Array = []
	if state == null:
		return out
	for flt_v in state.fleets.values():
		var flt: Dictionary = flt_v
		if str(flt.get("faction", "")) == "solarian" and not (flt.get("ships", []) as Array).is_empty():
			out.append(flt)
	return out


static func kowtow_to_ofs(state) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var sc: Dictionary = ensure_crisis(state)
	var pf: String = str(state.player_faction)
	var kt: Array = sc.get("kowtowed_factions", []) as Array
	if kt.has(pf):
		return {"ok": false, "msg": "Already paying OFS tribute to Old Chicago."}
	kt.append(pf)
	sc["kowtowed_factions"] = kt
	sc["grand_alliance"] = []
	adjust_pressure(state, -20.0)
	DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -8.0)
	DomesticFactionsType.adjust_bloc(state, pf, "public", -6.0)
	DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
	DomesticFactionsType.sync_empire_approval(state, pf)
	state.add_log("OFS SUBMISSION: Agreed to Old Chicago tribute (-15%% trade, -8%% Admiralty). SLN Frontier Fleets will stand down against our hulls.", "politics")
	return {"ok": true, "msg": "Submitted to OFS tribute (-15%% trade, SLN fleets stand down against you)."}


static func repudiate_kowtow(state) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var sc: Dictionary = ensure_crisis(state)
	var pf: String = str(state.player_faction)
	var kt: Array = sc.get("kowtowed_factions", []) as Array
	if not kt.has(pf):
		return {"ok": false, "msg": "You have not submitted to Old Chicago."}
	kt.erase(pf)
	sc["kowtowed_factions"] = kt
	adjust_pressure(state, 15.0)
	DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
	DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
	DomesticFactionsType.sync_empire_approval(state, pf)
	state.add_log("OFS TRIBUTE REPUDIATED: Defied Old Chicago (+15%% OFS Pressure, +6%% Admiralty & Public)! SLN Frontier Fleets are now hostile!", "alert")
	return {"ok": true, "msg": "Repudiated OFS tribute! SLN Frontier Fleets will treat you as hostile."}


static func on_sln_fleet_defeated(state) -> void:
	if state == null:
		return
	var pf: String = str(state.player_faction)
	record_incursion_repelled(state)
	adjust_pressure(state, -12.0)
	DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
	DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
	DomesticFactionsType.sync_empire_approval(state, pf)
	state.add_log("SLN EXPEDITION REPELLED: Shattered a Solarian Frontier Fleet (-12%% OFS Pressure, +5%% Admiralty, +4%% Public)!", "combat")
	# Build 415 (Packet 16): Crisis Victory milestone after repelling 4 SLN invasion waves.
	var sc: Dictionary = ensure_crisis(state)
	var repelled: int = int(sc.get("incursions_repelled", 0))
	if repelled >= 4 and not bool(sc.get("crisis_victory_awarded", false)):
		sc["crisis_victory_awarded"] = true
		sc["pressure"] = 0.0
		sc["alert_tier"] = 0
		if state.empires.has(pf):
			var p_emp: Dictionary = state.empires[pf] as Dictionary
			p_emp["treasury"] = float(p_emp.get("treasury", 0.0)) + 600.0
			p_emp["approval"] = clampf(float(p_emp.get("approval", 60.0)) + 20.0, 5.0, 100.0)
		state.add_log("SOLARIAN CRISIS VICTORY: After shattering %d SLN invasion waves, Old Chicago's OFS backed down from the Rim (+600 Cr War Dividend, +20%% Approval)!" % repelled, "battle")


static func trade_tariff_mult(state, faction_id: String) -> float:
	if state == null or not state.PLAYABLE_FACTIONS.has(faction_id):
		return 1.0
	if is_kowtowed(state, faction_id):
		return 0.85
	if faction_id != str(state.player_faction):
		return 1.0
	var sc: Dictionary = ensure_crisis(state)
	var tier: int = int(sc.get("alert_tier", 0))
	if tier <= 0:
		return 1.0
	var allies_n: int = (sc.get("grand_alliance", []) as Array).size()
	var base_drag: float = 0.10 if tier >= 3 else OFS_SANCTIONS_TRADE_DRAG
	# Each Grand Alliance partner reroutes rim trade, offsetting half of the OFS tariff drag
	var eff_drag: float = maxf(0.0, base_drag - float(allies_n) * 0.04)
	return 1.0 - eff_drag


static func grand_alliance_rd_mult(state, faction_id: String) -> float:
	if state == null:
		return 1.0
	var ga: Array = grand_alliance_members(state)
	if ga.is_empty():
		return 1.0
	var pf: String = str(state.player_faction)
	if faction_id == pf:
		return 1.0 + float(ga.size()) * ALLIANCE_RD_BONUS_PER_ALLY
	if ga.has(faction_id):
		return 1.0 + ALLIANCE_RD_BONUS_PER_ALLY
	return 1.0


static func envoy_cooldown_left(state) -> float:
	if state == null:
		return 0.0
	var sc: Dictionary = ensure_crisis(state)
	return maxf(0.0, float(sc.get("envoy_cooldown_until", 0.0)) - float(state.day_float))


static func send_old_chicago_envoy(state) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var pf: String = str(state.player_faction)
	if not state.empires.has(pf):
		return {"ok": false, "msg": "Empire not found."}
	var cd: float = envoy_cooldown_left(state)
	if cd > 0.5:
		return {"ok": false, "msg": "Old Chicago diplomatic mission on cooldown (%dd remaining)." % ceili(cd)}
	var emp: Dictionary = state.empires[pf]
	if float(emp.get("treasury", 0.0)) < ENVOY_COST_CR:
		return {"ok": false, "msg": "Need %d Cr to fund Old Chicago diplomatic pushback." % roundi(ENVOY_COST_CR)}
	var sc: Dictionary = ensure_crisis(state)
	var cur_p: float = float(sc.get("ofs_pressure", 0.0))
	if cur_p <= 2.0:
		return {"ok": false, "msg": "Solarian League tension is already minimal."}
	emp["treasury"] = maxf(0.0, float(emp["treasury"]) - ENVOY_COST_CR)
	sc["envoy_cooldown_until"] = float(state.day_float) + ENVOY_COOLDOWN_DAYS
	var drop: float = 16.0 + float((sc.get("grand_alliance", []) as Array).size()) * 3.0
	var new_p: float = adjust_pressure(state, -drop)
	DomesticFactionsType.adjust_bloc(state, pf, "merchants", 3.0)
	DomesticFactionsType.sync_empire_approval(state, pf)
	var msg: String = "OLD CHICAGO ENVOYS: Back-channel talks with League moderates cooled OFS tension by -%d%% (now %d%%, -%d Cr)." % [
		roundi(drop), roundi(new_p), roundi(ENVOY_COST_CR)]
	state.add_log(msg, "info")
	return {"ok": true, "msg": msg}


static func resolve_talbott_plebiscite(state, decision: String) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var sc: Dictionary = ensure_crisis(state)
	if str(sc.get("talbott_status", "unclaimed")) != "plebiscite":
		return {"ok": false, "msg": "No active Talbott Cluster plebiscite awaiting response."}
	var pf: String = str(state.player_faction)
	var emp: Dictionary = state.empires.get(pf, {}) as Dictionary
	if emp.is_empty():
		return {"ok": false, "msg": "Empire not found."}
	if decision == "annex":
		if float(emp.get("treasury", 0.0)) < TALBOTT_ANNEX_COST_CR:
			return {"ok": false, "msg": "Need %d Cr to fund Talbott Cluster annexation administration." % roundi(TALBOTT_ANNEX_COST_CR)}
		emp["treasury"] = maxf(0.0, float(emp["treasury"]) - TALBOTT_ANNEX_COST_CR)
		sc["talbott_status"] = "annexed"
		if state.systems.has("talbott"):
			var tsys: Dictionary = state.systems["talbott"] as Dictionary
			if str(tsys.get("owner", "")) == "" or str(tsys.get("owner", "")) == "neutral":
				tsys["owner"] = pf
				tsys["econ"] = maxi(int(tsys.get("econ", 46)), 72)
		adjust_pressure(state, 18.0)
		DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
		DomesticFactionsType.sync_empire_approval(state, pf)
		var msg_a: String = "TALBOTT ANNEXATION: Ratified the Spindle Plebiscite! Talbott Fringe joined your star empire (-%d Cr, +18%% OFS tension, +6%% Public)." % roundi(TALBOTT_ANNEX_COST_CR)
		state.add_log(msg_a, "politics")
		return {"ok": true, "msg": msg_a}
	elif decision == "protectorate":
		if float(emp.get("treasury", 0.0)) < TALBOTT_PROTECTORATE_COST_CR:
			return {"ok": false, "msg": "Need %d Cr to charter the Talbott Protectorate." % roundi(TALBOTT_PROTECTORATE_COST_CR)}
		emp["treasury"] = maxf(0.0, float(emp["treasury"]) - TALBOTT_PROTECTORATE_COST_CR)
		sc["talbott_status"] = "protectorate"
		adjust_pressure(state, 6.0)
		emp["treasury"] = float(emp["treasury"]) + 140.0
		DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
		DomesticFactionsType.sync_empire_approval(state, pf)
		var msg_p: String = "TALBOTT PROTECTORATE: Chartered autonomous Talbott trade protectorate (+50 Cr net, +6%% OFS tension, +5%% Merchants)."
		state.add_log(msg_p, "politics")
		return {"ok": true, "msg": msg_p}
	return {"ok": false, "msg": "Unknown Talbott plebiscite decision."}


static func can_invite_grand_alliance(state, target_fid: String) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var pf: String = str(state.player_faction)
	if target_fid == pf or not state.PLAYABLE_FACTIONS.has(target_fid) or not state.empires.has(target_fid):
		return {"ok": false, "msg": "Invalid empire."}
	var sc: Dictionary = ensure_crisis(state)
	if is_kowtowed(state, pf):
		return {"ok": false, "msg": "Repudiate OFS tribute before leading the Grand Alliance."}
	if is_kowtowed(state, target_fid):
		return {"ok": false, "msg": "Cannot invite an empire that kow-towed to Old Chicago."}
	if is_in_grand_alliance(state, target_fid):
		return {"ok": false, "msg": "Already a member of the Grand Alliance."}
	var dk: String = str(state.diplo_key(pf, target_fid))
	var treaty_s: String = str(state.treaties.get(dk, str(state.diplomacy.get(dk, "peace"))))
	if treaty_s == "war" or str(state.diplomacy.get(dk, "peace")) == "war":
		return {"ok": false, "msg": "Cannot invite an empire you are currently at war with."}
	var cur_yr: int = int(state.start_year) + int(floorf(float(state.day_float) / float(state.DAYS_PER_YEAR)))
	var p: float = float(sc.get("ofs_pressure", 0.0))
	if p < 25.0 and cur_yr < 1919:
		return {"ok": false, "msg": "Requires OFS Tension >= 25% (Tier 1 Sanctions) or year >= 1919 PD."}
	var rel: int = int(state.relations.get(dk, 0))
	var min_rel: int = 15 if (treaty_s == "trade" or treaty_s == "nap") else 25
	if rel < min_rel:
		return {"ok": false, "msg": "Need Relations >= %+d with %s (currently %+d)." % [min_rel, str((state.FACTION_DEFS[target_fid] as Dictionary)["short"]), rel]}
	return {"ok": true, "msg": "Eligible to sign the Grand Alliance Coalition Compact (+6% joint BuRes R&D, shared Sensor Net, -0.8%/mo OFS drift)."}


static func invite_grand_alliance(state, target_fid: String) -> Dictionary:
	var chk: Dictionary = can_invite_grand_alliance(state, target_fid)
	if not bool(chk.get("ok", false)):
		return chk
	var pf: String = str(state.player_faction)
	var sc: Dictionary = ensure_crisis(state)
	var ga: Array = sc.get("grand_alliance", []) as Array
	ga.append(target_fid)
	sc["grand_alliance"] = ga
	# Automatically cement Sensor Sharing & warm relations
	var dk: String = str(state.diplo_key(pf, target_fid))
	if typeof(state.sensor_pacts) == TYPE_DICTIONARY:
		state.sensor_pacts[dk] = true
	state.relations[dk] = clampi(int(state.relations.get(dk, 0)) + 15, -100, 100)
	if str(state.treaties.get(dk, "peace")) == "peace":
		state.treaties[dk] = "nap"
	var t_name: String = str((state.FACTION_DEFS[target_fid] as Dictionary)["name"])
	var new_p: float = adjust_pressure(state, -6.0)
	var msg: String = "GRAND ALLIANCE: %s signed the Coalition Compact! (+%d%% joint BuRes R&D, shared Sensor Net, OFS tension %d%%)." % [
		t_name, roundi(float(ga.size()) * ALLIANCE_RD_BONUS_PER_ALLY * 100.0), roundi(new_p)]
	state.add_log(msg, "politics")
	return {"ok": true, "msg": msg}


static func monthly_drift_estimate(state) -> float:
	if state == null:
		return 0.0
	var sc: Dictionary = ensure_crisis(state)
	var pf: String = str(state.player_faction)
	var cur_yr: int = int(state.start_year) + int(floorf(float(state.day_float) / float(state.DAYS_PER_YEAR)))
	var drift: float = 2.0 if cur_yr >= 1919 else 1.0
	var talb_s: String = str(sc.get("talbott_status", "unclaimed"))
	if talb_s == "annexed":
		drift += 1.0
	elif talb_s == "protectorate":
		drift -= 0.4
	if state.systems.has("lynx") and str((state.systems["lynx"] as Dictionary).get("owner", "")) == pf:
		drift += 0.6
	if state.systems.has("talbott") and str((state.systems["talbott"] as Dictionary).get("owner", "")) == pf:
		drift += 0.6
	var ga: Array = sc.get("grand_alliance", []) as Array
	drift -= float(ga.size()) * 0.8
	return drift


static func monthly_tick(state) -> void:
	if state == null:
		return
	var sc: Dictionary = ensure_crisis(state)
	var pf: String = str(state.player_faction)
	# Drop any Grand Alliance partner if war broke out with them
	var ga: Array = sc.get("grand_alliance", []) as Array
	var kept_ga: Array = []
	for mem_v in ga:
		var mf: String = str(mem_v)
		var dk: String = str(state.diplo_key(pf, mf))
		if str(state.diplomacy.get(dk, "peace")) != "war" and not is_kowtowed(state, mf):
			kept_ga.append(mf)
		else:
			var m_name: String = str((state.FACTION_DEFS.get(mf, {}) as Dictionary).get("name", mf.capitalize()))
			state.add_log("GRAND ALLIANCE RUPTURE: %s withdrew from the Coalition!" % m_name, "alert")
	sc["grand_alliance"] = kept_ga

	# Organic OFS tension drift
	var drift: float = monthly_drift_estimate(state)
	adjust_pressure(state, drift)

	# Trigger Talbott Cluster Plebiscite once OFS pressure or late-war era arrives
	var cur_yr: int = int(state.start_year) + int(floorf(float(state.day_float) / float(state.DAYS_PER_YEAR)))
	var p_now: float = float(sc.get("ofs_pressure", 0.0))
	if str(sc.get("talbott_status", "unclaimed")) == "unclaimed":
		var owns_rim: bool = (state.systems.has("lynx") and str((state.systems["lynx"] as Dictionary).get("owner", "")) == pf) or (state.systems.has("talbott") and str((state.systems["talbott"] as Dictionary).get("owner", "")) == pf)
		if p_now >= 35.0 or owns_rim or cur_yr >= 1919:
			sc["talbott_status"] = "plebiscite"
			state.add_log("TALBOTT CLUSTER PLEBISCITE: Delegates from Spindle petition for protection against OFS exploitation — respond in Diplomacy!", "politics")

	# Tier 2+ OFS Ultimatum dispatches to Diplomacy Inbox
	var ult_cd: int = maxi(0, int(sc.get("ultimatum_cooldown_months", 0)) - 1)
	sc["ultimatum_cooldown_months"] = ult_cd
	var tier: int = int(sc.get("alert_tier", 0))
	if tier >= 2 and ult_cd <= 0:
		var has_pending_ofs: bool = false
		for item_v in (state.diplomatic_inbox as Array):
			if typeof(item_v) == TYPE_DICTIONARY and str((item_v as Dictionary).get("kind", "")) == "ofs_ultimatum":
				has_pending_ofs = true
				break
		if not has_pending_ofs and float(state.rng.randf()) < (0.45 if tier >= 3 else 0.25):
			sc["ultimatum_cooldown_months"] = 4
			var amt: int = 220 if tier >= 3 else 160
			var seq: int = int(state.next_inbox_id)
			state.next_inbox_id = seq + 1
			var rec: Dictionary = {
				"id": "ofs_%d_%d" % [int(floorf(float(state.day_float))), seq],
				"from_faction": "solarian",
				"kind": "ofs_ultimatum",
				"title": "Solarian League OFS Ultimatum (%s)" % ("SLN Frontier Fleet" if tier >= 3 else "Transit Levy"),
				"body": "Old Chicago's Office of Frontier Security demands %d Cr in 'rim security transit levies' and threatens Frontier Fleet enforcement. Accept to cool OFS tension (-14%%, -3%% Approval) or Reject to stand firm (+3%% Approval, +8%% OFS tension)." % amt,
				"cr_amount": amt,
				"day": int(floorf(float(state.day_float))),
			}
			(state.diplomatic_inbox as Array).push_front(rec)
			if (state.diplomatic_inbox as Array).size() > 8:
				(state.diplomatic_inbox as Array).resize(8)
			state.add_log("SOLARIAN LEAGUE DISPATCH: OFS issued a %d Cr transit ultimatum — answer in Diplomacy!" % amt, "alert")

	# Build 308: Tier 3 Solarian League Frontier Fleet 4X Map Invasion
	var sp_cd: int = maxi(0, int(sc.get("sln_spawn_cooldown_months", 0)) - 1)
	sc["sln_spawn_cooldown_months"] = sp_cd
	if tier >= 3:
		if not bool(sc.get("invasion_active", false)):
			sc["invasion_active"] = true
			_evaluate_ai_kowtow_stances(state, sc)
			state.add_log("SOLARIAN LEAGUE INVASION: Battle Fleet & OFS Frontier Fleet squadrons have crossed the Verge to punish defiant star nations!", "alert")
		var live_sln: Array = active_sln_fleets(state)
		if live_sln.size() < 2 and sp_cd <= 0:
			_spawn_sln_invasion_fleet(state, sc)
			sc["sln_spawn_cooldown_months"] = 4


static func _evaluate_ai_kowtow_stances(state, sc: Dictionary) -> void:
	var pf: String = str(state.player_faction)
	var kt: Array = sc.get("kowtowed_factions", []) as Array
	var ga: Array = sc.get("grand_alliance", []) as Array
	for fid_v in state.PLAYABLE_FACTIONS:
		var fid: String = str(fid_v)
		if fid == pf or kt.has(fid) or ga.has(fid) or not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var appr: float = float(emp.get("approval", 60.0))
		var exh: float = float(emp.get("war_exhaustion", 0.0))
		# Strained or weary AI empires are more likely to kow-tow to Old Chicago
		var kowtow_p: float = 0.22
		if appr < 52.0 or exh > 45.0:
			kowtow_p = 0.55
		if float(state.rng.randf()) < kowtow_p:
			kt.append(fid)
			var ename: String = str((state.FACTION_DEFS.get(fid, {}) as Dictionary).get("name", fid.capitalize()))
			state.add_log("DIPLOMATIC CAPITULATION: %s agreed to kow-tow to Old Chicago's OFS demands to avoid SLN attack!" % ename, "politics")
	sc["kowtowed_factions"] = kt


static func _spawn_sln_invasion_fleet(state, sc: Dictionary) -> void:
	var rim_prefs: Array = ["talbott", "lynx", "silesia", "sidmore", "hancock", "marsh"]
	var entry_sys: String = ""
	for sid_v in rim_prefs:
		var sid: String = str(sid_v)
		if state.systems.has(sid):
			entry_sys = sid
			break
	if entry_sys == "":
		var keys: Array = state.systems.keys()
		if keys.is_empty():
			return
		entry_sys = str(keys[state.rng.randi_range(0, keys.size() - 1)])
	if bool(sc.get("crisis_victory_awarded", false)):
		return
	# Build 415 (Packet 16): Scale Tier 3 SLN invasion task forces to player fleet power (2-4 waves, Wall-of-Battle hulls).
	var pf: String = str(state.player_faction)
	var p_pwr: float = 0.0
	for flt_v in state.fleets.values():
		var fd: Dictionary = flt_v as Dictionary
		if str(fd.get("faction", "")) == pf:
			p_pwr += float(state.fleet_power(fd))
	var tf_count: int = clampi(maxi(2, roundi(p_pwr / 450.0)), 2, 4)
	var entry_candidates: Array = []
	for sid_v in rim_prefs:
		var sid: String = str(sid_v)
		if state.systems.has(sid):
			entry_candidates.append(sid)
	if entry_candidates.is_empty():
		entry_candidates.append(entry_sys)
	var fleet_names: Array = ["SLN Battle Fleet XI", "SLN Task Force 496", "SLN Frontier Wall-of-Battle", "SLN Eleventh Fleet Detachment"]
	var total_spawned_ships: int = 0
	for wi in range(tf_count):
		var seq: int = int(sc.get("sln_expedition_seq", 1))
		sc["sln_expedition_seq"] = seq + 1
		var fname: String = str(fleet_names[(seq - 1) % fleet_names.size()])
		if seq > fleet_names.size():
			fname = "%s (%d)" % [fname, seq]
		var hulls: Array = ["medusa_sdp", "conqueror", "prince_consort", "prince_consort", "apollo", "courageous", "falcon"]
		if seq >= 3 or p_pwr >= 900.0:
			hulls = ["medusa_sdp", "medusa_sdp", "conqueror", "gryphon", "prince_consort", "prince_consort", "apollo", "courageous", "falcon"]
		var spawn_sid: String = str(entry_candidates[wi % entry_candidates.size()])
		state.spawn_crisis_fleet("solarian", fname, spawn_sid, "attack", hulls)
		total_spawned_ships += hulls.size()
	var sname: String = str((state.systems[entry_sys] as Dictionary).get("name", entry_sys))
	state.add_log("SLN INVASION ARMADA: %d Solarian task forces (%d warships) breached the Rim near %s — hunting all defiant empires!" % [tf_count, total_spawned_ships, sname], "alert")


static func pick_sln_invasion_target(state, flt: Dictionary) -> String:
	if state == null:
		return ""
	var cur_s: String = str(flt.get("system_id", ""))
	if cur_s == "" or not state.systems.has(cur_s):
		return ""
	var sp: Dictionary = state.shortest_paths_from(cur_s)
	var dists: Dictionary = sp.get("dist", {}) as Dictionary
	var best_sys: String = ""
	var best_score: float = 1e18
	# Priority 1: nearest system with a defiant empire's fleet or owned by a defiant empire
	for sid_v in state.systems.keys():
		var sid: String = str(sid_v)
		if sid == cur_s or not dists.has(sid):
			continue
		var sys_d: Dictionary = state.systems[sid]
		var ow: String = str(sys_d.get("owner", ""))
		var has_defiant_flt: bool = false
		for oflt_v in state.fleets_in_system(sid):
			var ofac: String = str((oflt_v as Dictionary).get("faction", ""))
			if is_hostile_to_solarian(state, ofac):
				has_defiant_flt = true
				break
		var defiant_owner: bool = is_hostile_to_solarian(state, ow)
		if not has_defiant_flt and not defiant_owner:
			continue
		var d_val: float = float(dists.get(sid, 999.0))
		var sc_val: float = d_val - (1.2 if has_defiant_flt else 0.0) - (0.5 if bool(sys_d.get("shipyard", false)) else 0.0)
		if sc_val < best_score:
			best_score = sc_val
			best_sys = sid
	if best_sys != "":
		var path: Array = state.reconstruct_path(cur_s, best_sys, sp)
		if path.size() >= 2:
			return str(path[1])
	return ""
