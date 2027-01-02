# Build 109 (Slice 2): Bureau of Research (BuRes) — Undirected R&D % Budget Sliders & Breakthroughs.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuResSystem
extends RefCounted

const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const BalanceDataType = preload("res://scripts/strategic/strategic_balance_data.gd")

const FIELD_ORDER := ["propulsion", "missiles", "energy", "defenses", "sensors", "logistics"]
const SHIP_TECH_FIELDS := ["propulsion", "missiles", "energy", "defenses", "sensors"]
const MIN_RD_BUDGET_PCT := 0.0
const MAX_RD_BUDGET_PCT := 35.0

# Build 419 (Packet 20): BuRes balance parameters loaded from data/strategic/bures_balance.json.
static var MAX_LEVEL: int = 5
static var REPEATABLE_MAX_LEVEL: int = 20
static var REPEATABLE_BONUS_PER_LV: float = 0.02
static var BASE_MONTHLY_LAB_FLOOR: float = 18.0
static var FACTION_RP_MULT: Dictionary = {}
static var CAMPAIGN_SCALE_RP_MULT: Dictionary = {}
static var DIFFICULTY_AI_RD_MULT: Dictionary = {}
static var FACTION_DOCTRINE_ALLOC: Dictionary = {}


static func _static_init() -> void:
	reload_balance_data()


static func reload_balance_data() -> void:
	var cfg: Dictionary = BalanceDataType.get_bures_balance({})
	MAX_LEVEL = int(cfg.get("max_level", 5))
	REPEATABLE_MAX_LEVEL = int(cfg.get("repeatable_max_level", 20))
	REPEATABLE_BONUS_PER_LV = float(cfg.get("repeatable_bonus_per_lv", 0.02))
	BASE_MONTHLY_LAB_FLOOR = float(cfg.get("base_monthly_lab_floor", 18.0))
	var f_rp: Dictionary = cfg.get("faction_rp_mult", {}) as Dictionary
	FACTION_RP_MULT = f_rp if not f_rp.is_empty() else {"manticore": 1.28, "andermani": 1.08, "silesia": 0.94, "haven": 0.80}
	var c_rp: Dictionary = cfg.get("campaign_scale_rp_mult", {}) as Dictionary
	CAMPAIGN_SCALE_RP_MULT = c_rp if not c_rp.is_empty() else {"quick": 1.65, "standard": 1.25, "grand": 1.00}
	var d_rd: Dictionary = cfg.get("difficulty_ai_rd_mult", {}) as Dictionary
	DIFFICULTY_AI_RD_MULT = d_rd if not d_rd.is_empty() else {"ensign": 0.80, "commodore": 1.00, "admiral": 1.20}
	var f_doc: Dictionary = cfg.get("faction_doctrine_alloc", {}) as Dictionary
	FACTION_DOCTRINE_ALLOC = f_doc if not f_doc.is_empty() else {
		"manticore": {"propulsion": 14.0, "missiles": 24.0, "energy": 14.0, "defenses": 22.0, "sensors": 14.0, "logistics": 12.0},
		"haven": {"propulsion": 20.0, "missiles": 18.0, "energy": 16.0, "defenses": 14.0, "sensors": 10.0, "logistics": 22.0},
		"andermani": {"propulsion": 22.0, "missiles": 16.0, "energy": 22.0, "defenses": 14.0, "sensors": 12.0, "logistics": 14.0},
		"silesia": {"propulsion": 16.0, "missiles": 14.0, "energy": 14.0, "defenses": 16.0, "sensors": 18.0, "logistics": 22.0},
	}

const FIELD_DEFS := {
	"propulsion": {
		"label": "Propulsion & Impellers",
		"short": "Propulsion",
		"summary": "+4% transit speed/lv; Lv 1 unlocks Era II Heavy CL & BC; +5% accel Lv 2 & 4; Lv 3 (+Log Lv 2) unlocks CLACs & Strike LACs",
	},
	"missiles": {
		"label": "Missiles & Pods",
		"short": "Missiles",
		"summary": "+5% fleet power/lv; Lv 3 unlocks Era III Pod-Layer (P) hulls (Roland DD-P, Medusa SD-P) & -1 MQL; +10% endurance Lv 5",
	},
	"energy": {
		"label": "Energy Weapons",
		"short": "Energy",
		"summary": "+4% fleet power/lv; +1 tactical beam damage at Lv 2 & 4",
	},
	"defenses": {
		"label": "Defenses & EW",
		"short": "Defenses",
		"summary": "+5% survivability/lv; Lv 1 (+Log Lv 1) unlocks Era II BB & SD; +1 ECM Lv 2; +0.5 PD Lv 4",
	},
	"sensors": {
		"label": "Sensors & Comms",
		"short": "Sensors",
		"summary": "Pirate sweep +10% sensor range/lv; Lv 2 unlocks Gravitic Pulse; Lv 4 (+Missiles Lv 3) unlocks Apollo FTL Fire-Control",
	},
	"logistics": {
		"label": "Logistics & Industry",
		"short": "Logistics",
		"summary": "+8% yard speed, +6% yield & +1 Command Span/lv; Lv 1 (+Def Lv 1) unlocks Era II BB & SD; Lv 2 (+Prop Lv 3) unlocks CLACs",
	},
}

