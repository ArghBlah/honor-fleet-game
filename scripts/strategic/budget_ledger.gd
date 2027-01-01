# Build 109 (Slice 2): Annual Government Budget & Upkeep Ledger.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BudgetLedger
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")

const MAX_HISTORY_YEARS := 20
const DEBT_ANNUAL_INTEREST := 0.10
const MISSILE_STORAGE_CR_PER_100 := 12.0
const SPARES_STORAGE_CR_PER_100 := 15.0


static func ensure_empire_ledger(emp: Dictionary) -> Array:
	if not emp.has("ledger_history") or typeof(emp["ledger_history"]) != TYPE_ARRAY:
		emp["ledger_history"] = []
	var hist: Array = emp["ledger_history"]
	if hist.size() > MAX_HISTORY_YEARS:
		hist.resize(MAX_HISTORY_YEARS)
	var debt_val := maxf(0.0, float(emp.get("debt_cr", 0.0)))
	var debt_mo := maxi(0, int(emp.get("debt_months", 0)))
	if debt_val <= 0.01:
		debt_val = 0.0
		debt_mo = 0
	emp["debt_cr"] = debt_val
	emp["debt_months"] = debt_mo
	return hist


static func fiscal_stage(emp: Dictionary) -> int:
	if float(emp.get("debt_cr", 0.0)) <= 0.01:
		return 0
	var dm := maxi(0, int(emp.get("debt_months", 0)))
	if dm >= 7:
		return 3
	if dm >= 4:
		return 2
	return 1


static func fiscal_stage_label(stage: int) -> String:
	match stage:
		1:
			return "Stage 1: Imperial Debt"
		2:
			return "Stage 2: Emergency Austerity"
		3:
			return "Stage 3: Fleet Decay & Desertion"
		_:
			return "Solvent"


static func pay_debt(state, faction_id: String, amount: float = -1.0) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "paid": 0.0, "remaining_debt": 0.0, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	ensure_empire_ledger(emp)
	var debt := float(emp.get("debt_cr", 0.0))
	if debt <= 0.01:
		emp["debt_cr"] = 0.0
		emp["debt_months"] = 0
		return {"ok": false, "paid": 0.0, "remaining_debt": 0.0, "msg": "No Imperial War Debt to pay down."}
	var treas := maxf(0.0, float(emp.get("treasury", 0.0)))
	if treas < 0.01:
		return {"ok": false, "paid": 0.0, "remaining_debt": debt, "msg": "Insufficient Treasury to pay down Imperial Debt."}
	var req := debt if amount < 0.0 else minf(amount, debt)
	var paid := minf(treas, maxf(0.0, req))
	if paid <= 0.01:
		return {"ok": false, "paid": 0.0, "remaining_debt": debt, "msg": "Payment amount must be positive."}
	emp["treasury"] = maxf(0.0, treas - paid)
	var rem := maxf(0.0, debt - paid)
	if rem <= 0.01:
		emp["debt_cr"] = 0.0
		emp["debt_months"] = 0
		var clr_msg := "SOLVENCY RESTORED! Paid %d Cr to clear all Imperial War Debt." % roundi(paid)
		if faction_id == str(state.player_faction):
			state.add_log("TREASURY: %s" % clr_msg, "econ")
		return {"ok": true, "paid": paid, "remaining_debt": 0.0, "cleared": true, "msg": clr_msg}
	emp["debt_cr"] = rem
	var part_msg := "Paid %d Cr toward Imperial War Debt (%d Cr remaining)." % [roundi(paid), roundi(rem)]
	if faction_id == str(state.player_faction):
		state.add_log("TREASURY: %s" % part_msg, "econ")
	return {"ok": true, "paid": paid, "remaining_debt": rem, "cleared": false, "msg": part_msg}


static func approval_multiplier(approval: float) -> float:
	return clampf(0.60 + (clampf(approval, 0.0, 100.0) / 100.0) * 0.80, 0.55, 1.45)


