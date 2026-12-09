# Build 109 (Slice 2): Bureau of Logistics (BuLog) — World Production Focuses, Depots & Fleet Resupply.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuLogSystem
extends RefCounted

const BuResType = preload("res://scripts/strategic/bures_system.gd")

const FOCUS_ORDER := ["balanced", "munitions", "spares", "commerce", "hull_parts"]
const MAX_DEPOT_LEVEL := 3
const DEPOT_UPGRADE_COSTS := {
	2: {"cr": 280, "spares": 60},
	3: {"cr": 480, "spares": 110},
}
const DEPOT_ANNUAL_UPKEEP_PER_EXTRA_TIER := 35
const EMERGENCY_MISSILES_QTY := 250
const EMERGENCY_MISSILES_CR := 140
const EMERGENCY_SPARES_QTY := 60
const EMERGENCY_SPARES_CR := 160

const FOCUS_DEFS := {
	"balanced": {
		"label": "Balanced",
		"econ_mult": 1.00,
		"msl_mult": 1.00,
		"spares_mult": 1.00,
		"yard_mult": 1.00,
		"desc": "Standard peacetime balance of commerce, munitions, and spares.",
	},
	"munitions": {
		"label": "Munitions",
		"econ_mult": 0.85,
		"msl_mult": 1.40,
		"spares_mult": 0.90,
		"yard_mult": 1.00,
		"desc": "+40% Missiles, -15% Trade, -10% Spares.",
	},
	"spares": {
		"label": "Spares & Refit",
		"econ_mult": 0.85,
		"msl_mult": 0.90,
		"spares_mult": 1.45,
		"yard_mult": 1.05,
		"desc": "+45% Spares, +5% Yard speed, -15% Trade.",
	},
	"commerce": {
		"label": "Commerce",
		"econ_mult": 1.30,
		"msl_mult": 0.80,
		"spares_mult": 0.85,
		"yard_mult": 0.95,
		"desc": "+30% Trade Credits, -20% Missiles, -15% Spares.",
	},
	"hull_parts": {
		"label": "Hull Foundry",
		"econ_mult": 0.80,
		"msl_mult": 0.90,
		"spares_mult": 1.25,
		"yard_mult": 1.20,
		"desc": "+20% Local Shipyard speed, +25% Spares, -20% Trade.",
	},
}


static func init_systems(state) -> void:
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var foc := str(s.get("prod_focus", "balanced"))
		if not FOCUS_DEFS.has(foc):
			foc = "balanced"
		s["prod_focus"] = foc
		s["depot_level"] = clampi(int(s.get("depot_level", 1)), 1, MAX_DEPOT_LEVEL)


static func set_system_focus(state, faction_id: String, sys_id: String, focus_id: String) -> Dictionary:
	if not FOCUS_DEFS.has(focus_id) or not state.systems.has(sys_id):
		return {"ok": false, "msg": "Invalid system or production focus."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "System is not controlled by your empire."}
	if focus_id == "hull_parts" and not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "Hull Foundry requires a Shipyard in %s." % str(s["name"])}
	s["prod_focus"] = focus_id
	var flbl := str((FOCUS_DEFS[focus_id] as Dictionary)["label"])
	return {"ok": true, "msg": "%s switched to %s focus." % [str(s["name"]), flbl]}


static func depot_upgrade_cost(cur_level: int) -> Dictionary:
	var nxt := cur_level + 1
	return DEPOT_UPGRADE_COSTS.get(nxt, {})