const BREAKTHROUGHS := {
	"propulsion": [
		{"name": "Beta-Node Impeller Rings", "effect": "+4% hyper-lane transit speed; unlocks Era II Heavy CL & Battlecruisers (T2 Yard)"},
		{"name": "Grayson High-G Inertial Compensators", "effect": "+4% transit speed, +5% tactical acceleration"},
		{"name": "CLAC Hyper-Band Translation Tuning", "effect": "+4% transit speed; unlocks CLAC Carriers & Shrike/Ferret LACs with Logistics Lv 2"},
		{"name": "Rapid Wedge Alignment", "effect": "+4% transit speed, +10% total tactical accel"},
		{"name": "Apex Impeller Metallurgy", "effect": "+20% total hyper-lane transit speed"},
	],
	"missiles": [
		{"name": "Multi-Drive Missile (MDM) Telemetry Bus", "effect": "+5% missile combat effectiveness"},
		{"name": "Bomb-Pumped X-Ray Laser Heads", "effect": "+10% total missile combat effectiveness"},
		{"name": "Podnought SD(P) / DD(P) External Pod Doctrine", "effect": "-1 tactical salvo MQL & unlocks Pod-Layer (P) hulls in BuShips"},
		{"name": "Mark 16/23 Multi-Drive Boosters", "effect": "+20% total missile combat effectiveness"},
		{"name": "Keyhole-II Stand-Off MDM Guidance", "effect": "+10% tactical missile powered endurance"},
	],
	"energy": [
		{"name": "Graser Focusing Cavities", "effect": "+4% beam combat effectiveness"},
		{"name": "Superconducting Capacitor Banks", "effect": "+1 tactical beam hit damage"},
		{"name": "Rapid-Cycle Thermal Sinks", "effect": "+12% total beam combat effectiveness"},
		{"name": "Coherent Beam Stabilization", "effect": "+2 total tactical beam hit damage"},
		{"name": "Heavy Broadside Graser Suite", "effect": "+20% total beam combat effectiveness"},
	],
	"defenses": [
		{"name": "Bow Wall & Layered Sidewall Harmonics", "effect": "+5% fleet defensive resilience; unlocks Era II BB & SD with Logistics Lv 1"},
		{"name": "Adaptive ECM Waveform Library", "effect": "+1 tactical ECM strength"},
		{"name": "Automated Counter-Missile Triage", "effect": "+15% total fleet defensive resilience"},
		{"name": "High-Cadence Laser Clusters", "effect": "+0.5 tactical point defense power"},
		{"name": "Burn-Through Shield Capacitors", "effect": "+25% total fleet defensive resilience"},
	],
	"sensors": [
		{"name": "Gravitic Array Interferometry", "effect": "+10% tactical sensor range, pirate sweep Lv 1"},
		{"name": "FTL Gravitic Pulse Sensor Net", "effect": "+20% tactical sensor range; unlocks Gravitic Pulse Nets (instant FTL mid-cycle command in-system)"},
		{"name": "Ghost Rider Recon Drones", "effect": "+30% tactical sensor range, 2-hop scouting"},
		{"name": "Apollo / Keyhole FTL Fire-Control", "effect": "+40% sensor range, empire-wide instant FTL fleet command; unlocks Apollo Fire-Control with Missiles Lv 3"},
		{"name": "Ghost-Net Tactical Telemetry", "effect": "+50% tactical sensor range, deep sector sweep"},
	],
	"logistics": [
		{"name": "Standardized Hull Sub-Assemblies", "effect": "+8% shipyard speed, +6% spares; unlocks Era II BB & SD with Defenses Lv 1"},
		{"name": "CLAC Strike-Carrier & LAC Hangar Doctrine", "effect": "+16% yard speed, +12% yield; unlocks CLAC Carriers & Shrike/Ferret LACs with Propulsion Lv 3"},
		{"name": "Modular Drydock Gantries", "effect": "+24% shipyard speed, +18% munitions/spares"},
		{"name": "Zero-G Fab Slipways", "effect": "+32% shipyard speed, +24% munitions/spares"},
		{"name": "Integrated Fleet Supply Doctrine", "effect": "+40% shipyard speed, +30% munitions/spares"},
	],
}


# Build 414 (Packet 15): Mutually exclusive Era II/III Naval Doctrine Forks unlocked at Lv 3.
const DOCTRINE_FORKS := {
	"missiles": {
		"unlock_lv": 3,
		"options": [
			{
				"id": "pod_saturation",
				"label": "Podnought Saturation",
				"short": "Pod Saturation",
				"summary": "-1 tactical MQL (denser salvo rolls) & +6% fleet combat power",
			},
			{
				"id": "mdm_precision",
				"label": "MDM Stand-Off Precision",
				"short": "MDM Precision",
				"summary": "+15% missile powered endurance & +6% fleet combat power",
			},
		],
	},
	"propulsion": {
		"unlock_lv": 3,
		"options": [
			{
				"id": "clac_swarms",
				"label": "CLAC Strike Swarms",
				"short": "CLAC Swarms",
				"summary": "+5% hyper-lane transit, +8% tactical accel & +4% fleet power",
			},
			{
				"id": "heavy_wallers",
				"label": "Heavy Battleline Wallers",
				"short": "Heavy Wallers",
				"summary": "+8% fleet combat power & +0.5 tactical point-defense rating",
			},
		],
	},
	"sensors": {
		"unlock_lv": 3,
		"options": [
			{
				"id": "ghost_rider",
				"label": "Ghost-Rider Offensive",
				"short": "Ghost-Rider",
				"summary": "+20% tactical sensor range & +4% fleet combat power",
			},
			{
				"id": "stealth_ecm",
				"label": "Stealth / ECM Ambush Net",
				"short": "Stealth ECM",
				"summary": "+1 tactical ECM strength & +4% fleet combat power",
			},
		],
	},
}

# Build 414 (Packet 15): Faction-authentic breakthrough naming (no Havenite "Grayson" or "Apollo").
const FACTION_BREAKTHROUGH_OVERRIDES := {
	"haven": {
		"propulsion": {
			1: "Bolthole High-G Inertial Compensators",
			2: "Shannon-Class CLAC Translation Tuning",
		},
		"missiles": {
			2: "Sovereign-of-Space Podnought Doctrine",
			3: "Republic Multi-Drive Booster Array",
			4: "Long-Range Salvo Telemetry Guidance",
		},
		"sensors": {
			2: "Moriarty Recon Drone Net",
			3: "Moriarty / FTL Gravitic Fire-Control",
		},
	},
	"andermani": {
		"propulsion": {
			1: "Kaiserswerft High-G Inertial Compensators",
		},
		"missiles": {
			2: "Imperial Wall-of-Battle Pod Doctrine",
			4: "Kaiserliche Stand-Off MDM Guidance",
		},
		"sensors": {
			2: "Aufklarer Recon Drone Array",
			3: "Imperial FTL Gravitic Fire-Control",
		},
	},
	"silesia": {
		"propulsion": {
			1: "Confederacy High-G Inertial Compensators",
		},
		"missiles": {
			2: "Licensed Pod-Layer Salvage Doctrine",
			4: "Extended-Range Merchant-Escort MDMs",
		},
		"sensors": {
			2: "Frontier Recon Drone Mesh",
			3: "Licensed FTL Gravitic Fire-Control",
		},
	},
}


static func breakthrough_info_for(faction_id: String, field: String, level_index: int) -> Dictionary:
	var next_lv: int = level_index + 1
	if level_index >= MAX_LEVEL:
		var rep_idx: int = next_lv - MAX_LEVEL
		var flbl: String = str((FIELD_DEFS.get(field, {}) as Dictionary).get("short", field.capitalize()))
		return {
			"name": "%s Iterative Refinement Mk.%d" % [flbl, rep_idx],
			"effect": "+2%% repeatable %s mastery (Lv %d)" % [flbl.to_lower(), next_lv],
		}
	var bt_list: Array = BREAKTHROUGHS.get(field, [])
	var base_info: Dictionary = bt_list[mini(level_index, bt_list.size() - 1)] if not bt_list.is_empty() else {"name": "Breakthrough Mk.%d" % next_lv, "effect": "+1 tier"}
	var nm: String = str(base_info.get("name", "Breakthrough Mk.%d" % next_lv))
	var fac_ov: Dictionary = FACTION_BREAKTHROUGH_OVERRIDES.get(faction_id, {}) as Dictionary
	if fac_ov.has(field):
		var fld_ov: Dictionary = fac_ov[field] as Dictionary
		if fld_ov.has(level_index):
			nm = str(fld_ov[level_index])
	return {"name": nm, "effect": str(base_info.get("effect", "+1 tier"))}