static func compute_projection(state, faction_id: String, cached_monthly_out: Dictionary = {}) -> Dictionary:
	if not state.empires.has(faction_id):
		return {}
	var emp: Dictionary = state.empires[faction_id]
	ensure_empire_ledger(emp)
	var appr := clampf(float(emp.get("approval", 60.0)), 5.0, 100.0)
	var appr_mult := approval_multiplier(appr)
	var base_budget := float(emp.get("annual_budget", 1000.0))
	var cur_gdp: float = float(state.current_core_gdp(faction_id)) if state.has_method("current_core_gdp") else 100.0
	var start_gdp: float = maxf(1.0, float(emp.get("starting_core_gdp", cur_gdp)))
	var gdp_mult := clampf(cur_gdp / start_gdp, 0.35, 2.25)
	var scaled_budget := base_budget * gdp_mult
	var grant_cr := scaled_budget * appr_mult
	var monthly_out: Dictionary = cached_monthly_out if not cached_monthly_out.is_empty() else BuLogType.projected_monthly_output(state, faction_id)
	var monthly_trade_cr := float(monthly_out["econ_cr"])
	var annual_trade_est := monthly_trade_cr * 12.0
	var hull_info := BuShipsType.annual_hull_upkeep(state, faction_id)
	var hull_upkeep_cr := float(hull_info["total_cr"])
	var payroll := BuPersType.annual_payroll(state, faction_id)
	var bupers_cr := float(payroll["total_cr"])
	var yard_upkeep_cr := float(BuShipsType.annual_yard_upkeep(state, faction_id))
	var depot_upkeep_cr := float(BuLogType.annual_depot_upkeep(state, faction_id))
	var industry_upkeep_cr: float = float(BuLogType.annual_industry_upkeep(state, faction_id))
	var sensor_net_upkeep_cr := float(SensorNetSystemType.annual_upkeep_for_faction(state, faction_id))
	var fortification_upkeep_cr: float = float(state.annual_fortification_upkeep(faction_id)) if state.has_method("annual_fortification_upkeep") else 0.0
	var stored_missiles := BuLogType.sync_empire_missile_total(emp)
	var stored_spares := maxi(0, int(emp.get("spares", 0)))
	var stockpile_upkeep_cr := (float(stored_missiles) / 100.0) * MISSILE_STORAGE_CR_PER_100 + (float(stored_spares) / 100.0) * SPARES_STORAGE_CR_PER_100
	var span_info: Dictionary = state.command_span_info(faction_id)
	var upkeep_drag_mult := float(span_info.get("upkeep_drag_mult", 1.0))
	var overextension_pct_cr := (hull_upkeep_cr + bupers_cr + yard_upkeep_cr + depot_upkeep_cr) * maxf(0.0, upkeep_drag_mult - 1.0)
	var overextension_cr := float(span_info.get("admin_cr", 0.0)) + overextension_pct_cr
	var rd_annual_cr := BuResType.annual_rd_cost(emp, faction_id)
	var annual_fixed_expenses := hull_upkeep_cr + bupers_cr + yard_upkeep_cr + depot_upkeep_cr + industry_upkeep_cr + sensor_net_upkeep_cr + fortification_upkeep_cr + stockpile_upkeep_cr + overextension_cr
	var annual_settlement_net := grant_cr - annual_fixed_expenses
	var full_year_net_est := annual_settlement_net + annual_trade_est - rd_annual_cr
	var treas := float(emp.get("treasury", 0.0))
	var debt_cr := float(emp.get("debt_cr", 0.0))
	var debt_months := int(emp.get("debt_months", 0))
	var debt_interest_cr := debt_cr * DEBT_ANNUAL_INTEREST if debt_cr > 0.01 else 0.0
	var f_stage := fiscal_stage(emp)
	var runway_months := -1.0 # -1 means self-sustaining / surplus
	if full_year_net_est < -1.0:
		runway_months = maxf(0.0, treas / (absf(full_year_net_est) / 12.0))
	return {
		"faction_id": faction_id,
		"treasury": treas,
		"approval": appr,
		"approval_mult": appr_mult,
		"base_budget": base_budget,
		"gdp_mult": gdp_mult,
		"scaled_budget": scaled_budget,
		"grant_cr": grant_cr,
		"monthly_trade_cr": monthly_trade_cr,
		"annual_trade_est": annual_trade_est,
		"hull_upkeep_cr": hull_upkeep_cr,
		"ship_count": int(hull_info["ship_count"]),
		"by_fleet": hull_info["by_fleet"],
		"bupers_officers_cr": int(payroll["officers_cr"]),
		"bupers_academy_cr": int(payroll["academy_cr"]),
		"bupers_cr": bupers_cr,
		"officer_count": int(payroll["officer_count"]),
		"yard_upkeep_cr": yard_upkeep_cr,
		"depot_upkeep_cr": depot_upkeep_cr,
		"industry_upkeep_cr": industry_upkeep_cr,
		"sensor_net_upkeep_cr": sensor_net_upkeep_cr,
		"fortification_upkeep_cr": fortification_upkeep_cr,
		"stockpile_upkeep_cr": stockpile_upkeep_cr,
		"stored_missiles": stored_missiles,
		"stored_spares": stored_spares,
		"overextension_cr": overextension_cr,
		"upkeep_drag_mult": upkeep_drag_mult,
		"owned_systems": int(span_info.get("owned", 0)),
		"command_span": int(span_info.get("span", 7)),
		"excess_systems": int(span_info.get("excess", 0)),
		"bures_cost_mult": float(span_info.get("bures_cost_mult", 1.0)),
		"rd_annual_cr": rd_annual_cr,
		"rd_monthly_cr": rd_annual_cr / 12.0,
		"annual_fixed_expenses": annual_fixed_expenses,
		"annual_settlement_net": annual_settlement_net,
		"full_year_net_est": full_year_net_est,
		"runway_months": runway_months,
		"debt_cr": debt_cr,
		"debt_interest_cr": debt_interest_cr,
		"debt_months": debt_months,
		"fiscal_stage": f_stage,
	}


