# Build 113 (Slice 5): Inter-Empire Diplomacy — Relations, Treaties, Approval-Gated War & Active AI Statecraft.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name DiplomacySystem
extends RefCounted

const PoliticsSystemType = preload("res://scripts/strategic/politics_system.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")

const WAR_APPROVAL_MIN := 35.0
const WAR_EXHAUSTION_WAR_BLOCK := 85.0
const TRUCE_DAYS := 180.0
const THREAT_COOLDOWN_DAYS := 120.0
const TRADE_PACT_BONUS_PER_PARTNER := 0.12
const MAX_INBOX_ITEMS := 8

const TREATY_LABELS := {
	"peace": "Peace",
	"trade": "Trade Pact",
	"nap": "Non-Aggression",
	"truce": "Truce",
	"war": "AT WAR",
}

const ENVOY_DAYS := {
	"threat": 10.0,
	"sensor_pact": 14.0,
	"nap": 18.0,
	"trade": 28.0,
	"peace": 35.0,
}

const ENVOY_LABELS := {
	"threat": "Border Ultimatum",
	"sensor_pact": "Sensor & Traffic Sharing Talks",
	"nap": "Non-Aggression Talks",
	"trade": "Trade Pact Negotiations",
	"peace": "Peace Summit",
}


static func init_diplomacy(state) -> void:
	if typeof(state.relations) != TYPE_DICTIONARY:
		state.relations = {}
	if typeof(state.treaties) != TYPE_DICTIONARY:
		state.treaties = {}
	if typeof(state.truce_until_day) != TYPE_DICTIONARY:
		state.truce_until_day = {}
	if typeof(state.threat_cooldowns) != TYPE_DICTIONARY:
		state.threat_cooldowns = {}
	if typeof(state.diplomatic_inbox) != TYPE_ARRAY:
		state.diplomatic_inbox = []
	if typeof(state.pending_diplomacy) != TYPE_ARRAY:
		state.pending_diplomacy = []
	if typeof(state.sensor_pacts) != TYPE_DICTIONARY:
		state.sensor_pacts = {}
	var pf_list: Array = state.PLAYABLE_FACTIONS
	for fid_v in pf_list:
		var fid_s := str(fid_v)
		if state.empires.has(fid_s):
			var emp_d: Dictionary = state.empires[fid_s]
			emp_d["war_exhaustion"] = clampf(float(emp_d.get("war_exhaustion", 0.0)), 0.0, 100.0)
	for i in range(pf_list.size()):
		for j in range(i + 1, pf_list.size()):
			var f1 := str(pf_list[i])
			var f2 := str(pf_list[j])
			var k: String = str(state.diplo_key(f1, f2))
			var cur_d := str(state.diplomacy.get(k, "peace"))
			if not state.treaties.has(k):
				state.treaties[k] = "war" if cur_d == "war" else "peace"
			else:
				var tk := str(state.treaties[k])
				if not TREATY_LABELS.has(tk):
					state.treaties[k] = "war" if cur_d == "war" else "peace"
			# Keep legacy state.diplomacy synced with treaties
			state.diplomacy[k] = "war" if str(state.treaties[k]) == "war" else "peace"
			if not state.relations.has(k):
				var base_rel := 0
				if str(state.treaties[k]) == "war":
					base_rel = -75
				elif (f1 == "manticore" and f2 == "haven") or (f1 == "haven" and f2 == "manticore"):
					base_rel = -35
				elif (f1 == "manticore" and f2 == "andermani") or (f1 == "andermani" and f2 == "manticore"):
					base_rel = 15
				elif (f1 == "manticore" and f2 == "silesia") or (f1 == "silesia" and f2 == "manticore"):
					base_rel = 22
				elif (f1 == "haven" and f2 == "silesia") or (f1 == "silesia" and f2 == "haven"):
					base_rel = -15
				elif (f1 == "andermani" and f2 == "silesia") or (f1 == "silesia" and f2 == "andermani"):
					base_rel = -20
				state.relations[k] = base_rel
			else:
				state.relations[k] = clampi(int(state.relations[k]), -100, 100)


static func get_relation(state, f1: String, f2: String) -> int:
	if f1 == f2 or f1 == "" or f2 == "":
		return 0
	var k: String = str(state.diplo_key(f1, f2))
	return clampi(int(state.relations.get(k, 0)), -100, 100)


static func adjust_relation(state, f1: String, f2: String, delta: int) -> int:
	if f1 == f2 or f1 == "" or f2 == "":
		return 0
	var k: String = str(state.diplo_key(f1, f2))
	var nv := clampi(int(state.relations.get(k, 0)) + delta, -100, 100)
	state.relations[k] = nv
	return nv


static func get_treaty(state, f1: String, f2: String) -> String:
	if f1 == f2 or f1 == "" or f2 == "":
		return "peace"
	var k: String = str(state.diplo_key(f1, f2))
	return str(state.treaties.get(k, str(state.diplomacy.get(k, "peace"))))


static func set_treaty(state, f1: String, f2: String, treaty: String) -> void:
	var k: String = str(state.diplo_key(f1, f2))
	var clean := treaty if TREATY_LABELS.has(treaty) else "peace"
	state.treaties[k] = clean
	state.diplomacy[k] = "war" if clean == "war" else "peace"
	if clean == "war":
		set_sensor_pact(state, f1, f2, false)


static func has_sensor_pact(state, f1: String, f2: String) -> bool:
	if f1 == f2 or f1 == "" or f2 == "":
		return false
	if get_treaty(state, f1, f2) == "war":
		return false
	if typeof(state.sensor_pacts) != TYPE_DICTIONARY:
		return false
	var k: String = str(state.diplo_key(f1, f2))
	return bool(state.sensor_pacts.get(k, false))


static func set_sensor_pact(state, f1: String, f2: String, active: bool) -> void:
	if f1 == f2 or f1 == "" or f2 == "":
		return
	if typeof(state.sensor_pacts) != TYPE_DICTIONARY:
		state.sensor_pacts = {}
	var k: String = str(state.diplo_key(f1, f2))
	if active:
		state.sensor_pacts[k] = true
	else:
		state.sensor_pacts.erase(k)


static func is_at_war_with_any_major(state, faction_id: String) -> bool:
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != faction_id and get_treaty(state, faction_id, o_str) == "war":
			return true
	return false


static func trade_pact_count(state, faction_id: String) -> int:
	var cnt := 0
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != faction_id and get_treaty(state, faction_id, o_str) == "trade":
			cnt += 1
	return cnt


static func truce_remaining_days(state, f1: String, f2: String) -> float:
	var k: String = str(state.diplo_key(f1, f2))
	var until_d := float(state.truce_until_day.get(k, -1.0))
	return maxf(0.0, until_d - float(state.day_float))


static func empire_total_power(state, faction_id: String) -> float:
	var tot := 0.0
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) == faction_id:
			tot += float(state.fleet_power(flt))
	return tot


static func _is_major_empire(state, fid: String) -> bool:
	return state.PLAYABLE_FACTIONS.has(fid) and state.empires.has(fid)


static func threat_cooldown_remaining(state, proposer: String, target: String) -> float:
	var k := "%s|%s" % [proposer, target]
	var until_d := float(state.threat_cooldowns.get(k, -1.0))
	return maxf(0.0, until_d - float(state.day_float))


static func _purge_incompatible_diplomacy(state, fa: String, fb: String, new_treaty: String) -> void:
	var pf := str(state.player_faction)
	var other_for_inbox := fb if fa == pf else (fa if fb == pf else "")
	if other_for_inbox != "":
		var kept_in: Array = []
		for item in (state.diplomatic_inbox as Array):
			var d: Dictionary = item
			var ff := str(d.get("from_faction", ""))
			var k := str(d.get("kind", ""))
			var drop := false
			if ff == other_for_inbox:
				if new_treaty == "war" and (k == "trade_offer" or k == "border_demand" or k == "nap_offer"):
					drop = true
				elif new_treaty != "war" and k == "peace_offer":
					drop = true
			if not drop:
				kept_in.append(d)
		state.diplomatic_inbox = kept_in
	var kept_pend: Array = []
	for p_item in (state.pending_diplomacy as Array):
		var pd: Dictionary = p_item
		var pr := str(pd.get("proposer", ""))
		var tg := str(pd.get("target", ""))
		var same_pair := (pr == fa and tg == fb) or (pr == fb and tg == fa)
		var drop_p := false
		if same_pair:
			var pk := str(pd.get("kind", ""))
			if new_treaty == "war" and (pk == "trade" or pk == "nap" or pk == "threat" or pk == "sensor_pact"):
				drop_p = true
			elif new_treaty == "truce" and (pk == "peace" or pk == "threat"):
				drop_p = true
			elif new_treaty != "war" and pk == "peace":
				drop_p = true
		if not drop_p:
			kept_pend.append(pd)
	state.pending_diplomacy = kept_pend


