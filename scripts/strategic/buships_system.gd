# Build 109 (Slice 2): Bureau of Ships (BuShips) — Shipyards, Slipway Expansion, Build Queues & Drydock.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuShipsSystem
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const FactionVoiceType = preload("res://scripts/strategic/faction_voice.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")

const MAX_SLIPS_PER_YARD := 6
const UPGRADE_TIER2_CR := 650
const UPGRADE_TIER2_SPARES := 160
const YARD_BASE_ANNUAL_UPKEEP := 85
const YARD_SLIP_ANNUAL_UPKEEP := 35
const YARD_TIER2_ANNUAL_BONUS := 45

# Build 282: Private Yard Charters (surge capacity vs. permanent industrial investment)
const PRIVATE_CHARTER_CR := 480
const PRIVATE_CHARTER_DAYS := 360.0
const PRIVATE_CHARTER_RENEW_WINDOW := 60.0
const PRIVATE_CHARTER_SPEED_MULT := 1.20
const PRIVATE_CHARTER_ESCORT_DISCOUNT := 0.90
const PRIVATE_CHARTER_NAMES := {
	"manticore": "Hauptman Cartel Yards",
	"haven": "State Commercial Consortium",
	"andermani": "Imperial Guild Yards",
	"silesia": "Free-Trader Shipwrights",
}

const CAMPAIGN_SCALE_BUILD_MULT := {
	"quick": 0.55,
	"standard": 0.75,
	"grand": 1.00,
}

const DIFFICULTY_AI_BUILD_SPEED := {
	"ensign": 0.90,
	"commodore": 1.00,
	"admiral": 1.15,
}