static func run_annual_tick(state, year_num: int) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		ensure_empire_ledger(emp)
		var debt_before := float(emp.get("debt_cr", 0.0))
		var debt_interest := 0.0
		if debt_before > 0.01:
			debt_interest = debt_before * DEBT_ANNUAL_INTEREST
			emp["debt_cr"] = debt_before + debt_interest
		var proj := compute_projection(state, fid)
		var net := float(proj["annual_settlement_net"])
		var new_treas := float(emp.get("treasury", 0.0)) + net
		var deficit := new_treas < 0.0
		var appr_pen := 0.0
		var debt_swept := 0.0
		var cleared_debt := false
		if deficit:
			var shortfall := absf(new_treas)
			var fixed_exp := maxf(1.0, float(proj["annual_fixed_expenses"]))
			var deficit_ratio := clampf(shortfall / fixed_exp, 0.0, 1.0)
			appr_pen = snappedf(lerpf(3.0, 8.0, deficit_ratio), 0.5)
			emp["treasury"] = 0.0
			emp["debt_cr"] = float(emp.get("debt_cr", 0.0)) + shortfall
			if int(emp.get("debt_months", 0)) == 0:
				emp["debt_months"] = 1
			emp["approval"] = clampf(float(emp.get("approval", 50.0)) - appr_pen, 5.0, 100.0)
		else:
			emp["treasury"] = new_treas
			var cur_debt := float(emp.get("debt_cr", 0.0))
			if new_treas > 0.0 and cur_debt > 0.01:
				debt_swept = minf(new_treas, cur_debt)
				emp["treasury"] = maxf(0.0, new_treas - debt_swept)
				var rem_debt := maxf(0.0, cur_debt - debt_swept)
				if rem_debt <= 0.01:
					emp["debt_cr"] = 0.0
					emp["debt_months"] = 0
					cleared_debt = true
				else:
					emp["debt_cr"] = rem_debt
		var debt_after := float(emp.get("debt_cr", 0.0))
		var dm_after := int(emp.get("debt_months", 0))
		var stage_after := fiscal_stage(emp)
		var rec := {
			"year": year_num,
			"approval": float(proj["approval"]),
			"approval_mult": float(proj["approval_mult"]),
			"base_budget": float(proj["base_budget"]),
			"grant_cr": float(proj["grant_cr"]),
			"annual_trade_est": float(proj["annual_trade_est"]),
			"hull_upkeep_cr": float(proj["hull_upkeep_cr"]),
			"bupers_cr": float(proj["bupers_cr"]),
			"yard_upkeep_cr": float(proj["yard_upkeep_cr"]),
			"depot_upkeep_cr": float(proj["depot_upkeep_cr"]),
			"industry_upkeep_cr": float(proj["industry_upkeep_cr"]),
			"sensor_net_upkeep_cr": float(proj["sensor_net_upkeep_cr"]), 
			"fortification_upkeep_cr": float(proj["fortification_upkeep_cr"]),
			"stockpile_upkeep_cr": float(proj["stockpile_upkeep_cr"]), 
			"overextension_cr": float(proj["overextension_cr"]),
			"rd_annual_cr": float(proj["rd_annual_cr"]),
			"annual_settlement_net": net,
			"full_year_net_est": float(proj["full_year_net_est"]),
			"deficit": deficit,
			"debt_cr": debt_after,
			"debt_interest_cr": debt_interest,
			"debt_months": dm_after,
			"fiscal_stage": stage_after,
		}
		var hist := ensure_empire_ledger(emp)
		hist.push_front(rec)
		if hist.size() > MAX_HISTORY_YEARS:
			hist.resize(MAX_HISTORY_YEARS)
		if fid == state.player_faction:
			var extra_notes := ""
			if debt_interest > 0.01:
				extra_notes += " [+%d Cr debt interest]" % roundi(debt_interest)
			if deficit:
				extra_notes += " [FISCAL SHORTFALL: Debt now %d Cr, -%.1f%% Approval!]" % [roundi(debt_after), appr_pen]
			elif cleared_debt:
				extra_notes += " [Auto-paid %d Cr debt — SOLVENCY RESTORED!]" % roundi(debt_swept)
			elif debt_swept > 0.01:
				extra_notes += " [Auto-paid %d Cr debt (%d Cr left)]" % [roundi(debt_swept), roundi(debt_after)]
			state.add_log("ANNUAL BUDGET (%d PD): Grant %d Cr (Approval %d%%) minus %d Cr upkeep/payroll -> %+d Cr.%s" % [
				year_num, roundi(float(proj["grant_cr"])), roundi(float(proj["approval"])),
				roundi(float(proj["annual_fixed_expenses"])), roundi(net), extra_notes], "alert" if (deficit or debt_after > 0.01) else "econ")