static func upgrade_depot(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "You do not control this star system."}
	var cur_lv := clampi(int(s.get("depot_level", 1)), 1, MAX_DEPOT_LEVEL)
	if cur_lv >= MAX_DEPOT_LEVEL:
		return {"ok": false, "msg": "%s Depot is already at maximum Tier %d." % [str(s["name"]), MAX_DEPOT_LEVEL]}
	var cost: Dictionary = depot_upgrade_cost(cur_lv)
	var cr_c := float(cost.get("cr", 280))
	var sp_c := int(cost.get("spares", 60))
	var emp: Dictionary = state.empires[faction_id]
	if float(emp["treasury"]) < cr_c:
		return {"ok": false, "msg": "Need %d Cr to upgrade depot." % roundi(cr_c)}
	if int(emp["spares"]) < sp_c:
		return {"ok": false, "msg": "Need %d Spares to upgrade depot." % sp_c}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	s["depot_level"] = cur_lv + 1
	if faction_id == state.player_faction:
		state.add_log("BuLog: Upgraded %s Naval Depot to Tier %d (+25%% local munitions & spares)." % [str(s["name"]), cur_lv + 1], "econ")
	return {"ok": true, "msg": "%s Depot upgraded to Tier %d." % [str(s["name"]), cur_lv + 1]}