static func doctrine_fork_for(emp: Dictionary, field: String) -> String:
	if emp.is_empty() or not emp.has("bures"):
		return ""
	var br: Dictionary = emp["bures"] as Dictionary
	var docs: Dictionary = br.get("doctrines", {}) as Dictionary
	return str(docs.get(field, ""))


static func doctrine_option_info(field: String, fork_id: String) -> Dictionary:
	if not DOCTRINE_FORKS.has(field) or fork_id == "":
		return {}
	var fdef: Dictionary = DOCTRINE_FORKS[field] as Dictionary
	for opt_v in (fdef.get("options", []) as Array):
		var opt: Dictionary = opt_v as Dictionary
		if str(opt.get("id", "")) == fork_id:
			return opt
	return {}


static func choose_doctrine_fork(state, faction_id: String, field: String, fork_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	if not DOCTRINE_FORKS.has(field):
		return {"ok": false, "msg": "No doctrine fork exists for this discipline."}
	var emp: Dictionary = state.empires[faction_id]
	var br: Dictionary = ensure_empire_bures(emp, faction_id)
	var unlock_lv: int = int((DOCTRINE_FORKS[field] as Dictionary).get("unlock_lv", 3))
	if field_level(emp, field) < unlock_lv:
		return {"ok": false, "msg": "Requires %s Lv %d to adopt a naval doctrine." % [str((FIELD_DEFS[field] as Dictionary)["short"]), unlock_lv]}
	var docs: Dictionary = br["doctrines"] as Dictionary
	if str(docs.get(field, "")) != "":
		return {"ok": false, "msg": "Naval doctrine for %s is already locked in." % str((FIELD_DEFS[field] as Dictionary)["short"])}
	var opt: Dictionary = doctrine_option_info(field, fork_id)
	if opt.is_empty():
		return {"ok": false, "msg": "Unknown doctrine option."}
	docs[field] = fork_id
	if faction_id == str(state.player_faction):
		state.add_log("BuRes DOCTRINE ADOPTED [%s]: %s — %s." % [
			str((FIELD_DEFS[field] as Dictionary)["short"]), str(opt["label"]), str(opt["summary"])
		], "tech")
	return {"ok": true, "msg": "Adopted %s doctrine." % str(opt["label"]), "option": opt}


static func _ai_pick_doctrines(state, fid: String, emp: Dictionary, br: Dictionary) -> void:
	var docs: Dictionary = br.get("doctrines", {}) as Dictionary
	var prefs := {
		"manticore": {"missiles": "mdm_precision", "propulsion": "clac_swarms", "sensors": "ghost_rider"},
		"haven": {"missiles": "pod_saturation", "propulsion": "heavy_wallers", "sensors": "stealth_ecm"},
		"andermani": {"missiles": "pod_saturation", "propulsion": "heavy_wallers", "sensors": "ghost_rider"},
		"silesia": {"missiles": "mdm_precision", "propulsion": "clac_swarms", "sensors": "stealth_ecm"},
	}
	var fpref: Dictionary = prefs.get(fid, {}) as Dictionary
	for f_k in DOCTRINE_FORKS.keys():
		var field: String = str(f_k)
		if str(docs.get(field, "")) != "":
			continue
		var unlock_lv: int = int((DOCTRINE_FORKS[field] as Dictionary).get("unlock_lv", 3))
		if field_level(emp, field) >= unlock_lv:
			var pick: String = str(fpref.get(field, ""))
			if pick == "":
				var opts: Array = (DOCTRINE_FORKS[field] as Dictionary).get("options", []) as Array
				if not opts.is_empty():
					pick = str((opts[0] as Dictionary).get("id", ""))
			if pick != "":
				choose_doctrine_fork(state, fid, field, pick)


static func _scaled_field_bonus(lv: int, base_per_lv: float) -> float:
	var core_lv: int = mini(lv, MAX_LEVEL)
	var rep_lv: int = maxi(0, lv - MAX_LEVEL)
	return float(core_lv) * base_per_lv + float(rep_lv) * REPEATABLE_BONUS_PER_LV


static func _doctrine_combat_bonus(emp: Dictionary) -> float:
	var bonus: float = 0.0
	var m_doc: String = doctrine_fork_for(emp, "missiles")
	if m_doc == "pod_saturation" or m_doc == "mdm_precision":
		bonus += 0.06
	var p_doc: String = doctrine_fork_for(emp, "propulsion")
	if p_doc == "heavy_wallers":
		bonus += 0.08
	elif p_doc == "clac_swarms":
		bonus += 0.04
	var s_doc: String = doctrine_fork_for(emp, "sensors")
	if s_doc == "ghost_rider" or s_doc == "stealth_ecm":
		bonus += 0.04
	return bonus


static func default_bures_dict(faction_id: String) -> Dictionary:
	var doc: Dictionary = FACTION_DOCTRINE_ALLOC.get(faction_id, {})
	var alloc := {}
	var locks := {}
	var levels := {}
	var invested := {}
	for f in FIELD_ORDER:
		alloc[f] = float(doc.get(f, 100.0 / float(FIELD_ORDER.size())))
		locks[f] = false
		levels[f] = 0
		invested[f] = 0.0
	_normalize_alloc_dict(alloc, locks, "")
	return {
		"rd_budget_pct": 15.0,
		"stalled": false,
		"stalled_austerity": false,
		"alloc": alloc,
		"locks": locks,
		"levels": levels,
		"invested": invested,
		"doctrines": {},
		"discoveries": [],
	}


static func ensure_empire_bures(emp: Dictionary, faction_id: String) -> Dictionary:
	if not emp.has("bures") or typeof(emp["bures"]) != TYPE_DICTIONARY:
		emp["bures"] = default_bures_dict(faction_id)
	var br: Dictionary = emp["bures"]
	br["rd_budget_pct"] = clampf(float(br.get("rd_budget_pct", 15.0)), MIN_RD_BUDGET_PCT, MAX_RD_BUDGET_PCT)
	br["stalled"] = bool(br.get("stalled", false))
	br["stalled_austerity"] = bool(br.get("stalled_austerity", false))
	if not br.has("alloc") or typeof(br["alloc"]) != TYPE_DICTIONARY:
		br["alloc"] = {}
	if not br.has("locks") or typeof(br["locks"]) != TYPE_DICTIONARY:
		br["locks"] = {}
	if not br.has("levels") or typeof(br["levels"]) != TYPE_DICTIONARY:
		br["levels"] = {}
	if not br.has("invested") or typeof(br["invested"]) != TYPE_DICTIONARY:
		br["invested"] = {}
	if not br.has("doctrines") or typeof(br["doctrines"]) != TYPE_DICTIONARY:
		br["doctrines"] = {}
	if not br.has("discoveries") or typeof(br["discoveries"]) != TYPE_ARRAY:
		br["discoveries"] = []
	var alloc: Dictionary = br["alloc"]
	var locks: Dictionary = br["locks"]
	var levels: Dictionary = br["levels"]
	var invested: Dictionary = br["invested"]
	var doc: Dictionary = FACTION_DOCTRINE_ALLOC.get(faction_id, {})
	for f in FIELD_ORDER:
		if not alloc.has(f):
			alloc[f] = float(doc.get(f, 100.0 / float(FIELD_ORDER.size())))
		else:
			alloc[f] = clampf(float(alloc[f]), 0.0, 100.0)
		locks[f] = bool(locks.get(f, false))
		levels[f] = clampi(int(levels.get(f, 0)), 0, REPEATABLE_MAX_LEVEL)
		invested[f] = maxf(0.0, float(invested.get(f, 0.0)))
	_normalize_alloc_dict(alloc, locks, "")
	return br


static func _normalize_alloc_dict(alloc: Dictionary, locks: Dictionary, fixed_field: String) -> void:
	var locked_sum := 0.0
	var free_fields: Array = []
	for f in FIELD_ORDER:
		if f == fixed_field or bool(locks.get(f, false)):
			locked_sum += clampf(float(alloc.get(f, 0.0)), 0.0, 100.0)
		else:
			free_fields.append(f)
	if fixed_field != "" and locked_sum > 100.0:
		var other_locked := locked_sum - float(alloc.get(fixed_field, 0.0))
		alloc[fixed_field] = maxf(0.0, 100.0 - other_locked)
		locked_sum = other_locked + float(alloc[fixed_field])
	elif fixed_field == "" and locked_sum > 100.0:
		var l_scale := 100.0 / locked_sum
		for f in FIELD_ORDER:
			if bool(locks.get(f, false)):
				alloc[f] = float(alloc[f]) * l_scale
		locked_sum = 100.0
	var target_free := maxf(0.0, 100.0 - locked_sum)
	if free_fields.is_empty():
		var total_all := 0.0
		for f in FIELD_ORDER:
			total_all += maxf(0.0, float(alloc.get(f, 0.0)))
		if total_all <= 0.001:
			var eq := 100.0 / float(FIELD_ORDER.size())
			for f in FIELD_ORDER:
				alloc[f] = eq
		else:
			for f in FIELD_ORDER:
				alloc[f] = float(alloc[f]) * 100.0 / total_all
		return
	var cur_free := 0.0
	for ff in free_fields:
		cur_free += maxf(0.0, float(alloc.get(ff, 0.0)))
	if cur_free <= 0.001:
		var each := target_free / float(free_fields.size())
		for ff in free_fields:
			alloc[ff] = each
	else:
		var scale := target_free / cur_free
		for ff in free_fields:
			alloc[ff] = maxf(0.0, float(alloc[ff]) * scale)
	# Final micro-drift correction on first unlocked field so sum == 100.0 cleanly
	var check_sum := 0.0
	for f in FIELD_ORDER:
		check_sum += float(alloc[f])
	var drift := 100.0 - check_sum
	if absf(drift) > 0.0001 and not free_fields.is_empty():
		var adj_f := str(free_fields[0])
		alloc[adj_f] = clampf(float(alloc[adj_f]) + drift, 0.0, 100.0)


static func set_field_alloc(state, faction_id: String, field: String, new_pct: float) -> Dictionary:
	if not FIELD_DEFS.has(field) or not state.empires.has(faction_id):
		return {}
	var emp: Dictionary = state.empires[faction_id]
	var br := ensure_empire_bures(emp, faction_id)
	var alloc: Dictionary = br["alloc"]
	var locks: Dictionary = br["locks"]
	var other_locked := 0.0
	for f in FIELD_ORDER:
		if f != field and bool(locks.get(f, false)):
			other_locked += float(alloc[f])
	alloc[field] = clampf(new_pct, 0.0, maxf(0.0, 100.0 - other_locked))
	_normalize_alloc_dict(alloc, locks, field)
	return alloc


static func set_field_lock(state, faction_id: String, field: String, locked: bool) -> void:
	if not FIELD_DEFS.has(field) or not state.empires.has(faction_id):
		return
	var emp: Dictionary = state.empires[faction_id]
	var br := ensure_empire_bures(emp, faction_id)
	var locks: Dictionary = br["locks"]
	locks[field] = locked


static func set_rd_budget_pct(state, faction_id: String, pct: float) -> void:
	if not state.empires.has(faction_id):
		return
	var emp: Dictionary = state.empires[faction_id]
	var br := ensure_empire_bures(emp, faction_id)
	br["rd_budget_pct"] = clampf(pct, MIN_RD_BUDGET_PCT, MAX_RD_BUDGET_PCT)


static func apply_preset(state, faction_id: String, preset: String) -> void:
	if not state.empires.has(faction_id):
		return
	var emp: Dictionary = state.empires[faction_id]
	var br := ensure_empire_bures(emp, faction_id)
	var alloc: Dictionary = br["alloc"]
	var locks: Dictionary = br["locks"]
	for f in FIELD_ORDER:
		locks[f] = false
	if preset == "doctrine":
		var doc: Dictionary = FACTION_DOCTRINE_ALLOC.get(faction_id, {})
		for f in FIELD_ORDER:
			alloc[f] = float(doc.get(f, 100.0 / float(FIELD_ORDER.size())))
	else:
		var eq := 100.0 / float(FIELD_ORDER.size())
		for f in FIELD_ORDER:
			alloc[f] = eq
	_normalize_alloc_dict(alloc, locks, "")


static func annual_rd_cost(emp: Dictionary, faction_id: String) -> float:
	var br := ensure_empire_bures(emp, faction_id)
	var base_b := float(emp.get("annual_budget", 0.0))
	return base_b * float(br.get("rd_budget_pct", 15.0)) / 100.0


static func monthly_rd_cost(emp: Dictionary, faction_id: String) -> float:
	return annual_rd_cost(emp, faction_id) / 12.0


static func effective_monthly_rp_pool(state, emp: Dictionary, faction_id: String) -> float:
	var br := ensure_empire_bures(emp, faction_id)
	var rd_pct := float(br.get("rd_budget_pct", 15.0))
	if rd_pct <= 0.05:
		return 0.0
	var m_cost := monthly_rd_cost(emp, faction_id)
	var raw_pool := BASE_MONTHLY_LAB_FLOOR * (rd_pct / 15.0) + m_cost * 0.35
	var f_mult := float(FACTION_RP_MULT.get(faction_id, 1.0))
	var scale_k := str(state.campaign_scale) if state != null else "standard"
	var s_mult := float(CAMPAIGN_SCALE_RP_MULT.get(scale_k, 1.25))
	var diff_mult := 1.0
	if state != null and faction_id != str(state.player_faction):
		var diff_k := str(state.difficulty)
		diff_mult = float(DIFFICULTY_AI_RD_MULT.get(diff_k, 1.0))
	var doc_m: Dictionary = DomesticFactionsType.empire_doctrine_modifiers(state, faction_id) if state != null else {}
	var bures_doc_m := float(doc_m.get("bures_mult", 1.0))
	var ga_rd_m: float = SolarianCrisisType.grand_alliance_rd_mult(state, faction_id) if state != null else 1.0
	var relic_rd_m: float = 1.0
	var sys_rd_bonus: float = 0.0
	var mono_rd_m: float = 1.0
	if state != null:
		if faction_id == str(state.player_faction) and (state.chronicle is Dictionary):
			for r_item in (state.chronicle.get("empire_relics", []) as Array):
				if typeof(r_item) == TYPE_DICTIONARY:
					relic_rd_m *= maxf(0.2, float((r_item as Dictionary).get("research_mult", 1.0)))
		if state.monopoles is Dictionary:
			var m_cdict: Dictionary = state.monopoles.get("collected_by_faction", {}) as Dictionary
			var m_cnt: int = int(m_cdict.get(faction_id, 0))
			if m_cnt >= 4:
				mono_rd_m = 1.15
			elif m_cnt >= 2:
				mono_rd_m = 1.06
		for s_item in state.systems.values():
			if typeof(s_item) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = s_item
			if str(sd.get("owner", "")) != faction_id:
				continue
			for m_item in (sd.get("modifiers", []) as Array):
				if typeof(m_item) == TYPE_DICTIONARY:
					sys_rd_bonus += float((m_item as Dictionary).get("research_bonus", 0.0))
	return (raw_pool + sys_rd_bonus) * f_mult * s_mult * diff_mult * bures_doc_m * ga_rd_m * relic_rd_m * mono_rd_m


static func next_level_threshold(current_level: int, cost_mult: float = 1.0) -> float:
	var lv: int = maxi(0, current_level)
	if lv < MAX_LEVEL:
		return 65.0 * pow(1.65, float(lv)) * maxf(1.0, cost_mult)
	return 65.0 * pow(1.65, float(MAX_LEVEL)) * pow(1.22, float(lv - MAX_LEVEL)) * maxf(1.0, cost_mult)


static func progress_band(invested_rp: float, current_level: int, alloc_pct: float = 10.0, cost_mult: float = 1.0) -> String:
	if current_level >= REPEATABLE_MAX_LEVEL:
		return "Mastered"
	if invested_rp <= 0.1 and alloc_pct <= 0.1:
		return "Idle"
	var ratio := invested_rp / maxf(1.0, next_level_threshold(current_level, cost_mult))
	if ratio < 0.25:
		return "Early Theory"
	if ratio < 0.50:
		return "Lab Trials"
	if ratio < 0.85:
		return "Promising Leads"
	return "Breakthrough Imminent"


# Build 237: Lucky Early, Guaranteed On Time — 0% below 50%, ramping 4-45% at 50-99%, 100% deterministic at >= 100%.
static func monthly_breakthrough_chance(invested_rp: float, current_level: int, cost_mult: float = 1.0) -> float:
	if current_level >= REPEATABLE_MAX_LEVEL:
		return 0.0
	var ratio := invested_rp / maxf(1.0, next_level_threshold(current_level, cost_mult))
	if ratio < 0.50:
		return 0.0
	if ratio >= 1.0:
		return 1.0
	var t := clampf((ratio - 0.50) / 0.50, 0.0, 1.0)
	return clampf(0.04 + 0.41 * pow(t, 1.8), 0.04, 0.45)


static func _update_ai_rd_policy(state, fid: String, emp: Dictionary, br: Dictionary) -> void:
	var at_war := false
	for other_f in state.PLAYABLE_FACTIONS:
		var o_str := str(other_f)
		if o_str != fid and state.empires.has(o_str) and bool(state.is_hostile(fid, o_str)):
			at_war = true
			break
	var strained := float(emp.get("debt_cr", 0.0)) > 0.01 or float(emp.get("treasury", 0.0)) < 450.0
	var diff_k := str(state.difficulty) if state != null else "commodore"
	var target_pct := 18.0
	if strained or at_war:
		target_pct = 10.0 if diff_k == "ensign" else (14.0 if diff_k == "admiral" else 12.0)
	else:
		target_pct = 14.0 if diff_k == "ensign" else (24.0 if diff_k == "admiral" else 20.0)
	br["rd_budget_pct"] = clampf(target_pct, MIN_RD_BUDGET_PCT, MAX_RD_BUDGET_PCT)

	var doc: Dictionary = FACTION_DOCTRINE_ALLOC.get(fid, {})
	var alloc: Dictionary = br["alloc"]
	var locks: Dictionary = br["locks"]
	var levels: Dictionary = br["levels"]
	_ai_pick_doctrines(state, fid, emp, br)
	for f in FIELD_ORDER:
		locks[f] = false
		var base_w := float(doc.get(f, 100.0 / float(FIELD_ORDER.size())))
		var cur_lv: int = int(levels.get(f, 0))
		if cur_lv >= REPEATABLE_MAX_LEVEL:
			base_w = 0.0
		elif cur_lv >= MAX_LEVEL:
			base_w *= 0.35
		alloc[f] = base_w
	if not era2_bc_unlocked(emp):
		alloc["propulsion"] = float(alloc["propulsion"]) + 14.0
	elif not era2_bb_unlocked(emp):
		if field_level(emp, "defenses") < 1:
			alloc["defenses"] = float(alloc["defenses"]) + 10.0
		if field_level(emp, "logistics") < 1:
			alloc["logistics"] = float(alloc["logistics"]) + 10.0
	elif not pod_layers_unlocked(emp) and not clac_unlocked(emp):
		if fid == "manticore" or fid == "haven":
			alloc["missiles"] = float(alloc["missiles"]) + 14.0
		else:
			alloc["propulsion"] = float(alloc["propulsion"]) + 8.0
			alloc["logistics"] = float(alloc["logistics"]) + 8.0
			alloc["missiles"] = float(alloc["missiles"]) + 6.0
	_normalize_alloc_dict(alloc, locks, "")


static func monthly_tick(state) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var br := ensure_empire_bures(emp, fid)
		if str(fid) != str(state.player_faction):
			_update_ai_rd_policy(state, str(fid), emp, br)
		var alloc: Dictionary = br["alloc"]
		var levels: Dictionary = br["levels"]
		var invested: Dictionary = br["invested"]
		var discoveries: Array = br["discoveries"]
		var active_pct := 0.0
		for f_a in FIELD_ORDER:
			if int(levels[f_a]) < REPEATABLE_MAX_LEVEL:
				active_pct += maxf(0.0, float(alloc[f_a]))
		var m_cost := monthly_rd_cost(emp, fid)
		var eff_cost := m_cost * (active_pct / 100.0)
		var in_austerity := float(emp.get("debt_cr", 0.0)) > 0.01 and int(emp.get("debt_months", 0)) >= 4
		var funded := false
		if in_austerity:
			if not bool(br.get("stalled_austerity", false)) and fid == state.player_faction:
				state.add_log("BuRes AUSTERITY PAUSE: Emergency Austerity halted R&D laboratories until Imperial War Debt is cleared!", "alert")
			br["stalled"] = true
			br["stalled_austerity"] = true
		else:
			br["stalled_austerity"] = false
			if eff_cost <= 0.05:
				br["stalled"] = false
			else:
				var treas := float(emp.get("treasury", 0.0))
				if treas < eff_cost:
					if not bool(br.get("stalled", false)) and fid == state.player_faction:
						state.add_log("BuRes ALERT: Insufficient Treasury (%d Cr) to fund monthly R&D (%d Cr). Labs stalled!" % [roundi(treas), roundi(eff_cost)], "alert")
					br["stalled"] = true
				else:
					br["stalled"] = false
					emp["treasury"] = maxf(0.0, treas - eff_cost)
					funded = true
		if not bool(br["stalled"]):
			var rp_pool := effective_monthly_rp_pool(state, emp, str(fid))
			var boons: Dictionary = MinorPolitiesType.boons_for(state, fid)
			var def_msl_boon := float(boons.get("res_def_msl_mult", 1.0))
			var sens_boon := float(boons.get("res_sens_mult", 1.0))
			var prop_boon := float(boons.get("res_prop_mult", 1.0))
			for f in FIELD_ORDER:
				var lv := int(levels[f])
				if lv >= REPEATABLE_MAX_LEVEL:
					continue
				var pct := float(alloc[f])
				if funded and pct > 0.01:
					var field_boon := def_msl_boon if (f == "defenses" or f == "missiles") else (sens_boon if f == "sensors" else (prop_boon if f == "propulsion" else 1.0))
					var gained_rp := rp_pool * (pct / 100.0) * field_boon
					invested[f] = float(invested[f]) + gained_rp
				var cur_inv := float(invested[f])
				if cur_inv <= 0.0:
					continue
				var span_mult := float((state.command_span_info(fid) as Dictionary).get("bures_cost_mult", 1.0))
				var prob := monthly_breakthrough_chance(cur_inv, lv, span_mult)
				if prob >= 1.0 or (prob > 0.0 and state.rng.randf() <= prob):
					var next_lv := lv + 1
					levels[f] = next_lv
					var thresh := next_level_threshold(lv, span_mult)
					invested[f] = maxf(0.0, (cur_inv - thresh) * 0.25)
					var bt_info: Dictionary = breakthrough_info_for(str(fid), f, lv)
					var rec := {
						"day": int(floor(state.day_float)),
						"date": state.date_string(),
						"field": f,
						"level": next_lv,
						"name": str(bt_info["name"]),
						"effect": str(bt_info["effect"]),
					}
					discoveries.push_front(rec)
					if discoveries.size() > 30:
						discoveries.resize(30)
					if fid == state.player_faction:
						var flbl := str((FIELD_DEFS[f] as Dictionary)["short"])
						var refit_hint := " (Dock ships at a Shipyard or Depot for quick tech refit)" if SHIP_TECH_FIELDS.has(f) else ""
						var fork_hint := " [Doctrine Fork unlocked in BuRes!]" if (next_lv == 3 and DOCTRINE_FORKS.has(f) and doctrine_fork_for(emp, f) == "") else ""
						state.add_log("BuRes BREAKTHROUGH [%s Lv.%d]: %s — %s!%s%s" % [flbl, next_lv, str(bt_info["name"]), str(bt_info["effect"]), refit_hint, fork_hint], "alert")
						state.pending_breakthrough_pause = true
						state.queue_stinger("tech_breakthrough")
		# Passive Sensors & Comms sweep can uncover hidden Pirate Bases near owned systems/fleets
		var sensor_lv := int(levels.get("sensors", 0))
		if sensor_lv > 0 and fid == state.player_faction:
			_run_sensor_pirate_sweep(state, fid, sensor_lv)


static func _run_sensor_pirate_sweep(state, faction_id: String, sensor_lv: int) -> void:
	var max_hops := 3 if sensor_lv >= 5 else (2 if sensor_lv >= 3 else 1)
	var detect_chance := 0.14 * float(sensor_lv)
	var reachable: Dictionary = {}
	var queue: Array = []
	for sid in state.systems.keys():
		var s_str := str(sid)
		var s_d: Dictionary = state.systems[s_str]
		var has_presence := (str(s_d.get("owner", "")) == faction_id)
		if not has_presence:
			for flt in state.fleets_in_system(s_str):
				if str((flt as Dictionary).get("faction", "")) == faction_id:
					has_presence = true
					break
		if has_presence:
			reachable[s_str] = 0
			queue.append(s_str)
	var head := 0
	while head < queue.size():
		var cur := str(queue[head])
		head += 1
		var depth := int(reachable[cur])
		if depth >= max_hops:
			continue
		for nb in state.neighbors_of(cur):
			var nsid := str(nb["to"])
			if not reachable.has(nsid):
				reachable[nsid] = depth + 1
				queue.append(nsid)
	var raw_po_v: Variant = state.get("pirate_ops")
	var hunts_d: Dictionary = ((raw_po_v as Dictionary).get("den_hunts", {}) as Dictionary) if typeof(raw_po_v) == TYPE_DICTIONARY else {}
	for sid in state.systems.keys():
		var s_str := str(sid)
		var sys: Dictionary = state.systems[s_str]
		if not bool(sys.get("pirate_den", false)) or bool(sys.get("den_discovered", false)):
			continue
		if not hunts_d.has(s_str):
			continue
		var h_entry: Dictionary = hunts_d[s_str] as Dictionary
		if int(h_entry.get("stage", 0)) < 1:
			continue
		if reachable.has(s_str) and state.rng.randf() <= detect_chance:
			sys["den_discovered"] = true
			h_entry["unmasked"] = true
			h_entry["stage"] = 3
			state.add_log("BuRes GRAVITIC SWEEP: Long-range sensors unmasked a hidden Pirate Base in %s!" % str(sys["name"]), "alert")


static func field_level(emp: Dictionary, field: String) -> int:
	if emp.is_empty() or not emp.has("bures"):
		return 0
	var br: Dictionary = emp["bures"]
	var levels: Dictionary = br.get("levels", {})
	return clampi(int(levels.get(field, 0)), 0, REPEATABLE_MAX_LEVEL)


static func era2_bc_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "propulsion") >= 1