static func _ai_reactivate_mothball_step(state, faction_id: String) -> void:
	if float((state.empires[faction_id] as Dictionary).get("treasury", 0.0)) < 1200.0:
		return
	var proj := compute_projection(state, faction_id)
	if float(proj.get("full_year_net_est", 0.0)) <= 150.0:
		return
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
			continue
		for sh_item in (flt.get("ships", []) as Array):
			var sh_d: Dictionary = sh_item
			if bool(sh_d.get("mothballed", false)) and not bool(sh_d.get("refitting", false)):
				sh_d["mothballed"] = false
				return


static func _ai_austerity_mothball_step(state, faction_id: String) -> void:
	var proj := compute_projection(state, faction_id)
	if float(proj.get("full_year_net_est", 0.0)) >= 0.0:
		return
	var active_ships: int = 0
	var best_ship: Dictionary = {}
	var best_upkeep: float = -1.0
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) != faction_id:
			continue
		var ships: Array = flt.get("ships", []) as Array
		var flt_active: int = 0
		for sh_item in ships:
			var sd: Dictionary = sh_item
			if not bool(sd.get("mothballed", false)):
				flt_active += 1
				active_ships += 1
		if str(flt.get("transit_to", "")) != "" or flt_active <= 1:
			continue
		var sid: String = str(flt.get("system_id", ""))
		if not bool(state.is_system_friendly_port(faction_id, sid)):
			continue
		for sh_item in ships:
			var sd: Dictionary = sh_item
			if bool(sd.get("mothballed", false)) or bool(sd.get("refitting", false)):
				continue
			var spec := BuShipsType.class_spec_for_state(state, str(sd.get("class_id", "falcon")), faction_id)
			var upk: float = float(spec.get("upkeep_cr", 40.0))
			if upk > best_upkeep:
				best_upkeep = upk
				best_ship = sd
	if active_ships > 6 and not best_ship.is_empty():
		best_ship["mothballed"] = true


