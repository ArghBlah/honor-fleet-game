class_name EmpireIdentity
extends RefCounted

## Asymmetric 4-Empire Identity & Doctrine Registry (Build 340).
## Centralizes distinct strategic strengths, trade-offs, and signature levers
## for Manticore, Haven, Andermani, and Silesia across all bureaus.

const IDENTITIES := {
	"manticore": {
		"title": "Coalition Diplomat & Tech-Trade Hub",
		"short_tag": "COALITION DIPLOMAT",
		"envoy_days_mult": 0.75,
		"diplo_approval_bonus": 10.0,
		"polity_cost_mult": 0.75,
		"polity_inf_mult": 1.25,
		"trade_pact_bonus": 0.16,
		"ship_cost_mult": 1.08,
		"casualty_scrutiny_mult": 1.35,
		"oni_cost_mult": 1.0,
		"oni_succ_bonus": 0.0,
		"oni_exec_days_mult": 1.0,
		"conquest_cr_bonus": 0,
		"conquest_approval_bonus": 0.0,
		"conquest_debt_relief": 0,
		"depot_cost_mult": 1.0,
		"depot_upkeep_mult": 1.0,
		"supply_reach_bonus": 0,
		"away_repair_mult": 1.0,
		"wear_mult": 1.0,
		"threat_power_ratio": 1.25,
		"threat_concession_mult": 1.0,
		"threat_rel_penalty": -22,
		"threat_cooldown_days": 120.0,
		"officer_xp_bonus": 0,
		"officer_trait_bonus": 0.0,
		"free_port_transit_bonus": 0.0,
		"charter_cost_mult": 1.0,
		"charter_escort_discount": 0.90,
		"can_hire_privateers": false,
		"privateer_cost": 320,
		"privateer_cooldown_days": 180.0,
		"can_license_tech": false,
		"tech_license_cost": 260,
		"tech_license_rp": 45.0,
		"tech_license_cooldown_days": 180.0,
		"summary_bullets": [
			"Coalition Diplomacy: -25% envoy travel time, +10 pact acceptance, +16% Trade Pact revenue",
			"Minor Polities: -25% courtship cost and +25% influence gain per mission",
			"Tech & Commerce: 1.35x Junction trade, 1.28x R&D output, 1.15x veteran crew quality",
		],
		"tradeoff_line": "Trade-offs: +8% gold-plated hull cost; +35% Parliamentary casualty scrutiny on losses",
	},
	"haven": {
		"title": "Industrial Mass & Covert Escalation",
		"short_tag": "INDUSTRIAL & STATSEC",
		"envoy_days_mult": 1.0,
		"diplo_approval_bonus": 0.0,
		"polity_cost_mult": 1.0,
		"polity_inf_mult": 1.0,
		"trade_pact_bonus": 0.12,
		"ship_cost_mult": 0.88,
		"casualty_scrutiny_mult": 1.0,
		"oni_cost_mult": 0.78,
		"oni_succ_bonus": 0.08,
		"oni_exec_days_mult": 0.82,
		"conquest_cr_bonus": 220,
		"conquest_approval_bonus": 5.0,
		"conquest_debt_relief": 1,
		"depot_cost_mult": 1.0,
		"depot_upkeep_mult": 1.0,
		"supply_reach_bonus": 0,
		"away_repair_mult": 1.0,
		"wear_mult": 1.0,
		"threat_power_ratio": 1.25,
		"threat_concession_mult": 1.0,
		"threat_rel_penalty": -22,
		"threat_cooldown_days": 120.0,
		"officer_xp_bonus": 0,
		"officer_trait_bonus": 0.0,
		"free_port_transit_bonus": 0.0,
		"charter_cost_mult": 1.0,
		"charter_escort_discount": 0.90,
		"can_hire_privateers": false,
		"privateer_cost": 320,
		"privateer_cooldown_days": 180.0,
		"can_license_tech": false,
		"tech_license_cost": 260,
		"tech_license_rp": 45.0,
		"tech_license_cooldown_days": 180.0,
		"summary_bullets": [
			"Standardized Warships: -12% hull Credit & Spares cost plus 1.35x shipyard build speed",
			"StateSec Apparatus: -22% ONI op cost, +8% success chance, -18% execution time",
			"Conquest Dividends: Capturing a star system grants +220 Cr, +5% Approval, and debt relief",
		],
		"tradeoff_line": "Trade-offs: 0.85x trade, 0.80x R&D, +15% upkeep, and restless Legislaturalist politics",
	},
	"andermani": {
		"title": "Precision Logistics & Realpolitik",
		"short_tag": "STAFF LOGISTICS",
		"envoy_days_mult": 1.0,
		"diplo_approval_bonus": 0.0,
		"polity_cost_mult": 1.15,
		"polity_inf_mult": 1.0,
		"trade_pact_bonus": 0.12,
		"ship_cost_mult": 1.0,
		"casualty_scrutiny_mult": 1.0,
		"oni_cost_mult": 1.0,
		"oni_succ_bonus": 0.0,
		"oni_exec_days_mult": 1.0,
		"conquest_cr_bonus": 0,
		"conquest_approval_bonus": 0.0,
		"conquest_debt_relief": 0,
		"depot_cost_mult": 0.75,
		"depot_upkeep_mult": 0.75,
		"supply_reach_bonus": 1,
		"away_repair_mult": 1.30,
		"wear_mult": 0.65,
		"threat_power_ratio": 1.10,
		"threat_concession_mult": 1.35,
		"threat_rel_penalty": -14,
		"threat_cooldown_days": 90.0,
		"officer_xp_bonus": 1,
		"officer_trait_bonus": 0.06,
		"free_port_transit_bonus": 0.0,
		"charter_cost_mult": 1.0,
		"charter_escort_discount": 0.90,
		"can_hire_privateers": false,
		"privateer_cost": 320,
		"privateer_cooldown_days": 180.0,
		"can_license_tech": false,
		"tech_license_cost": 260,
		"tech_license_rp": 45.0,
		"tech_license_cooldown_days": 180.0,
		"summary_bullets": [
			"Imperial Staff Logistics: +15% hyperlane speed, +1 supply hop, -25% depot cost/upkeep, -35% fleet wear, +30% away repairs",
			"Realpolitik Coercion: Lower threat threshold (1.10x), +35% tribute concessions, -14 relation hit, 90d cooldown",
			"Prussian Staff Corps: Officers earn +1 bonus combat XP per battle and +6% trait promotion chance",
		],
		"tradeoff_line": "Trade-offs: No native Wormhole Junction (1.05x trade); +15% minor-polity courtship cost",
	},
	"silesia": {
		"title": "Mercantile Wealth & Shadow Fleet",
		"short_tag": "FREE-PORT MERCANTILE",
		"envoy_days_mult": 1.0,
		"diplo_approval_bonus": 0.0,
		"polity_cost_mult": 1.0,
		"polity_inf_mult": 1.0,
		"trade_pact_bonus": 0.12,
		"ship_cost_mult": 1.0,
		"casualty_scrutiny_mult": 1.0,
		"oni_cost_mult": 1.0,
		"oni_succ_bonus": 0.0,
		"oni_exec_days_mult": 1.0,
		"conquest_cr_bonus": 0,
		"conquest_approval_bonus": 0.0,
		"conquest_debt_relief": 0,
		"depot_cost_mult": 1.0,
		"depot_upkeep_mult": 1.0,
		"supply_reach_bonus": 0,
		"away_repair_mult": 1.0,
		"wear_mult": 1.0,
		"threat_power_ratio": 1.25,
		"threat_concession_mult": 1.0,
		"threat_rel_penalty": -22,
		"threat_cooldown_days": 120.0,
		"officer_xp_bonus": 0,
		"officer_trait_bonus": 0.0,
		"free_port_transit_bonus": 0.15,
		"charter_cost_mult": 0.70,
		"charter_escort_discount": 0.82,
		"can_hire_privateers": true,
		"privateer_cost": 320,
		"privateer_cooldown_days": 180.0,
		"can_license_tech": true,
		"tech_license_cost": 260,
		"tech_license_rp": 45.0,
		"tech_license_cooldown_days": 180.0,
		"summary_bullets": [
			"Free-Port Transit Commerce: 1.20x trade plus +15% econ Cr per system bordering foreign/neutral space",
			"Privateer Charters: -30% Charter cost, -18% escort discount, and instant Hire Privateers (BuShips)",
			"Black-Market Tech Licensing: Purchase +45 RP bursts in BuRes (260 Cr, 180d cooldown)",
		],
		"tradeoff_line": "Trade-offs: Smallest annual budget (1,600 Cr), 0.92x crew quality, heavier pirate exposure",
	},
}