static func era2_bb_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "defenses") >= 1 and field_level(emp, "logistics") >= 1


static func pod_layers_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "missiles") >= 3


static func apollo_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "sensors") >= 4 and field_level(emp, "missiles") >= 3


# Build 145: Basic LACs are available from Lv 0 for customs/merchant/system defense;
# CLAC Carriers & Advanced Multi-Crew LACs unlock at Propulsion Lv 3 + Logistics Lv 2.
static func clac_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "propulsion") >= 3 and field_level(emp, "logistics") >= 2


# Build 237: Single source of truth for Era I-III warship construction & design gating.
static func hull_unlock_status(emp: Dictionary, spec: Dictionary) -> Dictionary:
	var gate := str(spec.get("unlock_gate", ""))
	var era := clampi(int(spec.get("era_tier", 1)), 1, 4)
	if gate == "":
		if bool(spec.get("requires_clac", false)) or bool(spec.get("clac_carrier", false)):
			gate = "clac"
			era = maxi(era, 3)
		elif bool(spec.get("pod_layer", false)):
			gate = "pod"
			era = maxi(era, 3)
	if emp.is_empty():
		return {"unlocked": true, "era": era, "reason": "", "badge": ""}
	match gate:
		"era2_bc":
			if not era2_bc_unlocked(emp):
				return {
					"unlocked": false, "era": 2,
					"reason": "Requires BuRes Propulsion Lv 1 (Era II Heavy CL / BC).",
					"badge": "[Era II · Needs Prop Lv 1]",
				}
		"era2_bb":
			if not era2_bb_unlocked(emp):
				return {
					"unlocked": false, "era": 2,
					"reason": "Requires BuRes Defenses Lv 1 + Logistics Lv 1 (Era II BB / SD).",
					"badge": "[Era II · Needs Def 1 + Log 1]",
				}
		"pod":
			if not pod_layers_unlocked(emp):
				return {
					"unlocked": false, "era": 3,
					"reason": "Requires BuRes Missiles Lv 3 (Era III Pod-Layer Doctrine).",
					"badge": "[Era III · Needs Missiles Lv 3]",
				}
		"clac":
			if not clac_unlocked(emp):
				return {
					"unlocked": false, "era": 3,
					"reason": "Requires BuRes Propulsion Lv 3 + Logistics Lv 2 (Era III CLAC / Strike LACs).",
					"badge": "[Era III · Needs Prop 3 + Log 2]",
				}
	return {"unlocked": true, "era": era, "reason": "", "badge": ""}