static func can_declare_war(state, attacker: String, target: String) -> Dictionary:
	if attacker == target or not _is_major_empire(state, attacker) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	if get_treaty(state, attacker, target) == "war":
		return {"ok": false, "msg": "Already at war with this empire."}
	var tr_rem := truce_remaining_days(state, attacker, target)
	if tr_rem > 0.5:
		return {"ok": false, "msg": "Active peace truce in effect (%d days remaining)." % ceili(tr_rem)}
	var emp: Dictionary = state.empires[attacker]
	var appr := float(emp.get("approval", 50.0))
	if appr < WAR_APPROVAL_MIN:
		return {"ok": false, "msg": "Government blocks declaring offensive war below %d%% Approval (currently %d%%)." % [int(WAR_APPROVAL_MIN), roundi(appr)]}
	var we_now: float = get_war_exhaustion(state, attacker)
	if we_now >= WAR_EXHAUSTION_WAR_BLOCK:
		return {"ok": false, "msg": "War exhaustion (%d%%) has reached crisis levels (>= %d%%) — Government blocks new offensive wars." % [roundi(we_now), int(WAR_EXHAUSTION_WAR_BLOCK)]}
	return {"ok": true, "msg": "Ready to declare war."}


static func declare_war(state, attacker: String, target: String, defensive_override: bool = false) -> Dictionary:
	if attacker == target or not _is_major_empire(state, attacker) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	if not defensive_override:
		var chk := can_declare_war(state, attacker, target)
		if not bool(chk["ok"]):
			return chk
	elif get_treaty(state, attacker, target) == "war":
		return {"ok": false, "msg": "Already at war."}
	var prev_treaty := get_treaty(state, attacker, target)
	set_treaty(state, attacker, target, "war")
	_purge_incompatible_diplomacy(state, attacker, target, "war")
	if attacker == str(state.player_faction):
		SolarianCrisisType.remove_from_grand_alliance(state, target)
	elif target == str(state.player_faction):
		SolarianCrisisType.remove_from_grand_alliance(state, attacker)
	adjust_relation(state, attacker, target, -55)
	var a_emp: Dictionary = state.empires[attacker]
	var appr_hit := -5.0 if (prev_treaty == "trade" or prev_treaty == "nap") else -2.0
	if not defensive_override:
		a_emp["approval"] = clampf(float(a_emp["approval"]) + appr_hit, 5.0, 100.0)
	var a_name := str((state.FACTION_DEFS[attacker] as Dictionary)["name"])
	var t_name := str((state.FACTION_DEFS[target] as Dictionary)["name"])
	state.add_log("WAR DECLARED: %s declared war on %s!" % [a_name, t_name], "alert")
	return {"ok": true, "msg": "War declared against %s!" % t_name}


static func pending_envoy_for(state, proposer: String, target: String) -> Dictionary:
	for item in (state.pending_diplomacy as Array):
		var d: Dictionary = item
		if str(d.get("proposer", "")) == proposer and str(d.get("target", "")) == target:
			return d
	return {}


static func evaluate_government_approval(state, proposer: String, target: String, kind: String) -> Dictionary:
	var threshold := 50
	if state == null or not state.empires.has(proposer):
		return {"approved": true, "score": 60, "threshold": threshold, "reasons": ["Cabinet standing order"], "summary": "Cabinet Support: 60/50 (Approved)"}
	var emp: Dictionary = state.empires[proposer]
	var appr := float(emp.get("approval", 60.0))
	var rel := float(get_relation(state, proposer, target))
	var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, proposer)
	var blocs: Dictionary = df.get("blocs", {})
	var m_d: Dictionary = blocs.get("merchants", {})
	var n_d: Dictionary = blocs.get("nobility", {})
	var a_d: Dictionary = blocs.get("admiralty", {})
	var p_d: Dictionary = blocs.get("public", {})
	var m_lean := float(m_d.get("lean_score", 0.0))
	var n_lean := float(n_d.get("lean_score", 0.0))
	var a_lean := float(a_d.get("lean_score", 0.0))
	var p_lean := float(p_d.get("lean_score", 0.0))
	var a_loy := float(a_d.get("loyalty", appr))
	var score_f := 42.0 + (appr - 50.0) * 0.45
	var reasons: Array[String] = []
	var stand_d := roundi((appr - 50.0) * 0.45)
	reasons.append("Admiralty Standing (%d%%): %+d" % [roundi(appr), stand_d])
	match kind:
		"trade":
			var m_mod := m_lean * 0.28
			var r_mod := rel * 0.25
			var h_mod := -maxf(0.0, p_lean) * 0.14
			score_f += m_mod + r_mod + h_mod
			reasons.append("Merchants (%s): %+d" % ["Free Trade" if m_lean >= 0.0 else "Protectionist", roundi(m_mod)])
			reasons.append("Diplomatic Relations (%+d): %+d" % [roundi(rel), roundi(r_mod)])
			if absf(h_mod) >= 1.0:
				reasons.append("Public Hawks: %+d" % roundi(h_mod))
		"nap":
			var d_mod := -p_lean * 0.24
			var r_mod := rel * 0.22
			var n_mod := (float(n_d.get("loyalty", appr)) - 50.0) * 0.18
			score_f += d_mod + r_mod + n_mod
			reasons.append("Public Mood (%s): %+d" % ["Doves" if p_lean <= 0.0 else "Hawks", roundi(d_mod)])
			reasons.append("Diplomatic Relations (%+d): %+d" % [roundi(rel), roundi(r_mod)])
			reasons.append("Institutional Bloc: %+d" % roundi(n_mod))
		"sensor_pact":
			var ar_mod := a_lean * 0.24 + (a_loy - 50.0) * 0.18
			var nm_mod := n_lean * 0.16
			var r_mod := rel * 0.25
			score_f += ar_mod + nm_mod + r_mod
			reasons.append("Admiralty Alignment (%s): %+d" % ["Reformers" if a_lean >= 0.0 else "Old Guard", roundi(ar_mod)])
			reasons.append("Modernizers vs Conservatives: %+d" % roundi(nm_mod))
			reasons.append("Diplomatic Relations (%+d): %+d" % [roundi(rel), roundi(r_mod)])
		"peace":
			var d_mod := -p_lean * 0.30
			var our_p := maxf(1.0, empire_total_power(state, proposer))
			var their_p := maxf(1.0, empire_total_power(state, target))
			var p_mod := clampf((their_p / our_p - 1.0) * 18.0, -12.0, 22.0)
			var we_val: float = get_war_exhaustion(state, proposer)
			var weary_mod: float = clampf(we_val * 0.30, 0.0, 26.0) + maxf(0.0, (50.0 - appr) * 0.25)
			score_f += 8.0 + d_mod + p_mod + weary_mod
			reasons.append("Public Mood (%s): %+d" % ["Doves" if p_lean <= 0.0 else "Hawks", roundi(d_mod)])
			reasons.append("Fleet Balance Pressure: %+d" % roundi(p_mod))
			if weary_mod >= 1.0:
				reasons.append("War Exhaustion (%d%%): %+d" % [roundi(we_val), roundi(weary_mod)])
		"threat":
			var h_mod := p_lean * 0.30
			var m_mod := -maxf(0.0, m_lean) * 0.18
			var our_p := maxf(1.0, empire_total_power(state, proposer))
			var their_p := maxf(1.0, empire_total_power(state, target))
			var p_mod := clampf((our_p / their_p - 1.0) * 16.0, -12.0, 20.0)
			score_f += h_mod + m_mod + p_mod
			reasons.append("Public Mood (%s): %+d" % ["Hawks" if p_lean >= 0.0 else "Doves", roundi(h_mod)])
			reasons.append("Naval Superiority: %+d" % roundi(p_mod))
			if absf(m_mod) >= 1.0:
				reasons.append("Free-Trade Merchants: %+d" % roundi(m_mod))
	var score := clampi(roundi(score_f), 0, 100)
	var approved := score >= threshold
	var sum_s := "Cabinet Support: %d/%d — %s" % [score, threshold, "APPROVED" if approved else "BLOCKED"]
	return {"approved": approved, "score": score, "threshold": threshold, "reasons": reasons, "summary": sum_s}