static func get_profile(fid: String) -> Dictionary:
	if IDENTITIES.has(fid):
		return IDENTITIES[fid] as Dictionary
	return IDENTITIES["manticore"] as Dictionary


static func get_float(fid: String, key: String, fallback: float = 1.0) -> float:
	var p: Dictionary = get_profile(fid)
	return float(p.get(key, fallback))


static func get_int(fid: String, key: String, fallback: int = 0) -> int:
	var p: Dictionary = get_profile(fid)
	return int(p.get(key, fallback))


static func get_bool(fid: String, key: String, fallback: bool = false) -> bool:
	var p: Dictionary = get_profile(fid)
	return bool(p.get(key, fallback))


static func get_title(fid: String) -> String:
	var p: Dictionary = get_profile(fid)
	return String(p.get("title", "Star Nation"))


static func get_short_tag(fid: String) -> String:
	var p: Dictionary = get_profile(fid)
	return String(p.get("short_tag", "EMPIRE"))


static func build_tooltip(fid: String) -> String:
	var p: Dictionary = get_profile(fid)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Empire Doctrine: %s" % String(p.get("title", "")))
	lines.append("")
	var bullets_v: Variant = p.get("summary_bullets", [])
	if bullets_v is Array:
		for b_v in bullets_v:
			lines.append("• %s" % String(b_v))
	var tradeoff: String = String(p.get("tradeoff_line", ""))
	if not tradeoff.is_empty():
		lines.append("")
		lines.append(tradeoff)
	return "\n".join(lines)