static func transit_speed_mult(emp: Dictionary) -> float:
	var doc_spd: float = 0.05 if doctrine_fork_for(emp, "propulsion") == "clac_swarms" else 0.0
	return 1.0 + _scaled_field_bonus(field_level(emp, "propulsion"), 0.04) + doc_spd


static func fleet_combat_mult(emp: Dictionary) -> float:
	var m := field_level(emp, "missiles")
	var e := field_level(emp, "energy")
	var d := field_level(emp, "defenses")
	return 1.0 + _scaled_field_bonus(m, 0.05) + _scaled_field_bonus(e, 0.04) + _scaled_field_bonus(d, 0.05) + _doctrine_combat_bonus(emp)


static func yard_speed_mult(emp: Dictionary) -> float:
	return 1.0 + _scaled_field_bonus(field_level(emp, "logistics"), 0.08)


static func logistics_yield_mult(emp: Dictionary) -> float:
	return 1.0 + _scaled_field_bonus(field_level(emp, "logistics"), 0.06)


static func gravitic_pulse_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "sensors") >= 2


static func _build_tactical_mods(emp: Dictionary, prop_lv: int, msl_lv: int, eng_lv: int, def_lv: int, sen_lv: int) -> Dictionary:
	var m_doc: String = doctrine_fork_for(emp, "missiles")
	var p_doc: String = doctrine_fork_for(emp, "propulsion")
	var s_doc: String = doctrine_fork_for(emp, "sensors")
	var accel_bonus := 1.0 + (0.05 if prop_lv >= 2 else 0.0) + (0.05 if prop_lv >= 4 else 0.0) + (0.08 if p_doc == "clac_swarms" else 0.0) + float(maxi(0, prop_lv - MAX_LEVEL)) * 0.02
	var mql_mod := (-1 if msl_lv >= 3 else 0) + (-1 if m_doc == "pod_saturation" else 0)
	var endurance_mult := (1.10 if msl_lv >= 5 else 1.0) + (0.15 if m_doc == "mdm_precision" else 0.0) + float(maxi(0, msl_lv - MAX_LEVEL)) * 0.02
	var beam_bonus := (1 if eng_lv >= 2 else 0) + (1 if eng_lv >= 4 else 0)
	var ecm_mod := (1 if def_lv >= 2 else 0) + (1 if s_doc == "stealth_ecm" else 0)
	var pd_mod := (0.5 if def_lv >= 4 else 0.0) + (0.5 if p_doc == "heavy_wallers" else 0.0)
	var sensor_mult := 1.0 + _scaled_field_bonus(sen_lv, 0.10) + (0.20 if s_doc == "ghost_rider" else 0.0)
	return {
		"accel_mult": accel_bonus,
		"mql_mod": mql_mod,
		"endurance_mult": endurance_mult,
		"beam_bonus": beam_bonus,
		"ecm_mod": ecm_mod,
		"pd_mod": pd_mod,
		"sensor_mult": sensor_mult,
		"apollo": sen_lv >= 4 and msl_lv >= 3,
		"clac": clac_unlocked(emp),
		"gravitic_pulse": sen_lv >= 2,
		"bow_wall": def_lv >= 1,
		"doctrine_missiles": m_doc,
		"doctrine_propulsion": p_doc,
		"doctrine_sensors": s_doc,
	}