static func _queue_envoy(state, proposer: String, target: String, kind: String) -> Dictionary:
	var existing := pending_envoy_for(state, proposer, target)
	if not existing.is_empty():
		return {"ok": false, "msg": "An envoy (%s) is already negotiating with %s (%dd left)." % [
			str(existing["label"]), str((state.FACTION_DEFS[target] as Dictionary)["name"]), ceili(maxf(0.1, float(existing["days_left"])))]}
	if proposer == str(state.player_faction):
		var gov := evaluate_government_approval(state, proposer, target, kind)
		if not bool(gov["approved"]):
			var t_name_blk := str((state.FACTION_DEFS[target] as Dictionary)["name"])
			var lbl_blk := str(ENVOY_LABELS.get(kind, kind.capitalize()))
			var r_arr: Array = gov.get("reasons", [])
			var r_txt := ", ".join(PackedStringArray(r_arr))
			state.add_log("DIPLOMACY: Cabinet declined Admiralty recommendation for %s with %s (%d/50 — %s)." % [lbl_blk, t_name_blk, int(gov["score"]), r_txt], "info")
			return {"ok": false, "gov_declined": true, "msg": "Cabinet declined %s (%d/50). Shift Coalition Blocs via Policy Directives or raise Admiralty Standing." % [lbl_blk, int(gov["score"])]}
	var dur := float(ENVOY_DAYS.get(kind, 20.0))
	var lbl := str(ENVOY_LABELS.get(kind, kind.capitalize()))
	var rec := {
		"proposer": proposer,
		"target": target,
		"kind": kind,
		"label": lbl,
		"days_left": dur,
		"days_total": dur,
	}
	(state.pending_diplomacy as Array).append(rec)
	var t_name := str((state.FACTION_DEFS[target] as Dictionary)["name"])
	if proposer == str(state.player_faction):
		state.add_log("DIPLOMACY: Government approved Admiralty recommendation — dispatched envoy to %s for %s (~%d days)." % [t_name, lbl, roundi(dur)], "info")
	return {"ok": true, "pending": true, "days": dur, "msg": "Cabinet approved! Envoy dispatched to %s for %s (~%dd)." % [t_name, lbl, roundi(dur)]}


static func propose_trade_pact(state, proposer: String, target: String) -> Dictionary:
	if proposer == target or not _is_major_empire(state, proposer) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	var tr_now := get_treaty(state, proposer, target)
	if tr_now == "war":
		return {"ok": false, "msg": "Cannot sign a Trade Pact while at war."}
	if tr_now == "trade":
		return {"ok": false, "msg": "Trade Pact already in force."}
	return _queue_envoy(state, proposer, target, "trade")


static func propose_nap(state, proposer: String, target: String) -> Dictionary:
	if proposer == target or not _is_major_empire(state, proposer) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	var tr_now := get_treaty(state, proposer, target)
	if tr_now == "war":
		return {"ok": false, "msg": "Cannot sign a Non-Aggression Pact while at war."}
	if tr_now == "nap" or tr_now == "trade":
		return {"ok": false, "msg": "A Non-Aggression or Trade Pact is already in force."}
	return _queue_envoy(state, proposer, target, "nap")


static func propose_sensor_pact(state, proposer: String, target: String) -> Dictionary:
	if proposer == target or not _is_major_empire(state, proposer) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	var tr_now := get_treaty(state, proposer, target)
	if tr_now == "war":
		return {"ok": false, "msg": "Cannot sign a Sensor Sharing Pact while at war."}
	if has_sensor_pact(state, proposer, target):
		return {"ok": false, "msg": "Sensor & Traffic Sharing Pact is already active."}
	return _queue_envoy(state, proposer, target, "sensor_pact")


# Build 245 & 260: War Exhaustion, Battle Casualty Impact, Coalition Tension & Peace-Table Leverage
static func get_war_exhaustion(state, fid: String) -> float:
	if state == null or not state.empires.has(fid):
		return 0.0
	var emp: Dictionary = state.empires[fid]
	return clampf(float(emp.get("war_exhaustion", 0.0)), 0.0, 100.0)


static func adjust_war_exhaustion(state, fid: String, delta: float) -> float:
	if state == null or not state.empires.has(fid):
		return 0.0
	var emp: Dictionary = state.empires[fid]
	var cur := clampf(float(emp.get("war_exhaustion", 0.0)) + delta, 0.0, 100.0)
	emp["war_exhaustion"] = cur
	return cur


static func war_exhaustion_tier(we: float) -> Dictionary:
	if we >= 80.0:
		return {"label": "CRISIS", "color": Color(1.0, 0.34, 0.30), "appr_drag": 3.0}
	if we >= 60.0:
		return {"label": "Weary", "color": Color(1.0, 0.56, 0.32), "appr_drag": 1.5}
	if we >= 30.0:
		return {"label": "Strained", "color": Color(1.0, 0.78, 0.34), "appr_drag": 0.0}
	return {"label": "Steady", "color": Color(0.45, 1.0, 0.72), "appr_drag": 0.0}


static func record_battle_exhaustion(state, winner_fac: String, loser_fac: String, winner_lost: int, loser_lost: int, prizes: int, sys_name: String) -> Dictionary:
	if state == null:
		return {"winner_delta": 0.0, "loser_delta": 0.0}
	var w_delta: float = 0.0
	var l_delta: float = 0.0
	if _is_major_empire(state, winner_fac):
		w_delta = -3.0 if winner_lost <= 1 else float(winner_lost) * 2.6
		adjust_war_exhaustion(state, winner_fac, w_delta)
	if _is_major_empire(state, loser_fac):
		l_delta = 2.5 + float(maxi(0, loser_lost)) * 3.8 + float(maxi(0, prizes)) * 2.0
		var new_l_we: float = adjust_war_exhaustion(state, loser_fac, l_delta)
		if l_delta >= 6.0:
			var l_name: String = str((state.FACTION_DEFS.get(loser_fac, {}) as Dictionary).get("name", loser_fac.capitalize()))
			var sev: String = "alert" if loser_fac == str(state.player_faction) else "info"
			state.add_log("WAR EXHAUSTION: %s suffered heavy losses at %s (+%d%% weariness -> %d%%)." % [l_name, sys_name, roundi(l_delta), roundi(new_l_we)], sev)
	return {"winner_delta": w_delta, "loser_delta": l_delta}


static func _war_ledger_vs(state, fa: String, fb: String) -> Dictionary:
	if state == null or not (state.chronicle is Dictionary):
		return {"sunk": 0, "lost": 0, "prizes": 0}
	var ch: Dictionary = state.chronicle
	var wl_v: Variant = ch.get("war_ledger", {})
	if typeof(wl_v) != TYPE_DICTIONARY:
		return {"sunk": 0, "lost": 0, "prizes": 0}
	var by_fac_v: Variant = (wl_v as Dictionary).get("by_faction", {})
	if typeof(by_fac_v) != TYPE_DICTIONARY:
		return {"sunk": 0, "lost": 0, "prizes": 0}
	var by_fac: Dictionary = by_fac_v as Dictionary
	var pf: String = str(state.player_faction)
	if fa == pf and by_fac.has(fb):
		var fr: Dictionary = by_fac[fb] as Dictionary
		return {"sunk": int(fr.get("h_lost", 0)), "lost": int(fr.get("f_lost", 0)), "prizes": int(fr.get("prizes", 0))}
	if fb == pf and by_fac.has(fa):
		var fr2: Dictionary = by_fac[fa] as Dictionary
		return {"sunk": int(fr2.get("f_lost", 0)), "lost": int(fr2.get("h_lost", 0)), "prizes": 0}
	return {"sunk": 0, "lost": 0, "prizes": 0}


static func _count_empire_systems(state, fid: String) -> int:
	var cnt := 0
	for sid_k in state.systems.keys():
		if str((state.systems[sid_k] as Dictionary).get("owner", "")) == fid:
			cnt += 1
	return cnt


static func _count_blockaded_by(state, victim: String, blockader: String = "") -> int:
	var cnt := 0
	for sid_k in state.systems.keys():
		var s: Dictionary = state.systems[sid_k]
		if str(s.get("owner", "")) != victim:
			continue
		var blk := str(s.get("blockaded_by", ""))
		var sg_v = s.get("siege", {})
		var sg_atk := str((sg_v as Dictionary).get("attacker", "")) if typeof(sg_v) == TYPE_DICTIONARY else ""
		if blockader == "":
			if blk != "" or sg_atk != "":
				cnt += 1
		else:
			if blk == blockader or sg_atk == blockader:
				cnt += 1
	return cnt