static func monthly_fiscal_tick(state) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if not state.empires.has(f_str):
			continue
		var emp: Dictionary = state.empires[f_str]
		ensure_empire_ledger(emp)
		var debt := float(emp.get("debt_cr", 0.0))
		if debt <= 0.01:
			emp["debt_cr"] = 0.0
			emp["debt_months"] = 0
			if f_str != str(state.player_faction):
				_ai_reactivate_mothball_step(state, f_str)
			continue
		# AI empires automatically sweep excess monthly treasury (> 200 Cr) to recover cleanly from debt
		if f_str != str(state.player_faction) and float(emp.get("treasury", 0.0)) > 200.0:
			var ai_pay := float(emp.get("treasury", 0.0)) - 200.0
			pay_debt(state, f_str, ai_pay)
			debt = float(emp.get("debt_cr", 0.0))
			if debt <= 0.01:
				continue
		var dm := int(emp.get("debt_months", 0)) + 1
		emp["debt_months"] = dm
		var stage := fiscal_stage(emp)
		var is_player := (f_str == str(state.player_faction))
		if not is_player and stage >= 2:
			_ai_austerity_mothball_step(state, f_str)
		if stage == 1:
			emp["approval"] = clampf(float(emp.get("approval", 50.0)) - 0.5, 5.0, 100.0)
			if is_player and dm == 1:
				state.add_log("FISCAL WARNING (Stage 1: Imperial Debt %d Cr, Mo 1/3): -0.5%% Approval/mo. Balance the budget, mothball ships, scrap prizes, or pass War Bonds!" % roundi(debt), "alert")
			elif is_player and dm == 3:
				state.add_log("FINAL FISCAL WARNING (Stage 1: Imperial Debt %d Cr, Mo 3/3): Clear debt now or Stage 2 Emergency Austerity halts R&D & new ship keels next month!" % roundi(debt), "alert")
		elif stage == 2:
			emp["approval"] = clampf(float(emp.get("approval", 50.0)) - 1.2, 5.0, 100.0)
			if is_player and dm == 4:
				state.add_log("EMERGENCY AUSTERITY (Stage 2: Imperial Debt %d Cr, Mo 4): -1.2%% Approval/mo! BuRes R&D paused and shipyards frozen from laying down new keels until debt is cleared." % roundi(debt), "alert")
		elif stage >= 3:
			emp["approval"] = clampf(float(emp.get("approval", 50.0)) - 2.0, 5.0, 100.0)
			var decayed_cnt := 0
			for flt_id in state.fleets.keys():
				var flt: Dictionary = state.fleets[flt_id]
				if str(flt.get("faction", "")) != f_str:
					continue
				for sh in (flt.get("ships", []) as Array):
					var sh_d: Dictionary = sh
					if bool(sh_d.get("mothballed", false)):
						continue
					sh_d["hull_pct"] = maxf(25.0, float(sh_d.get("hull_pct", 100.0)) - 4.0)
					sh_d["crew_pct"] = maxf(20.0, float(sh_d.get("crew_pct", 100.0)) - 5.0)
					decayed_cnt += 1
			if is_player:
				state.add_log("FLEET DECAY & CREW DESERTION (Stage 3: Debt %d Cr, Mo %d): Paychecks bounced! %d active warship(s) suffered -4%% hull & -5%% crew desertion (-2.0%% Approval)!" % [roundi(debt), dm, decayed_cnt], "alert")


# Build 335: Wormhole Junction control helpers — any empire holding a Junction receives transit tolls
# and becomes a high-value economic prize for fiscally strained rivals.
static func empire_wormhole_hub_name(state, faction_id: String) -> String:
	if state == null or faction_id == "" or typeof(state.systems) != TYPE_DICTIONARY:
		return ""
	for sid in state.systems.keys():
		var s_d: Dictionary = state.systems[sid]
		if str(s_d.get("owner", "")) == faction_id and bool(s_d.get("wormhole_hub", false)):
			return str(s_d.get("name", sid))
	return ""


static func empire_holds_wormhole_hub(state, faction_id: String) -> bool:
	return empire_wormhole_hub_name(state, faction_id) != ""


static func _empire_raw_econ_score(state, faction_id: String) -> float:
	if state == null or faction_id == "" or typeof(state.systems) != TYPE_DICTIONARY:
		return 0.0
	var total: float = 0.0
	for sid in state.systems.keys():
		var s_d: Dictionary = state.systems[sid]
		if str(s_d.get("owner", "")) == faction_id:
			var e: float = float(s_d.get("econ", 0.0))
			if bool(s_d.get("wormhole_hub", false)):
				e = e * 1.28 + 90.0
			total += e
	return total


