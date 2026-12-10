# Build 109 (Slice 2): Annual Government Budget & Upkeep Ledger.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BudgetLedger
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")

const MAX_HISTORY_YEARS := 20


static func ensure_empire_ledger(emp: Dictionary) -> Array:
	if not emp.has("ledger_history") or typeof(emp["ledger_history"]) != TYPE_ARRAY:
		emp["ledger_history"] = []
	var hist: Array = emp["ledger_history"]
	if hist.size() > MAX_HISTORY_YEARS:
		hist.resize(MAX_HISTORY_YEARS)
	return hist


static func approval_multiplier(approval: float) -> float:
	return clampf(0.60 + (clampf(approval, 0.0, 100.0) / 100.0) * 0.80, 0.55, 1.45)


static func compute_projection(state, faction_id: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {}
	var emp: Dictionary = state.empires[faction_id]
	var appr := clampf(float(emp.get("approval", 60.0)), 5.0, 100.0)
	var appr_mult := approval_multiplier(appr)
	var base_budget := float(emp.get("annual_budget", 1000.0))
	var grant_cr := base_budget * appr_mult
	var monthly_out := BuLogType.projected_monthly_output(state, faction_id)
	var monthly_trade_cr := float(monthly_out["econ_cr"])
	var annual_trade_est := monthly_trade_cr * 12.0
	var hull_info := BuShipsType.annual_hull_upkeep(state, faction_id)
	var hull_upkeep_cr := float(hull_info["total_cr"])
	var payroll := BuPersType.annual_payroll(state, faction_id)
	var bupers_cr := float(payroll["total_cr"])
	var yard_upkeep_cr := float(BuShipsType.annual_yard_upkeep(state, faction_id))
	var depot_upkeep_cr := float(BuLogType.annual_depot_upkeep(state, faction_id))
	var rd_annual_cr := BuResType.annual_rd_cost(emp, faction_id)
	var annual_fixed_expenses := hull_upkeep_cr + bupers_cr + yard_upkeep_cr + depot_upkeep_cr
	var annual_settlement_net := grant_cr - annual_fixed_expenses
	var full_year_net_est := annual_settlement_net + annual_trade_est - rd_annual_cr
	var treas := float(emp.get("treasury", 0.0))
	var runway_months := -1.0 # -1 means self-sustaining / surplus
	if full_year_net_est < -1.0:
		runway_months = maxf(0.0, treas / (absf(full_year_net_est) / 12.0))
	return {
		"faction_id": faction_id,
		"treasury": treas,
		"approval": appr,
		"approval_mult": appr_mult,
		"base_budget": base_budget,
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
		"rd_annual_cr": rd_annual_cr,
		"rd_monthly_cr": rd_annual_cr / 12.0,
		"annual_fixed_expenses": annual_fixed_expenses,
		"annual_settlement_net": annual_settlement_net,
		"full_year_net_est": full_year_net_est,
		"runway_months": runway_months,
	}


static func run_annual_tick(state, year_num: int) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var proj := compute_projection(state, fid)
		var net := float(proj["annual_settlement_net"])
		var new_treas := float(emp.get("treasury", 0.0)) + net
		var deficit := new_treas < 0.0
		var appr_pen := 0.0
		if deficit:
			var shortfall := absf(new_treas)
			var fixed_exp := maxf(1.0, float(proj["annual_fixed_expenses"]))
			var deficit_ratio := clampf(shortfall / fixed_exp, 0.0, 1.0)
			appr_pen = snappedf(lerpf(3.0, 10.0, deficit_ratio), 0.5)
			emp["treasury"] = 0.0
			emp["approval"] = clampf(float(emp.get("approval", 50.0)) - appr_pen, 5.0, 100.0)
		else:
			emp["treasury"] = new_treas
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
			"rd_annual_cr": float(proj["rd_annual_cr"]),
			"annual_settlement_net": net,
			"full_year_net_est": float(proj["full_year_net_est"]),
			"deficit": deficit,
		}
		var hist := ensure_empire_ledger(emp)
		hist.push_front(rec)
		if hist.size() > MAX_HISTORY_YEARS:
			hist.resize(MAX_HISTORY_YEARS)
		if fid == state.player_faction:
			var def_note := " [FISCAL SHORTFALL: -%.1f%% Approval!]" % appr_pen if deficit else ""
			state.add_log("ANNUAL BUDGET (%d PD): Grant %d Cr (Approval %d%%) minus %d Cr upkeep/payroll -> %+d Cr.%s" % [
				year_num, roundi(float(proj["grant_cr"])), roundi(float(proj["approval"])),
				roundi(float(proj["annual_fixed_expenses"])), roundi(net), def_note], "alert" if deficit else "econ")