static func _count_recently_occupied(state, conqueror: String) -> int:
	var cnt := 0
	for sid_k in state.systems.keys():
		var s: Dictionary = state.systems[sid_k]
		if str(s.get("owner", "")) == conqueror and int(s.get("occupied_months", 0)) > 0:
			cnt += 1
	return cnt


static func hegemon_threat_info(state, fid: String) -> Dictionary:
	if state == null or not state.empires.has(fid) or not _empire_has_systems(state, fid):
		return {"is_hegemon": false, "occupied": 0, "sys_share": 0.0, "pow_ratio": 0.0, "wary_empires": [], "coalition_risk": "Low"}
	var pf_list: Array = state.PLAYABLE_FACTIONS
	var total_major_sys: int = 0
	var total_major_pow: float = 0.0
	var alive_majors: int = 0
	for fid_v in pf_list:
		var fs: String = str(fid_v)
		if state.empires.has(fs) and _empire_has_systems(state, fs):
			total_major_sys += _count_empire_systems(state, fs)
			total_major_pow += empire_total_power(state, fs)
			alive_majors += 1
	if alive_majors < 3:
		return {"is_hegemon": false, "occupied": 0, "sys_share": 0.0, "pow_ratio": 0.0, "wary_empires": [], "coalition_risk": "Low"}
	var avg_major_pow: float = total_major_pow / maxf(1.0, float(alive_majors))
	var h_sys: int = _count_empire_systems(state, fid)
	var h_occ: int = _count_recently_occupied(state, fid)
	var h_pow: float = empire_total_power(state, fid)
	var sys_share: float = float(h_sys) / maxf(1.0, float(total_major_sys))
	var pow_ratio: float = h_pow / maxf(1.0, avg_major_pow)
	var is_heg: bool = (h_occ >= 2) or (sys_share >= 0.45 and pow_ratio >= 1.45)
	var wary: Array = []
	if is_heg:
		for o_v in pf_list:
			var os: String = str(o_v)
			if os == fid or not state.empires.has(os) or not _empire_has_systems(state, os):
				continue
			if get_treaty(state, fid, os) != "trade":
				wary.append(os)
	var risk: String = "Low"
	if is_heg:
		risk = "Coalition Alert" if (wary.size() >= 2 or h_occ >= 3) else "Rising"
	return {
		"is_hegemon": is_heg,
		"occupied": h_occ,
		"sys_share": sys_share,
		"pow_ratio": pow_ratio,
		"wary_empires": wary,
		"coalition_risk": risk,
	}


static func war_leverage(state, fa: String, fb: String) -> Dictionary:
	var p_a := empire_total_power(state, fa)
	var p_b := empire_total_power(state, fb)
	var share_a := p_a / maxf(1.0, p_a + p_b)
	var power_term := (share_a - 0.5) * 90.0
	var blk_on_b := _count_blockaded_by(state, fb, fa)
	var blk_on_a := _count_blockaded_by(state, fa, fb)
	var blockade_term := clampf(float(blk_on_b - blk_on_a) * 18.0, -36.0, 36.0)
	var we_a := get_war_exhaustion(state, fa)
	var we_b := get_war_exhaustion(state, fb)
	var exhaust_term := clampf((we_b - we_a) * 0.45, -35.0, 35.0)
	var dm_a := clampi(int((state.empires[fa] as Dictionary).get("debt_months", 0)), 0, 8) if state.empires.has(fa) else 0
	var dm_b := clampi(int((state.empires[fb] as Dictionary).get("debt_months", 0)), 0, 8) if state.empires.has(fb) else 0
	var debt_term := float(dm_b - dm_a) * 3.0
	var wl_vs: Dictionary = _war_ledger_vs(state, fa, fb)
	var sunk_n: int = int(wl_vs.get("sunk", 0))
	var lost_n: int = int(wl_vs.get("lost", 0))
	var prz_n: int = int(wl_vs.get("prizes", 0))
	var casualty_term: float = clampf(float(sunk_n - lost_n + prz_n) * 2.5, -20.0, 20.0)
	var score := clampf(power_term + blockade_term + exhaust_term + debt_term + casualty_term, -100.0, 100.0)
	var rep_cr := 0
	if score >= 22.0 and state.empires.has(fb):
		var avail_cr := maxi(0, floori(float((state.empires[fb] as Dictionary).get("treasury", 0.0))))
		var pct := clampf(score / 220.0, 0.12, 0.35)
		rep_cr = mini(avail_cr, mini(350, roundi(float(avail_cr) * pct)))
	var label := "Commanding" if score >= 35.0 else ("Favorable" if score >= 12.0 else ("Even" if score > -12.0 else ("Strained" if score > -35.0 else "Critical")))
	return {
		"score": score,
		"label": label,
		"power_a": p_a,
		"power_b": p_b,
		"we_a": we_a,
		"we_b": we_b,
		"blk_on_b": blk_on_b,
		"blk_on_a": blk_on_a,
		"ships_sunk": sunk_n,
		"ships_lost": lost_n,
		"casualty_term": casualty_term,
		"reparations_cr": rep_cr,
	}


static func propose_peace(state, proposer: String, target: String) -> Dictionary:
	if proposer == target or not _is_major_empire(state, proposer) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	if get_treaty(state, proposer, target) != "war":
		return {"ok": false, "msg": "Not currently at war with this empire."}
	return _queue_envoy(state, proposer, target, "peace")


static func _enact_peace_truce(state, f1: String, f2: String) -> void:
	set_treaty(state, f1, f2, "truce")
	var k: String = str(state.diplo_key(f1, f2))
	state.truce_until_day[k] = float(state.day_float) + TRUCE_DAYS
	_purge_incompatible_diplomacy(state, f1, f2, "truce")
	ConquestSystemType.clear_hostilities_between(state, f1, f2)
	adjust_relation(state, f1, f2, 30)
	var n1 := str((state.FACTION_DEFS[f1] as Dictionary)["name"])
	var n2 := str((state.FACTION_DEFS[f2] as Dictionary)["name"])
	state.add_log("PEACE TREATY: %s and %s signed a 6-month Truce!" % [n1, n2], "info")
	# Build 245: Immediate war-exhaustion relief on signing peace & revert wartime Accelerated Academy
	for fid in [f1, f2]:
		var f_s := str(fid)
		adjust_war_exhaustion(state, f_s, -12.0)
		if not is_at_war_with_any_major(state, f_s):
			var pol: Dictionary = PoliticsSystemType.ensure_empire_politics(state, f_s)
			if bool(pol.get("accelerated_academy", false)):
				pol["accelerated_academy"] = false
				if f_s == str(state.player_faction):
					state.add_log("POLITICS: With peace restored, %s immediately returned the Naval Academy to full peacetime standards." % PoliticsSystemType.gov_body_name(f_s), "info")


static func issue_threat_demand(state, proposer: String, target: String) -> Dictionary:
	if proposer == target or not _is_major_empire(state, proposer) or not _is_major_empire(state, target):
		return {"ok": false, "msg": "Invalid empire."}
	var tr_now := get_treaty(state, proposer, target)
	if tr_now == "war":
		return {"ok": false, "msg": "Already at war — settle this with warships."}
	var tr_rem := truce_remaining_days(state, proposer, target)
	if tr_now == "truce" or tr_rem > 0.5:
		return {"ok": false, "msg": "Cannot issue threats during an active peace truce (%d days remaining)." % ceili(maxf(1.0, tr_rem))}
	var cd_rem := threat_cooldown_remaining(state, proposer, target)
	if cd_rem > 0.5:
		return {"ok": false, "msg": "Recent ultimatum already issued to this empire (%d days cooldown remaining)." % ceili(cd_rem)}
	return _queue_envoy(state, proposer, target, "threat")


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	var pend: Array = state.pending_diplomacy
	if pend.is_empty():
		return
	var kept: Array = []
	var done: Array = []
	for item in pend:
		var d: Dictionary = item
		d["days_left"] = float(d.get("days_left", 0.0)) - dt_days
		if float(d["days_left"]) <= 0.0:
			done.append(d)
		else:
			kept.append(d)
	state.pending_diplomacy = kept
	for item_d in done:
		_resolve_envoy(state, item_d as Dictionary)