# Build 334/335: Universal Fiscal Desperation Curve — applies equally to ANY empire experiencing
# structural deficits, thin reserves, debt, or lacking a Wormhole Junction compared to richer rivals.
static func fiscal_desperation_info(state, faction_id: String) -> Dictionary:
	var fallback := {
		"score": 0.0,
		"label": "Solvent",
		"is_expansionist_driver": false,
		"holds_wormhole_hub": false,
		"wormhole_hub_name": "",
		"structural_pressure": 0.0,
		"dole_pressure": 0.0,
		"debt_pressure": 0.0,
		"runway_pressure": 0.0,
		"summary": "Solvent treasury",
	}
	if state == null or faction_id == "" or not state.empires.has(faction_id):
		return fallback
	var emp: Dictionary = state.empires[faction_id]
	var proj: Dictionary = compute_projection(state, faction_id)
	var debt_cr: float = float(emp.get("debt_cr", 0.0))
	var debt_mo: int = int(emp.get("debt_months", 0))
	var treas: float = float(emp.get("treasury", 0.0))
	var full_net: float = float(proj.get("full_year_net_est", 0.0))
	var runway: float = float(proj.get("runway_months", 999.0))
	var start_yr: int = int(state.start_year) if "start_year" in state else 1905
	var rand_wh: bool = bool(state.randomize_wormholes) if "randomize_wormholes" in state else false
	var hub_name: String = empire_wormhole_hub_name(state, faction_id)
	var holds_hub: bool = (hub_name != "")

	var structural_p: float = 0.0
	if full_net < 0.0:
		structural_p += 12.0
	if treas < 500.0:
		structural_p += 10.0
	elif treas < 900.0 and full_net < 0.0:
		structural_p += 5.0

	if not holds_hub and typeof(state.systems) == TYPE_DICTIONARY:
		var my_econ: float = maxf(1.0, _empire_raw_econ_score(state, faction_id))
		for other_v in state.PLAYABLE_FACTIONS:
			var other_id: String = str(other_v)
			if other_id != faction_id and empire_holds_wormhole_hub(state, other_id):
				if _empire_raw_econ_score(state, other_id) >= my_econ * 1.25:
					structural_p += 8.0
					break

	# Canonical non-randomized historical head-start: Haven's Legislaturalist dole overhead
	if not rand_wh and faction_id == "haven" and start_yr <= 1915 and not holds_hub:
		structural_p += clampf(float(state.day_float) / 22.0, 10.0, 22.0)

	# Universal conquest relief for any empire
	var occ_relief: int = int(emp.get("conquered_systems_count", 0))
	if typeof(state.systems) == TYPE_DICTIONARY:
		var total_conq: int = 0
		for sid in state.systems.keys():
			var s_d: Dictionary = state.systems[sid]
			if str(s_d.get("owner", "")) == faction_id and str(s_d.get("original_owner", faction_id)) != faction_id:
				total_conq += 1
		occ_relief = maxi(occ_relief, total_conq)
	structural_p -= minf(8.0, float(occ_relief) * 4.0)

	# Wormhole Junction prosperity cushion when solvent
	if holds_hub and debt_cr <= 0.01:
		structural_p -= 10.0
	structural_p = clampf(structural_p, 0.0, 42.0)

	var debt_p: float = clampf(float(debt_mo) * 7.5 + (10.0 if debt_cr > 250.0 else 0.0), 0.0, 40.0)
	var runway_p: float = 0.0
	if full_net < 0.0 and runway < 999.0:
		runway_p = clampf((12.0 - runway) * 2.8, 0.0, 30.0)

	var score: float = clampf(structural_p + debt_p + runway_p, 0.0, 100.0)
	var is_exp_driver: bool = (score >= 38.0 and not holds_hub) or score >= 68.0
	var is_canon_dole: bool = (faction_id == "haven" and not rand_wh and not holds_hub)

	var lbl: String = "Solvent"
	if score >= 72.0:
		lbl = "Expansionist Imperative" if is_exp_driver else "Fiscal Crisis"
	elif score >= 50.0:
		lbl = "Dole Crisis" if is_canon_dole else "Fiscal Desperation"
	elif score >= 28.0:
		lbl = "Budget Strain"

	var summary: String = "Solvent Treasury (%s Junction)" % hub_name if holds_hub else "Solvent Treasury"
	if is_canon_dole and score >= 28.0:
		summary = "Legislaturalist Dole & Deficit (%d%%)" % roundi(score)
	elif score >= 50.0:
		summary = "%s — %d Cr Debt (%d%%)" % [lbl, roundi(debt_cr), roundi(score)]
	elif score >= 28.0:
		summary = "Deficit / Debt Strain (%d%%)" % roundi(score)

	return {
		"score": score,
		"label": lbl,
		"is_expansionist_driver": is_exp_driver,
		"holds_wormhole_hub": holds_hub,
		"wormhole_hub_name": hub_name,
		"structural_pressure": structural_p,
		"dole_pressure": structural_p,
		"debt_pressure": debt_p,
		"runway_pressure": runway_p,
		"summary": summary,
	}