static func emergency_procurement(state, faction_id: String, kind: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	if kind == "missiles":
		if float(emp["treasury"]) < float(EMERGENCY_MISSILES_CR):
			return {"ok": false, "msg": "Need %d Cr for emergency missile contract." % EMERGENCY_MISSILES_CR}
		emp["treasury"] = float(emp["treasury"]) - float(EMERGENCY_MISSILES_CR)
		emp["missiles"] = int(emp["missiles"]) + EMERGENCY_MISSILES_QTY
		if faction_id == state.player_faction:
			state.add_log("BuLog: Emergency procurement delivered +%d missiles (%d Cr)." % [EMERGENCY_MISSILES_QTY, EMERGENCY_MISSILES_CR], "econ")
		return {"ok": true, "msg": "Purchased +%d Missiles for %d Cr." % [EMERGENCY_MISSILES_QTY, EMERGENCY_MISSILES_CR]}
	if kind == "spares":
		if float(emp["treasury"]) < float(EMERGENCY_SPARES_CR):
			return {"ok": false, "msg": "Need %d Cr for emergency spares contract." % EMERGENCY_SPARES_CR}
		emp["treasury"] = float(emp["treasury"]) - float(EMERGENCY_SPARES_CR)
		emp["spares"] = int(emp["spares"]) + EMERGENCY_SPARES_QTY
		if faction_id == state.player_faction:
			state.add_log("BuLog: Emergency procurement delivered +%d spares (%d Cr)." % [EMERGENCY_SPARES_QTY, EMERGENCY_SPARES_CR], "econ")
		return {"ok": true, "msg": "Purchased +%d Spares for %d Cr." % [EMERGENCY_SPARES_QTY, EMERGENCY_SPARES_CR]}
	return {"ok": false, "msg": "Unknown supply type."}


static func resupply_fleet_now(state, faction_id: String, fleet_id: String) -> Dictionary:
	if not state.fleets.has(fleet_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Not your fleet."}
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Cannot rearm while in hyperspace transit."}
	var sys: Dictionary = state.systems.get(str(flt.get("system_id", "")), {})
	if sys.is_empty() or str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Fleet must orbit a friendly star system to rearm."}
	var emp: Dictionary = state.empires[faction_id]
	var total_used := 0
	var ships_rearmed := 0
	for sh in (flt.get("ships", []) as Array):
		var s_dict: Dictionary = sh
		var m_def := maxf(0.0, 100.0 - float(s_dict.get("mag_pct", 100.0)))
		var c_def := maxf(0.0, 100.0 - float(s_dict.get("cm_pct", 100.0)))
		if m_def <= 0.5 and c_def <= 0.5:
			continue
		var need := maxi(10, roundi((m_def + c_def * 0.5) * 0.8))
		var avail := int(emp["missiles"])
		if avail <= 0:
			break
		if avail >= need:
			emp["missiles"] = avail - need
			s_dict["mag_pct"] = 100.0
			s_dict["cm_pct"] = 100.0
			total_used += need
			ships_rearmed += 1
		else:
			var frac := float(avail) / float(need)
			s_dict["mag_pct"] = minf(100.0, float(s_dict.get("mag_pct", 100.0)) + m_def * frac)
			s_dict["cm_pct"] = minf(100.0, float(s_dict.get("cm_pct", 100.0)) + c_def * frac)
			emp["missiles"] = 0
			total_used += avail
			ships_rearmed += 1
			break
	if ships_rearmed == 0:
		return {"ok": false, "msg": "%s magazines are already full (or missile stockpile is empty)." % str(flt["name"])}
	return {"ok": true, "msg": "Rearmed %d ship(s) in %s using %d missiles." % [ships_rearmed, str(flt["name"]), total_used]}


static func system_monthly_output(state, sys: Dictionary, faction_id: String) -> Dictionary:
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var emp: Dictionary = state.empires.get(faction_id, {})
	var foc_id := str(sys.get("prod_focus", "balanced"))
	var f_spec: Dictionary = FOCUS_DEFS.get(foc_id, FOCUS_DEFS["balanced"])
	var depot_lv := clampi(int(sys.get("depot_level", 1)), 1, MAX_DEPOT_LEVEL)
	var depot_mult := 1.0 + 0.25 * float(depot_lv - 1)
	var tech_yield := BuResType.logistics_yield_mult(emp)
	var raid_msl_mo := clampi(int(sys.get("raid_msl_months", 0)), 0, 12)
	var raid_spr_mo := clampi(int(sys.get("raid_spr_months", 0)), 0, 12)
	var raid_msl_mult := 0.50 if raid_msl_mo > 0 else 1.0
	var raid_spr_mult := 0.50 if raid_spr_mo > 0 else 1.0
	var raid_yard_mult := 0.65 if raid_spr_mo > 0 else 1.0
	var econ_cr := float(sys.get("econ", 0)) * float(fdef.get("trade_mult", 1.0)) * 0.25 * float(f_spec["econ_mult"])
	var msl := roundi(float(sys.get("msl_prod", 0)) * float(f_spec["msl_mult"]) * depot_mult * tech_yield * raid_msl_mult)
	var spr := roundi(float(sys.get("spares_prod", 0)) * float(f_spec["spares_mult"]) * depot_mult * tech_yield * raid_spr_mult)
	return {
		"sys_id": str(sys.get("id", "")),
		"name": str(sys.get("name", "")),
		"focus": foc_id,
		"depot_level": depot_lv,
		"econ_cr": econ_cr,
		"missiles": msl,
		"spares": spr,
		"yard_mult": float(f_spec["yard_mult"]) * raid_yard_mult,
		"raid_msl_months": raid_msl_mo,
		"raid_spr_months": raid_spr_mo,
	}


static func projected_monthly_output(state, faction_id: String) -> Dictionary:
	var total_cr := 0.0
	var total_msl := 0
	var total_spr := 0
	var rows: Array = []
	for sid in state.systems.keys():
		var sys: Dictionary = state.systems[sid]
		if str(sys.get("owner", "")) != faction_id:
			continue
		var row := system_monthly_output(state, sys, faction_id)
		total_cr += float(row["econ_cr"])
		total_msl += int(row["missiles"])
		total_spr += int(row["spares"])
		rows.append(row)
	var trade_bonus_mult := 1.0
	var pacts := 0
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != faction_id:
			var dk: String = str(state.diplo_key(faction_id, o_str))
			if str(state.treaties.get(dk, "")) == "trade":
				pacts += 1
	trade_bonus_mult += float(pacts) * 0.12
	var emp: Dictionary = state.empires.get(faction_id, {})
	var pol: Dictionary = emp.get("politics", {})
	if int(pol.get("trade_subsidy_months", 0)) > 0:
		trade_bonus_mult += 0.20
	total_cr *= trade_bonus_mult
	return {
		"econ_cr": total_cr,
		"missiles": total_msl,
		"spares": total_spr,
		"trade_bonus_mult": trade_bonus_mult,
		"by_system": rows,
	}


static func annual_depot_upkeep(state, faction_id: String) -> int:
	var total := 0
	for sid in state.systems.keys():
		var sys: Dictionary = state.systems[sid]
		if str(sys.get("owner", "")) == faction_id:
			var lv := clampi(int(sys.get("depot_level", 1)), 1, MAX_DEPOT_LEVEL)
			total += maxi(0, lv - 1) * DEPOT_ANNUAL_UPKEEP_PER_EXTRA_TIER
	return total
