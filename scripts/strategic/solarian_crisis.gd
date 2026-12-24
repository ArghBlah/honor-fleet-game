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


static func trade_tariff_mult(state, faction_id: String) -> float:
	if state == null or faction_id != str(state.player_faction):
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
	if is_in_grand_alliance(state, target_fid):
		return {"ok": false, "msg": "Already a member of the Grand Alliance."}
	var dk: String = str(state.diplo_key(pf, target_fid))
	var tr: String = str(state.treaties.get(dk, "peace"))
	if tr == "war":
		return {"ok": false, "msg": "Cannot invite an empire you are currently at war with."}
	var cur_yr: int = int(state.start_year) + int(floorf(float(state.day_float) / float(state.DAYS_PER_YEAR)))
	var p: float = float(sc.get("ofs_pressure", 0.0))
	if p < 25.0 and cur_yr < 1919:
		return {"ok": false, "msg": "Requires OFS Tension >= 25% (Tier 1 Sanctions) or year >= 1919 PD."}
	var rel: int = int(state.relations.get(dk, 0))
	var min_rel: int = 15 if (tr == "trade" or tr == "nap") else 25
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
		if str(state.treaties.get(dk, "peace")) != "war":
			kept_ga.append(mf)
		else:
			var m_name: String = str((state.FACTION_DEFS.get(mf, {}) as Dictionary).get("name", mf.capitalize()))
			state.add_log("GRAND ALLIANCE RUPTURE: %s withdrew from the Coalition upon outbreak of war!" % m_name, "alert")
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