static func tactical_mods(emp: Dictionary) -> Dictionary:
	return _build_tactical_mods(
		emp,
		field_level(emp, "propulsion"),
		field_level(emp, "missiles"),
		field_level(emp, "energy"),
		field_level(emp, "defenses"),
		field_level(emp, "sensors")
	)


# Build 353: Per-ship BuRes tech snapshot & refit tracking (ships adopt new breakthroughs via quick Shipyard/Depot refit).
static func empire_ship_tech_snapshot(emp: Dictionary) -> Dictionary:
	var snap := {}
	for f in SHIP_TECH_FIELDS:
		snap[f] = field_level(emp, f)
	return snap


static func ensure_ship_tech_levels(ship: Dictionary, emp: Dictionary) -> Dictionary:
	if not ship.has("tech_levels") or typeof(ship["tech_levels"]) != TYPE_DICTIONARY:
		ship["tech_levels"] = empire_ship_tech_snapshot(emp)
		return ship["tech_levels"]
	var tl: Dictionary = ship["tech_levels"]
	for f in SHIP_TECH_FIELDS:
		if not tl.has(f):
			tl[f] = field_level(emp, f)
		else:
			tl[f] = clampi(int(tl[f]), 0, REPEATABLE_MAX_LEVEL)
	return tl