static func _resolve_envoy(state, d: Dictionary) -> void:
	var proposer := str(d.get("proposer", ""))
	var target := str(d.get("target", ""))
	var kind := str(d.get("kind", ""))
	if not state.empires.has(proposer) or not state.empires.has(target):
		return
	var t_name := str((state.FACTION_DEFS[target] as Dictionary)["name"])
	var tr_now := get_treaty(state, proposer, target)
	var rel := get_relation(state, proposer, target)
	if kind == "trade":
		if tr_now == "war" or tr_now == "trade":
			return
		if rel < 10:
			state.add_log("DIPLOMACY: %s declined our Trade Pact proposal (Relations %+d; need +10)." % [t_name, rel], "alert")
			return
		set_treaty(state, proposer, target, "trade")
		adjust_relation(state, proposer, target, 12)
		state.add_log("DIPLOMACY: Signed Trade Pact with %s (+12%% monthly trade income, +12 Relations)!" % t_name, "econ")
	elif kind == "nap":
		if tr_now == "war" or tr_now == "nap" or tr_now == "trade":
			return
		if rel < -10:
			state.add_log("DIPLOMACY: %s rejected our Non-Aggression Pact (Relations %+d; need -10)." % [t_name, rel], "alert")
			return
		set_treaty(state, proposer, target, "nap")
		adjust_relation(state, proposer, target, 15)
		state.add_log("DIPLOMACY: Signed Non-Aggression Pact with %s (+15 Relations)!" % t_name, "info")
	elif kind == "sensor_pact":
		if tr_now == "war" or has_sensor_pact(state, proposer, target):
			return
		var min_rel := 5 if (tr_now == "trade" or tr_now == "nap") else 15
		if rel < min_rel:
			state.add_log("DIPLOMACY: %s declined Sensor & Traffic Sharing Pact (Relations %+d; need %+d)." % [t_name, rel, min_rel], "alert")
			return
		set_sensor_pact(state, proposer, target, true)
		adjust_relation(state, proposer, target, 8)
		state.add_log("DIPLOMACY: Signed Sensor & Traffic Sharing Pact with %s (shared star-system traffic visibility, +8 Relations)!" % t_name, "info")
	elif kind == "peace":
		if tr_now != "war":
			return
		var lev: Dictionary = war_leverage(state, proposer, target)
		var l_score := float(lev.get("score", 0.0))
		var we_t := float(lev.get("we_b", 0.0))
		var we_p := float(lev.get("we_a", 0.0))
		var accept_peace := false
		if l_score >= 10.0 or we_t >= 65.0 or (we_p >= 70.0 and l_score >= -15.0):
			accept_peace = true
		elif l_score >= -18.0:
			var accept_prob := clampf(0.55 + (l_score + 18.0) * 0.012 + we_t * 0.004, 0.25, 0.95)
			accept_peace = float(state.rng.randf()) <= accept_prob
		elif we_t >= 52.0 and float(state.rng.randf()) <= 0.45:
			accept_peace = true
		if not accept_peace:
			var reason := "they hold the blockade and naval advantage" if int(lev.get("blk_on_a", 0)) > 0 else "they believe they hold the naval advantage"
			state.add_log("DIPLOMACY: %s rejected our Peace Summit overture (Leverage %+d, Enemy Exhaustion %d%%) — %s!" % [t_name, roundi(l_score), roundi(we_t), reason], "alert")
			return
		var rep_cr := int(lev.get("reparations_cr", 0))
		if l_score >= 22.0 and rep_cr >= 40 and state.empires.has(target) and state.empires.has(proposer):
			var t_emp_p: Dictionary = state.empires[target]
			var p_emp_p: Dictionary = state.empires[proposer]
			var paid_rep := mini(rep_cr, maxi(0, floori(float(t_emp_p.get("treasury", 0.0)))))
			if paid_rep > 0:
				t_emp_p["treasury"] = maxf(0.0, float(t_emp_p["treasury"]) - float(paid_rep))
				p_emp_p["treasury"] = float(p_emp_p["treasury"]) + float(paid_rep)
				state.add_log("PEACE REPARATIONS: %s agreed to pay %d Cr war indemnity as part of the armistice!" % [t_name, paid_rep], "econ")
		_enact_peace_truce(state, proposer, target)
	elif kind == "threat":
		if tr_now == "war" or tr_now == "truce" or truce_remaining_days(state, proposer, target) > 0.5:
			return
		state.threat_cooldowns["%s|%s" % [proposer, target]] = float(state.day_float) + THREAT_COOLDOWN_DAYS
		if tr_now == "trade" or tr_now == "nap":
			set_treaty(state, proposer, target, "peace")
		var p_pow2 := empire_total_power(state, proposer)
		var t_pow2 := empire_total_power(state, target)
		var new_rel := adjust_relation(state, proposer, target, -22)
		if p_pow2 >= t_pow2 * 1.25:
			if new_rel <= -65 and p_pow2 < t_pow2 * 1.65 and float(state.rng.randf()) < 0.25:
				declare_war(state, target, proposer, true)
				return
			var t_emp: Dictionary = state.empires[target]
			var p_emp: Dictionary = state.empires[proposer]
			var avail_cr := maxi(0, floori(float(t_emp.get("treasury", 0.0))))
			var trib := mini(avail_cr, mini(220, roundi(float(avail_cr) * 0.25)))
			t_emp["treasury"] = maxf(0.0, float(t_emp["treasury"]) - float(trib))
			p_emp["treasury"] = float(p_emp["treasury"]) + float(trib)
			if trib > 0:
				p_emp["approval"] = clampf(float(p_emp["approval"]) + 2.0, 5.0, 100.0)
				state.add_log("DIPLOMATIC DEMAND: %s yielded to our ultimatum (+%d Cr concessions, -22 Relations)." % [t_name, trib], "econ")
			else:
				state.add_log("DIPLOMATIC DEMAND: %s yielded, but their treasury was empty (0 Cr extracted, -22 Relations)." % t_name, "info")
		else:
			if new_rel <= -65 and truce_remaining_days(state, proposer, target) <= 0.1:
				declare_war(state, target, proposer, true)
			elif new_rel <= -50 and truce_remaining_days(state, proposer, target) <= 0.1 and float(state.rng.randf()) < 0.30:
				declare_war(state, target, proposer, true)
			else:
				state.add_log("DIPLOMATIC DEMAND: %s defied our ultimatum (-22 Relations)." % t_name, "alert")


static func push_inbox_proposal(state, from_fac: String, kind: String, title: String, body: String, cr_amount: int = 0) -> void:
	# Deduplicate identical pending proposal from same empire
	for item in (state.diplomatic_inbox as Array):
		var d: Dictionary = item
		if str(d.get("from_faction", "")) == from_fac and str(d.get("kind", "")) == kind:
			return
	var seq := int(state.next_inbox_id)
	state.next_inbox_id = seq + 1
	var pid := "dip_%d_%d" % [int(floor(float(state.day_float))), seq]
	var rec := {
		"id": pid,
		"from_faction": from_fac,
		"kind": kind, # "peace_offer" | "trade_offer" | "nap_offer" | "border_demand"
		"title": title,
		"body": body,
		"cr_amount": maxi(0, cr_amount),
		"day": int(floor(float(state.day_float))),
	}
	(state.diplomatic_inbox as Array).push_front(rec)
	if (state.diplomatic_inbox as Array).size() > MAX_INBOX_ITEMS:
		(state.diplomatic_inbox as Array).resize(MAX_INBOX_ITEMS)
	state.add_log("DIPLOMATIC DISPATCH (%s): %s" % [str((state.FACTION_DEFS[from_fac] as Dictionary)["short"]), title], "alert")