# Catalog derived from data/ships.tsv & data/class_mass.tsv for all playable/pirate warship classes.
# Build 237: Era I-III hull progression gates + canonical Roland DD(P) & Medusa SD(P) pod-layers.
const SHIP_CATALOG := {
	"falcon": {"role": "DD", "tons": 70500, "cost_cr": 280, "cost_spares": 56, "crew_req": 45, "build_days": 295.0, "upkeep_cr": 42, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"bastogne": {"role": "DD", "tons": 88500, "cost_cr": 270, "cost_spares": 56, "crew_req": 45, "build_days": 290.0, "upkeep_cr": 41, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"dolch": {"role": "DD", "tons": 92750, "cost_cr": 300, "cost_spares": 60, "crew_req": 48, "build_days": 305.0, "upkeep_cr": 44, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"gryf": {"role": "FG", "tons": 53500, "cost_cr": 240, "cost_spares": 48, "crew_req": 38, "build_days": 255.0, "upkeep_cr": 36, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"cheslav": {"role": "DD", "tons": 95750, "cost_cr": 280, "cost_spares": 58, "crew_req": 46, "build_days": 295.0, "upkeep_cr": 42, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"liberator": {"role": "Q-Ship", "label": "Liberator Q-Ship", "tons": 96750, "cost_cr": 330, "cost_spares": 68, "crew_req": 55, "build_days": 330.0, "upkeep_cr": 45, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"courageous": {"role": "CL", "tons": 88250, "cost_cr": 420, "cost_spares": 86, "crew_req": 75, "build_days": 430.0, "upkeep_cr": 57, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"brilliance": {"role": "CL", "tons": 120000, "cost_cr": 410, "cost_spares": 88, "crew_req": 78, "build_days": 430.0, "upkeep_cr": 57, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"nachtschatten": {"role": "CL", "tons": 135750, "cost_cr": 450, "cost_spares": 94, "crew_req": 82, "build_days": 450.0, "upkeep_cr": 62, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"wroclaw": {"role": "CL", "tons": 140250, "cost_cr": 430, "cost_spares": 90, "crew_req": 80, "build_days": 435.0, "upkeep_cr": 59, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"apollo": {"role": "CL", "label": "Apollo CL (Legacy)", "tons": 126000, "cost_cr": 495, "cost_spares": 102, "crew_req": 88, "build_days": 470.0, "upkeep_cr": 66, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"conqueror": {"role": "Heavy CL", "label": "Conqueror Heavy CL", "tons": 145000, "cost_cr": 510, "cost_spares": 108, "crew_req": 92, "build_days": 480.0, "upkeep_cr": 69, "min_yard_tier": 2, "slip_weight": 1, "era_tier": 2, "unlock_gate": "era2_bc"},
	"crusader": {"role": "CA", "tons": 246500, "cost_cr": 675, "cost_spares": 138, "crew_req": 125, "build_days": 600.0, "upkeep_cr": 87, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"prince_consort": {"role": "CA", "tons": 246500, "cost_cr": 710, "cost_spares": 145, "crew_req": 130, "build_days": 625.0, "upkeep_cr": 90, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"telmach": {"role": "CA", "tons": 225750, "cost_cr": 650, "cost_spares": 135, "crew_req": 120, "build_days": 585.0, "upkeep_cr": 83, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"emden": {"role": "CA", "tons": 284750, "cost_cr": 740, "cost_spares": 152, "crew_req": 135, "build_days": 645.0, "upkeep_cr": 93, "min_yard_tier": 1, "slip_weight": 1, "era_tier": 1, "unlock_gate": ""},
	"star_knight": {"role": "BC", "tons": 305250, "cost_cr": 880, "cost_spares": 185, "crew_req": 155, "build_days": 715.0, "upkeep_cr": 108, "min_yard_tier": 2, "slip_weight": 1, "era_tier": 2, "unlock_gate": "era2_bc"},
	"sword": {"role": "BC", "tons": 286250, "cost_cr": 815, "cost_spares": 168, "crew_req": 145, "build_days": 680.0, "upkeep_cr": 102, "min_yard_tier": 2, "slip_weight": 1, "era_tier": 2, "unlock_gate": "era2_bc"},
	"jarmon": {"role": "BC", "tons": 268250, "cost_cr": 780, "cost_spares": 160, "crew_req": 140, "build_days": 660.0, "upkeep_cr": 98, "min_yard_tier": 2, "slip_weight": 1, "era_tier": 2, "unlock_gate": "era2_bc"},
	"mars_b": {"role": "BB", "tons": 477250, "cost_cr": 1200, "cost_spares": 250, "crew_req": 210, "build_days": 880.0, "upkeep_cr": 138, "min_yard_tier": 2, "slip_weight": 2, "era_tier": 2, "unlock_gate": "era2_bb"},
	"silesia": {"role": "BB", "tons": 613750, "cost_cr": 1240, "cost_spares": 260, "crew_req": 215, "build_days": 910.0, "upkeep_cr": 143, "min_yard_tier": 2, "slip_weight": 2, "era_tier": 2, "unlock_gate": "era2_bb"},
	"reliant": {"role": "BB", "tons": 881250, "cost_cr": 1400, "cost_spares": 290, "crew_req": 235, "build_days": 980.0, "upkeep_cr": 158, "min_yard_tier": 2, "slip_weight": 2, "era_tier": 2, "unlock_gate": "era2_bb"},
	"mendelssohn": {"role": "BB", "tons": 896250, "cost_cr": 1360, "cost_spares": 285, "crew_req": 230, "build_days": 960.0, "upkeep_cr": 153, "min_yard_tier": 2, "slip_weight": 2, "era_tier": 2, "unlock_gate": "era2_bb"},
	"astra": {"role": "SD", "label": "Astra SD (Heavy Auxiliary)", "tons": 7579500, "cost_cr": 2100, "cost_spares": 460, "crew_req": 380, "build_days": 1200.0, "upkeep_cr": 218, "min_yard_tier": 2, "slip_weight": 2, "era_tier": 2, "unlock_gate": "era2_bb"},
	"roland_ddp": {"role": "DD(P)", "label": "Roland DD(P)", "tons": 115000, "cost_cr": 395, "cost_spares": 82, "crew_req": 58, "build_days": 360.0, "upkeep_cr": 54, "min_yard_tier": 1, "slip_weight": 1, "pod_layer": true, "era_tier": 3, "unlock_gate": "pod"},
	"medusa_sdp": {"role": "SD(P)", "label": "Medusa SD(P)", "tons": 8200000, "cost_cr": 2350, "cost_spares": 520, "crew_req": 360, "build_days": 1280.0, "upkeep_cr": 240, "min_yard_tier": 2, "slip_weight": 2, "pod_layer": true, "era_tier": 3, "unlock_gate": "pod"},
	"wayfarer_q": {"role": "AMC", "label": "Wayfarer Q-Ship", "tons": 320000, "cost_cr": 340, "cost_spares": 80, "crew_req": 90, "build_days": 190.0, "upkeep_cr": 26, "min_yard_tier": 1, "slip_weight": 1, "q_ship": true, "clac_carrier": true, "lac_bays_max": 2, "lac_launch_rate": 2, "default_lac_wing": ["basic_lac", "basic_lac"], "era_tier": 1, "unlock_gate": ""},
	"basic_lac": {"role": "LAC", "label": "Patrol LAC Sqn (6x)", "tons": 18000, "cost_cr": 90, "cost_spares": 18, "crew_req": 12, "build_days": 75.0, "upkeep_cr": 12, "min_yard_tier": 1, "slip_weight": 1, "is_lac_squadron": true, "era_tier": 1, "unlock_gate": ""},
	"shrike_lac": {"role": "LAC", "label": "Shrike Assault LAC Sqn", "tons": 22000, "cost_cr": 125, "cost_spares": 26, "crew_req": 16, "build_days": 96.0, "upkeep_cr": 18, "min_yard_tier": 1, "slip_weight": 1, "is_lac_squadron": true, "requires_clac": true, "era_tier": 3, "unlock_gate": "clac"},
	"ferret_lac": {"role": "LAC", "label": "Ferret Missile LAC Sqn", "tons": 22500, "cost_cr": 130, "cost_spares": 28, "crew_req": 16, "build_days": 100.0, "upkeep_cr": 18, "min_yard_tier": 1, "slip_weight": 1, "is_lac_squadron": true, "requires_clac": true, "era_tier": 3, "unlock_gate": "clac"},
	"katana_lac": {"role": "LAC", "label": "Katana Escort LAC Sqn", "tons": 21500, "cost_cr": 120, "cost_spares": 26, "crew_req": 16, "build_days": 92.0, "upkeep_cr": 17, "min_yard_tier": 1, "slip_weight": 1, "is_lac_squadron": true, "requires_clac": true, "era_tier": 3, "unlock_gate": "clac"},
	"pathfinder": {"role": "SC", "label": "Pathfinder Manned Scout", "tons": 42000, "cost_cr": 215, "cost_spares": 42, "crew_req": 28, "build_days": 195.0, "upkeep_cr": 30, "min_yard_tier": 1, "slip_weight": 1, "is_manned_scout": true, "era_tier": 1, "unlock_gate": ""},
	"daedalus": {"role": "AUX", "label": "Daedalus Tender (Eng)", "tons": 1900000, "cost_cr": 360, "cost_spares": 85, "crew_req": 72, "build_days": 220.0, "upkeep_cr": 34, "min_yard_tier": 1, "slip_weight": 1, "engineering": true, "era_tier": 1, "unlock_gate": ""},
	"vauban_minelayer": {"role": "AUX", "label": "Vauban Minelayer (Eng)", "tons": 1920000, "cost_cr": 370, "cost_spares": 88, "crew_req": 74, "build_days": 225.0, "upkeep_cr": 35, "min_yard_tier": 1, "slip_weight": 1, "engineering": true, "era_tier": 1, "unlock_gate": ""},
	"vulcan_tender": {"role": "AUX", "label": "Vulcan Tender (Eng)", "tons": 1910000, "cost_cr": 365, "cost_spares": 86, "crew_req": 73, "build_days": 222.0, "upkeep_cr": 34, "min_yard_tier": 1, "slip_weight": 1, "engineering": true, "era_tier": 1, "unlock_gate": ""},
	"korsarz_minelayer": {"role": "AUX", "label": "Korsarz Minelayer (Eng)", "tons": 1820000, "cost_cr": 345, "cost_spares": 80, "crew_req": 68, "build_days": 212.0, "upkeep_cr": 32, "min_yard_tier": 1, "slip_weight": 1, "engineering": true, "era_tier": 1, "unlock_gate": ""},
	"minotaur_clac": {"role": "CLAC", "label": "Minotaur CLAC", "tons": 7800000, "cost_cr": 1800, "cost_spares": 390, "crew_req": 310, "build_days": 1120.0, "upkeep_cr": 192, "min_yard_tier": 2, "slip_weight": 2, "clac_carrier": true, "lac_bays_max": 6, "lac_launch_rate": 3, "requires_clac": true, "era_tier": 3, "unlock_gate": "clac"},
}


static func effective_build_days(state, base_days: float) -> float:
	var scale_k := str(state.campaign_scale) if state != null else "standard"
	var mult := float(CAMPAIGN_SCALE_BUILD_MULT.get(scale_k, 0.75))
	return maxf(15.0, base_days * mult)


static func class_spec(class_id: String) -> Dictionary:
	return SHIP_CATALOG.get(class_id, {
		"role": "CL", "tons": 120000, "cost_cr": 460, "cost_spares": 95,
		"crew_req": 80, "build_days": 425.0, "upkeep_cr": 63, "min_yard_tier": 1, "slip_weight": 1,
		"era_tier": 1, "unlock_gate": "",
	})


static func class_spec_for_state(state, class_id: String, faction_id: String = "") -> Dictionary:
	if state != null and state.custom_designs.has(class_id):
		var cd: Dictionary = state.custom_designs[class_id]
		var fid := faction_id if faction_id != "" else str(cd.get("faction", state.player_faction))
		var emp: Dictionary = state.empires.get(fid, {})
		return ShipDesignerType.evaluate_design(cd, emp)
	return class_spec(class_id)


static func is_tech_refit_facility(sys: Dictionary, faction_id: String) -> bool:
	return str(sys.get("owner", "")) == faction_id and (bool(sys.get("shipyard", false)) or int(sys.get("depot_level", 0)) > 0)


static func init_shipyards(state) -> void:
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if not bool(s.get("shipyard", false)):
			if int(s.get("depot_level", 0)) > 0:
				if not s.has("refit_queue") or typeof(s["refit_queue"]) != TYPE_ARRAY:
					s["refit_queue"] = []
				else:
					var clean_dq: Array = []
					for d_item in (s["refit_queue"] as Array):
						if typeof(d_item) != TYPE_DICTIONARY:
							continue
						var dj: Dictionary = d_item
						dj["cost_cr"] = maxf(0.0, float(dj.get("cost_cr", 0.0)))
						dj["cost_spares"] = maxi(0, int(dj.get("cost_spares", 0)))
						dj["days_done"] = maxf(0.0, float(dj.get("days_done", 0.0)))
						dj["days_total"] = maxf(1.0, float(dj.get("days_total", 12.0)))
						clean_dq.append(dj)
					s["refit_queue"] = clean_dq
				if not s.has("next_job_id"):
					s["next_job_id"] = 1
			continue
		if not s.has("yard_tier"):
			# Secondary yards start Tier 1 (Cruiser Yard); major capital yards start Tier 2 (Capital Yard)
			s["yard_tier"] = 1 if str(sid) == "potsdam" else 2
		else:
			s["yard_tier"] = clampi(int(s["yard_tier"]), 1, 2)
		if not s.has("build_slips"):
			var base_slips := 4 if str(sid) == "haven" else (3 if int(s["yard_tier"]) >= 2 else 2)
			s["build_slips"] = base_slips
		else:
			s["build_slips"] = clampi(int(s["build_slips"]), 1, MAX_SLIPS_PER_YARD)
		if not s.has("build_queue") or typeof(s["build_queue"]) != TYPE_ARRAY:
			s["build_queue"] = []
		else:
			var clean_bq: Array = []
			for b_item in (s["build_queue"] as Array):
				if typeof(b_item) != TYPE_DICTIONARY:
					continue
				var bj: Dictionary = b_item
				bj["cost_cr"] = maxf(0.0, float(bj.get("cost_cr", 0.0)))
				bj["cost_spares"] = maxi(0, int(bj.get("cost_spares", 0)))
				bj["crew_req"] = maxi(0, int(bj.get("crew_req", 0)))
				bj["days_done"] = maxf(0.0, float(bj.get("days_done", 0.0)))
				bj["days_total"] = maxf(1.0, float(bj.get("days_total", 90.0)))
				bj["slip_weight"] = clampi(int(bj.get("slip_weight", 1)), 1, 2)
				clean_bq.append(bj)
			s["build_queue"] = clean_bq
		if not s.has("refit_queue") or typeof(s["refit_queue"]) != TYPE_ARRAY:
			s["refit_queue"] = []
		else:
			var clean_rq: Array = []
			for r_item in (s["refit_queue"] as Array):
				if typeof(r_item) != TYPE_DICTIONARY:
					continue
				var rj: Dictionary = r_item
				rj["cost_cr"] = maxf(0.0, float(rj.get("cost_cr", 0.0)))
				rj["cost_spares"] = maxi(0, int(rj.get("cost_spares", 0)))
				rj["days_done"] = maxf(0.0, float(rj.get("days_done", 0.0)))
				rj["days_total"] = maxf(1.0, float(rj.get("days_total", 45.0)))
				clean_rq.append(rj)
			s["refit_queue"] = clean_rq
		if not s.has("repair_priority_uids") or typeof(s["repair_priority_uids"]) != TYPE_ARRAY:
			s["repair_priority_uids"] = []
		if not s.has("next_job_id"):
			s["next_job_id"] = 1
		s["charter_days_left"] = maxf(0.0, float(s.get("charter_days_left", 0.0)))


static func expand_slip_cost(current_slips: int) -> Dictionary:
	return {
		"cr": 320 + current_slips * 90,
		"spares": 75 + current_slips * 20,
	}


static func expand_shipyard_slips(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id or not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "No friendly shipyard in this system."}
	var cur := clampi(int(s.get("build_slips", 2)), 1, MAX_SLIPS_PER_YARD)
	if cur >= MAX_SLIPS_PER_YARD:
		return {"ok": false, "msg": "%s is already at maximum capacity (%d slipways)." % [str(s["yard_name"]), MAX_SLIPS_PER_YARD]}
	var cost := expand_slip_cost(cur)
	var cr_c := float(cost["cr"])
	var sp_c := int(cost["spares"])
	var emp: Dictionary = state.empires[faction_id]
	if float(emp["treasury"]) < cr_c:
		return {"ok": false, "msg": "Need %d Cr to construct an additional slipway." % roundi(cr_c)}
	if int(emp["spares"]) < sp_c:
		return {"ok": false, "msg": "Need %d Spares to construct an additional slipway." % sp_c}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	s["build_slips"] = cur + 1
	if faction_id == state.player_faction:
		state.add_log("BuShips: Expanded %s to %d concurrent construction slipways!" % [str(s["yard_name"]), cur + 1], "econ")
	return {"ok": true, "msg": "%s expanded to %d slipways." % [str(s["yard_name"]), cur + 1]}


static func upgrade_shipyard_tier(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id or not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "No friendly shipyard in this system."}
	var cur_t := clampi(int(s.get("yard_tier", 1)), 1, 2)
	if cur_t >= 2:
		return {"ok": false, "msg": "%s is already a Tier 2 Capital Shipyard." % str(s["yard_name"])}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp["treasury"]) < float(UPGRADE_TIER2_CR):
		return {"ok": false, "msg": "Need %d Cr to upgrade to a Capital Yard." % UPGRADE_TIER2_CR}
	if int(emp["spares"]) < UPGRADE_TIER2_SPARES:
		return {"ok": false, "msg": "Need %d Spares to upgrade to a Capital Yard." % UPGRADE_TIER2_SPARES}
	emp["treasury"] = float(emp["treasury"]) - float(UPGRADE_TIER2_CR)
	emp["spares"] = int(emp["spares"]) - UPGRADE_TIER2_SPARES
	s["yard_tier"] = 2
	s["build_slips"] = mini(MAX_SLIPS_PER_YARD, int(s.get("build_slips", 2)) + 1)
	if faction_id == state.player_faction:
		state.add_log("BuShips: %s upgraded to Tier 2 Capital Yard (+1 slipway, unlocks Wallers/BC/BB/SD)!" % str(s["yard_name"]), "econ")
	return {"ok": true, "msg": "%s upgraded to Tier 2 Capital Yard." % str(s["yard_name"])}


static func private_charter_name(faction_id: String) -> String:
	return str(PRIVATE_CHARTER_NAMES.get(faction_id, "Commercial Shipyards"))


static func is_charter_active(sys: Dictionary) -> bool:
	return float(sys.get("charter_days_left", 0.0)) > 0.01


static func effective_slip_capacity(sys: Dictionary) -> int:
	return clampi(int(sys.get("build_slips", 2)), 1, MAX_SLIPS_PER_YARD) + (1 if is_charter_active(sys) else 0)


static func private_charter_cost(faction_id: String) -> int:
	return roundi(float(PRIVATE_CHARTER_CR) * EmpireIdentityType.get_float(faction_id, "charter_cost_mult", 1.0))


static func private_charter_escort_discount(faction_id: String) -> float:
	return EmpireIdentityType.get_float(faction_id, "charter_escort_discount", PRIVATE_CHARTER_ESCORT_DISCOUNT)


static func ship_credit_cost_at_yard(state, sys: Dictionary, class_id: String, faction_id: String = "") -> float:
	var spec: Dictionary = class_spec_for_state(state, class_id, faction_id)
	var eff_fac: String = faction_id if faction_id != "" else str(sys.get("owner", ""))
	var base_cr: float = float(roundi(float(spec.get("cost_cr", 200.0)) * EmpireIdentityType.get_float(eff_fac, "ship_cost_mult", 1.0)))
	if is_charter_active(sys) and int(spec.get("era_tier", 1)) <= 2 and int(spec.get("slip_weight", 1)) <= 1:
		return float(roundi(base_cr * private_charter_escort_discount(eff_fac)))
	return base_cr


static func charter_private_yard(state, faction_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id or not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "No friendly shipyard in this system."}
	var rem: float = float(s.get("charter_days_left", 0.0))
	if rem > PRIVATE_CHARTER_RENEW_WINDOW:
		return {"ok": false, "msg": "Private charter at %s still has %dd left (renewable at <=%dd)." % [str(s.get("yard_name", s.get("name", "Shipyard"))), ceili(rem), int(PRIVATE_CHARTER_RENEW_WINDOW)]}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("debt_cr", 0.0)) > 0.01 and int(emp.get("debt_months", 0)) >= 4:
		return {"ok": false, "msg": "Emergency Austerity active: Parliament has frozen new yard charters until debt is cleared!"}
	var c_cost: int = private_charter_cost(faction_id)
	if float(emp.get("treasury", 0.0)) < float(c_cost):
		return {"ok": false, "msg": "Need %d Cr to charter %s." % [c_cost, private_charter_name(faction_id)]}
	emp["treasury"] = float(emp["treasury"]) - float(c_cost)
	s["charter_days_left"] = PRIVATE_CHARTER_DAYS
	var cname: String = private_charter_name(faction_id)
	var yname: String = str(s.get("yard_name", s.get("name", "Shipyard")))
	var disc_pct: int = roundi((1.0 - private_charter_escort_discount(faction_id)) * 100.0)
	if faction_id == str(state.player_faction):
		state.add_log("BuShips CHARTER: %s contracted at %s for 1 yr (%d Cr · +1 slipway, +20%% build/repair speed, -%d%% escort/cruiser Cr)." % [cname, yname, c_cost, disc_pct], "econ")
	return {"ok": true, "msg": "%s chartered at %s (360d)." % [cname, yname]}


static func yard_speed_mult(state, sys: Dictionary, faction_id: String) -> float:
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var emp: Dictionary = state.empires.get(faction_id, {})
	var fsl_y: float = float(state.fsl_yard_mult(faction_id)) if state != null else 1.0
	var diff_mult: float = 1.0
	if state != null and faction_id != str(state.player_faction):
		diff_mult = float(DIFFICULTY_AI_BUILD_SPEED.get(str(state.difficulty), 1.0))
	var charter_m: float = PRIVATE_CHARTER_SPEED_MULT if is_charter_active(sys) else 1.0
	return float(fdef.get("yard_mult", 1.0)) * BuLogType.system_yard_mult(sys) * BuResType.yard_speed_mult(emp) * fsl_y * diff_mult * charter_m


static func queue_ship(state, faction_id: String, sys_id: String, class_id: String, target_fleet_id: String = "") -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id or not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "Selected system does not have a friendly shipyard."}
	var is_known := SHIP_CATALOG.has(class_id)
	var is_custom := bool(state.custom_designs.has(class_id))
	if not is_known and not is_custom:
		return {"ok": false, "msg": "Unknown warship class '%s'." % class_id}
	var spec := class_spec_for_state(state, class_id, faction_id)
	if is_custom and not bool(spec.get("valid", false)):
		return {"ok": false, "msg": str(spec.get("error", "Invalid custom warship design."))}
	var emp: Dictionary = state.empires[faction_id]
	var u_stat: Dictionary = BuResType.hull_unlock_status(emp, spec)
	if not bool(u_stat.get("unlocked", true)):
		return {"ok": false, "msg": "%s: %s" % [state.class_label_for(class_id), str(u_stat.get("reason", "Requires additional BuRes research."))]}
	var yard_t := clampi(int(s.get("yard_tier", 1)), 1, 2)
	if yard_t < int(spec["min_yard_tier"]):
		return {"ok": false, "msg": "%s requires a Tier %d Capital Shipyard." % [state.class_label_for(class_id), int(spec["min_yard_tier"])]}
	if float(emp.get("debt_cr", 0.0)) > 0.01 and int(emp.get("debt_months", 0)) >= 4:
		return {"ok": false, "msg": "Emergency Austerity active (Imperial Debt): %s has frozen new ship construction until debt is cleared!" % FactionVoiceType.token(faction_id, "gov_body", "Government")}
	var bp := BuPersType.ensure_empire_bupers(state, faction_id)
	var cr_c := ship_credit_cost_at_yard(state, s, class_id, faction_id)
	var sp_c := int(spec["cost_spares"])
	var crew_c := int(spec["crew_req"])
	if float(emp["treasury"]) < cr_c:
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr needed)." % roundi(cr_c)}
	if int(emp["spares"]) < sp_c:
		return {"ok": false, "msg": "Insufficient Spares (%d needed)." % sp_c}
	if int(bp["crew_pool"]) < crew_c:
		return {"ok": false, "msg": "Insufficient %s Crew Pool (%d ratings needed)." % [FactionVoiceType.token(faction_id, "bureau_pers", "Personnel"), crew_c]}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	bp["crew_pool"] = int(bp["crew_pool"]) - crew_c
	var jn := int(s.get("next_job_id", 1))
	s["next_job_id"] = jn + 1
	var job_id := "job_%s_%d" % [sys_id, jn]
	var job := {
		"id": job_id,
		"class_id": class_id,
		"target_fleet_id": target_fleet_id,
		"days_total": effective_build_days(state, float(spec["build_days"])),
		"days_done": 0.0,
		"cost_cr": cr_c,
		"cost_spares": sp_c,
		"crew_req": crew_c,
		"slip_weight": int(spec["slip_weight"]),
	}
	var q: Array = s.get("build_queue", [])
	q.append(job)
	s["build_queue"] = q
	if faction_id == state.player_faction:
		state.add_log("BuShips: Laid keel for %s at %s (%d Cr, %d spares, %d ratings)." % [
			state.class_label_for(class_id), str(s["yard_name"]), roundi(cr_c), sp_c, crew_c], "econ")
	return {"ok": true, "job": job, "msg": "Queued %s at %s." % [state.class_label_for(class_id), str(s["yard_name"])]}


static func cancel_build(state, faction_id: String, sys_id: String, job_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Not your shipyard."}
	var q: Array = s.get("build_queue", [])
	var idx := -1
	for i in range(q.size()):
		if str((q[i] as Dictionary).get("id", "")) == job_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "msg": "Build order not found."}
	var job: Dictionary = q[idx]
	q.remove_at(idx)
	var refund_rate := 1.0 if float(job.get("days_done", 0.0)) <= 0.01 else 0.75
	var emp: Dictionary = state.empires[faction_id]
	var bp := BuPersType.ensure_empire_bupers(state, faction_id)
	var ref_cr := float(job.get("cost_cr", 0.0)) * refund_rate
	var ref_sp := roundi(float(job.get("cost_spares", 0)) * refund_rate)
	var ref_crew := int(job.get("crew_req", 0))
	emp["treasury"] = float(emp["treasury"]) + ref_cr
	emp["spares"] = int(emp["spares"]) + ref_sp
	bp["crew_pool"] = int(bp["crew_pool"]) + ref_crew
	return {"ok": true, "msg": "Cancelled %s (+%d Cr, +%d spares, +%d crew refunded)." % [
		state.class_label_for(str(job["class_id"])), roundi(ref_cr), ref_sp, ref_crew]}


# Build 262: Concurrent drydock refit bays (Tier 1 Cruiser Yard = 1 bay; Tier 2 Capital Yard = 2 bays).
static func refit_bays_max(sys: Dictionary) -> int:
	return 2 if int(sys.get("yard_tier", 1)) >= 2 else 1


static func _book_class_refit_check(state, faction_id: String, sys: Dictionary, ship: Dictionary, target_class_id: String) -> Dictionary:
	if not SHIP_CATALOG.has(target_class_id):
		return {"ok": false, "msg": "Target refit class not found."}
	var cur_cid: String = str(ship.get("class_id", ""))
	if cur_cid == target_class_id:
		return {"ok": false, "msg": "Ship is already configured to this class."}
	if bool(ship.get("refitting", false)):
		return {"ok": false, "msg": "Ship is already undergoing drydock refit."}
	if bool(ship.get("prize", false)) or bool(ship.get("mothballed", false)):
		return {"ok": false, "msg": "Prize and mothballed hulls must be commissioned/reactivated before refit."}
	var cur_frame: String = ShipDesignerType.hull_frame_of(cur_cid, state.custom_designs)
	var tgt_frame: String = ShipDesignerType.hull_frame_of(target_class_id, state.custom_designs)
	if cur_frame != tgt_frame:
		return {"ok": false, "msg": "Hull frame mismatch: a %s cannot be refitted into a %s." % [cur_frame.to_upper(), tgt_frame.to_upper()]}
	var cur_arch: String = ShipDesignerType.architecture_of(cur_cid, state.custom_designs)
	var tgt_arch: String = ShipDesignerType.architecture_of(target_class_id, state.custom_designs)
	if cur_arch != tgt_arch:
		return {"ok": false, "msg": "Architectural incompatibility: %s hulls cannot be refitted into %s warships." % [cur_arch, tgt_arch]}
	var emp: Dictionary = state.empires.get(faction_id, {}) as Dictionary
	var tgt_spec: Dictionary = class_spec(target_class_id)
	if bool(tgt_spec.get("engineering", false)) or bool(tgt_spec.get("q_ship", false)) or bool(tgt_spec.get("is_manned_scout", false)):
		return {"ok": false, "msg": "Special auxiliary hulls cannot be produced via standard warship refit."}
	var u_stat: Dictionary = BuResType.hull_unlock_status(emp, tgt_spec)
	if not bool(u_stat.get("unlocked", true)):
		return {"ok": false, "msg": str(u_stat.get("reason", "Requires additional BuRes research."))}
	var yard_t: int = clampi(int(sys.get("yard_tier", 1)), 1, 2)
	if yard_t < int(tgt_spec.get("min_yard_tier", 1)):
		return {"ok": false, "msg": "Requires a Tier %d Capital Shipyard." % int(tgt_spec.get("min_yard_tier", 2))}
	var cur_spec: Dictionary = class_spec_for_state(state, cur_cid, faction_id)
	if bool(cur_spec.get("engineering", false)) or bool(cur_spec.get("q_ship", false)) or bool(cur_spec.get("is_manned_scout", false)):
		return {"ok": false, "msg": "Auxiliary hulls cannot be refitted into line warships."}
	var cur_era: int = int(cur_spec.get("era_tier", 1))
	var tgt_era: int = int(tgt_spec.get("era_tier", 1))
	if tgt_era < cur_era or (tgt_era == cur_era and float(tgt_spec.get("cost_cr", 0.0)) <= float(cur_spec.get("cost_cr", 0.0))):
		return {"ok": false, "msg": "Target class is not an upgrade over current hull."}
	return {
		"ok": true,
		"cost_cr": maxi(35, roundi(float(tgt_spec.get("cost_cr", 300.0)) * ShipDesignerType.REFIT_COST_FRAC)),
		"cost_spares": maxi(12, roundi(float(tgt_spec.get("cost_spares", 60)) * ShipDesignerType.REFIT_COST_FRAC)),
		"refit_days": maxf(30.0, effective_build_days(state, float(tgt_spec.get("build_days", 300.0))) * ShipDesignerType.REFIT_DAYS_FRAC),
		"msg": "Compatible %s class upgrade." % tgt_frame.to_upper(),
	}


static func compatible_refit_targets(state, faction_id: String, sys_id: String, ship: Dictionary) -> Array:
	var out: Array = []
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return out
	var sys: Dictionary = state.systems[sys_id] as Dictionary
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return out
	if bool(ship.get("refitting", false)) or bool(ship.get("prize", false)) or bool(ship.get("mothballed", false)):
		return out
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	var yard_t: int = clampi(int(sys.get("yard_tier", 1)), 1, 2)
	# 1. Compatible player/faction custom designs first
	for did_raw in state.custom_designs.keys():
		var did: String = str(did_raw)
		var cd: Dictionary = state.custom_designs[did] as Dictionary
		if str(cd.get("faction", "")) != faction_id:
			continue
		var chk: Dictionary = ShipDesignerType.can_refit_ship(ship, cd, state.custom_designs, emp)
		if not bool(chk.get("ok", false)):
			continue
		var ev: Dictionary = ShipDesignerType.evaluate_design(cd, emp)
		if yard_t < int(ev.get("min_yard_tier", 1)):
			continue
		out.append({
			"target_class": did,
			"label": state.class_label_for(did),
			"is_custom": true,
			"cost_cr": int(chk["cost_cr"]),
			"cost_spares": int(chk["cost_spares"]),
			"refit_days": float(chk["refit_days"]),
		})
	# 2. Newer unlocked same-frame book classes from faction pool
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, {}) as Dictionary
	for raw_cid in (fdef.get("ship_pool", []) as Array):
		var bcid: String = str(raw_cid)
		var bchk: Dictionary = _book_class_refit_check(state, faction_id, sys, ship, bcid)
		if bool(bchk.get("ok", false)):
			out.append({
				"target_class": bcid,
				"label": state.class_label_for(bcid),
				"is_custom": false,
				"cost_cr": int(bchk["cost_cr"]),
				"cost_spares": int(bchk["cost_spares"]),
				"refit_days": float(bchk["refit_days"]),
			})
	return out


static func queue_refit(state, faction_id: String, sys_id: String, fleet_id: String, ship_uid: String, target_design_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Invalid shipyard or fleet."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id or not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "No friendly shipyard in this system."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "" or str(flt.get("system_id", "")) != sys_id:
		return {"ok": false, "msg": "Ship must be orbiting this friendly shipyard to enter refit drydock."}
	var is_custom_tgt: bool = state.custom_designs.has(target_design_id)
	var is_book_tgt: bool = SHIP_CATALOG.has(target_design_id)
	if not is_custom_tgt and not is_book_tgt:
		return {"ok": false, "msg": "Target refit design not found."}
	var ship: Dictionary = {}
	for sh in (flt.get("ships", []) as Array):
		if str((sh as Dictionary).get("uid", "")) == ship_uid:
			ship = sh
			break
	if ship.is_empty():
		return {"ok": false, "msg": "Ship not found in fleet."}
	var emp: Dictionary = state.empires[faction_id]
	var compat: Dictionary = {}
	if is_custom_tgt:
		var tgt_design: Dictionary = state.custom_designs[target_design_id]
		compat = ShipDesignerType.can_refit_ship(ship, tgt_design, state.custom_designs, emp)
		if bool(compat.get("ok", false)):
			var ev_c: Dictionary = ShipDesignerType.evaluate_design(tgt_design, emp)
			if clampi(int(s.get("yard_tier", 1)), 1, 2) < int(ev_c.get("min_yard_tier", 1)):
				return {"ok": false, "msg": "Requires a Tier %d Capital Shipyard." % int(ev_c.get("min_yard_tier", 2))}
	else:
		compat = _book_class_refit_check(state, faction_id, s, ship, target_design_id)
	if not bool(compat.get("ok", false)):
		return compat
	var cr_c := float(compat["cost_cr"])
	var sp_c := int(compat["cost_spares"])
	if float(emp["treasury"]) < cr_c:
		return {"ok": false, "msg": "Need %d Cr to begin drydock refit." % roundi(cr_c)}
	if int(emp["spares"]) < sp_c:
		return {"ok": false, "msg": "Need %d Spares to begin drydock refit." % sp_c}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	ship["refitting"] = true
	var jn := int(s.get("next_job_id", 1))
	s["next_job_id"] = jn + 1
	var job_id := "refit_%s_%d" % [sys_id, jn]
	var job := {
		"id": job_id,
		"fleet_id": fleet_id,
		"ship_uid": ship_uid,
		"ship_name": str(ship["name"]),
		"from_class": str(ship["class_id"]),
		"target_class": target_design_id,
		"days_total": float(compat["refit_days"]),
		"days_done": 0.0,
		"cost_cr": cr_c,
		"cost_spares": sp_c,
	}
	var rq: Array = s.get("refit_queue", [])
	rq.append(job)
	s["refit_queue"] = rq
	if faction_id == state.player_faction:
		state.add_log("BuShips REFIT: %s entered drydock at %s for modernization to %s (%d Cr, %d spares)." % [
			str(ship["name"]), str(s["yard_name"]), state.class_label_for(target_design_id), roundi(cr_c), sp_c], "econ")
	return {"ok": true, "job": job, "msg": "%s entered drydock for refit to %s." % [str(ship["name"]), state.class_label_for(target_design_id)]}


# Build 353: Quick BuRes Tech Upgrade Refits (Shipyards AND Supply Depots)
static func tech_refit_preview(state, faction_id: String, ship: Dictionary, sys: Dictionary = {}) -> Dictionary:
	var emp: Dictionary = state.empires.get(faction_id, {}) if state != null else {}
	var pend: Dictionary = BuResType.ship_pending_tech_upgrades(ship, emp)
	var needs_r: bool = bool(pend.get("needs_refit", false))
	var pend_lv: int = int(pend.get("pending_levels", 0))
	var summary: String = str(pend.get("summary", ""))
	if not needs_r or bool(ship.get("refitting", false)) or bool(ship.get("mothballed", false)) or bool(ship.get("prize", false)):
		return {
			"can_refit": false,
			"needs_refit": needs_r,
			"pending_levels": pend_lv,
			"summary": summary,
			"cost_cr": 0,
			"cost_spares": 0,
			"refit_days": 0.0,
		}
	var spec: Dictionary = class_spec_for_state(state, str(ship.get("class_id", "")), faction_id)
	var cost_cr: int = maxi(15, roundi((15.0 + float(spec.get("cost_cr", 200.0)) * 0.03) * float(pend_lv)))
	var cost_spares: int = maxi(4, roundi((4.0 + float(spec.get("cost_spares", 40)) * 0.04) * float(pend_lv)))
	var refit_days: float = clampf(5.0 + 3.0 * float(pend_lv), 8.0, 22.0)
	var is_depot_only: bool = (not sys.is_empty()) and (not bool(sys.get("shipyard", false))) and int(sys.get("depot_level", 0)) > 0
	if is_depot_only:
		refit_days *= 1.25
	return {
		"can_refit": true,
		"needs_refit": true,
		"pending_levels": pend_lv,
		"summary": summary,
		"cost_cr": cost_cr,
		"cost_spares": cost_spares,
		"refit_days": refit_days,
		"is_depot_only": is_depot_only,
	}


static func queue_tech_refit(state, faction_id: String, sys_id: String, fleet_id: String, ship_uid: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Invalid facility or fleet."}
	var s: Dictionary = state.systems[sys_id]
	if not is_tech_refit_facility(s, faction_id):
		return {"ok": false, "msg": "Requires a friendly Shipyard or Supply Depot for BuRes tech refit."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "" or str(flt.get("system_id", "")) != sys_id:
		return {"ok": false, "msg": "Fleet must be stationed in this system to begin BuRes tech refit."}
	var ship: Dictionary = {}
	for sh in (flt.get("ships", []) as Array):
		if str((sh as Dictionary).get("uid", "")) == ship_uid:
			ship = sh
			break
	if ship.is_empty():
		return {"ok": false, "msg": "Ship not found in fleet."}
	var prev: Dictionary = tech_refit_preview(state, faction_id, ship, s)
	if not bool(prev.get("can_refit", false)):
		return {"ok": false, "msg": "No eligible BuRes tech upgrades pending for %s." % str(ship.get("name", "Warship"))}
	var emp: Dictionary = state.empires[faction_id]
	var cr_c: float = float(prev["cost_cr"])
	var sp_c: int = int(prev["cost_spares"])
	if float(emp.get("treasury", 0.0)) < cr_c:
		return {"ok": false, "msg": "Need %d Cr for BuRes tech refit." % roundi(cr_c)}
	if int(emp.get("spares", 0)) < sp_c:
		return {"ok": false, "msg": "Need %d Spares for BuRes tech refit." % sp_c}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	ship["refitting"] = true
	if not s.has("refit_queue") or typeof(s["refit_queue"]) != TYPE_ARRAY:
		s["refit_queue"] = []
	var jn := int(s.get("next_job_id", 1))
	s["next_job_id"] = jn + 1
	var job_id := "techrefit_%s_%d" % [sys_id, jn]
	var job := {
		"id": job_id,
		"kind": "tech_refit",
		"fleet_id": fleet_id,
		"ship_uid": ship_uid,
		"ship_name": str(ship["name"]),
		"from_class": str(ship["class_id"]),
		"target_class": str(ship["class_id"]),
		"pending_summary": str(prev["summary"]),
		"cost_cr": cr_c,
		"cost_spares": sp_c,
		"days_done": 0.0,
		"days_total": float(prev["refit_days"]),
	}
	(s["refit_queue"] as Array).append(job)
	var fac_name: String = str(s.get("yard_name", "")) if bool(s.get("shipyard", false)) else ("%s Depot" % str(s.get("name", "System")))
	if fac_name == "":
		fac_name = "%s Shipyard" % str(s.get("name", "System"))
	if faction_id == str(state.player_faction):
		state.add_log("BuShips TECH REFIT: %s docked at %s for BuRes upgrades (%s · %d Cr, %d Spr, ~%dd)." % [
			str(ship["name"]), fac_name, str(prev["summary"]), roundi(cr_c), sp_c, roundi(float(prev["refit_days"]))], "econ")
	return {"ok": true, "msg": "Queued BuRes tech refit for %s at %s (%s)." % [str(ship["name"]), fac_name, str(prev["summary"])], "job": job}


static func queue_fleet_tech_refit(state, faction_id: String, sys_id: String, fleet_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Invalid facility or fleet.", "queued": 0}
	var s: Dictionary = state.systems[sys_id]
	if not is_tech_refit_facility(s, faction_id):
		return {"ok": false, "msg": "Station this fleet at a friendly Shipyard or Supply Depot for BuRes tech refits.", "queued": 0}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "" or str(flt.get("system_id", "")) != sys_id:
		return {"ok": false, "msg": "Fleet must be stationed in this system to queue BuRes tech refits.", "queued": 0}
	var queued := 0
	var skipped_funds := 0
	for sh in (flt.get("ships", []) as Array):
		var sd: Dictionary = sh
		var prev: Dictionary = tech_refit_preview(state, faction_id, sd, s)
		if not bool(prev.get("can_refit", false)):
			continue
		var res: Dictionary = queue_tech_refit(state, faction_id, sys_id, fleet_id, str(sd.get("uid", "")))
		if bool(res.get("ok", false)):
			queued += 1
		else:
			skipped_funds += 1
	if queued <= 0:
		if skipped_funds > 0:
			return {"ok": false, "msg": "Insufficient Treasury or Spares for BuRes tech refits.", "queued": 0}
		return {"ok": false, "msg": "All ships in %s are already up to date with current BuRes tech." % str(flt.get("name", "Fleet")), "queued": 0}
	var fac_name: String = str(s.get("yard_name", "")) if bool(s.get("shipyard", false)) else ("%s Depot" % str(s.get("name", "System")))
	if fac_name == "":
		fac_name = "%s Shipyard" % str(s.get("name", "System"))
	var extra := " (%d skipped: low funds/spares)" % skipped_funds if skipped_funds > 0 else ""
	return {"ok": true, "msg": "Queued BuRes tech refit for %d ship(s) in %s at %s%s." % [queued, str(flt.get("name", "Fleet")), fac_name, extra], "queued": queued}


# Build 244: Service Life Extension Program (SLEP) — direct BuRes tech modernization for veteran hulls.
static func empire_slep_mark(emp: Dictionary) -> int:
	if emp.is_empty():
		return 1
	var msl: int = BuResType.field_level(emp, "missiles")
	var sns: int = BuResType.field_level(emp, "sensors")
	var def_l: int = BuResType.field_level(emp, "defenses")
	var prop: int = BuResType.field_level(emp, "propulsion")
	return clampi(1 + int((msl + sns + def_l + prop) / 4), 1, 5)


static func slep_preview(state, faction_id: String, ship: Dictionary) -> Dictionary:
	var emp: Dictionary = state.empires.get(faction_id, {}) as Dictionary
	var cur_mk: int = clampi(int(ship.get("slep_mark", 1)), 1, 5)
	var tgt_mk: int = empire_slep_mark(emp)
	if tgt_mk <= cur_mk or bool(ship.get("refitting", false)) or bool(ship.get("prize", false)):
		return {"can_slep": false, "cur_mark": cur_mk, "target_mark": tgt_mk}
	var cid: String = str(ship.get("class_id", "falcon"))
	var spec: Dictionary = class_spec_for_state(state, cid, faction_id)
	var gap: int = tgt_mk - cur_mk
	var cg: String = str(ship.get("crew_grade", "AVG"))
	var vet_disc: float = 0.85 if (cg == "VETERAN" or cg == "ELITE") else 1.0
	var cost_cr: int = maxi(40, roundi(float(spec.get("cost_cr", 300)) * 0.22 * float(gap) * vet_disc))
	var cost_sp: int = maxi(10, roundi(float(spec.get("cost_spares", 60)) * 0.22 * float(gap) * vet_disc))
	var days: float = clampf((28.0 + float(gap) * 14.0) * vet_disc, 25.0, 75.0)
	return {
		"can_slep": true,
		"cur_mark": cur_mk,
		"target_mark": tgt_mk,
		"cost_cr": cost_cr,
		"cost_spares": cost_sp,
		"refit_days": days,
		"vet_discount": vet_disc < 0.99,
	}


static func queue_slep_modernization(state, faction_id: String, sys_id: String, fleet_id: String, ship_uid: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard or empire."}
	var s: Dictionary = state.systems[sys_id] as Dictionary
	if str(s.get("owner", "")) != faction_id or not bool(s.get("shipyard", false)):
		return {"ok": false, "msg": "System has no friendly shipyard."}
	var loc: Dictionary = BuPersType.find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var flt: Dictionary = loc["fleet"] as Dictionary
	var ship: Dictionary = loc["ship"] as Dictionary
	if str(flt.get("id", "")) != fleet_id or str(flt.get("system_id", "")) != sys_id or str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Ship must be orbiting this friendly shipyard to begin SLEP modernization."}
	var prev: Dictionary = slep_preview(state, faction_id, ship)
	if not bool(prev.get("can_slep", false)):
		return {"ok": false, "msg": "%s is already at current BuRes tech standard (Mk.%d)." % [str(ship.get("name", "Ship")), int(prev.get("cur_mark", 1))]}
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	var cr_c: float = float(prev["cost_cr"])
	var sp_c: int = int(prev["cost_spares"])
	if float(emp.get("treasury", 0.0)) < cr_c:
		return {"ok": false, "msg": "Need %d Cr to begin SLEP Mk.%d modernization." % [roundi(cr_c), int(prev["target_mark"])]}
	if int(emp.get("spares", 0)) < sp_c:
		return {"ok": false, "msg": "Need %d Spares to begin SLEP Mk.%d modernization." % [sp_c, int(prev["target_mark"])]}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	ship["refitting"] = true
	var jn: int = int(s.get("next_job_id", 1))
	s["next_job_id"] = jn + 1
	var job_id: String = "slep_%s_%d" % [sys_id, jn]
	var tgt_mk: int = int(prev["target_mark"])
	var job: Dictionary = {
		"id": job_id,
		"kind": "slep",
		"ship_uid": ship_uid,
		"ship_name": str(ship.get("name", "Warship")),
		"fleet_id": fleet_id,
		"target_class": str(ship.get("class_id", "")),
		"target_slep_mark": tgt_mk,
		"days_done": 0.0,
		"days_total": float(prev["refit_days"]),
		"cost_cr": cr_c,
		"cost_spares": sp_c,
	}
	var rq: Array = s.get("refit_queue", []) as Array
	rq.append(job)
	s["refit_queue"] = rq
	if faction_id == state.player_faction:
		var disc_txt: String = " [Vet -15%%]" if bool(prev.get("vet_discount", false)) else ""
		state.add_log("BuShips SLEP: %s entered drydock at %s for Mk.%d modernization (%d Cr, %d spares%s)." % [
			str(ship["name"]), str(s.get("yard_name", s["name"])), tgt_mk, roundi(cr_c), sp_c, disc_txt], "econ")
	return {"ok": true, "job": job, "msg": "%s entered drydock for SLEP Mk.%d modernization." % [str(ship["name"]), tgt_mk]}


static func cancel_refit(state, faction_id: String, sys_id: String, job_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid shipyard."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Not your shipyard."}
	var rq: Array = s.get("refit_queue", [])
	var idx := -1
	for i in range(rq.size()):
		if str((rq[i] as Dictionary).get("id", "")) == job_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "msg": "Refit order not found."}
	var job: Dictionary = rq[idx]
	rq.remove_at(idx)
	var loc := BuPersType.find_ship_by_uid(state, faction_id, str(job["ship_uid"]))
	if not loc.is_empty():
		(loc["ship"] as Dictionary)["refitting"] = false
	var refund_rate := 1.0 if float(job.get("days_done", 0.0)) <= 0.01 else 0.75
	var emp: Dictionary = state.empires[faction_id]
	var ref_cr := float(job.get("cost_cr", 0.0)) * refund_rate
	var ref_sp := roundi(float(job.get("cost_spares", 0)) * refund_rate)
	emp["treasury"] = float(emp["treasury"]) + ref_cr
	emp["spares"] = int(emp["spares"]) + ref_sp
	return {"ok": true, "msg": "Cancelled refit of %s (+%d Cr, +%d spares refunded)." % [str(job["ship_name"]), roundi(ref_cr), ref_sp]}


# Build 262: Reorder drydock refit queue priority (mirrors reorder_build).
static func reorder_refit(state, sys_id: String, job_id: String, delta_idx: int) -> bool:
	if not state.systems.has(sys_id):
		return false
	var rq: Array = (state.systems[sys_id] as Dictionary).get("refit_queue", []) as Array
	var idx: int = -1
	for i in range(rq.size()):
		if str((rq[i] as Dictionary).get("id", "")) == job_id:
			idx = i
			break
	if idx < 0:
		return false
	var target: int = clampi(idx + delta_idx, 0, rq.size() - 1)
	if target == idx:
		return false
	var item: Dictionary = rq[idx] as Dictionary
	rq.remove_at(idx)
	rq.insert(target, item)
	return true


# Build 262: Aggregate orbiting Fleet Refit & Class Upgrade Pipeline summary for a shipyard.
static func fleet_upgrade_pipeline_summary(state, faction_id: String, sys_id: String) -> Dictionary:
	var out: Dictionary = {
		"bays_used": 0,
		"bays_max": 1,
		"queued_total": 0,
		"slep_count": 0,
		"slep_target_mark": 1,
		"slep_total_cr": 0,
		"slep_total_spares": 0,
		"class_paths": [],
	}
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return out
	var sys: Dictionary = state.systems[sys_id] as Dictionary
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return out
	var rq: Array = sys.get("refit_queue", []) as Array
	var bmax: int = refit_bays_max(sys)
	out["bays_max"] = bmax
	out["bays_used"] = mini(bmax, rq.size())
	out["queued_total"] = rq.size()
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	out["slep_target_mark"] = empire_slep_mark(emp)
	var slep_cnt: int = 0
	var slep_cr: int = 0
	var slep_sp: int = 0
	var path_map: Dictionary = {}
	for flt in state.fleets_in_system(sys_id):
		if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
			continue
		for sh_raw in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_raw as Dictionary
			if bool(sh.get("refitting", false)) or bool(sh.get("mothballed", false)) or bool(sh.get("prize", false)):
				continue
			var sp_prev: Dictionary = slep_preview(state, faction_id, sh)
			if bool(sp_prev.get("can_slep", false)):
				slep_cnt += 1
				slep_cr += int(sp_prev.get("cost_cr", 0))
				slep_sp += int(sp_prev.get("cost_spares", 0))
			var tgts: Array = compatible_refit_targets(state, faction_id, sys_id, sh)
			if not tgts.is_empty():
				var best_t: Dictionary = tgts[0] as Dictionary
				var fcid: String = str(sh.get("class_id", ""))
				var tcid: String = str(best_t["target_class"])
				var pk: String = "%s->%s" % [fcid, tcid]
				if not path_map.has(pk):
					path_map[pk] = {
						"from_class": fcid,
						"from_label": state.class_label_for(fcid),
						"target_class": tcid,
						"target_label": str(best_t["label"]),
						"is_custom": bool(best_t.get("is_custom", false)),
						"count": 0,
						"total_cr": 0,
						"total_spares": 0,
						"refit_days": float(best_t["refit_days"]),
					}
				var rec: Dictionary = path_map[pk] as Dictionary
				rec["count"] = int(rec["count"]) + 1
				rec["total_cr"] = int(rec["total_cr"]) + int(best_t["cost_cr"])
				rec["total_spares"] = int(rec["total_spares"]) + int(best_t["cost_spares"])
	var paths_out: Array = []
	for pk_k in path_map.keys():
		paths_out.append(path_map[pk_k])
	paths_out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["is_custom"]) != bool(b["is_custom"]):
			return bool(a["is_custom"])
		return int(a["count"]) > int(b["count"])
	)
	out["slep_count"] = slep_cnt
	out["slep_total_cr"] = slep_cr
	out["slep_total_spares"] = slep_sp
	out["class_paths"] = paths_out
	return out


# Build 262: Batch-queue SLEP modernization for all eligible orbiting hulls at a shipyard.
static func queue_batch_slep(state, faction_id: String, sys_id: String, fleet_id: String = "") -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "queued": 0, "msg": "Invalid shipyard or empire."}
	var sys: Dictionary = state.systems[sys_id] as Dictionary
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return {"ok": false, "queued": 0, "msg": "System has no friendly shipyard."}
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	var tgt_mk: int = empire_slep_mark(emp)
	var queued: int = 0
	var skipped_budget: int = 0
	var cr_spent: int = 0
	var sp_spent: int = 0
	for flt in state.fleets_in_system(sys_id):
		if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
			continue
		var fid: String = str(flt.get("id", ""))
		if fleet_id != "" and fid != fleet_id:
			continue
		for sh_raw in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_raw as Dictionary
			var prev: Dictionary = slep_preview(state, faction_id, sh)
			if not bool(prev.get("can_slep", false)):
				continue
			var need_cr: float = float(prev.get("cost_cr", 0))
			var need_sp: int = int(prev.get("cost_spares", 0))
			if float(emp.get("treasury", 0.0)) < need_cr or int(emp.get("spares", 0)) < need_sp:
				skipped_budget += 1
				continue
			var res: Dictionary = queue_slep_modernization(state, faction_id, sys_id, fid, str(sh.get("uid", "")))
			if bool(res.get("ok", false)):
				queued += 1
				cr_spent += roundi(need_cr)
				sp_spent += need_sp
	if queued == 0:
		if skipped_budget > 0:
			return {"ok": false, "queued": 0, "skipped_budget": skipped_budget, "msg": "Insufficient Treasury or Spares to begin SLEP Mk.%d batch." % tgt_mk}
		return {"ok": false, "queued": 0, "skipped_budget": 0, "msg": "All orbiting hulls are already at BuRes Mk.%d standard." % tgt_mk}
	var skip_txt: String = " (%d deferred: budget/spares)" % skipped_budget if skipped_budget > 0 else ""
	var msg: String = "BuShips BATCH SLEP: Queued %d hull%s at %s for Mk.%d modernization (%d Cr, %d spares)%s." % [
		queued, "" if queued == 1 else "s", str(sys.get("yard_name", sys.get("name", "Shipyard"))), tgt_mk, cr_spent, sp_spent, skip_txt]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {"ok": true, "queued": queued, "skipped_budget": skipped_budget, "cr_spent": cr_spent, "spares_spent": sp_spent, "msg": msg}


# Build 262: Batch-queue class upgrade refits for all orbiting ships of from_class_id at a shipyard.
static func queue_batch_class_upgrade(state, faction_id: String, sys_id: String, from_class_id: String, target_class_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "queued": 0, "msg": "Invalid shipyard or empire."}
	var sys: Dictionary = state.systems[sys_id] as Dictionary
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return {"ok": false, "queued": 0, "msg": "System has no friendly shipyard."}
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	var queued: int = 0
	var skipped_budget: int = 0
	var cr_spent: int = 0
	var sp_spent: int = 0
	for flt in state.fleets_in_system(sys_id):
		if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
			continue
		var fid: String = str(flt.get("id", ""))
		for sh_raw in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_raw as Dictionary
			if str(sh.get("class_id", "")) != from_class_id or bool(sh.get("refitting", false)) or bool(sh.get("mothballed", false)) or bool(sh.get("prize", false)):
				continue
			var cr_before: float = float(emp.get("treasury", 0.0))
			var sp_before: int = int(emp.get("spares", 0))
			var res: Dictionary = queue_refit(state, faction_id, sys_id, fid, str(sh.get("uid", "")), target_class_id)
			if bool(res.get("ok", false)):
				queued += 1
				cr_spent += roundi(maxf(0.0, cr_before - float(emp.get("treasury", 0.0))))
				sp_spent += maxi(0, sp_before - int(emp.get("spares", 0)))
			else:
				var err_m: String = str(res.get("msg", ""))
				if err_m.begins_with("Need "):
					skipped_budget += 1
	if queued == 0:
		if skipped_budget > 0:
			return {"ok": false, "queued": 0, "skipped_budget": skipped_budget, "msg": "Insufficient Treasury or Spares to begin %s class upgrade." % state.class_label_for(target_class_id)}
		return {"ok": false, "queued": 0, "skipped_budget": 0, "msg": "No eligible orbiting %s hulls available for refit." % state.class_label_for(from_class_id)}
	var skip_txt: String = " (%d deferred: budget/spares)" % skipped_budget if skipped_budget > 0 else ""
	var msg: String = "BuShips CLASS UPGRADE: Queued %d %s -> %s at %s (%d Cr, %d spares)%s." % [
		queued, state.class_label_for(from_class_id), state.class_label_for(target_class_id), str(sys.get("yard_name", sys.get("name", "Shipyard"))), cr_spent, sp_spent, skip_txt]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {"ok": true, "queued": queued, "skipped_budget": skipped_budget, "cr_spent": cr_spent, "spares_spent": sp_spent, "msg": msg}


static func scrap_estimate(state, faction_id: String, ship: Dictionary) -> Dictionary:
	var spec := class_spec_for_state(state, str(ship.get("class_id", "falcon")), faction_id)
	var hull_frac := clampf(float(ship.get("hull_pct", 100.0)), 0.0, 100.0) / 100.0
	var crew_frac := 0.0 if bool(ship.get("mothballed", false)) else clampf(float(ship.get("crew_pct", 100.0)), 0.0, 100.0) / 100.0
	var cr_back := roundi(float(spec.get("cost_cr", 200)) * 0.40 * hull_frac)
	var sp_back := roundi(float(spec.get("cost_spares", 40)) * 0.35 * hull_frac)
	var crew_back := roundi(float(spec.get("crew_req", 60)) * crew_frac)
	return {"cr": cr_back, "spares": sp_back, "crew": crew_back}


static func mothball_ship(state, faction_id: String, ship_uid: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var loc := BuPersType.find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var flt: Dictionary = loc["fleet"]
	var ship: Dictionary = loc["ship"]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Ship must be stationary at a friendly shipyard to enter mothballs."}
	var sid := str(flt.get("system_id", ""))
	var sys: Dictionary = state.systems.get(sid, {})
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return {"ok": false, "msg": "Ship must orbit a friendly shipyard to enter mothballs."}
	if bool(ship.get("refitting", false)):
		return {"ok": false, "msg": "Cannot mothball %s while undergoing drydock refit." % str(ship["name"])}
	if bool(ship.get("mothballed", false)):
		return {"ok": false, "msg": "%s is already in mothballs." % str(ship["name"])}
	if bool(ship.get("reactivating", false)):
		return {"ok": false, "msg": "%s is currently reactivating from reserve." % str(ship["name"])}
	var spec := class_spec_for_state(state, str(ship.get("class_id", "falcon")), faction_id)
	var crew_req := maxi(1, int(spec.get("crew_req", 60)))
	var crew_pct := clampf(float(ship.get("crew_pct", 100.0)), 0.0, 100.0)
	var crew_ret := roundi(float(crew_req) * crew_pct / 100.0)
	var bp := BuPersType.ensure_empire_bupers(state, faction_id)
	bp["crew_pool"] = mini(9999, int(bp["crew_pool"]) + crew_ret)
	ship["mothballed"] = true
	ship["reactivating"] = false
	ship["reactivate_days"] = 0.0
	ship["crew_pct"] = 0.0
	var msg := "RESERVE FLEET: %s placed in mothballs (-65%% upkeep, +%d ratings returned to BuPers)." % [str(ship["name"]), crew_ret]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {"ok": true, "crew_returned": crew_ret, "msg": msg}


static func reactivate_ship(state, faction_id: String, ship_uid: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var loc := BuPersType.find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var ship: Dictionary = loc["ship"]
	if not bool(ship.get("mothballed", false)):
		return {"ok": false, "msg": "%s is not currently mothballed." % str(ship["name"])}
	if bool(ship.get("refitting", false)):
		return {"ok": false, "msg": "Cannot reactivate %s while in drydock refit." % str(ship["name"])}
	var spec := class_spec_for_state(state, str(ship.get("class_id", "falcon")), faction_id)
	var crew_req := maxi(1, int(spec.get("crew_req", 60)))
	var min_skel := maxi(1, roundi(float(crew_req) * 0.50))
	var bp := BuPersType.ensure_empire_bupers(state, faction_id)
	var avail := maxi(0, int(bp.get("crew_pool", 0)))
	if avail < min_skel:
		return {"ok": false, "msg": "Insufficient BuPers Crew Pool: need at least %d ratings (50%% skeleton crew) to reactivate %s (have %d)." % [min_skel, str(ship["name"]), avail]}
	var pulled := mini(crew_req, avail)
	bp["crew_pool"] = avail - pulled
	var new_crew_pct := clampf(100.0 * float(pulled) / float(crew_req), 50.0, 100.0)
	ship["crew_pct"] = new_crew_pct
	ship["mothballed"] = false
	ship["reactivating"] = true
	ship["reactivate_days"] = 15.0
	var msg := "REACTIVATION: %s pulled from reserve — 15-day workup underway." % str(ship["name"])
	if faction_id == str(state.player_faction):
		state.add_log(msg, "info")
	return {"ok": true, "crew_drawn": pulled, "crew_pct": new_crew_pct, "msg": msg}


static func scrap_ship(state, faction_id: String, ship_uid: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var loc := BuPersType.find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Ship not found."}
	var flt: Dictionary = loc["fleet"]
	var ship: Dictionary = loc["ship"]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Ship must be stationary at a friendly shipyard to be scrapped."}
	var sid := str(flt.get("system_id", ""))
	var sys: Dictionary = state.systems.get(sid, {})
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return {"ok": false, "msg": "Ship must orbit a friendly shipyard to be scrapped."}
	if bool(ship.get("refitting", false)):
		return {"ok": false, "msg": "Cancel active drydock refit before scrapping %s." % str(ship["name"])}
	var est := scrap_estimate(state, faction_id, ship)
	var cr_back := int(est["cr"])
	var sp_back := int(est["spares"])
	var crew_back := int(est["crew"])
	var emp: Dictionary = state.empires[faction_id]
	var bp := BuPersType.ensure_empire_bupers(state, faction_id)
	emp["treasury"] = float(emp.get("treasury", 0.0)) + float(cr_back)
	emp["spares"] = int(emp.get("spares", 0)) + sp_back
	bp["crew_pool"] = mini(9999, int(bp.get("crew_pool", 0)) + crew_back)
	# Return surviving commissioned officers (non-KIA, non-acting, non-entourage) to BuPers reserve at this yard
	var pool: Array = bp["officer_pool"]
	var officers_ret := 0
	var cap: Dictionary = ship.get("captain", {})
	if not cap.is_empty() and str(cap.get("casualty", "")) != "kia" and not bool(cap.get("acting", false)) and not bool(cap.get("entourage", false)):
		cap["location_sys_id"] = sid
		pool.append(cap)
		officers_ret += 1
	var offs: Dictionary = ship.get("officers", {})
	for role_k in offs.keys():
		if typeof(offs[role_k]) != TYPE_DICTIONARY:
			continue
		var od: Dictionary = offs[role_k]
		if not od.is_empty() and str(od.get("casualty", "")) != "kia" and not bool(od.get("acting", false)) and not bool(od.get("entourage", false)):
			od["location_sys_id"] = sid
			pool.append(od)
			officers_ret += 1
	# Return loaded ship ordnance back into empire missile stockpiles
	var ord_recovered := 0
	if ship.has("ordnance") and typeof(ship["ordnance"]) == TYPE_DICTIONARY:
		var ord_d: Dictionary = ship["ordnance"]
		for mt in MissileTypesType.ORDER:
			var q_m := maxi(0, int(ord_d.get(mt, 0)))
			if q_m > 0:
				BuLogType.add_empire_missiles(emp, mt, q_m)
				ord_recovered += q_m
	# Remove ship from fleet and erase fleet if now empty
	var ship_name := str(ship.get("name", "Warship"))
	var ships_arr: Array = flt.get("ships", [])
	for i in range(ships_arr.size() - 1, -1, -1):
		if str((ships_arr[i] as Dictionary).get("uid", "")) == ship_uid:
			ships_arr.remove_at(i)
			break
	flt["ships"] = ships_arr
	if ships_arr.is_empty():
		state.fleets.erase(str(flt["id"]))
	cleanup_orphaned_jobs(state)
	var msg := "SHIPYARD SCRAP: %s dismantled for +%d Cr, +%d Spares, +%d Crew & recovered ordnance!" % [ship_name, cr_back, sp_back, crew_back]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {
		"ok": true,
		"cr": cr_back,
		"spares": sp_back,
		"crew": crew_back,
		"officers_returned": officers_ret,
		"ordnance_recovered": ord_recovered,
		"msg": msg,
	}


static func reorder_build(state, sys_id: String, job_id: String, delta_idx: int) -> bool:
	if not state.systems.has(sys_id):
		return false
	var q: Array = (state.systems[sys_id] as Dictionary).get("build_queue", [])
	var idx := -1
	for i in range(q.size()):
		if str((q[i] as Dictionary).get("id", "")) == job_id:
			idx = i
			break
	if idx < 0:
		return false
	var target := clampi(idx + delta_idx, 0, q.size() - 1)
	if target == idx:
		return false
	var item: Dictionary = q[idx]
	q.remove_at(idx)
	q.insert(target, item)
	return true


static func toggle_repair_priority(state, sys_id: String, ship_uid: String) -> bool:
	if not state.systems.has(sys_id):
		return false
	var s: Dictionary = state.systems[sys_id]
	var prio: Array = s.get("repair_priority_uids", [])
	if prio.has(ship_uid):
		prio.erase(ship_uid)
		return false
	prio.append(ship_uid)
	s["repair_priority_uids"] = prio
	return true


static func active_slips_used(sys: Dictionary) -> int:
	var max_s := effective_slip_capacity(sys)
	var used := 0
	for job in (sys.get("build_queue", []) as Array):
		var w := clampi(int((job as Dictionary).get("slip_weight", 1)), 1, 2)
		if used + w <= max_s or used == 0:
			used += mini(w, max_s - used)
		if used >= max_s:
			break
	return used


static func cleanup_orphaned_jobs(state) -> void:
	var live_uids: Dictionary = {}
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		for sh in (flt.get("ships", []) as Array):
			live_uids[str((sh as Dictionary).get("uid", ""))] = true
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if s.has("refit_queue") and typeof(s["refit_queue"]) == TYPE_ARRAY:
			var rq: Array = s["refit_queue"]
			var kept_rq: Array = []
			for r_item in rq:
				if typeof(r_item) == TYPE_DICTIONARY and live_uids.has(str((r_item as Dictionary).get("ship_uid", ""))):
					kept_rq.append(r_item)
			s["refit_queue"] = kept_rq
		if s.has("repair_priority_uids") and typeof(s["repair_priority_uids"]) == TYPE_ARRAY:
			var prio: Array = s["repair_priority_uids"]
			var kept_p: Array = []
			for uid_item in prio:
				var u_str := str(uid_item)
				if live_uids.has(u_str):
					kept_p.append(u_str)
			s["repair_priority_uids"] = kept_p


static func abort_ship_refit_for_retreat(state, ship_uid: String) -> bool:
	var aborted := false
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if not s.has("refit_queue") or typeof(s["refit_queue"]) != TYPE_ARRAY:
			continue
		var rq: Array = s["refit_queue"]
		for i in range(rq.size() - 1, -1, -1):
			var job: Dictionary = rq[i]
			if str(job.get("ship_uid", "")) == ship_uid:
				rq.remove_at(i)
				var owner_id := str(s.get("owner", ""))
				if state.empires.has(owner_id):
					var emp: Dictionary = state.empires[owner_id]
					var ref_cr := float(job.get("cost_cr", 0.0)) * 0.50
					var ref_sp := roundi(float(job.get("cost_spares", 0)) * 0.50)
					emp["treasury"] = float(emp["treasury"]) + ref_cr
					emp["spares"] = int(emp["spares"]) + ref_sp
					if owner_id == str(state.player_faction):
						state.add_log("BuShips EMERGENCY UNDOCK: Aborted refit of %s for fleet retreat (+%d Cr, +%d spares salvaged)." % [
							str(job.get("ship_name", ship_uid)), roundi(ref_cr), ref_sp], "alert")
				aborted = true
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		for sh in (flt.get("ships", []) as Array):
			var sd: Dictionary = sh
			if str(sd.get("uid", "")) == ship_uid and bool(sd.get("refitting", false)):
				sd["refitting"] = false
				aborted = true
	return aborted


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	cleanup_orphaned_jobs(state)
	# 0. Tick reserve reactivation workups across all fleets
	for flt_id in state.fleets.keys():
		var flt_r: Dictionary = state.fleets[flt_id]
		var r_fac := str(flt_r.get("faction", ""))
		for sh_r in (flt_r.get("ships", []) as Array):
			var sr_d: Dictionary = sh_r
			if bool(sr_d.get("reactivating", false)):
				var rem_rd := maxf(0.0, float(sr_d.get("reactivate_days", 0.0)) - dt_days)
				sr_d["reactivate_days"] = rem_rd
				if rem_rd <= 0.001:
					sr_d["reactivating"] = false
					sr_d["reactivate_days"] = 0.0
					if r_fac == str(state.player_faction):
						state.add_log("%s completed reserve reactivation and is combat-ready!" % str(sr_d.get("name", "Warship")), "info")
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var is_yard: bool = bool(s.get("shipyard", false))
		var is_depot: bool = int(s.get("depot_level", 0)) > 0
		if not is_yard and not is_depot:
			continue
		var owner_id := str(s.get("owner", ""))
		if owner_id == "" or not state.empires.has(owner_id):
			continue
		var emp: Dictionary = state.empires[owner_id]
		var spd := yard_speed_mult(state, s, owner_id) if is_yard else (0.80 * BuLogType.system_yard_mult(s))
		if is_yard:
			# Build 282: Tick Private Yard Charter duration
			var ch_rem: float = float(s.get("charter_days_left", 0.0))
			if ch_rem > 0.0:
				var ch_next: float = maxf(0.0, ch_rem - dt_days)
				s["charter_days_left"] = ch_next
				if ch_next <= 0.001:
					s["charter_days_left"] = 0.0
					if owner_id == str(state.player_faction):
						state.add_log("BuShips CHARTER EXPIRED: %s contract at %s ended (-1 bonus slipway)." % [private_charter_name(owner_id), str(s.get("yard_name", s.get("name", "Shipyard")))], "econ")
			# 1. Advance concurrent slipway jobs up to effective slip capacity
			var q: Array = s.get("build_queue", [])
			if not q.is_empty():
				var max_slips := effective_slip_capacity(s)
				var used_slips := 0
				var completed_indices: Array = []
				for i in range(q.size()):
					var job: Dictionary = q[i]
					var w := clampi(int(job.get("slip_weight", 1)), 1, 2)
					# Always allow the very first job in queue to build even if slip_weight > remaining
					if used_slips > 0 and used_slips + w > max_slips:
						continue
					used_slips += w
					job["days_done"] = float(job.get("days_done", 0.0)) + dt_days * spd
					if float(job["days_done"]) >= float(job.get("days_total", 90.0)):
						completed_indices.append(i)
					if used_slips >= max_slips:
						break
				# Commission finished hulls (iterate backwards so removal indices stay valid)
				for k in range(completed_indices.size() - 1, -1, -1):
					var ci := int(completed_indices[k])
					var done_job: Dictionary = q[ci]
					q.remove_at(ci)
					_commission_ship(state, owner_id, str(sid), done_job)
		# 1b. Advance concurrent refit bays (Shipyard: Tier 1 = 1 bay, Tier 2 = 2 bays; Depot: 1 bay)
		var rq: Array = s.get("refit_queue", [])
		if not rq.is_empty():
			var max_bays: int = refit_bays_max(s) if is_yard else 1
			var active_bays: int = mini(max_bays, rq.size())
			var done_refits: Array = []
			for ri in range(active_bays):
				var rjob: Dictionary = rq[ri] as Dictionary
				rjob["days_done"] = float(rjob.get("days_done", 0.0)) + dt_days * spd
				if float(rjob["days_done"]) >= float(rjob.get("days_total", 45.0)):
					done_refits.append(ri)
			for rk in range(done_refits.size() - 1, -1, -1):
				var r_idx: int = int(done_refits[rk])
				var fin_job: Dictionary = rq[r_idx] as Dictionary
				rq.remove_at(r_idx)
				_complete_refit(state, owner_id, str(sid), fin_job)
		if not is_yard:
			continue
		# 2. Smooth daily drydock hull repairs for friendly fleets stationed at this shipyard
		var prio: Array = s.get("repair_priority_uids", [])
		for flt in state.fleets_in_system(str(sid)):
			if str(flt.get("faction", "")) != owner_id:
				continue
			var dock_i: Dictionary = state.is_fleet_docked_at_station(flt)
			if not bool(dock_i.get("docked", false)):
				continue
			var sup_i: Dictionary = BuLogType.evaluate_fleet_supply_line(state, flt)
			var sup_rep_m: float = maxf(0.25, float(sup_i.get("repair_mult", 1.0)))
			var rush_on: bool = bool(flt.get("emergency_turnaround", false))
			var rush_rep_m: float = 1.75 if rush_on else 1.0
			var rush_spare_m: float = 1.50 if rush_on else 1.0
			var any_needs_work: bool = false
			for sh in (flt.get("ships", []) as Array):
				var sh_d: Dictionary = sh
				if bool(sh_d.get("refitting", false)) or bool(sh_d.get("mothballed", false)):
					continue
				# Replenish embarked CLAC LAC squadrons when docked at a friendly shipyard
				if is_clac_class(state, str(sh_d.get("class_id", "")), owner_id) and sh_d.has("lac_wings"):
					for w_item in (sh_d["lac_wings"] as Array):
						if typeof(w_item) != TYPE_DICTIONARY:
							continue
						var wd: Dictionary = w_item
						var ca := int(wd.get("craft_alive", 6))
						if ca < 6 and int(emp["spares"]) >= 2:
							var wacc := float(wd.get("_rep_acc", 0.0)) + dt_days * spd / 12.0
							if wacc >= 1.0:
								wd["craft_alive"] = mini(6, ca + 1)
								emp["spares"] = maxi(0, int(emp["spares"]) - 2)
								wacc -= 1.0
							wd["_rep_acc"] = wacc
						wd["mag_pct"] = 100.0
				var hp := float(sh_d.get("hull_pct", 100.0))
				if hp >= 99.95:
					if prio.has(str(sh_d["uid"])):
						prio.erase(str(sh_d["uid"]))
					continue
				if int(emp["spares"]) <= 0:
					continue
				any_needs_work = true
				var is_prio: bool = prio.has(str(sh_d["uid"]))
				var rate: float = (2.6 if is_prio else 1.2) * spd * sup_rep_m * rush_rep_m
				var gain: float = minf(100.0 - hp, rate * dt_days)
				sh_d["hull_pct"] = minf(100.0, hp + gain)
				# Accumulate fractional spare spend (~1 spare per 4% hull repaired, 1.5x during Emergency Turnaround)
				var acc: float = float(sh_d.get("_repair_spare_acc", 0.0)) + gain * 0.25 * rush_spare_m
				var whole: int = int(floor(acc))
				if whole > 0:
					emp["spares"] = maxi(0, int(emp["spares"]) - whole)
					acc -= float(whole)
				sh_d["_repair_spare_acc"] = acc
			if rush_on and not any_needs_work:
				var all_mags_full: bool = true
				for sh_c in (flt.get("ships", []) as Array):
					var sc_d: Dictionary = sh_c
					if float(sc_d.get("mag_pct", 100.0)) < 99.5:
						all_mags_full = false
						break
				if all_mags_full:
					flt["emergency_turnaround"] = false
					if owner_id == str(state.player_faction):
						state.add_log("%s completed Emergency Turnaround and is combat-ready!" % str(flt.get("name", "Task Force")), "info")


# Build 254: Fleet drydock refit & magazine replenishment ETA calculator + Emergency Turnaround toggle.
static func fleet_refit_eta(state, flt: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"at_friendly_port": false,
		"is_yard": false,
		"needs_repair": false,
		"needs_rearm": false,
		"damaged_ships": 0,
		"low_mag_ships": 0,
		"repair_days": 0.0,
		"rearm_days": 0.0,
		"total_days": 0.0,
		"emergency_turnaround": bool(flt.get("emergency_turnaround", false)),
		"supply_label": "",
		"summary": "",
	}
	if state == null or flt.is_empty():
		return out
	var fac: String = str(flt.get("faction", ""))
	var sid: String = str(flt.get("system_id", ""))
	var in_transit: bool = str(flt.get("transit_to", "")) != ""
	var sys: Dictionary = (state.systems.get(sid, {}) as Dictionary) if sid != "" else {}
	var is_yard: bool = (not sys.is_empty()) and bool(sys.get("shipyard", false)) and str(sys.get("owner", "")) == fac
	var is_friendly_port: bool = (not in_transit) and (not sys.is_empty()) and (str(sys.get("owner", "")) == fac or bool(state.is_system_friendly_port(fac, sid)))
	var sup_i: Dictionary = BuLogType.evaluate_fleet_supply_line(state, flt)
	var sup_rep_m: float = maxf(0.25, float(sup_i.get("repair_mult", 1.0)))
	var sup_rearm_m: float = maxf(0.25, float(sup_i.get("rearm_mult", 1.0)))
	var rush_on: bool = bool(flt.get("emergency_turnaround", false))
	var spd: float = yard_speed_mult(state, sys, fac) if is_yard else 1.0
	var prio: Array = (sys.get("repair_priority_uids", []) as Array) if not sys.is_empty() else []
	var max_rep_d: float = 0.0
	var max_rearm_d: float = 0.0
	var dmg_n: int = 0
	var low_m_n: int = 0
	for sh_item in (flt.get("ships", []) as Array):
		var sh_d: Dictionary = sh_item
		if bool(sh_d.get("refitting", false)) or bool(sh_d.get("mothballed", false)):
			continue
		var hp: float = float(sh_d.get("hull_pct", 100.0))
		if hp < 99.5:
			dmg_n += 1
			if is_friendly_port:
				var daily_hp: float = 0.0
				if is_yard:
					var is_prio: bool = prio.has(str(sh_d.get("uid", "")))
					daily_hp = (2.6 if is_prio else 1.2) * spd * sup_rep_m * (1.75 if rush_on else 1.0)
				else:
					daily_hp = (8.0 / 30.0) * sup_rep_m * (1.50 if rush_on else 1.0)
				max_rep_d = maxf(max_rep_d, (100.0 - hp) / maxf(0.05, daily_hp))
		var mp: float = float(sh_d.get("mag_pct", 100.0))
		if mp < 99.5:
			low_m_n += 1
			if is_friendly_port:
				var rearm_per_mo: float = (60.0 if is_yard else 35.0) * sup_rearm_m * (1.60 if rush_on else 1.0)
				var daily_mag: float = maxf(0.1, rearm_per_mo / 30.0)
				max_rearm_d = maxf(max_rearm_d, (100.0 - mp) / daily_mag)
	out["at_friendly_port"] = is_friendly_port
	out["is_yard"] = is_yard
	out["needs_repair"] = dmg_n > 0
	out["needs_rearm"] = low_m_n > 0
	out["damaged_ships"] = dmg_n
	out["low_mag_ships"] = low_m_n
	out["repair_days"] = max_rep_d
	out["rearm_days"] = max_rearm_d
	out["total_days"] = maxf(max_rep_d, max_rearm_d)
	out["supply_label"] = str(sup_i.get("label", "In Supply"))
	if dmg_n > 0 or low_m_n > 0:
		var parts := PackedStringArray()
		if dmg_n > 0:
			parts.append("%d hull" % dmg_n)
		if low_m_n > 0:
			parts.append("%d rearm" % low_m_n)
		if is_friendly_port:
			out["summary"] = "Refit ETA ~%dd (%s)%s" % [maxi(1, roundi(maxf(max_rep_d, max_rearm_d))), ", ".join(parts), " [RUSH]" if rush_on else ""]
		else:
			out["summary"] = "Needs Yard/Depot (%s)" % ", ".join(parts)
	return out


static func toggle_emergency_turnaround(state, flt: Dictionary) -> Dictionary:
	if state == null or flt.is_empty():
		return {"ok": false, "msg": "No fleet selected."}
	var cur: bool = bool(flt.get("emergency_turnaround", false))
	if cur:
		flt["emergency_turnaround"] = false
		return {"ok": true, "active": false, "msg": "%s returned to standard drydock turnaround." % str(flt.get("name", "Task Force"))}
	var eta: Dictionary = fleet_refit_eta(state, flt)
	if not bool(eta.get("at_friendly_port", false)):
		return {"ok": false, "msg": "Emergency Turnaround requires a friendly yard or port."}
	if not bool(eta.get("needs_repair", false)) and not bool(eta.get("needs_rearm", false)):
		return {"ok": false, "msg": "Fleet is already at full hull and ordnance."}
	flt["emergency_turnaround"] = true
	var r_now: float = float(flt.get("readiness", 100.0))
	flt["readiness"] = maxf(55.0, r_now - 12.0)
	var new_eta: Dictionary = fleet_refit_eta(state, flt)
	var d_est: int = maxi(1, roundi(float(new_eta.get("total_days", 1.0))))
	var msg: String = "%s ordered to EMERGENCY TURNAROUND (+75%% drydock / +60%% rearm, 1.5x Spares, -12 readiness; ETA ~%dd)." % [str(flt.get("name", "Task Force")), d_est]
	state.add_log(msg, "info")
	return {"ok": true, "active": true, "msg": msg}


static func is_clac_class(state, class_id: String, faction_id: String = "") -> bool:
	var spec := class_spec_for_state(state, class_id, faction_id)
	return bool(spec.get("clac_carrier", false)) or ShipDesignerType.hull_frame_of(class_id, state.custom_designs if state != null else {}) == "clac"


static func is_lac_class(state, class_id: String, faction_id: String = "") -> bool:
	var spec := class_spec_for_state(state, class_id, faction_id)
	return bool(spec.get("is_lac_squadron", false)) or ShipDesignerType.hull_frame_of(class_id, state.custom_designs if state != null else {}) == "lac"


static func clac_bays_max(state, class_id: String, faction_id: String = "") -> int:
	var spec := class_spec_for_state(state, class_id, faction_id)
	return maxi(0, int(spec.get("lac_bays_max", 6 if is_clac_class(state, class_id, faction_id) else 0)))


static func ensure_clac_wings(state, ship: Dictionary, faction_id: String = "") -> void:
	var cid := str(ship.get("class_id", ""))
	if not is_clac_class(state, cid, faction_id):
		return
	if not ship.has("lac_wings") or typeof(ship["lac_wings"]) != TYPE_ARRAY:
		ship["lac_wings"] = []


static func embark_lac_from_pool(state, faction_id: String, ship_uid: String, pool_idx: int) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	var pool: Array = emp.get("lac_pool", [])
	if pool_idx < 0 or pool_idx >= pool.size():
		return {"ok": false, "msg": "LAC squadron not found in empire pool."}
	var loc := BuPersType.find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Carrier not found."}
	var flt: Dictionary = loc["fleet"]
	var ship: Dictionary = loc["ship"]
	var cid := str(ship.get("class_id", ""))
	if not is_clac_class(state, cid, faction_id):
		return {"ok": false, "msg": "%s is not a LAC Carrier." % str(ship.get("name", "Ship"))}
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Carrier must be stationed at a friendly shipyard or base to embark LACs."}
	var sys: Dictionary = state.systems.get(str(flt.get("system_id", "")), {})
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Carrier must be in a friendly system to embark LAC squadrons."}
	ensure_clac_wings(state, ship, faction_id)
	var wings: Array = ship["lac_wings"]
	var max_b := clac_bays_max(state, cid, faction_id)
	if wings.size() >= max_b:
		return {"ok": false, "msg": "%s LAC bays are full (%d / %d)." % [str(ship["name"]), wings.size(), max_b]}
	var sqn: Dictionary = (pool[pool_idx] as Dictionary).duplicate(true)
	pool.remove_at(pool_idx)
	emp["lac_pool"] = pool
	wings.append(sqn)
	ship["lac_wings"] = wings
	return {"ok": true, "msg": "Embarked %s onto %s (%d/%d bays)." % [state.class_label_for(str(sqn.get("class_id", "basic_lac"))), str(ship["name"]), wings.size(), max_b]}


static func disembark_lac_to_pool(state, faction_id: String, ship_uid: String, wing_idx: int) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var loc := BuPersType.find_ship_by_uid(state, faction_id, ship_uid)
	if loc.is_empty():
		return {"ok": false, "msg": "Carrier not found."}
	var flt: Dictionary = loc["fleet"]
	var ship: Dictionary = loc["ship"]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Carrier must be stationed in a friendly system to disembark LACs."}
	var sys: Dictionary = state.systems.get(str(flt.get("system_id", "")), {})
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Carrier must be in a friendly system to disembark LAC squadrons."}
	var wings: Array = ship.get("lac_wings", [])
	if wing_idx < 0 or wing_idx >= wings.size():
		return {"ok": false, "msg": "Embarked squadron not found."}
	var sqn: Dictionary = (wings[wing_idx] as Dictionary).duplicate(true)
	wings.remove_at(wing_idx)
	ship["lac_wings"] = wings
	var emp: Dictionary = state.empires[faction_id]
	var pool: Array = emp.get("lac_pool", [])
	pool.append(sqn)
	emp["lac_pool"] = pool
	return {"ok": true, "msg": "Disembarked %s from %s into Empire LAC Pool." % [state.class_label_for(str(sqn.get("class_id", "basic_lac"))), str(ship["name"])]}


static func _commission_ship(state, faction_id: String, sys_id: String, job: Dictionary) -> void:
	var cid := str(job.get("class_id", "falcon"))
	var target_fid := str(job.get("target_fleet_id", ""))
	var emp: Dictionary = state.empires.get(faction_id, {})
	if is_lac_class(state, cid, faction_id):
		var sqn_rec := {"class_id": cid, "craft_alive": 6, "mag_pct": 100.0}
		if target_fid == "lac_pool":
			var lp: Array = emp.get("lac_pool", [])
			lp.append(sqn_rec)
			emp["lac_pool"] = lp
			if faction_id == state.player_faction:
				state.add_log("BuShips LAC WING: %s delivered to Empire LAC Reserve Pool." % state.class_label_for(cid), "info")
			return
		if target_fid == "" and cid != "basic_lac":
			for flt_c in state.fleets_in_system(sys_id):
				if str(flt_c.get("faction", "")) != faction_id:
					continue
				for sh_c in (flt_c.get("ships", []) as Array):
					var sc_d: Dictionary = sh_c
					var sc_cid := str(sc_d.get("class_id", ""))
					if is_clac_class(state, sc_cid, faction_id):
						ensure_clac_wings(state, sc_d, faction_id)
						var w_arr: Array = sc_d["lac_wings"]
						if w_arr.size() < clac_bays_max(state, sc_cid, faction_id):
							w_arr.append(sqn_rec)
							sc_d["lac_wings"] = w_arr
							if faction_id == state.player_faction:
								state.add_log("BuShips LAC WING: %s embarked directly onto %s (%d/%d bays)!" % [state.class_label_for(cid), str(sc_d["name"]), w_arr.size(), clac_bays_max(state, sc_cid, faction_id)], "info")
							return
	var new_ship: Dictionary = state._make_ship_record(faction_id, cid)
	BuPersType.ensure_ship_staffing(state, new_ship, faction_id)
	BuLogType.ensure_ship_ordnance(state, new_ship, faction_id)
	new_ship["shakedown_done"] = false
	new_ship["shakedown_days"] = 0.0
	if is_clac_class(state, cid, faction_id):
		ensure_clac_wings(state, new_ship, faction_id)
		var max_b := clac_bays_max(state, cid, faction_id)
		var lp2: Array = emp.get("lac_pool", [])
		while (new_ship["lac_wings"] as Array).size() < max_b and not lp2.is_empty():
			(new_ship["lac_wings"] as Array).append(lp2.pop_front())
		emp["lac_pool"] = lp2
		if faction_id != state.player_faction and (new_ship["lac_wings"] as Array).is_empty():
			var def_w := ["shrike_lac", "shrike_lac", "ferret_lac", "ferret_lac", "katana_lac", "katana_lac"]
			for wi in range(mini(max_b, def_w.size())):
				(new_ship["lac_wings"] as Array).append({"class_id": def_w[wi], "craft_alive": 6, "mag_pct": 100.0})
	var sys_name := str((state.systems[sys_id] as Dictionary)["name"])
	var yname := str((state.systems[sys_id] as Dictionary).get("yard_name", "Shipyard"))
	var dest_flt: Dictionary = {}
	if target_fid != "":
		if state.fleets.has(target_fid) and str((state.fleets[target_fid] as Dictionary).get("faction", "")) == faction_id:
			var cand: Dictionary = state.fleets[target_fid]
			if str(cand.get("transit_to", "")) == "" and str(cand.get("system_id", "")) == sys_id:
				dest_flt = cand
			else:
				# Build 271: Target fleet is elsewhere or in transit — launch a delivery squadron and auto-plot transit!
				var t_name := str(cand.get("name", "Task Force"))
				var del_dest := str(cand.get("transit_to", "")) if str(cand.get("transit_to", "")) != "" else str(cand.get("system_id", ""))
				var del_flt: Dictionary = state._create_fleet(faction_id, "Delivery -> %s" % t_name, sys_id, "guard", [new_ship])
				del_flt["delivery_target_fleet_id"] = target_fid
				del_flt["delivery_target_name"] = t_name
				var routed: bool = false
				if del_dest != "" and del_dest != sys_id and state.systems.has(del_dest):
					routed = state.order_fleet_move(str(del_flt["id"]), del_dest)
				if faction_id == state.player_faction:
					var dest_lbl: String = str((state.systems[del_dest] as Dictionary).get("name", del_dest)) if state.systems.has(del_dest) else "target"
					if routed:
						state.add_log("BuShips DELIVERY: %s (%s) launched from %s — en route to join %s at %s!" % [
							str(new_ship["name"]), state.class_label_for(cid), yname, t_name, dest_lbl], "info")
					else:
						state.add_log("BuShips DELIVERY: %s (%s) launched from %s awaiting safe route to %s." % [
							str(new_ship["name"]), state.class_label_for(cid), yname, t_name], "info")
				return
		else:
			# Build 271: Assigned fleet was lost/disbanded before commissioning — fall back to a Reserve Fleet!
			for flt_r in state.fleets_in_system(sys_id):
				if str(flt_r.get("faction", "")) == faction_id and bool(flt_r.get("is_reserve_fleet", false)) and (flt_r["ships"] as Array).size() < 48:
					dest_flt = flt_r
					break
			if dest_flt.is_empty():
				dest_flt = state._create_fleet(faction_id, "%s Reserve Fleet" % sys_name, sys_id, "guard", [])
				dest_flt["is_reserve_fleet"] = true
			(dest_flt["ships"] as Array).append(new_ship)
			if faction_id == state.player_faction and is_auto_shakedown_enabled(state, faction_id) and str(dest_flt.get("transit_to", "")) == "" and state.is_system_friendly_port(faction_id, sys_id):
				state.start_shakedown_cruise(str(dest_flt["id"]), sys_id)
			if faction_id == state.player_faction:
				state.add_log("BuShips RESERVE FALLBACK: %s (%s) launched from %s — assigned fleet no longer exists; joined %s." % [
					str(new_ship["name"]), state.class_label_for(cid), yname, str(dest_flt["name"])], "info")
			return
	if dest_flt.is_empty():
		if faction_id != state.player_faction:
			# Packet 01 (Build 394): Route newly built AI warships into mobile patrol squadrons
			# (capping local guard fleets at 4 hulls) so AI empires deploy their navy instead of
			# trapping every new capital ship in immobile shipyard guard fleets forever.
			for flt_p in state.fleets_in_system(sys_id):
				if str(flt_p.get("faction", "")) == faction_id and str(flt_p.get("role", "patrol")) != "guard" and str(flt_p.get("delivery_target_fleet_id", "")) == "" and (flt_p["ships"] as Array).size() < 18:
					dest_flt = flt_p
					break
			if dest_flt.is_empty():
				for flt_g in state.fleets_in_system(sys_id):
					if str(flt_g.get("faction", "")) == faction_id and str(flt_g.get("role", "patrol")) == "guard" and str(flt_g.get("delivery_target_fleet_id", "")) == "" and (flt_g["ships"] as Array).size() < 4:
						dest_flt = flt_g
						break
			if dest_flt.is_empty():
				dest_flt = state._create_fleet(faction_id, "%s Battle Squadron" % sys_name, sys_id, "patrol", [])
		else:
			# Join existing Reserve Fleet or first friendly orbiting fleet at this shipyard if under 48 ships
			for flt in state.fleets_in_system(sys_id):
				if str(flt.get("faction", "")) == faction_id and str(flt.get("delivery_target_fleet_id", "")) == "" and (flt["ships"] as Array).size() < 48:
					dest_flt = flt
					break
			if dest_flt.is_empty():
				dest_flt = state._create_fleet(faction_id, "%s Reserve Fleet" % sys_name, sys_id, "guard", [])
				dest_flt["is_reserve_fleet"] = true
	(dest_flt["ships"] as Array).append(new_ship)
	if faction_id == state.player_faction and is_auto_shakedown_enabled(state, faction_id) and str(dest_flt.get("transit_to", "")) == "" and state.is_system_friendly_port(faction_id, sys_id):
		state.start_shakedown_cruise(str(dest_flt["id"]), sys_id)
	if faction_id == state.player_faction:
		var clbl_c: String = str(state.class_label_for(cid)).to_upper()
		var is_cap_c: bool = float(state.CLASS_POWER.get(cid, 0.0)) >= 55.0 or clbl_c.contains(" BC") or clbl_c.contains(" BB") or clbl_c.contains(" SD") or clbl_c.contains(" CLAC") or clbl_c.contains(" DN")
		if is_cap_c:
			state.queue_stinger("capital_commissioned")
		state.add_log("BuShips COMMISSIONING: %s (%s) launched from %s into %s [SHAKEDOWN — right-click a friendly star for 90d shakedown cruise]!" % [
			str(new_ship["name"]), state.class_label_for(cid), yname, str(dest_flt["name"])], "info")


static func process_fleet_deliveries(state) -> void:
	var fids: Array = state.fleets.keys()
	for fid_raw in fids:
		var fid: String = str(fid_raw)
		if not state.fleets.has(fid):
			continue
		var flt: Dictionary = state.fleets[fid]
		var tfid: String = str(flt.get("delivery_target_fleet_id", ""))
		if tfid == "":
			continue
		if str(flt.get("transit_to", "")) != "" or not (flt.get("route", []) as Array).is_empty():
			continue
		var fac: String = str(flt.get("faction", ""))
		var cur_sid: String = str(flt.get("system_id", ""))
		var ships_d: Array = flt.get("ships", []) as Array
		if ships_d.is_empty():
			state.fleets.erase(fid)
			state.invalidate_fleet_cache()
			continue
		var lead_name: String = str((ships_d[0] as Dictionary).get("name", "Warship"))
		if state.fleets.has(tfid) and str((state.fleets[tfid] as Dictionary).get("faction", "")) == fac:
			var tflt: Dictionary = state.fleets[tfid]
			var t_sid: String = str(tflt.get("transit_to", "")) if str(tflt.get("transit_to", "")) != "" else str(tflt.get("system_id", ""))
			if str(tflt.get("transit_to", "")) == "" and str(tflt.get("system_id", "")) == cur_sid:
				for sh_d in ships_d:
					(tflt["ships"] as Array).append(sh_d)
				state.fleets.erase(fid)
				state.invalidate_fleet_cache()
				if fac == state.player_faction and is_auto_shakedown_enabled(state, fac) and state.is_system_friendly_port(fac, cur_sid):
					state.start_shakedown_cruise(tfid, cur_sid)
				if fac == state.player_faction:
					var sname_a: String = str((state.systems.get(cur_sid, {}) as Dictionary).get("name", cur_sid))
					state.add_log("BuShips DELIVERY COMPLETE: %s joined %s at %s!" % [lead_name, str(tflt.get("name", "Fleet")), sname_a], "info")
			elif t_sid != "" and t_sid != cur_sid and state.systems.has(t_sid):
				state.order_fleet_move(fid, t_sid)
		else:
			# Target fleet was lost while delivery was en route -> join or become Reserve Fleet
			var old_tname: String = str(flt.get("delivery_target_name", "assigned fleet"))
			flt.erase("delivery_target_fleet_id")
			flt.erase("delivery_target_name")
			var res_flt: Dictionary = {}
			for cand_r in state.fleets_in_system(cur_sid):
				if str(cand_r.get("id", "")) != fid and str(cand_r.get("faction", "")) == fac and bool(cand_r.get("is_reserve_fleet", false)):
					res_flt = cand_r
					break
			var cur_sname: String = str((state.systems.get(cur_sid, {}) as Dictionary).get("name", cur_sid))
			if not res_flt.is_empty():
				for sh_r in ships_d:
					(res_flt["ships"] as Array).append(sh_r)
				state.fleets.erase(fid)
				state.invalidate_fleet_cache()
				if fac == state.player_faction:
					state.add_log("BuShips RESERVE FALLBACK: %s's target (%s) was lost; joined %s." % [lead_name, old_tname, str(res_flt["name"])], "info")
			else:
				flt["name"] = "%s Reserve Fleet" % cur_sname
				flt["is_reserve_fleet"] = true
				if fac == state.player_faction:
					state.add_log("BuShips RESERVE FALLBACK: %s's target (%s) was lost; formed %s." % [lead_name, old_tname, str(flt["name"])], "info")


static func _complete_refit(state, faction_id: String, sys_id: String, job: Dictionary) -> void:
	var loc := BuPersType.find_ship_by_uid(state, faction_id, str(job.get("ship_uid", "")))
	if loc.is_empty():
		return
	var ship: Dictionary = loc["ship"]
	var emp: Dictionary = state.empires.get(faction_id, {})
	var job_kind: String = str(job.get("kind", ""))
	var is_tech_refit: bool = (job_kind == "tech_refit")
	var is_slep: bool = (job_kind == "slep")
	var tgt_cid := str(job.get("target_class", ""))
	# Build 353: Every completed refit (quick tech refit, SLEP, or class modernization) brings ship to current BuRes tech.
	if not emp.is_empty():
		ship["tech_levels"] = BuResType.empire_ship_tech_snapshot(emp)
	if is_tech_refit:
		ship["refitting"] = false
		if faction_id == state.player_faction:
			var s_d: Dictionary = state.systems.get(sys_id, {}) as Dictionary
			var fac_name: String = str(s_d.get("yard_name", "")) if bool(s_d.get("shipyard", false)) else ("%s Depot" % str(s_d.get("name", "System")))
			if fac_name == "":
				fac_name = "%s Shipyard" % str(s_d.get("name", "System"))
			var psum: String = str(job.get("pending_summary", "BuRes tech"))
			state.add_log("BuShips TECH REFIT COMPLETE: %s at %s upgraded to current BuRes tech (%s)!" % [
				str(ship["name"]), fac_name, psum], "info")
		return
	if is_slep:
		ship["slep_mark"] = clampi(int(job.get("target_slep_mark", 2)), 1, 5)
	elif tgt_cid != "":
		ship["class_id"] = tgt_cid
	ship["hull_pct"] = 100.0
	ship["refitting"] = false
	var new_cap := BuLogType.ship_magazine_capacity(state, ship)
	if ship.has("ordnance") and typeof(ship["ordnance"]) == TYPE_DICTIONARY and not (ship["ordnance"] as Dictionary).is_empty():
		var cur_ord: Dictionary = ship["ordnance"]
		var cur_tot := MissileTypesType.total_stocks(cur_ord)
		if cur_tot > new_cap:
			var overflow := cur_tot - new_cap
			for mt in ["standard", "probe", "extended", "ew", "stealth"]:
				if overflow <= 0:
					break
				var have_m := maxi(0, int(cur_ord.get(mt, 0)))
				var ret_m := mini(have_m, overflow)
				if ret_m > 0:
					cur_ord[mt] = have_m - ret_m
					overflow -= ret_m
					if not emp.is_empty():
						BuLogType.add_empire_missiles(emp, mt, ret_m)
		ship["ordnance"] = MissileTypesType.sanitize_stocks(cur_ord, new_cap)
	else:
		BuLogType.ensure_ship_ordnance(state, ship, faction_id)
	var final_ord: Dictionary = ship.get("ordnance", {})
	ship["mag_pct"] = clampf(100.0 * float(MissileTypesType.total_stocks(final_ord)) / float(maxi(1, new_cap)), 0.0, 100.0) if new_cap > 0 else 100.0
	if faction_id == state.player_faction:
		var yname := str((state.systems[sys_id] as Dictionary).get("yard_name", "Shipyard"))
		if is_slep:
			state.add_log("BuShips SLEP COMPLETE: %s exited %s modernized to Mk.%d (veteran crew & wardroom retained)!" % [
				str(ship["name"]), yname, int(ship.get("slep_mark", 2))], "info")
		else:
			state.add_log("BuShips REFIT COMPLETE: %s exited %s modernized to %s (veteran crew & wardroom retained)!" % [
				str(ship["name"]), yname, state.class_label_for(tgt_cid)], "info")


static func _ensure_ai_pod_design(state, faction_id: String, emp: Dictionary) -> String:
	if not BuResType.pod_layers_unlocked(emp):
		return ""
	for did in state.custom_designs.keys():
		var cd: Dictionary = state.custom_designs[did]
		if str(cd.get("faction", "")) == faction_id and str(cd.get("architecture", "")) == ShipDesignerType.ARCH_POD_LAYER:
			return str(did)
	var specs := {
		"manticore": {"frame": "sd", "name": "Medusa-Mod"},
		"haven": {"frame": "sd", "name": "Sovereign-P"},
		"andermani": {"frame": "bc", "name": "Derfflinger-P"},
		"silesia": {"frame": "bc", "name": "Krakow-P"},
	}
	var sp: Dictionary = specs.get(faction_id, {"frame": "bc", "name": "Vanguard-P"})
	var design := ShipDesignerType.make_default_design(str(sp["frame"]), faction_id, ShipDesignerType.ARCH_POD_LAYER)
	design["name"] = str(sp["name"])
	var reg: Dictionary = state.register_custom_design(design)
	if bool(reg.get("ok", false)):
		var new_id := str(reg.get("id", ""))
		var fshort := str((state.FACTION_DEFS.get(faction_id, {}) as Dictionary).get("short", faction_id))
		state.add_log("ONI INTEL: %s Bureau of Ships unveiled a new Pod-Layer warship class (%s)!" % [fshort, state.class_label_for(new_id)], "alert")
		return new_id
	return ""


static func _ai_role_bucket(sp: Dictionary) -> String:
	if bool(sp.get("clac_carrier", false)):
		return "clac"
	if bool(sp.get("is_lac_squadron", false)):
		return "lac"
	if bool(sp.get("q_ship", false)):
		return "qship"
	var role_s: String = str(sp.get("role", "CL"))
	if role_s == "FG" or role_s == "DD":
		return "escort"
	if role_s == "BC" or role_s == "BB" or role_s == "SD" or bool(sp.get("pod_layer", false)):
		return "capital"
	return "cruiser"


static func monthly_ai_production(state) -> void:
	var doc_targets: Dictionary = {
		"manticore": {"escort": 0.20, "cruiser": 0.40, "capital": 0.32, "clac": 0.08},
		"haven": {"escort": 0.22, "cruiser": 0.38, "capital": 0.36, "clac": 0.04},
		"andermani": {"escort": 0.18, "cruiser": 0.48, "capital": 0.30, "clac": 0.04},
		"silesia": {"escort": 0.32, "cruiser": 0.46, "capital": 0.18, "clac": 0.04},
	}
	for fid_raw in state.PLAYABLE_FACTIONS:
		var fid: String = str(fid_raw)
		if fid == str(state.player_faction) or not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		if float(emp.get("debt_cr", 0.0)) > 0.01:
			continue
		var ai_pod_id: String = _ensure_ai_pod_design(state, fid, emp)
		# Build 353: AI docked fleets at friendly Shipyards/Depots automatically undergo quick BuRes tech refits.
		if float(emp.get("treasury", 0.0)) >= 600.0 and int(emp.get("spares", 0)) >= 120:
			for flt_tr_id in state.fleets.keys():
				var flt_tr: Dictionary = state.fleets[flt_tr_id]
				if str(flt_tr.get("faction", "")) != fid or str(flt_tr.get("transit_to", "")) != "":
					continue
				var tr_sid: String = str(flt_tr.get("system_id", ""))
				if not state.systems.has(tr_sid):
					continue
				var tr_sys: Dictionary = state.systems[tr_sid] as Dictionary
				if not is_tech_refit_facility(tr_sys, fid):
					continue
				var max_b_tr: int = refit_bays_max(tr_sys) if bool(tr_sys.get("shipyard", false)) else 1
				if (tr_sys.get("refit_queue", []) as Array).size() >= max_b_tr:
					continue
				for sh_tr_raw in (flt_tr.get("ships", []) as Array):
					var sh_tr: Dictionary = sh_tr_raw as Dictionary
					var prev_tr: Dictionary = tech_refit_preview(state, fid, sh_tr, tr_sys)
					if bool(prev_tr.get("can_refit", false)):
						queue_tech_refit(state, fid, tr_sid, str(flt_tr_id), str(sh_tr.get("uid", "")))
						if (tr_sys.get("refit_queue", []) as Array).size() >= max_b_tr:
							break
		if float(emp.get("treasury", 0.0)) < 1000.0 or int(emp.get("spares", 0)) < 220:
			continue

		var owned_sys_cnt: int = 0
		var yard_ids: Array = []
		for sid_k in state.systems.keys():
			var sid_s: String = str(sid_k)
			var sd: Dictionary = state.systems[sid_s] as Dictionary
			if str(sd.get("owner", "")) == fid:
				owned_sys_cnt += 1
				if bool(sd.get("shipyard", false)):
					yard_ids.append(sid_s)
		if owned_sys_cnt <= 0 or yard_ids.is_empty():
			continue

		var at_war: bool = false
		for other_f in state.PLAYABLE_FACTIONS:
			var o_str: String = str(other_f)
			if o_str != fid and state.empires.has(o_str) and bool(state.is_hostile(fid, o_str)):
				at_war = true
				break

		var cap_ships: int = clampi(12 + owned_sys_cnt * 3, 18, 56)
		var counts: Dictionary = {"escort": 0, "cruiser": 0, "capital": 0, "clac": 0, "lac": 0, "qship": 0}
		var ship_total: int = 0
		for flt_id in state.fleets.keys():
			var flt: Dictionary = state.fleets[flt_id]
			if str(flt.get("faction", "")) != fid:
				continue
			for sh_item in (flt.get("ships", []) as Array):
				var sh_d: Dictionary = sh_item
				var sp_sh: Dictionary = class_spec_for_state(state, str(sh_d.get("class_id", "falcon")), fid)
				var bkt_sh: String = _ai_role_bucket(sp_sh)
				counts[bkt_sh] = int(counts.get(bkt_sh, 0)) + 1
				ship_total += 1
		for y_sid in yard_ids:
			var ys: Dictionary = state.systems[y_sid] as Dictionary
			for q_item in (ys.get("build_queue", []) as Array):
				var qd: Dictionary = q_item
				var sp_q: Dictionary = class_spec_for_state(state, str(qd.get("class_id", "falcon")), fid)
				var bkt_q: String = _ai_role_bucket(sp_q)
				counts[bkt_q] = int(counts.get(bkt_q, 0)) + 1
				ship_total += 1
		var has_modern_era: bool = BuResType.era2_bc_unlocked(emp) or BuResType.era2_bb_unlocked(emp) or BuResType.pod_layers_unlocked(emp) or BuResType.clac_unlocked(emp)
		if ship_total >= cap_ships:
			# Build 237: In peacetime with higher-era hulls unlocked, retire an obsolete Era I hull at a friendly yard so AI fleets modernize.
			if (not at_war) and has_modern_era:
				var retire_uid: String = ""
				var retire_bkt: String = ""
				for flt_id_r in state.fleets.keys():
					var flt_r: Dictionary = state.fleets[flt_id_r]
					if str(flt_r.get("faction", "")) != fid or str(flt_r.get("transit_to", "")) != "":
						continue
					var f_sid: String = str(flt_r.get("system_id", ""))
					if not yard_ids.has(f_sid):
						continue
					for sh_r_raw in (flt_r.get("ships", []) as Array):
						var sh_r: Dictionary = sh_r_raw
						if bool(sh_r.get("refitting", false)) or bool(sh_r.get("mothballed", false)):
							continue
						var sp_r: Dictionary = class_spec_for_state(state, str(sh_r.get("class_id", "falcon")), fid)
						if int(sp_r.get("era_tier", 1)) <= 1 and not bool(sp_r.get("is_lac_squadron", false)):
							retire_uid = str(sh_r.get("uid", ""))
							retire_bkt = _ai_role_bucket(sp_r)
							break
					if retire_uid != "":
						break
				if retire_uid != "":
					var scr_res: Dictionary = scrap_ship(state, fid, retire_uid)
					if bool(scr_res.get("ok", false)):
						counts[retire_bkt] = maxi(0, int(counts.get(retire_bkt, 0)) - 1)
						ship_total -= 1
			if ship_total >= cap_ships:
				continue

		# AI Tier-2 shipyard expansion gated on unlocked Era II+ hulls or high treasury surplus
		var can_upgrade_t2: bool = has_modern_era or float(emp.get("treasury", 0.0)) > 2200.0
		if can_upgrade_t2 and float(emp.get("treasury", 0.0)) >= 1400.0 and int(emp.get("spares", 0)) >= 260 and state.rng.randf() < 0.15:
			for y_up in yard_ids:
				var ys_up: Dictionary = state.systems[y_up] as Dictionary
				if int(ys_up.get("yard_tier", 1)) < 2:
					upgrade_shipyard_tier(state, fid, str(y_up))
					break
		# Build 282: Wartime AI Private Yard Charter surge vs. Peacetime Defense Industry investment
		if at_war and float(emp.get("treasury", 0.0)) >= 950.0 and state.rng.randf() < 0.20:
			for y_ch in yard_ids:
				var ys_ch: Dictionary = state.systems[y_ch] as Dictionary
				if float(ys_ch.get("charter_days_left", 0.0)) <= PRIVATE_CHARTER_RENEW_WINDOW:
					charter_private_yard(state, fid, str(y_ch))
					break
		elif (not at_war) and float(emp.get("treasury", 0.0)) >= 1050.0 and int(emp.get("spares", 0)) >= 220 and state.rng.randf() < 0.18:
			for sid_h_raw in state.systems.keys():
				var sid_h: String = str(sid_h_raw)
				var sh_sys: Dictionary = state.systems[sid_h] as Dictionary
				if str(sh_sys.get("owner", "")) != fid or not BuLogType.is_industrial_hub(sh_sys):
					continue
				if not (sh_sys.get("industry_build_job", {}) as Dictionary).is_empty():
					continue
				var ord_l: int = int(sh_sys.get("ordnance_works_lv", 0))
				var fnd_l: int = int(sh_sys.get("spares_foundry_lv", 0))
				if ord_l >= BuLogType.MAX_INDUSTRY_LEVEL and fnd_l >= BuLogType.MAX_INDUSTRY_LEVEL:
					continue
				var pick_k: String = "ordnance" if ord_l <= fnd_l else "spares"
				var i_res: Dictionary = BuLogType.upgrade_defense_industry(state, fid, sid_h, pick_k)
				if bool(i_res.get("ok", false)):
					break

		var pool: Array = ((state.FACTION_DEFS[fid] as Dictionary).get("ship_pool", []) as Array).duplicate()
		if ai_pod_id != "":
			pool.append(ai_pod_id)
		if pool.is_empty():
			continue

		var base_ratio: Dictionary = doc_targets.get(fid, {"escort": 0.24, "cruiser": 0.44, "capital": 0.28, "clac": 0.04}) as Dictionary
		var target_r: Dictionary = {
			"escort": float(base_ratio.get("escort", 0.24)) - (0.06 if at_war else 0.0),
			"cruiser": float(base_ratio.get("cruiser", 0.44)),
			"capital": float(base_ratio.get("capital", 0.28)) + (0.06 if at_war else 0.0),
			"clac": float(base_ratio.get("clac", 0.04)),
		}

		var bp: Dictionary = BuPersType.ensure_empire_bupers(state, fid)
		for sid in yard_ids:
			if ship_total >= cap_ships:
				break
			var s: Dictionary = state.systems[sid] as Dictionary
			var q_cap: int = mini(3, int(s.get("build_slips", 2))) if at_war else 2
			if (s.get("build_queue", []) as Array).size() >= q_cap:
				continue
			var avail_cr: float = float(emp.get("treasury", 0.0))
			var avail_sp: int = int(emp.get("spares", 0))
			var avail_crew: int = int(bp.get("crew_pool", 0))
			var yard_t: int = clampi(int(s.get("yard_tier", 1)), 1, 2)
			var denom: float = maxf(1.0, float(ship_total))
			var clac_cnt: int = int(counts.get("clac", 0))
			var lac_cnt: int = int(counts.get("lac", 0))
			var qship_cnt: int = int(counts.get("qship", 0))

			var pick_cid: String = ""
			var pick_bkt: String = ""
			var pick_cost: float = 0.0
			var best_score: float = -9999.0
			for raw_cid in pool:
				var cid_s: String = str(raw_cid)
				var sp: Dictionary = class_spec_for_state(state, cid_s, fid)
				var u_ai: Dictionary = BuResType.hull_unlock_status(emp, sp)
				if not bool(u_ai.get("unlocked", true)):
					continue
				if bool(sp.get("is_lac_squadron", false)) and (clac_cnt <= 0 or lac_cnt >= clac_cnt * 2):
					continue
				if bool(sp.get("q_ship", false)) and (at_war or qship_cnt >= 1):
					continue
				var cost_cr: float = float(sp["cost_cr"])
				if yard_t < int(sp["min_yard_tier"]) or avail_cr < cost_cr or avail_sp < int(sp["cost_spares"]) or avail_crew < int(sp["crew_req"]):
					continue
				var bkt: String = _ai_role_bucket(sp)
				var t_share: float = float(target_r.get(bkt, 0.05))
				var cur_share: float = float(int(counts.get(bkt, 0))) / denom
				var sc: float = (t_share - cur_share) * 100.0
				if bool(sp.get("pod_layer", false)) or str(cid_s) == ai_pod_id:
					sc += 22.0
				if bool(sp.get("clac_carrier", false)) and clac_cnt == 0:
					sc += 18.0
				sc += float(state.rng.randf_range(0.0, 12.0))
				if sc > best_score:
					best_score = sc
					pick_cid = cid_s
					pick_bkt = bkt
					pick_cost = cost_cr
			if pick_cid == "":
				continue
			var q_res: Dictionary = queue_ship(state, fid, str(sid), pick_cid, "")
			if bool(q_res.get("ok", false)):
				counts[pick_bkt] = int(counts.get(pick_bkt, 0)) + 1
				ship_total += 1
				if not at_war or float(emp.get("treasury", 0.0)) < pick_cost + 550.0:
					break
		# Build 262: AI Fleet Modernization — keep veteran orbiting hulls current with BuRes SLEP standard.
		if empire_slep_mark(emp) > 1 and float(emp.get("treasury", 0.0)) >= 1200.0 and int(emp.get("spares", 0)) >= 240:
			var ai_slep_done: bool = false
			for y_sid_m in yard_ids:
				var ys_m: Dictionary = state.systems[y_sid_m] as Dictionary
				if (ys_m.get("refit_queue", []) as Array).size() >= refit_bays_max(ys_m):
					continue
				for flt_m in state.fleets_in_system(str(y_sid_m)):
					if str(flt_m.get("faction", "")) != fid or str(flt_m.get("transit_to", "")) != "":
						continue
					for sh_m_raw in (flt_m.get("ships", []) as Array):
						var sh_m: Dictionary = sh_m_raw as Dictionary
						var prev_m: Dictionary = slep_preview(state, fid, sh_m)
						if bool(prev_m.get("can_slep", false)):
							var s_res: Dictionary = queue_slep_modernization(state, fid, str(y_sid_m), str(flt_m.get("id", "")), str(sh_m.get("uid", "")))
							if bool(s_res.get("ok", false)):
								ai_slep_done = true
								break
					if ai_slep_done:
						break
				if ai_slep_done:
					break


static func annual_yard_upkeep(state, faction_id: String) -> int:
	var total := 0
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == faction_id and bool(s.get("shipyard", false)):
			var slips := clampi(int(s.get("build_slips", 2)), 1, MAX_SLIPS_PER_YARD)
			var tier := clampi(int(s.get("yard_tier", 1)), 1, 2)
			total += YARD_BASE_ANNUAL_UPKEEP + maxi(0, slips - 2) * YARD_SLIP_ANNUAL_UPKEEP + (YARD_TIER2_ANNUAL_BONUS if tier >= 2 else 0)
	return total


static func annual_hull_upkeep(state, faction_id: String) -> Dictionary:
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var umult := float(fdef.get("upkeep_mult", 1.0))
	var total := 0.0
	var ship_count := 0
	var by_fleet: Array = []
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) != faction_id:
			continue
		var flt_cost := 0.0
		var ships: Array = flt.get("ships", [])
		for sh in ships:
			var sh_d: Dictionary = sh
			var spec := class_spec_for_state(state, str(sh_d.get("class_id", "falcon")), faction_id)
			var m_mult := 0.35 if bool(sh_d.get("mothballed", false)) else 1.0
			flt_cost += float(spec["upkeep_cr"]) * umult * m_mult
		total += flt_cost
		ship_count += ships.size()
		by_fleet.append({
			"fleet_id": str(flt_id),
			"name": str(flt.get("name", "Fleet")),
			"ships": ships.size(),
			"upkeep_cr": flt_cost,
		})
	return {"total_cr": total, "ship_count": ship_count, "by_fleet": by_fleet}


# Build 207: Prize Ship Disposition (Commission / Scrap / Reverse-Engineer via BuRes)
static func _locate_prize_in_yard(state, faction_id: String, sys_id: String, ship_uid: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id):
		return {}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) != faction_id or not bool(sys.get("shipyard", false)):
		return {}
	for flt in state.fleets_in_system(sys_id):
		if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
			continue
		var ships: Array = flt.get("ships", []) as Array
		for i in range(ships.size()):
			var sh: Dictionary = ships[i] as Dictionary
			if str(sh.get("uid", "")) == ship_uid and bool(sh.get("prize", false)):
				return {"fleet": flt, "ship": sh, "idx": i}
	return {}


static func _remove_prize_hull(state, flt: Dictionary, idx: int) -> void:
	var ships: Array = flt.get("ships", []) as Array
	if idx >= 0 and idx < ships.size():
		ships.remove_at(idx)
	flt["ships"] = ships
	if ships.is_empty():
		var fid: String = str(flt.get("id", ""))
		if fid != "" and state.fleets.has(fid):
			state.fleets.erase(fid)
	state.invalidate_fleet_cache()


static func commission_prize_ship(state, faction_id: String, sys_id: String, ship_uid: String) -> Dictionary:
	var found: Dictionary = _locate_prize_in_yard(state, faction_id, sys_id, ship_uid)
	if found.is_empty():
		return {"ok": false, "msg": "Prize ship must be orbiting a friendly shipyard."}
	var sh: Dictionary = found["ship"] as Dictionary
	var clean_name: String = str(sh.get("name", "Prize")).replace(" [Prize]", "").strip_edges()
	sh["name"] = clean_name
	sh["prize"] = false
	sh["shakedown_done"] = false
	sh["shakedown_days"] = 0.0
	var msg: String = "PRIZE COMMISSIONED: %s formally commissioned into active service ([SHAKEDOWN] required)." % clean_name
	if faction_id == state.player_faction:
		state.add_log(msg, "info")
	return {"ok": true, "msg": msg}


static func scrap_prize_ship(state, faction_id: String, sys_id: String, ship_uid: String) -> Dictionary:
	var found: Dictionary = _locate_prize_in_yard(state, faction_id, sys_id, ship_uid)
	if found.is_empty():
		return {"ok": false, "msg": "Prize ship must be orbiting a friendly shipyard."}
	var flt: Dictionary = found["fleet"] as Dictionary
	var sh: Dictionary = found["ship"] as Dictionary
	var idx: int = int(found["idx"])
	var sname: String = str(sh.get("name", "Prize"))
	var spec: Dictionary = class_spec_for_state(state, str(sh.get("class_id", "falcon")), faction_id)
	var cr_gain: int = maxi(25, roundi(float(spec.get("cost_cr", 80.0)) * 0.35))
	var sp_gain: int = maxi(8, roundi(float(spec.get("cost_cr", 80.0)) * 0.14))
	var emp: Dictionary = state.empires.get(faction_id, {})
	if not emp.is_empty():
		emp["treasury"] = float(emp.get("treasury", 0.0)) + float(cr_gain)
		emp["spares"] = int(emp.get("spares", 0)) + sp_gain
	_remove_prize_hull(state, flt, idx)
	var msg: String = "PRIZE SCRAPPED: %s broken up at yard (+%d Cr, +%d Spares)." % [sname, cr_gain, sp_gain]
	if faction_id == state.player_faction:
		state.add_log(msg, "logistics")
	return {"ok": true, "credits": cr_gain, "spares": sp_gain, "msg": msg}


static func reverse_engineer_prize_ship(state, faction_id: String, sys_id: String, ship_uid: String) -> Dictionary:
	var found: Dictionary = _locate_prize_in_yard(state, faction_id, sys_id, ship_uid)
	if found.is_empty():
		return {"ok": false, "msg": "Prize ship must be orbiting a friendly shipyard."}
	var flt: Dictionary = found["fleet"] as Dictionary
	var sh: Dictionary = found["ship"] as Dictionary
	var idx: int = int(found["idx"])
	var sname: String = str(sh.get("name", "Prize"))
	var orig_fac: String = str(sh.get("orig_faction", "haven"))
	var emp: Dictionary = state.empires.get(faction_id, {})
	var o_emp: Dictionary = state.empires.get(orig_fac, {})
	if emp.is_empty():
		return {"ok": false, "msg": "Empire data unavailable."}
	var my_br: Dictionary = BuResType.ensure_empire_bures(emp, faction_id)
	var my_lv: Dictionary = my_br["levels"] as Dictionary
	var my_inv: Dictionary = my_br["invested"] as Dictionary
	var best_field: String = ""
	var best_lead: int = 0
	if not o_emp.is_empty():
		var o_br: Dictionary = BuResType.ensure_empire_bures(o_emp, orig_fac)
		var o_lv: Dictionary = o_br["levels"] as Dictionary
		for f_k in BuResType.FIELD_ORDER:
			var f_s: String = str(f_k)
			var cur_m: int = int(my_lv.get(f_s, 0))
			if cur_m >= BuResType.MAX_LEVEL:
				continue
			var lead: int = int(o_lv.get(f_s, 0)) - cur_m
			if lead > best_lead:
				best_lead = lead
				best_field = f_s
	if best_field == "":
		for f_k2 in ["missiles", "sensors", "defenses", "propulsion", "energy", "logistics"]:
			if int(my_lv.get(f_k2, 0)) < BuResType.MAX_LEVEL:
				best_field = f_k2
				break
	if best_field == "":
		return {"ok": false, "msg": "BuRes has already mastered all technology fields — consider Commissioning or Scrapping %s." % sname}
	var cur_lv: int = int(my_lv.get(best_field, 0))
	var thresh: float = BuResType.next_level_threshold(cur_lv, 1.0)
	var rp_ratio: float = 0.62 if best_lead > 0 else 0.28
	var rp_gain: float = thresh * rp_ratio
	my_inv[best_field] = float(my_inv.get(best_field, 0.0)) + rp_gain
	var f_lbl: String = str((BuResType.FIELD_DEFS.get(best_field, {}) as Dictionary).get("short", best_field.capitalize()))
	var leveled_up: bool = false
	if float(my_inv[best_field]) >= thresh and cur_lv < BuResType.MAX_LEVEL:
		my_lv[best_field] = cur_lv + 1
		my_inv[best_field] = maxf(0.0, float(my_inv[best_field]) - thresh)
		leveled_up = true
	_remove_prize_hull(state, flt, idx)
	var msg: String = ""
	if leveled_up:
		msg = "BuRes REVERSE-ENGINEERING BREAKTHROUGH: Dismantling %s yielded %s Lv %d!" % [sname, f_lbl, int(my_lv[best_field])]
	elif best_lead > 0:
		msg = "BuRes REVERSE-ENGINEERING: Dismantled %s — enemy tech lead boosted %s research by +%d%%!" % [sname, f_lbl, roundi(rp_ratio * 100.0)]
	else:
		msg = "BuRes REVERSE-ENGINEERING: Dismantled %s — foreign engineering insights boosted %s by +%d%%." % [sname, f_lbl, roundi(rp_ratio * 100.0)]
	if faction_id == state.player_faction:
		state.add_log(msg, "info")
	return {"ok": true, "field": best_field, "leveled_up": leveled_up, "msg": msg}


# Build 340: Silesian Confederacy signature lever — Hire Privateer Squadron (instant 2-ship patrol squadron)
static func privateer_cooldown_remaining(state, faction_id: String) -> float:
	if state == null or not state.empires.has(faction_id):
		return 0.0
	var emp: Dictionary = state.empires[faction_id]
	var cd_day: float = float(emp.get("privateer_cd_day", -1.0))
	return maxf(0.0, cd_day - float(state.day_float))


static func hire_privateer_squadron(state, faction_id: String, sys_id: String = "") -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	if not EmpireIdentityType.get_bool(faction_id, "can_hire_privateers", false):
		return {"ok": false, "msg": "Privateer letters of marque are not available under this empire's doctrine."}
	var rem: float = privateer_cooldown_remaining(state, faction_id)
	if rem > 0.01:
		return {"ok": false, "msg": "Privateer recruitment on cooldown (%d days remaining)." % ceili(rem)}
	var emp: Dictionary = state.empires[faction_id]
	var cost_cr: int = EmpireIdentityType.get_int(faction_id, "privateer_cost", 320)
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Need %d Cr to commission a Privateer Squadron." % cost_cr}
	var target_sys: String = sys_id
	if target_sys == "" or not state.systems.has(target_sys) or str((state.systems[target_sys] as Dictionary).get("owner", "")) != faction_id:
		target_sys = ""
		for sid_k in state.systems.keys():
			var s_d: Dictionary = state.systems[sid_k]
			if str(s_d.get("owner", "")) == faction_id:
				if target_sys == "" or bool(s_d.get("shipyard", false)):
					target_sys = str(sid_k)
					if bool(s_d.get("shipyard", false)):
						break
	if target_sys == "":
		return {"ok": false, "msg": "No friendly star system available to muster privateers."}
	var cd_days: float = EmpireIdentityType.get_float(faction_id, "privateer_cooldown_days", 180.0)
	emp["treasury"] = float(emp.get("treasury", 0.0)) - float(cost_cr)
	emp["privateer_cd_day"] = float(state.day_float) + cd_days
	var flt: Dictionary = state._create_fleet(faction_id, "Privateer Squadron", target_sys, "patrol", ["wroclaw", "cheslav"])
	for sh_v in (flt.get("ships", []) as Array):
		var sh_d: Dictionary = sh_v
		sh_d["shakedown_done"] = true
	state.invalidate_fleet_cache()
	var sname: String = str((state.systems[target_sys] as Dictionary).get("name", target_sys))
	if faction_id == str(state.player_faction):
		state.add_log("PRIVATEER MARQUE: Hired Privateer Squadron (CL + DD) at %s for %d Cr (%d-day cooldown)." % [sname, cost_cr, roundi(cd_days)], "econ")
	return {"ok": true, "fleet_id": str(flt.get("id", "")), "msg": "Privateer Squadron mustered at %s!" % sname}


# Packet 16 (Build 415): Late-game Anti-Tedium QOL — Auto-Shakedown on Commission & 1-Click Fleet Reinforce.
static func is_auto_shakedown_enabled(state, faction_id: String) -> bool:
	if not state.empires.has(faction_id):
		return false
	return bool((state.empires[faction_id] as Dictionary).get("auto_shakedown", false))


static func toggle_auto_shakedown(state, faction_id: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {"ok": false, "enabled": false, "msg": "Invalid empire."}
	var emp: Dictionary = state.empires[faction_id]
	var nxt: bool = not bool(emp.get("auto_shakedown", false))
	emp["auto_shakedown"] = nxt
	var msg := "Auto-Shakedown on Commission ENABLED — newly launched & delivered hulls will start 90d shakedown automatically at friendly ports." if nxt else "Auto-Shakedown on Commission DISABLED."
	if faction_id == state.player_faction:
		state.add_log("BuShips: %s" % msg, "info")
	return {"ok": true, "enabled": nxt, "msg": msg}


static func reinforce_fleet_lost_hulls(state, faction_id: String, fleet_id: String) -> Dictionary:
	if not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "queued": 0, "remaining": 0, "msg": "Invalid fleet or empire."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "queued": 0, "remaining": 0, "msg": "Fleet does not belong to your empire."}
	var lost_arr: Array = flt.get("lost_hulls", []) as Array
	if lost_arr.is_empty():
		return {"ok": false, "queued": 0, "remaining": 0, "msg": "No recorded lost hulls to replace for %s." % str(flt.get("name", "Fleet"))}
	# Gather owned shipyards sorted by yard tier desc, then queue depth asc.
	var yards: Array = []
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == faction_id and bool(s.get("shipyard", false)):
			yards.append(sid)
	if yards.is_empty():
		return {"ok": false, "queued": 0, "remaining": lost_arr.size(), "msg": "No owned shipyards available to queue replacement hulls."}
	var queued := 0
	var remaining: Array = []
	var last_err := ""
	for cid_raw in lost_arr:
		var cid: String = str(cid_raw)
		var spec: Dictionary = SHIP_CATALOG.get(cid, {}) as Dictionary
		var min_t: int = int(spec.get("min_yard_tier", 1))
		var best_sid := ""
		var best_score := 999999
		for ysid_raw in yards:
			var ysid: String = str(ysid_raw)
			var ys: Dictionary = state.systems[ysid]
			var ytier: int = int(ys.get("yard_tier", 1))
			if ytier < min_t:
				continue
			var qlen: int = (ys.get("build_queue", []) as Array).size()
			var sc: int = qlen * 10 - ytier
			if sc < best_score:
				best_score = sc
				best_sid = ysid
		if best_sid == "":
			remaining.append(cid)
			last_err = "No Tier %d+ shipyard for %s." % [min_t, state.class_label_for(cid)]
			continue
		var qres: Dictionary = queue_ship(state, faction_id, best_sid, cid, fleet_id)
		if bool(qres.get("ok", false)):
			queued += 1
		else:
			remaining.append(cid)
			last_err = str(qres.get("msg", "Unable to queue hull."))
	flt["lost_hulls"] = remaining
	if queued <= 0:
		return {"ok": false, "queued": 0, "remaining": remaining.size(), "msg": "Could not queue replacements: %s" % last_err}
	var msg := "Queued %d replacement hull(s) for %s across owned shipyards%s." % [
		queued, str(flt.get("name", "Fleet")),
		(" (%d deferred: %s)" % [remaining.size(), last_err]) if not remaining.is_empty() else ""]
	if faction_id == state.player_faction:
		state.add_log("BuShips REINFORCE: %s" % msg, "info")
	return {"ok": true, "queued": queued, "remaining": remaining.size(), "msg": msg}