static func ship_field_level(ship: Dictionary, emp: Dictionary, field: String) -> int:
	if ship.has("tech_levels") and typeof(ship["tech_levels"]) == TYPE_DICTIONARY:
		var tl: Dictionary = ship["tech_levels"]
		if tl.has(field):
			return clampi(int(tl[field]), 0, REPEATABLE_MAX_LEVEL)
	return field_level(emp, field)


static func ship_pending_tech_upgrades(ship: Dictionary, emp: Dictionary) -> Dictionary:
	var short_tags := {"propulsion": "Prop", "missiles": "Msl", "energy": "Eng", "defenses": "Def", "sensors": "Sen"}
	var pending_fields: Array = []
	var details: Array = []
	var parts := PackedStringArray()
	var pending_levels := 0
	for f in SHIP_TECH_FIELDS:
		var e_lv: int = field_level(emp, f)
		var s_lv: int = ship_field_level(ship, emp, f)
		if e_lv > s_lv:
			var diff: int = e_lv - s_lv
			pending_levels += diff
			pending_fields.append(f)
			var tag: String = str(short_tags.get(f, f.capitalize()))
			var entry: String = "%s %d->%d" % [tag, s_lv, e_lv]
			details.append({"field": f, "from": s_lv, "to": e_lv, "label": entry})
			parts.append(entry)
	return {
		"needs_refit": pending_levels > 0,
		"pending_fields": pending_fields,
		"pending_levels": pending_levels,
		"summary": ", ".join(parts),
		"details": details,
	}