static func respond_to_proposal(state, proposal_id: String, accept: bool) -> Dictionary:
	var idx := -1
	var prop: Dictionary = {}
	for i in range((state.diplomatic_inbox as Array).size()):
		var d: Dictionary = (state.diplomatic_inbox as Array)[i]
		if str(d.get("id", "")) == proposal_id:
			idx = i
			prop = d
			break
	if idx < 0:
		return {"ok": false, "msg": "Diplomatic proposal no longer pending."}
	(state.diplomatic_inbox as Array).remove_at(idx)
	var pf := str(state.player_faction)
	var ff := str(prop.get("from_faction", ""))
	var kind := str(prop.get("kind", ""))
	if kind == "ofs_ultimatum":
		var cr_req: int = maxi(0, int(prop.get("cr_amount", 150)))
		if accept:
			if state.empires.has(pf):
				var p_emp_ofs: Dictionary = state.empires[pf]
				p_emp_ofs["treasury"] = maxf(0.0, float(p_emp_ofs.get("treasury", 0.0)) - float(cr_req))
				p_emp_ofs["approval"] = clampf(float(p_emp_ofs.get("approval", 60.0)) - 4.0, 5.0, 100.0)
			SolarianCrisisType.adjust_pressure(state, -15.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -4.0)
			DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
			return {"ok": true, "msg": "Paid %d Cr OFS tariff indemnity (-15%% OFS Pressure, -4%% Approval)." % cr_req}
		SolarianCrisisType.adjust_pressure(state, 14.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
		DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
		return {"ok": true, "msg": "Defied Solarian OFS Ultimatum (+14%% OFS Pressure, +5%% Admiralty & Public)!"}
	if not _is_major_empire(state, ff):
		return {"ok": false, "msg": "Diplomatic proposal is no longer valid."}
	var f_name := str((state.FACTION_DEFS[ff] as Dictionary)["name"])
	var tr_now := get_treaty(state, pf, ff)
	if kind == "peace_offer":
		if tr_now != "war":
			return {"ok": false, "msg": "Peace offer from %s is obsolete — you are no longer at war." % f_name}
		if accept:
			var rep_amt := maxi(0, int(prop.get("cr_amount", 0)))
			var rep_paid := 0
			if rep_amt > 0 and state.empires.has(ff) and state.empires.has(pf):
				var f_emp_r: Dictionary = state.empires[ff]
				var p_emp_r: Dictionary = state.empires[pf]
				rep_paid = mini(rep_amt, maxi(0, floori(float(f_emp_r.get("treasury", 0.0)))))
				if rep_paid > 0:
					f_emp_r["treasury"] = maxf(0.0, float(f_emp_r["treasury"]) - float(rep_paid))
					p_emp_r["treasury"] = float(p_emp_r["treasury"]) + float(rep_paid)
					state.add_log("PEACE REPARATIONS: Received %d Cr war indemnity from %s!" % [rep_paid, f_name], "econ")
			_enact_peace_truce(state, pf, ff)
			if rep_paid > 0:
				return {"ok": true, "msg": "Accepted Peace Treaty with %s (+%d Cr reparations, 6-month Truce)." % [f_name, rep_paid]}
			return {"ok": true, "msg": "Accepted Peace Treaty with %s (6-month Truce)." % f_name}
		adjust_relation(state, pf, ff, -8)
		return {"ok": true, "msg": "Rejected %s peace offer — the war continues!" % f_name}
	elif kind == "trade_offer":
		if tr_now == "war":
			return {"ok": false, "msg": "Trade Pact offer from %s is obsolete — you are currently at war." % f_name}
		if tr_now == "trade":
			return {"ok": false, "msg": "Trade Pact with %s is already in force." % f_name}
		if accept:
			set_treaty(state, pf, ff, "trade")
			adjust_relation(state, pf, ff, 12)
			state.add_log("DIPLOMACY: Accepted Trade Pact with %s (+12%% monthly trade income)." % f_name, "econ")
			return {"ok": true, "msg": "Signed Trade Pact with %s!" % f_name}
		adjust_relation(state, pf, ff, -6)
		return {"ok": true, "msg": "Declined %s Trade Pact." % f_name}
	elif kind == "nap_offer":
		if tr_now == "war":
			return {"ok": false, "msg": "Non-Aggression Pact offer from %s is obsolete — you are currently at war." % f_name}
		if tr_now == "nap" or tr_now == "trade":
			return {"ok": false, "msg": "A Non-Aggression or Trade Pact with %s is already in force." % f_name}
		if accept:
			set_treaty(state, pf, ff, "nap")
			adjust_relation(state, pf, ff, 15)
			state.add_log("COALITION PACT: Signed Non-Aggression Pact with %s (+15 Relations)." % f_name, "info")
			return {"ok": true, "msg": "Signed Non-Aggression Pact with %s!" % f_name}
		adjust_relation(state, pf, ff, -5)
		return {"ok": true, "msg": "Declined %s Non-Aggression Pact." % f_name}
	elif kind == "border_demand":
		if tr_now == "war":
			return {"ok": false, "msg": "Border demand from %s is obsolete — hostilities are already underway." % f_name}
		var amt := maxi(0, int(prop.get("cr_amount", 150)))
		if accept:
			var p_emp: Dictionary = state.empires[pf]
			var f_emp: Dictionary = state.empires[ff]
			var paid := mini(amt, roundi(float(p_emp["treasury"])))
			p_emp["treasury"] = maxf(0.0, float(p_emp["treasury"]) - float(paid))
			f_emp["treasury"] = float(f_emp["treasury"]) + float(paid)
			p_emp["approval"] = clampf(float(p_emp["approval"]) - 4.0, 5.0, 100.0)
			adjust_relation(state, pf, ff, 18)
			return {"ok": true, "msg": "Paid %d Cr border concession to %s (-4%% Approval, averted immediate crisis)." % [paid, f_name]}
		adjust_relation(state, pf, ff, -18)
		var p_emp2: Dictionary = state.empires[pf]
		p_emp2["approval"] = clampf(float(p_emp2["approval"]) + 2.0, 5.0, 100.0)
		if get_relation(state, pf, ff) <= -65 and truce_remaining_days(state, pf, ff) <= 0.1:
			declare_war(state, ff, pf, true)
			return {"ok": true, "msg": "Defied %s's demand — they DECLARED WAR!" % f_name}
		return {"ok": true, "msg": "Defied %s's border demand (+2%% Approval, -18 Relations)." % f_name}
	return {"ok": false, "msg": "Unknown proposal type."}


static func _empire_has_systems(state, fid: String) -> bool:
	for sid_k in state.systems.keys():
		if str((state.systems[sid_k] as Dictionary).get("owner", "")) == fid:
			return true
	return false


static func monthly_tick(state) -> void:
	# 1. Expire finished truces back to Peace & natural slight relation drift
	var pf_list: Array = state.PLAYABLE_FACTIONS
	var active_wars: int = 0
	for i in range(pf_list.size()):
		for j in range(i + 1, pf_list.size()):
			var f1 := str(pf_list[i])
			var f2 := str(pf_list[j])
			var tr_now := get_treaty(state, f1, f2)
			if tr_now == "truce":
				if truce_remaining_days(state, f1, f2) <= 0.1:
					set_treaty(state, f1, f2, "peace")
				elif get_relation(state, f1, f2) < -20:
					adjust_relation(state, f1, f2, 2)
			elif tr_now == "trade":
				adjust_relation(state, f1, f2, 1)
			elif tr_now == "war":
				adjust_relation(state, f1, f2, -1)
				active_wars += 1

	# 1b. Build 245: Monthly War Exhaustion Accrual / Peacetime Recovery & Home-Front Weariness
	var pf := str(state.player_faction)
	for fid_v in pf_list:
		var fid_s := str(fid_v)
		if not state.empires.has(fid_s):
			continue
		var emp_w: Dictionary = state.empires[fid_s]
		var major_wars := 0
		for other_v in pf_list:
			var o_s := str(other_v)
			if o_s != fid_s and get_treaty(state, fid_s, o_s) == "war":
				major_wars += 1
		var prev_we := get_war_exhaustion(state, fid_s)
		if major_wars > 0:
			var blk_cnt := _count_blockaded_by(state, fid_s, "")
			var dm_w := int(emp_w.get("debt_months", 0))
			var we_gain := 2.4 * float(major_wars) + 3.5 * float(blk_cnt)
			if dm_w >= 5:
				we_gain += 3.0
			elif dm_w >= 2:
				we_gain += 1.5
			if empire_total_power(state, fid_s) < 120.0:
				we_gain += 2.0
			var new_we := adjust_war_exhaustion(state, fid_s, we_gain)
			if new_we >= 60.0:
				var appr_drag := 3.0 if new_we >= 80.0 else 1.5
				emp_w["approval"] = clampf(float(emp_w.get("approval", 50.0)) - appr_drag, 5.0, 100.0)
				if fid_s == pf and prev_we < 60.0:
					state.add_log("WAR EXHAUSTION: Prolonged hostilities have reached %d%% weariness — domestic approval is slipping!" % roundi(new_we), "alert")
		else:
			if prev_we > 0.0:
				adjust_war_exhaustion(state, fid_s, -6.5)

	# 1c. Build 245 & 260: Anti-Snowball Hegemon Friction & Active Counter-Coalition Pacts
	for fid_v in pf_list:
		var heg: String = str(fid_v)
		var h_info: Dictionary = hegemon_threat_info(state, heg)
		if not bool(h_info.get("is_hegemon", false)):
			continue
		var h_name: String = str((state.FACTION_DEFS.get(heg, {}) as Dictionary).get("name", heg.capitalize()))
		var wary_others: Array = h_info.get("wary_empires", []) as Array
		for os_v in wary_others:
			adjust_relation(state, heg, str(os_v), -2)
		# Threatened bystanders drift closer and may formalize counter-coalition Non-Aggression Pacts
		for wi in range(wary_others.size()):
			for wj in range(wi + 1, wary_others.size()):
				var wf1: String = str(wary_others[wi])
				var wf2: String = str(wary_others[wj])
				var w_tr: String = get_treaty(state, wf1, wf2)
				if w_tr != "war":
					adjust_relation(state, wf1, wf2, 3)
					if w_tr == "peace" and get_relation(state, wf1, wf2) >= 5 and float(state.rng.randf()) < 0.28:
						if wf1 != pf and wf2 != pf:
							set_treaty(state, wf1, wf2, "nap")
							var wn1: String = str((state.FACTION_DEFS.get(wf1, {}) as Dictionary).get("name", wf1.capitalize()))
							var wn2: String = str((state.FACTION_DEFS.get(wf2, {}) as Dictionary).get("name", wf2.capitalize()))
							state.add_log("COALITION RESPONSE: %s and %s signed a defensive Non-Aggression Pact in response to %s expansion!" % [wn1, wn2, h_name], "alert")
						else:
							var proposer_ai: String = wf2 if wf1 == pf else wf1
							var p_ai_name: String = str((state.FACTION_DEFS.get(proposer_ai, {}) as Dictionary).get("name", proposer_ai.capitalize()))
							push_inbox_proposal(state, proposer_ai, "nap_offer",
								"%s Proposes Counter-Coalition Pact" % p_ai_name,
								"Alarmed by %s's rapid expansion, %s proposes a mutual Non-Aggression Pact (+15 Relations) to stabilize our shared border." % [h_name, p_ai_name])

	# 2. Active & Reactive AI Diplomacy toward the Player
	var p_pow := empire_total_power(state, pf)
	for other in pf_list:
		var ai_f := str(other)
		if ai_f == pf or not state.empires.has(ai_f):
			continue
		var ai_emp: Dictionary = state.empires[ai_f]
		var ai_in_debt := float(ai_emp.get("debt_cr", 0.0)) > 0.01
		var ai_debt_mo := int(ai_emp.get("debt_months", 0))
		var ai_pow := empire_total_power(state, ai_f)
		var tr_now := get_treaty(state, pf, ai_f)
		var rel := get_relation(state, pf, ai_f)
		var ai_name := str((state.FACTION_DEFS[ai_f] as Dictionary)["name"])
		if tr_now == "war":
			# Build 245 & 260: Losing, blockaded, multi-front, or war-exhausted AI empire proposes peace with clear rationale
			var lev_ai: Dictionary = war_leverage(state, pf, ai_f)
			var l_sc := float(lev_ai.get("score", 0.0))
			var ai_we := get_war_exhaustion(state, ai_f)
			var ai_wars_n: int = 0
			for w_chk in pf_list:
				var w_s: String = str(w_chk)
				if w_s != ai_f and get_treaty(state, ai_f, w_s) == "war":
					ai_wars_n += 1
			var rep_offer := int(lev_ai.get("reparations_cr", 0)) if l_sc >= 22.0 else 0
			var peace_chance := 0.0
			if l_sc >= 35.0 or ai_we >= 72.0 or (ai_wars_n >= 2 and ai_we >= 45.0):
				peace_chance = 0.55
			elif l_sc >= 18.0 or ai_we >= 55.0 or ai_debt_mo >= 4 or ai_wars_n >= 2:
				peace_chance = 0.34
			elif ai_pow < p_pow * 0.65:
				peace_chance = 0.24
			if peace_chance > 0.0 and float(state.rng.randf()) < peace_chance:
				var rationale: String = "two-front war strain" if ai_wars_n >= 2 else ("heavy fleet losses & %d%% war exhaustion" % roundi(ai_we) if ai_we >= 55.0 else "naval pressure")
				if rep_offer >= 40:
					push_inbox_proposal(state, ai_f, "peace_offer",
						"%s Offers Peace & %d Cr Reparations" % [ai_name, rep_offer],
						"Under %s, %s seeks a 6-month Truce and offers %d Cr in war reparations to halt hostilities." % [rationale, ai_name, rep_offer],
						rep_offer)
				else:
					push_inbox_proposal(state, ai_f, "peace_offer",
						"%s Offers Peace Treaty" % ai_name,
						"Under %s, %s seeks a 6-month Truce to end hostilities." % [rationale, ai_name])
		elif tr_now == "peace" or tr_now == "nap":
			# Friendly AI offers Trade Pact
			if rel >= 25 and float(state.rng.randf()) < 0.25:
				push_inbox_proposal(state, ai_f, "trade_offer",
					"%s Proposes Trade Pact" % ai_name,
					"%s proposes a mutual Trade Pact (+12%% monthly trade income for both empires)." % ai_name)
			# Hostile AI issues Border Demand or Declares War
			elif rel <= -65 and truce_remaining_days(state, pf, ai_f) <= 0.1 and ai_pow >= p_pow * 0.78:
				var multi_war_other := is_at_war_with_any_major(state, ai_f)
				var fiscal_hold := ai_in_debt or multi_war_other
				if (not fiscal_hold or rel <= -85) and float(state.rng.randf()) < 0.30:
					declare_war(state, ai_f, pf, true)
					active_wars += 1
			elif rel <= -35 and not ai_in_debt and float(state.rng.randf()) < 0.22:
				push_inbox_proposal(state, ai_f, "border_demand",
					"%s Issues Border Threat & Demand" % ai_name,
					"%s demands 150 Cr in transit tariffs & border concessions. Refusing will sharply escalate tensions!" % ai_name,
					150)

	# 3. AI-vs-AI Major-Empire Diplomacy (Wars, Armistices, Trade Pacts)
	for i in range(pf_list.size()):
		var f1 := str(pf_list[i])
		if f1 == pf or not state.empires.has(f1) or not _empire_has_systems(state, f1):
			continue
		for j in range(i + 1, pf_list.size()):
			var f2 := str(pf_list[j])
			if f2 == pf or not state.empires.has(f2) or not _empire_has_systems(state, f2):
				continue
			var tr_ai := get_treaty(state, f1, f2)
			var rel_ai := get_relation(state, f1, f2)
			var emp1: Dictionary = state.empires[f1]
			var emp2: Dictionary = state.empires[f2]
			var p1 := empire_total_power(state, f1)
			var p2 := empire_total_power(state, f2)
			var dm1 := int(emp1.get("debt_months", 0))
			var dm2 := int(emp2.get("debt_months", 0))
			var n1 := str((state.FACTION_DEFS[f1] as Dictionary)["name"])
			var n2 := str((state.FACTION_DEFS[f2] as Dictionary)["name"])
			if tr_ai == "war":
				var imbalanced := (p1 < p2 * 0.52) or (p2 < p1 * 0.52)
				var we1 := get_war_exhaustion(state, f1)
				var we2 := get_war_exhaustion(state, f2)
				var exhausted := (dm1 >= 4) or (dm2 >= 4) or (we1 >= 65.0) or (we2 >= 65.0)
				if (imbalanced or exhausted) and float(state.rng.randf()) < 0.26:
					set_treaty(state, f1, f2, "truce")
					var k_tr: String = str(state.diplo_key(f1, f2))
					state.truce_until_day[k_tr] = float(state.day_float) + TRUCE_DAYS
					ConquestSystemType.clear_hostilities_between(state, f1, f2)
					_purge_incompatible_diplomacy(state, f1, f2, "truce")
					active_wars = maxi(0, active_wars - 1)
					state.add_log("GALACTIC NEWS: %s and %s signed an armistice (6-month Truce)." % [n1, n2], "info")
			elif tr_ai == "peace" or tr_ai == "nap":
				if rel_ai >= 22 and dm1 < 7 and dm2 < 7 and float(state.rng.randf()) < 0.12:
					set_treaty(state, f1, f2, "trade")
					state.add_log("GALACTIC NEWS: %s and %s concluded a bilateral Trade Pact." % [n1, n2], "econ")
				elif active_wars < 2 and truce_remaining_days(state, f1, f2) <= 0.1 and rel_ai <= -55:
					var atk := f1 if p1 >= p2 else f2
					var dfn := f2 if atk == f1 else f1
					var atk_emp: Dictionary = state.empires[atk]
					var atk_pow := p1 if atk == f1 else p2
					var dfn_pow := p2 if atk == f1 else p1
					if float(atk_emp.get("approval", 50.0)) >= WAR_APPROVAL_MIN and float(atk_emp.get("debt_cr", 0.0)) <= 0.01 and atk_pow >= dfn_pow * 0.90 and not is_at_war_with_any_major(state, atk):
						if float(state.rng.randf()) < 0.10:
							var w_res := declare_war(state, atk, dfn, false)
							if bool(w_res.get("ok", false)):
								active_wars += 1


static func sanitize_state(state, d: Dictionary) -> void:
	state.relations = {}
	var raw_rel = d.get("relations", {})
	if typeof(raw_rel) == TYPE_DICTIONARY:
		for k in (raw_rel as Dictionary).keys():
			state.relations[str(k)] = clampi(int((raw_rel as Dictionary)[k]), -100, 100)
	state.treaties = {}
	var raw_tr = d.get("treaties", {})
	if typeof(raw_tr) == TYPE_DICTIONARY:
		for k in (raw_tr as Dictionary).keys():
			var tv := str((raw_tr as Dictionary)[k])
			state.treaties[str(k)] = tv if TREATY_LABELS.has(tv) else "peace"
	state.truce_until_day = {}
	var raw_tu = d.get("truce_until_day", {})
	if typeof(raw_tu) == TYPE_DICTIONARY:
		for k in (raw_tu as Dictionary).keys():
			state.truce_until_day[str(k)] = maxf(0.0, float((raw_tu as Dictionary)[k]))
	state.threat_cooldowns = {}
	var raw_tc = d.get("threat_cooldowns", {})
	if typeof(raw_tc) == TYPE_DICTIONARY:
		for k in (raw_tc as Dictionary).keys():
			state.threat_cooldowns[str(k)] = maxf(0.0, float((raw_tc as Dictionary)[k]))
	state.next_inbox_id = maxi(1, int(d.get("next_inbox_id", 1)))
	state.diplomatic_inbox = []
	var raw_in = d.get("diplomatic_inbox", [])
	if typeof(raw_in) == TYPE_ARRAY:
		for item in (raw_in as Array):
			if typeof(item) == TYPE_DICTIONARY:
				var ind: Dictionary = (item as Dictionary).duplicate(true)
				ind["cr_amount"] = clampi(int(ind.get("cr_amount", 0)), 0, 5000)
				state.diplomatic_inbox.append(ind)
	state.pending_diplomacy = []
	var raw_pd = d.get("pending_diplomacy", [])
	if typeof(raw_pd) == TYPE_ARRAY:
		for item2 in (raw_pd as Array):
			if typeof(item2) == TYPE_DICTIONARY:
				var pd: Dictionary = (item2 as Dictionary).duplicate(true)
				pd["days_left"] = clampf(float(pd.get("days_left", 10.0)), 0.0, 120.0)
				pd["days_total"] = clampf(float(pd.get("days_total", 10.0)), 1.0, 120.0)
				state.pending_diplomacy.append(pd)
	state.sensor_pacts = {}
	var raw_sp = d.get("sensor_pacts", {})
	if typeof(raw_sp) == TYPE_DICTIONARY:
		for sk in (raw_sp as Dictionary).keys():
			if bool((raw_sp as Dictionary)[sk]):
				state.sensor_pacts[str(sk)] = true
	init_diplomacy(state)


# Build 207: POW Roster Queries & Diplomatic Cartel Prisoner Exchanges
static func pow_counts_with(state, fac_a: String, fac_b: String) -> Dictionary:
	var we_hold: int = 0
	var they_hold: int = 0
	var our_names := PackedStringArray()
	var their_names := PackedStringArray()
	if state == null:
		return {"we_hold": 0, "they_hold": 0, "our_names": our_names, "their_names": their_names}
	for p_v in state.pow_roster:
		var pr: Dictionary = p_v as Dictionary
		var p_fac: String = str(pr.get("faction", ""))
		var p_held: String = str(pr.get("held_by", ""))
		var label: String = "%s %s" % [str(pr.get("role", "CO")), str(pr.get("name", "Officer"))]
		if p_held == fac_a and p_fac == fac_b:
			we_hold += 1
			their_names.append(label)
		elif p_held == fac_b and p_fac == fac_a:
			they_hold += 1
			our_names.append(label)
	return {"we_hold": we_hold, "they_hold": they_hold, "our_names": our_names, "their_names": their_names}


static func propose_pow_exchange(state, from_fac: String, to_fac: String) -> Dictionary:
	if state == null or from_fac == "" or to_fac == "" or from_fac == to_fac:
		return {"ok": false, "msg": "Invalid POW exchange target."}
	var counts: Dictionary = pow_counts_with(state, from_fac, to_fac)
	var we_hold: int = int(counts.get("we_hold", 0))
	var they_hold: int = int(counts.get("they_hold", 0))
	if we_hold <= 0 and they_hold <= 0:
		return {"ok": false, "msg": "No prisoners of war are held between your empires."}
	var emp: Dictionary = state.empires.get(from_fac, {})
	var rel: int = get_relation(state, from_fac, to_fac)
	var extra_theirs: int = maxi(0, they_hold - we_hold)
	var ransom_cr: int = extra_theirs * 25
	if ransom_cr > 0 and float(emp.get("treasury", 0.0)) < float(ransom_cr):
		return {"ok": false, "msg": "Cartel exchange requires %d Cr compensation for %d unmatched officer%s." % [ransom_cr, extra_theirs, "" if extra_theirs == 1 else "s"]}
	if they_hold > we_hold and rel < -65 and we_hold == 0:
		return {"ok": false, "msg": "%s rejected our cartel proposal — capture enemy officers for leverage or improve relations." % str((state.FACTION_DEFS.get(to_fac, {}) as Dictionary).get("short", to_fac.capitalize()))}
	if ransom_cr > 0 and not emp.is_empty():
		emp["treasury"] = maxf(0.0, float(emp.get("treasury", 0.0)) - float(ransom_cr))
	var keep_roster: Array = []
	var returned_ours: int = 0
	var released_theirs: int = 0
	var bp: Dictionary = BuPersType.ensure_empire_bupers(state, from_fac) if not emp.is_empty() else {}
	var res_arr: Array = bp.get("officer_pool", []) as Array if not bp.is_empty() else []
	var cap_sys: String = BuPersType.capital_of(state, from_fac) if not bp.is_empty() else ""
	for p_v in state.pow_roster:
		var pr: Dictionary = p_v as Dictionary
		var p_fac: String = str(pr.get("faction", ""))
		var p_held: String = str(pr.get("held_by", ""))
		if p_held == to_fac and p_fac == from_fac:
			returned_ours += 1
			var od_v = pr.get("officer_data", {})
			if typeof(od_v) == TYPE_DICTIONARY and not (od_v as Dictionary).is_empty():
				var od: Dictionary = (od_v as Dictionary).duplicate(true)
				od["casualty"] = ""
				od["wia_months"] = 0
				if cap_sys != "":
					od["location_sys_id"] = cap_sys
				res_arr.append(od)
		elif p_held == from_fac and p_fac == to_fac:
			released_theirs += 1
		else:
			keep_roster.append(pr)
	state.pow_roster = keep_roster
	if not emp.is_empty():
		if not bp.is_empty():
			bp["officer_pool"] = res_arr
		if returned_ours > 0:
			emp["approval"] = clampf(float(emp.get("approval", 60.0)) + minf(4.0, float(returned_ours) * 1.5), 10.0, 100.0)
	var rel_gain: int = 6 if (released_theirs > 0 and returned_ours == 0) else 4
	adjust_relation(state, from_fac, to_fac, rel_gain)
	var o_short: String = str((state.FACTION_DEFS.get(to_fac, {}) as Dictionary).get("short", to_fac.capitalize()))
	var fee_note: String = (" (-%d Cr cartel fee)" % ransom_cr) if ransom_cr > 0 else ""
	var msg: String = "POW EXCHANGE (%s): %d of our officer%s returned to BuPers Reserve, %d enemy POW%s released%s (+%d Rel)." % [
		o_short, returned_ours, "" if returned_ours == 1 else "s", released_theirs, "" if released_theirs == 1 else "s", fee_note, rel_gain]
	if from_fac == state.player_faction:
		state.add_log(msg, "diplomacy")
	return {"ok": true, "returned": returned_ours, "released": released_theirs, "msg": msg}