static func ship_combat_mult(ship: Dictionary, emp: Dictionary) -> float:
	var m := ship_field_level(ship, emp, "missiles")
	var e := ship_field_level(ship, emp, "energy")
	var d := ship_field_level(ship, emp, "defenses")
	return 1.0 + _scaled_field_bonus(m, 0.05) + _scaled_field_bonus(e, 0.04) + _scaled_field_bonus(d, 0.05) + _doctrine_combat_bonus(emp)


static func ship_transit_speed_mult(ship: Dictionary, emp: Dictionary) -> float:
	var doc_spd: float = 0.05 if doctrine_fork_for(emp, "propulsion") == "clac_swarms" else 0.0
	return 1.0 + _scaled_field_bonus(ship_field_level(ship, emp, "propulsion"), 0.04) + doc_spd


static func fleet_transit_speed_mult(flt: Dictionary, emp: Dictionary) -> float:
	var ships: Array = flt.get("ships", []) as Array
	var min_spd: float = 99.0
	var found := false
	for sh in ships:
		var sd: Dictionary = sh
		if bool(sd.get("mothballed", false)):
			continue
		min_spd = minf(min_spd, ship_transit_speed_mult(sd, emp))
		found = true
	return min_spd if found else transit_speed_mult(emp)


static func tactical_mods_for_ship(ship: Dictionary, emp: Dictionary) -> Dictionary:
	return _build_tactical_mods(
		emp,
		ship_field_level(ship, emp, "propulsion"),
		ship_field_level(ship, emp, "missiles"),
		ship_field_level(ship, emp, "energy"),
		ship_field_level(ship, emp, "defenses"),
		ship_field_level(ship, emp, "sensors")
	)


# Build 340: Silesian Confederacy signature lever — License Foreign Tech (convert treasury into immediate RP)
static func tech_license_cooldown_remaining(state, faction_id: String) -> float:
	if state == null or not state.empires.has(faction_id):
		return 0.0
	var emp: Dictionary = state.empires[faction_id]
	var cd_day: float = float(emp.get("tech_license_cd_day", -1.0))
	return maxf(0.0, cd_day - float(state.day_float))


static func purchase_tech_license(state, faction_id: String, field: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	if not EmpireIdentityType.get_bool(faction_id, "can_license_tech", false):
		return {"ok": false, "msg": "Foreign technology licensing is not available under this empire's doctrine."}
	if not FIELD_DEFS.has(field):
		return {"ok": false, "msg": "Unknown research field."}
	var emp: Dictionary = state.empires[faction_id]
	var br: Dictionary = ensure_empire_bures(emp, faction_id)
	var levels: Dictionary = br["levels"]
	if int(levels.get(field, 0)) >= REPEATABLE_MAX_LEVEL:
		return {"ok": false, "msg": "%s is already mastered (Lv %d)." % [str((FIELD_DEFS[field] as Dictionary)["short"]), REPEATABLE_MAX_LEVEL]}
	var rem: float = tech_license_cooldown_remaining(state, faction_id)
	if rem > 0.01:
		return {"ok": false, "msg": "Tech licensing on cooldown (%d days remaining)." % ceili(rem)}
	var cost_cr: int = EmpireIdentityType.get_int(faction_id, "tech_license_cost", 260)
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Need %d Cr to license foreign technology." % cost_cr}
	var rp_gain: float = EmpireIdentityType.get_float(faction_id, "tech_license_rp", 45.0)
	var cd_days: float = EmpireIdentityType.get_float(faction_id, "tech_license_cooldown_days", 180.0)
	emp["treasury"] = float(emp.get("treasury", 0.0)) - float(cost_cr)
	emp["tech_license_cd_day"] = float(state.day_float) + cd_days
	var invested: Dictionary = br["invested"]
	invested[field] = float(invested.get(field, 0.0)) + rp_gain
	var flbl: String = str((FIELD_DEFS[field] as Dictionary)["short"])
	if faction_id == str(state.player_faction):
		state.add_log("BURES LICENSING: Purchased foreign %s patents (+%d RP for %d Cr; %d-day cooldown)." % [flbl, roundi(rp_gain), cost_cr, roundi(cd_days)], "tech")
	return {"ok": true, "msg": "Licensed foreign %s patents (+%d RP)." % [flbl, roundi(rp_gain)], "rp_gain": rp_gain, "cost_cr": cost_cr}
