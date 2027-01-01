# Build 109/115 (Slices 2 & Specialty Ordnance): Bureau of Logistics (BuLog) —
# World Production Focuses, Per-System Ordnance Lines, 5 Individual Missile Stockpiles,
# Naval Depots, Ship Magazine Loading & Fleet Resupply.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuLogSystem
extends RefCounted

const BuResType = preload("res://scripts/strategic/bures_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")

const FOCUS_ORDER := ["balanced", "munitions", "spares", "commerce", "hull_parts"]
const ORDNANCE_LINE_ORDER := ["standard", "mixed", "extended", "stealth", "ew", "probe"]
const MAX_DEPOT_LEVEL := 3
const DEPOT_UPGRADE_COSTS := {
	1: {"cr": 1800, "spares": 360, "days": 150.0},
	2: {"cr": 2800, "spares": 520, "days": 180.0},
	3: {"cr": 4400, "spares": 840, "days": 240.0},
}
const DEPOT_ANNUAL_UPKEEP_BY_TIER := {0: 0, 1: 180, 2: 360, 3: 540}
# Build 282: 4X Defense Industry Investment (Ordnance Works & Spares Foundry on major industrial hubs)
const MAX_INDUSTRY_LEVEL := 3
const INDUSTRY_HUB_MIN_ECON := 70
const INDUSTRY_DEFS := {
	"ordnance": {
		"label": "Ordnance Works",
		"short": "Ord",
		"field": "ordnance_works_lv",
		"desc": "+22% local Missiles & +10% specialty ordnance yield per level.",
		"msl_bonus_per_lv": 0.22,
		"spec_bonus_per_lv": 0.10,
		"upkeep_per_lv": 65,
		"costs": {
			1: {"cr": 420, "spares": 70, "days": 120.0},
			2: {"cr": 680, "spares": 115, "days": 150.0},
			3: {"cr": 1050, "spares": 180, "days": 180.0},
		},
	},
	"spares": {
		"label": "Spares Foundry",
		"short": "Spr",
		"field": "spares_foundry_lv",
		"desc": "+25% local Spares & +6% Shipyard speed per level.",
		"spares_bonus_per_lv": 0.25,
		"yard_bonus_per_lv": 0.06,
		"upkeep_per_lv": 55,
		"costs": {
			1: {"cr": 380, "spares": 60, "days": 120.0},
			2: {"cr": 620, "spares": 100, "days": 150.0},
			3: {"cr": 960, "spares": 160, "days": 180.0},
		},
	},
}
const EMERGENCY_MISSILES_QTY := 250
const EMERGENCY_MISSILES_CR := 140
const EMERGENCY_SPARES_QTY := 60
const EMERGENCY_SPARES_CR := 160

const CLASS_MAG_CAPACITY := {
	"gryf": 96, "falcon": 120, "bastogne": 128, "dolch": 128, "liberator": 110, "cheslav": 128,
	"courageous": 160, "brilliance": 170, "nachtschatten": 180, "wroclaw": 175, "apollo": 190, "conqueror": 200,
	"telmach": 250, "crusader": 270, "prince_consort": 280, "emden": 290, "jarmon": 280, "sword": 320, "star_knight": 340,
	"mars_b": 420, "silesia": 440, "reliant": 520, "mendelssohn": 520, "astra": 760,
	"medusa_sdp": 1200, "roland_ddp": 240, "wayfarer_q": 260, "pathfinder": 84,
	"minotaur_clac": 368, "basic_lac": 62, "shrike_lac": 48, "ferret_lac": 228, "katana_lac": 52,
	"starhauler": 0, "pegasus": 0, "daedalus": 80, "schronienie": 432,
}

const ORDNANCE_LINE_DEFS := {
	"standard": {"label": "Standard Only", "desc": "100% Standard anti-ship missiles (full production volume)."},
	"mixed": {"label": "Balanced Mix", "desc": "60% Standard + 40% split across EXT, Stealth, EW & Probe (slower specialty output)."},
	"extended": {"label": "Extended-Range", "desc": "100% Extended-Range multi-stage missiles (0.55x volume)."},
	"stealth": {"label": "Stealth Missiles", "desc": "100% Low-emission Stealth missiles (0.40x volume — slow & specialized)."},
	"ew": {"label": "EW / Jammers", "desc": "100% EM-interference EW warheads (0.45x volume)."},
	"probe": {"label": "Intel Probes", "desc": "100% Telemetry Intel Probe missiles (0.60x volume)."},
}

const ORDNANCE_PRESETS := {
	"standard": {"standard": 100.0, "extended": 0.0, "stealth": 0.0, "ew": 0.0, "probe": 0.0},
	"mixed": {"standard": 60.0, "extended": 12.0, "stealth": 11.0, "ew": 10.0, "probe": 7.0},
	"extended": {"standard": 0.0, "extended": 100.0, "stealth": 0.0, "ew": 0.0, "probe": 0.0},
	"stealth": {"standard": 0.0, "extended": 0.0, "stealth": 100.0, "ew": 0.0, "probe": 0.0},
	"ew": {"standard": 0.0, "extended": 0.0, "stealth": 0.0, "ew": 100.0, "probe": 0.0},
	"probe": {"standard": 0.0, "extended": 0.0, "stealth": 0.0, "ew": 0.0, "probe": 100.0},
}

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
		var oline := str(s.get("ordnance_line", ""))
		if oline != "custom" and not ORDNANCE_LINE_DEFS.has(oline):
			# Capital/shipyard worlds default to Balanced Mix; secondary worlds default to Standard
			oline = "mixed" if bool(s.get("shipyard", false)) else "standard"
		s["ordnance_line"] = oline
		ensure_system_ordnance_alloc(s)
		var def_depot := 1 if bool(s.get("shipyard", false)) else 0
		if not s.has("depot_level"):
			s["depot_level"] = def_depot
		else:
			s["depot_level"] = clampi(int(s.get("depot_level", def_depot)), 0, MAX_DEPOT_LEVEL)
		if not s.has("depot_build_job") or typeof(s["depot_build_job"]) != TYPE_DICTIONARY:
			s["depot_build_job"] = {}
		s["ordnance_works_lv"] = clampi(int(s.get("ordnance_works_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
		s["spares_foundry_lv"] = clampi(int(s.get("spares_foundry_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
		if not s.has("industry_build_job") or typeof(s["industry_build_job"]) != TYPE_DICTIONARY:
			s["industry_build_job"] = {}


static func ensure_system_ordnance_alloc(sys: Dictionary) -> Dictionary:
	if not sys.has("ordnance_alloc") or typeof(sys["ordnance_alloc"]) != TYPE_DICTIONARY or (sys["ordnance_alloc"] as Dictionary).is_empty():
		var oline := str(sys.get("ordnance_line", "mixed" if bool(sys.get("shipyard", false)) else "standard"))
		var preset: Dictionary = ORDNANCE_PRESETS.get(oline, ORDNANCE_PRESETS["standard"])
		sys["ordnance_alloc"] = preset.duplicate(true)
	var alloc: Dictionary = sys["ordnance_alloc"]
	_normalize_ordnance_alloc(alloc, "")
	return alloc


static func _normalize_ordnance_alloc(alloc: Dictionary, anchor_key: String) -> void:
	for mt in MissileTypesType.ORDER:
		alloc[mt] = clampf(float(alloc.get(mt, 0.0)), 0.0, 100.0)
	var anchor_val := float(alloc.get(anchor_key, 0.0)) if anchor_key != "" else 0.0
	var target_rem := maxf(0.0, 100.0 - anchor_val)
	var others: Array = []
	var other_sum := 0.0
	for mt in MissileTypesType.ORDER:
		if mt != anchor_key:
			others.append(mt)
			other_sum += float(alloc[mt])
	if others.is_empty():
		return
	if other_sum <= 0.001:
		var share := target_rem / float(others.size())
		for o_mt in others:
			alloc[str(o_mt)] = share
	else:
		var factor := target_rem / other_sum
		for o_mt in others:
			alloc[str(o_mt)] = float(alloc[str(o_mt)]) * factor
	# Clamp rounding drift onto the largest non-anchor entry so sum is exact 100.0
	var total_now := 0.0
	for mt in MissileTypesType.ORDER:
		alloc[mt] = snappedf(clampf(float(alloc[mt]), 0.0, 100.0), 0.1)
		total_now += float(alloc[mt])
	var drift := 100.0 - total_now
	if absf(drift) > 0.01:
		var fix_k := str(others[0])
		for o_mt in others:
			if float(alloc[str(o_mt)]) > float(alloc[fix_k]):
				fix_k = str(o_mt)
		alloc[fix_k] = clampf(float(alloc[fix_k]) + drift, 0.0, 100.0)


static func set_system_ordnance_pct(state, faction_id: String, sys_id: String, missile_type: String, new_pct: float) -> Dictionary:
	if not MissileTypesType.SPECS.has(missile_type) or not state.systems.has(sys_id):
		return {"ok": false, "msg": "Invalid system or missile type."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "System is not controlled by your empire."}
	var alloc := ensure_system_ordnance_alloc(s)
	alloc[missile_type] = clampf(new_pct, 0.0, 100.0)
	_normalize_ordnance_alloc(alloc, missile_type)
	s["ordnance_line"] = "custom"
	return {"ok": true, "alloc": alloc, "msg": "%s %s production set to %d%%." % [str(s["name"]), MissileTypesType.display_name(missile_type), roundi(float(alloc[missile_type]))]}


static func default_ship_stocks(mag_cap: int, faction_id: String = "") -> Dictionary:
	if faction_id == "pirates":
		var cap := maxi(0, mag_cap)
		if cap <= 0:
			return MissileTypesType.empty_stocks()
		var ext_n := roundi(float(cap) * 0.02)
		var stl_n := roundi(float(cap) * 0.02)
		var ew_n := roundi(float(cap) * 0.01)
		var prb_n := roundi(float(cap) * 0.01)
		var spec_tot := ext_n + stl_n + ew_n + prb_n
		if spec_tot > cap:
			ext_n = 0
			stl_n = 0
			ew_n = 0
			prb_n = 0
			spec_tot = 0
		return {
			"standard": maxi(0, cap - spec_tot),
			"extended": ext_n,
			"stealth": stl_n,
			"ew": ew_n,
			"probe": prb_n,
		}
	return MissileTypesType.default_ship_stocks(mag_cap)


static func ensure_missile_stocks(emp: Dictionary) -> Dictionary:
	if emp.is_empty():
		return MissileTypesType.empty_stocks()
	if not emp.has("missile_stocks") or typeof(emp["missile_stocks"]) != TYPE_DICTIONARY or (emp["missile_stocks"] as Dictionary).is_empty():
		var legacy_tot := maxi(0, int(emp.get("missiles", 1500)))
		var is_pirate := str(emp.get("id", "")) == "pirates"
		var ext_n := roundi(float(legacy_tot) * (0.02 if is_pirate else 0.10))
		var stl_n := roundi(float(legacy_tot) * (0.02 if is_pirate else 0.07))
		var ew_n := roundi(float(legacy_tot) * (0.01 if is_pirate else 0.06))
		var prb_n := roundi(float(legacy_tot) * (0.01 if is_pirate else 0.05))
		var std_n := maxi(0, legacy_tot - ext_n - stl_n - ew_n - prb_n)
		emp["missile_stocks"] = {
			"standard": std_n,
			"extended": ext_n,
			"stealth": stl_n,
			"ew": ew_n,
			"probe": prb_n,
		}
	else:
		emp["missile_stocks"] = MissileTypesType.sanitize_stocks(emp["missile_stocks"] as Dictionary, 999999)
		if emp.has("missiles"):
			var raw_m := maxi(0, int(emp["missiles"]))
			var cur_t := MissileTypesType.total_stocks(emp["missile_stocks"] as Dictionary)
			if raw_m != cur_t:
				var st_d: Dictionary = emp["missile_stocks"]
				if raw_m > cur_t:
					st_d["standard"] = int(st_d["standard"]) + (raw_m - cur_t)
				elif cur_t > 0:
					var scale := float(raw_m) / float(cur_t)
					for mt in MissileTypesType.ORDER:
						st_d[mt] = roundi(float(st_d[mt]) * scale)
					var fix_d := raw_m - MissileTypesType.total_stocks(st_d)
					st_d["standard"] = maxi(0, int(st_d["standard"]) + fix_d)
	sync_empire_missile_total(emp)
	return emp["missile_stocks"] as Dictionary


static func sync_empire_missile_total(emp: Dictionary) -> int:
	if emp.is_empty() or not emp.has("missile_stocks"):
		return 0
	var tot := MissileTypesType.total_stocks(emp["missile_stocks"] as Dictionary)
	emp["missiles"] = tot
	return tot


static func add_empire_missiles(emp: Dictionary, type_id: String, qty: int) -> void:
	if emp.is_empty() or qty == 0:
		return
	var stocks := ensure_missile_stocks(emp)
	var k := type_id if MissileTypesType.SPECS.has(type_id) else "standard"
	stocks[k] = maxi(0, int(stocks.get(k, 0)) + qty)
	sync_empire_missile_total(emp)


static func take_empire_missiles(emp: Dictionary, type_id: String, qty: int) -> int:
	if emp.is_empty() or qty <= 0:
		return 0
	var stocks := ensure_missile_stocks(emp)
	var k := type_id if MissileTypesType.SPECS.has(type_id) else "standard"
	var avail := maxi(0, int(stocks.get(k, 0)))
	var taken := mini(avail, qty)
	stocks[k] = avail - taken
	sync_empire_missile_total(emp)
	return taken


static func ship_magazine_capacity(state, ship: Dictionary) -> int:
	var cid := str(ship.get("class_id", "falcon"))
	if state != null and state.custom_designs.has(cid):
		var cd: Dictionary = state.custom_designs[cid]
		var fid := str(cd.get("faction", state.player_faction))
		var emp: Dictionary = state.empires.get(fid, {})
		var ev: Dictionary = ShipDesignerType.evaluate_design(cd, emp)
		return maxi(32, int(ev.get("total_missiles", 180)))
	return int(CLASS_MAG_CAPACITY.get(cid, 180))


static func ensure_ship_ordnance(state, ship: Dictionary, faction_id: String = "") -> Dictionary:
	var cap := ship_magazine_capacity(state, ship)
	if cap <= 0:
		ship["ordnance"] = MissileTypesType.empty_stocks()
		return ship["ordnance"] as Dictionary
	var fid := faction_id if faction_id != "" else str(ship.get("faction", ""))
	if fid == "" and str(ship.get("name", "")).begins_with("CRS "):
		fid = "pirates"
	if not ship.has("ordnance") or typeof(ship["ordnance"]) != TYPE_DICTIONARY or (ship["ordnance"] as Dictionary).is_empty():
		var fill := roundi(float(cap) * clampf(float(ship.get("mag_pct", 100.0)), 0.0, 100.0) / 100.0)
		ship["ordnance"] = default_ship_stocks(fill, fid)
	else:
		ship["ordnance"] = MissileTypesType.sanitize_stocks(ship["ordnance"] as Dictionary, cap)
		var expected_m := roundi(float(cap) * clampf(float(ship.get("mag_pct", 100.0)), 0.0, 100.0) / 100.0)
		var cur_ord: Dictionary = ship["ordnance"]
		var cur_tot := MissileTypesType.total_stocks(cur_ord)
		if absi(cur_tot - expected_m) > 2:
			if expected_m <= 0:
				ship["ordnance"] = MissileTypesType.empty_stocks()
			elif cur_tot <= 0:
				ship["ordnance"] = default_ship_stocks(expected_m, fid)
			else:
				var sc := float(expected_m) / float(cur_tot)
				for mt in MissileTypesType.ORDER:
					cur_ord[mt] = roundi(float(cur_ord[mt]) * sc)
				var diff := expected_m - MissileTypesType.total_stocks(cur_ord)
				cur_ord["standard"] = maxi(0, int(cur_ord["standard"]) + diff)
				ship["ordnance"] = MissileTypesType.sanitize_stocks(cur_ord, cap)
	return ship["ordnance"] as Dictionary


static func load_ship_ordnance(state, faction_id: String, fleet_id: String, ship_uid: String, desired: Dictionary) -> Dictionary:
	if not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Invalid fleet or empire."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Ship must be stationed at a friendly star system to change missile loadout."}
	var flt_sys_id := str(flt.get("system_id", ""))
	if not state.is_system_friendly_port(faction_id, flt_sys_id):
		return {"ok": false, "msg": "Ship must orbit a friendly or allied star system to reload magazines."}
	var ship: Dictionary = {}
	for sh in (flt.get("ships", []) as Array):
		if str((sh as Dictionary).get("uid", "")) == ship_uid:
			ship = sh
			break
	if ship.is_empty():
		return {"ok": false, "msg": "Warship not found in fleet."}
	var cap := ship_magazine_capacity(state, ship)
	var clean_des := MissileTypesType.empty_stocks()
	var req_total := 0
	for mt in MissileTypesType.ORDER:
		var v := maxi(0, int(desired.get(mt, 0)))
		clean_des[mt] = v
		req_total += v
	if req_total > cap:
		return {"ok": false, "msg": "Requested %d missiles exceeds %s magazine capacity (%d)." % [req_total, str(ship["name"]), cap]}
	var emp: Dictionary = state.empires[faction_id]
	var emp_stocks := ensure_missile_stocks(emp)
	var cur_ord := ensure_ship_ordnance(state, ship)
	# First validate every missile type has enough empire stockpile for any net increase!
	for mt in MissileTypesType.ORDER:
		var delta := int(clean_des[mt]) - int(cur_ord.get(mt, 0))
		if delta > 0 and int(emp_stocks.get(mt, 0)) < delta:
			return {"ok": false, "msg": "Need %d more %s missiles in empire stockpile (have %d)." % [
				delta, MissileTypesType.display_name(mt), int(emp_stocks.get(mt, 0))]}
	# Apply exact swap (returning unloaded rounds back into empire stockpiles!)
	for mt in MissileTypesType.ORDER:
		var delta2 := int(clean_des[mt]) - int(cur_ord.get(mt, 0))
		emp_stocks[mt] = maxi(0, int(emp_stocks.get(mt, 0)) - delta2)
		cur_ord[mt] = int(clean_des[mt])
	ship["ordnance"] = cur_ord
	ship["mag_pct"] = clampf(100.0 * float(req_total) / float(maxi(1, cap)), 0.0, 100.0)
	sync_empire_missile_total(emp)
	return {"ok": true, "msg": "Updated %s magazine loadout (%d / %d missiles loaded)." % [str(ship["name"]), req_total, cap]}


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


static func set_system_ordnance_line(state, faction_id: String, sys_id: String, line_id: String) -> Dictionary:
	if not ORDNANCE_LINE_DEFS.has(line_id) or not state.systems.has(sys_id):
		return {"ok": false, "msg": "Invalid system or ordnance line."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "System is not controlled by your empire."}
	s["ordnance_line"] = line_id
	var preset: Dictionary = ORDNANCE_PRESETS.get(line_id, ORDNANCE_PRESETS["standard"])
	s["ordnance_alloc"] = preset.duplicate(true)
	var lbl := str((ORDNANCE_LINE_DEFS[line_id] as Dictionary)["label"])
	return {"ok": true, "msg": "%s ordnance factories retooled to %s." % [str(s["name"]), lbl]}


static func depot_upgrade_cost(cur_level: int, faction_id: String = "") -> Dictionary:
	var nxt := cur_level + 1
	var raw: Dictionary = DEPOT_UPGRADE_COSTS.get(nxt, {})
	if raw.is_empty() or faction_id == "":
		return raw
	var cm: float = EmpireIdentityType.get_float(faction_id, "depot_cost_mult", 1.0)
	if absf(cm - 1.0) < 0.001:
		return raw
	var out: Dictionary = raw.duplicate()
	out["cr"] = roundi(float(raw.get("cr", 0)) * cm)
	out["spares"] = roundi(float(raw.get("spares", 0)) * cm)
	return out


static func upgrade_depot(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "You do not control this star system."}
	var def_lv := 1 if bool(s.get("shipyard", false)) else 0
	var cur_lv := clampi(int(s.get("depot_level", def_lv)), 0, MAX_DEPOT_LEVEL)
	if cur_lv >= MAX_DEPOT_LEVEL:
		return {"ok": false, "msg": "%s Depot is already at maximum Tier %d." % [str(s["name"]), MAX_DEPOT_LEVEL]}
	var cur_job: Dictionary = s.get("depot_build_job", {})
	if not cur_job.is_empty():
		return {"ok": false, "msg": "%s already has a depot construction project underway." % str(s["name"])}
	var cost: Dictionary = depot_upgrade_cost(cur_lv, faction_id)
	var cr_c := float(cost.get("cr", 1800))
	var sp_c := int(cost.get("spares", 360))
	var days_c := float(cost.get("days", 150.0))
	var emp: Dictionary = state.empires[faction_id]
	if float(emp["treasury"]) < cr_c:
		return {"ok": false, "msg": "Need %d Cr to construct depot." % roundi(cr_c)}
	if int(emp["spares"]) < sp_c:
		return {"ok": false, "msg": "Need %d Spares to construct depot." % sp_c}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	var tgt_lv := cur_lv + 1
	s["depot_build_job"] = {"target_level": tgt_lv, "days_done": 0.0, "days_total": days_c}
	if faction_id == state.player_faction:
		var verb := "Constructing Tier 1 Forward Depot" if cur_lv <= 0 else ("Upgrading Naval Depot to Tier %d" % tgt_lv)
		state.add_log("BuLog: %s at %s (%d days, %d Cr / %d Spr)." % [verb, str(s["name"]), roundi(days_c), roundi(cr_c), sp_c], "econ")
	return {"ok": true, "msg": "Started Tier %d Naval Depot construction at %s (%d days)." % [tgt_lv, str(s["name"]), roundi(days_c)]}


static func is_industrial_hub(sys: Dictionary) -> bool:
	if sys.is_empty():
		return false
	return bool(sys.get("shipyard", false)) or int(sys.get("depot_level", 0)) >= 1 or int(sys.get("econ", 0)) >= INDUSTRY_HUB_MIN_ECON


static func industry_upgrade_cost(kind: String, cur_level: int) -> Dictionary:
	if not INDUSTRY_DEFS.has(kind):
		return {}
	var costs: Dictionary = (INDUSTRY_DEFS[kind] as Dictionary).get("costs", {}) as Dictionary
	return (costs.get(cur_level + 1, {}) as Dictionary).duplicate(true)


static func upgrade_defense_industry(state, faction_id: String, sys_id: String, kind: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	if not INDUSTRY_DEFS.has(kind):
		return {"ok": false, "msg": "Unknown defense industry type."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "You do not control this star system."}
	if not is_industrial_hub(s):
		return {"ok": false, "msg": "%s is not a major industrial hub (requires Shipyard, Naval Depot, or Econ >= %d)." % [str(s.get("name", sys_id)), INDUSTRY_HUB_MIN_ECON]}
	var cur_ijob: Dictionary = s.get("industry_build_job", {}) as Dictionary
	if not cur_ijob.is_empty():
		return {"ok": false, "msg": "%s already has an industrial expansion underway." % str(s.get("name", sys_id))}
	var idef: Dictionary = INDUSTRY_DEFS[kind] as Dictionary
	var field_k: String = str(idef["field"])
	var cur_lv: int = clampi(int(s.get(field_k, 0)), 0, MAX_INDUSTRY_LEVEL)
	if cur_lv >= MAX_INDUSTRY_LEVEL:
		return {"ok": false, "msg": "%s %s is already at maximum Tier %d." % [str(s.get("name", sys_id)), str(idef["label"]), MAX_INDUSTRY_LEVEL]}
	var cost: Dictionary = industry_upgrade_cost(kind, cur_lv)
	var cr_c: float = float(cost.get("cr", 400))
	var sp_c: int = int(cost.get("spares", 70))
	var days_c: float = float(cost.get("days", 120.0))
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < cr_c:
		return {"ok": false, "msg": "Need %d Cr to expand %s." % [roundi(cr_c), str(idef["label"])]}
	if int(emp.get("spares", 0)) < sp_c:
		return {"ok": false, "msg": "Need %d Spares to expand %s." % [sp_c, str(idef["label"])]}
	emp["treasury"] = float(emp["treasury"]) - cr_c
	emp["spares"] = int(emp["spares"]) - sp_c
	var tgt_lv: int = cur_lv + 1
	s["industry_build_job"] = {"kind": kind, "target_level": tgt_lv, "days_done": 0.0, "days_total": days_c}
	var msg: String = "BuLog INDUSTRY: Expanding %s at %s to Tier %d (%dd, %d Cr / %d Spr)." % [
		str(idef["label"]), str(s.get("name", sys_id)), tgt_lv, roundi(days_c), roundi(cr_c), sp_c]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {"ok": true, "msg": msg}


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var owner_s: String = str(s.get("owner", ""))
		var blk_mult := 0.25 if str(s.get("blockaded_by", "")) != "" else 1.0
		var occ_mult := 0.50 if int(s.get("occupied_months", 0)) > 0 else 1.0
		var job: Dictionary = s.get("depot_build_job", {})
		if not job.is_empty():
			if owner_s == "neutral" or owner_s == "":
				s["depot_build_job"] = {}
			else:
				job["days_done"] = float(job.get("days_done", 0.0)) + dt_days * blk_mult * occ_mult
				if float(job["days_done"]) >= float(job.get("days_total", 150.0)):
					var tgt := clampi(int(job.get("target_level", 1)), 1, MAX_DEPOT_LEVEL)
					s["depot_level"] = maxi(int(s.get("depot_level", 0)), tgt)
					s["depot_build_job"] = {}
					if owner_s == str(state.player_faction):
						state.add_log("BuLog: Tier %d Naval Depot completed at %s!" % [tgt, str(s.get("name", sid))], "econ")
		var ijob: Dictionary = s.get("industry_build_job", {}) as Dictionary
		if not ijob.is_empty():
			if owner_s == "neutral" or owner_s == "":
				s["industry_build_job"] = {}
			else:
				ijob["days_done"] = float(ijob.get("days_done", 0.0)) + dt_days * blk_mult * occ_mult
				if float(ijob["days_done"]) >= float(ijob.get("days_total", 120.0)):
					var ikind: String = str(ijob.get("kind", "ordnance"))
					var itgt: int = clampi(int(ijob.get("target_level", 1)), 1, MAX_INDUSTRY_LEVEL)
					if INDUSTRY_DEFS.has(ikind):
						var idef_c: Dictionary = INDUSTRY_DEFS[ikind] as Dictionary
						var fk: String = str(idef_c["field"])
						s[fk] = maxi(int(s.get(fk, 0)), itgt)
						if owner_s == str(state.player_faction):
							state.add_log("BuLog INDUSTRY: %s Tier %d completed at %s!" % [str(idef_c["label"]), itgt, str(s.get("name", sid))], "econ")
					s["industry_build_job"] = {}


static func emergency_procurement(state, faction_id: String, kind: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var emp: Dictionary = state.empires[faction_id]
	if kind == "spares":
		if float(emp["treasury"]) < float(EMERGENCY_SPARES_CR):
			return {"ok": false, "msg": "Need %d Cr for emergency spares contract." % EMERGENCY_SPARES_CR}
		emp["treasury"] = float(emp["treasury"]) - float(EMERGENCY_SPARES_CR)
		emp["spares"] = int(emp["spares"]) + EMERGENCY_SPARES_QTY
		if faction_id == state.player_faction:
			state.add_log("BuLog: Emergency procurement delivered +%d spares (%d Cr)." % [EMERGENCY_SPARES_QTY, EMERGENCY_SPARES_CR], "econ")
		return {"ok": true, "msg": "Purchased +%d Spares for %d Cr." % [EMERGENCY_SPARES_QTY, EMERGENCY_SPARES_CR]}
	var m_type := "standard" if kind == "missiles" else kind
	if MissileTypesType.SPECS.has(m_type):
		var sp: Dictionary = MissileTypesType.SPECS[m_type]
		var qty := int(sp["emerg_qty"])
		var cr := int(sp["emerg_cr"])
		if float(emp["treasury"]) < float(cr):
			return {"ok": false, "msg": "Need %d Cr for emergency %s missile contract." % [cr, str(sp["name"])]}
		emp["treasury"] = float(emp["treasury"]) - float(cr)
		add_empire_missiles(emp, m_type, qty)
		if faction_id == state.player_faction:
			state.add_log("BuLog: Emergency contract delivered +%d %s missiles (%d Cr)." % [qty, str(sp["name"]), cr], "econ")
		return {"ok": true, "msg": "Purchased +%d %s Missiles for %d Cr." % [qty, str(sp["name"]), cr]}
	return {"ok": false, "msg": "Unknown supply type."}


static func resupply_fleet_now(state, faction_id: String, fleet_id: String) -> Dictionary:
	if not state.fleets.has(fleet_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Not your fleet."}
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "Cannot rearm while in hyperspace transit."}
	var flt_sys_id := str(flt.get("system_id", ""))
	if not state.is_system_friendly_port(faction_id, flt_sys_id):
		return {"ok": false, "msg": "Fleet must orbit a friendly or allied star system to rearm."}
	var dock_i: Dictionary = state.is_fleet_docked_at_station(flt)
	if not bool(dock_i.get("docked", false)):
		return {"ok": false, "msg": "Fleet must be in orbit of a friendly station or depot to rearm."}
	var emp: Dictionary = state.empires[faction_id]
	var emp_stocks := ensure_missile_stocks(emp)
	var total_used := 0
	var ships_rearmed := 0
	for sh in (flt.get("ships", []) as Array):
		var s_dict: Dictionary = sh
		var cap := ship_magazine_capacity(state, s_dict)
		var ord := ensure_ship_ordnance(state, s_dict, faction_id)
		var cur_tot := MissileTypesType.total_stocks(ord)
		var m_def := maxi(0, cap - cur_tot)
		var c_def := maxf(0.0, 100.0 - float(s_dict.get("cm_pct", 100.0)))
		if m_def <= 0 and c_def <= 0.5:
			continue
		var target_mix := default_ship_stocks(cap, faction_id)
		var loaded_this := 0
		var cm_rearmed := false
		for mt in MissileTypesType.ORDER:
			var want := maxi(0, int(target_mix[mt]) - int(ord.get(mt, 0)))
			if want <= 0:
				continue
			var take := mini(want, int(emp_stocks.get(mt, 0)))
			if take > 0:
				emp_stocks[mt] = int(emp_stocks[mt]) - take
				ord[mt] = int(ord[mt]) + take
				loaded_this += take
		# Fill any remaining empty magazine slots with Standard rounds if available
		var still_empty := maxi(0, cap - MissileTypesType.total_stocks(ord))
		if still_empty > 0 and int(emp_stocks.get("standard", 0)) > 0:
			var fill_s := mini(still_empty, int(emp_stocks["standard"]))
			emp_stocks["standard"] = int(emp_stocks["standard"]) - fill_s
			ord["standard"] = int(ord["standard"]) + fill_s
			loaded_this += fill_s
		if c_def > 0.5:
			var cm_need := maxi(5, roundi(c_def * 0.35))
			var cm_paid := mini(cm_need, int(emp_stocks.get("standard", 0)))
			if cm_paid > 0:
				emp_stocks["standard"] = int(emp_stocks["standard"]) - cm_paid
				loaded_this += cm_paid
			if cm_paid < cm_need and int(emp.get("spares", 0)) > 0:
				var sp_need := maxi(1, ceili(float(cm_need - cm_paid) / 4.0))
				var sp_take := mini(sp_need, int(emp["spares"]))
				emp["spares"] = int(emp["spares"]) - sp_take
				cm_paid = mini(cm_need, cm_paid + sp_take * 4)
			if cm_paid < cm_need:
				for mt_fb in ["probe", "extended", "ew", "stealth"]:
					if cm_paid >= cm_need:
						break
					var fb_take := mini(cm_need - cm_paid, int(emp_stocks.get(mt_fb, 0)))
					if fb_take > 0:
						emp_stocks[mt_fb] = int(emp_stocks[mt_fb]) - fb_take
						cm_paid += fb_take
						loaded_this += fb_take
			if cm_paid > 0:
				s_dict["cm_pct"] = minf(100.0, float(s_dict.get("cm_pct", 100.0)) + c_def * (float(cm_paid) / float(cm_need)))
				cm_rearmed = true
		if loaded_this > 0 or cm_rearmed:
			s_dict["ordnance"] = ord
			s_dict["mag_pct"] = clampf(100.0 * float(MissileTypesType.total_stocks(ord)) / float(maxi(1, cap)), 0.0, 100.0)
			total_used += loaded_this
			ships_rearmed += 1
	sync_empire_missile_total(emp)
	if ships_rearmed == 0:
		return {"ok": false, "msg": "%s magazines are already full (or missile stockpiles are empty)." % str(flt["name"])}
	return {"ok": true, "msg": "Rearmed %d ship(s) in %s using %d missiles." % [ships_rearmed, str(flt["name"]), total_used]}


static func estimate_neutral_supply_markup(state, fleet_id: String) -> Dictionary:
	var out: Dictionary = {"missing_missiles": 0, "missing_cm_pts": 0, "cost_cr": 0, "ships_needing": 0}
	if state == null or not state.fleets.has(fleet_id):
		return out
	var flt: Dictionary = state.fleets[fleet_id]
	var fac: String = str(flt.get("faction", ""))
	var m_miss: int = 0
	var cm_miss: int = 0
	var s_cnt: int = 0
	for sh_i in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_i
		if bool(sh.get("mothballed", false)):
			continue
		var cap: int = ship_magazine_capacity(state, sh)
		var ord: Dictionary = ensure_ship_ordnance(state, sh, fac)
		var m_def: int = maxi(0, cap - MissileTypesType.total_stocks(ord))
		var c_def: int = roundi(maxf(0.0, 100.0 - float(sh.get("cm_pct", 100.0))))
		if m_def > 0 or c_def > 0:
			s_cnt += 1
			m_miss += m_def
			cm_miss += c_def
	var raw_cost: float = float(m_miss) * 0.58 + float(cm_miss) * 1.10
	var markup_cost: int = 0 if (m_miss <= 0 and cm_miss <= 0) else maxi(45, roundi(raw_cost * 1.65))
	out["missing_missiles"] = m_miss
	out["missing_cm_pts"] = cm_miss
	out["cost_cr"] = markup_cost
	out["ships_needing"] = s_cnt
	return out


static func purchase_neutral_supplies(state, faction_id: String, fleet_id: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Not your fleet."}
	var dock_i: Dictionary = state.is_fleet_docked_at_station(flt)
	if not bool(dock_i.get("docked", false)):
		return {"ok": false, "msg": "Fleet must be docked in orbit of the neutral station."}
	var est: Dictionary = estimate_neutral_supply_markup(state, fleet_id)
	var cost_cr: int = int(est.get("cost_cr", 0))
	if cost_cr <= 0:
		return {"ok": false, "msg": "%s magazines and countermissiles are already full." % str(flt["name"])}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Insufficient treasury (%d Cr required for neutral commercial markup)." % cost_cr}
	emp["treasury"] = float(emp["treasury"]) - float(cost_cr)
	for sh_i in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_i
		if bool(sh.get("mothballed", false)):
			continue
		var cap: int = ship_magazine_capacity(state, sh)
		var ord: Dictionary = ensure_ship_ordnance(state, sh, faction_id)
		var m_def: int = maxi(0, cap - MissileTypesType.total_stocks(ord))
		if m_def > 0:
			ord["standard"] = int(ord.get("standard", 0)) + m_def
			sh["ordnance"] = ord
			sh["mag_pct"] = 100.0
		sh["cm_pct"] = 100.0
	var sid: String = str(flt.get("system_id", ""))
	var sys_n: String = str((state.systems.get(sid, {}) as Dictionary).get("name", sid))
	var msg: String = "Neutral Port Resupply (%s): Purchased %d missiles & CM replenishment at +65%% commercial markup (%d Cr)." % [
		sys_n, int(est["missing_missiles"]), cost_cr]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "econ")
	return {"ok": true, "msg": msg}


static func _system_modifier_mult(sys: Dictionary, key: String) -> float:
	var m_arr: Array = sys.get("modifiers", []) as Array
	if m_arr.is_empty():
		return 1.0
	var out: float = 1.0
	for m_item in m_arr:
		if typeof(m_item) == TYPE_DICTIONARY:
			out *= maxf(0.2, float((m_item as Dictionary).get(key, 1.0)))
	return out


static func _empire_relic_mult(state, faction_id: String, key: String) -> float:
	if state == null or faction_id != str(state.player_faction):
		return 1.0
	if not (state.chronicle is Dictionary):
		return 1.0
	var relics: Array = state.chronicle.get("empire_relics", []) as Array
	if relics.is_empty():
		return 1.0
	var out: float = 1.0
	for r_item in relics:
		if typeof(r_item) == TYPE_DICTIONARY:
			out *= maxf(0.2, float((r_item as Dictionary).get(key, 1.0)))
	return out


static func system_yard_mult(sys: Dictionary) -> float:
	var foc_id := str(sys.get("prod_focus", "balanced"))
	var f_spec: Dictionary = FOCUS_DEFS.get(foc_id, FOCUS_DEFS["balanced"])
	var raid_spr_mo := clampi(int(sys.get("raid_spr_months", 0)), 0, 12)
	var raid_yard_mult := 0.65 if raid_spr_mo > 0 else 1.0
	var blk_mult := 0.50 if str(sys.get("blockaded_by", "")) != "" else 1.0
	var occ_mult := 0.65 if int(sys.get("occupied_months", 0)) > 0 else 1.0
	var fnd_lv: int = clampi(int(sys.get("spares_foundry_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
	var fnd_yard_mult: float = 1.0 + 0.06 * float(fnd_lv)
	var mod_yard_mult: float = _system_modifier_mult(sys, "yard_mult")
	return float(f_spec["yard_mult"]) * raid_yard_mult * blk_mult * occ_mult * fnd_yard_mult * mod_yard_mult


static func system_monthly_output(state, sys: Dictionary, faction_id: String) -> Dictionary:
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var emp: Dictionary = state.empires.get(faction_id, {})
	var foc_id := str(sys.get("prod_focus", "balanced"))
	var f_spec: Dictionary = FOCUS_DEFS.get(foc_id, FOCUS_DEFS["balanced"])
	var oline := str(sys.get("ordnance_line", "standard"))
	var alloc := ensure_system_ordnance_alloc(sys)
	var def_depot := 1 if bool(sys.get("shipyard", false)) else 0
	var depot_lv := clampi(int(sys.get("depot_level", def_depot)), 0, MAX_DEPOT_LEVEL)
	var ord_lv: int = clampi(int(sys.get("ordnance_works_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
	var fnd_lv: int = clampi(int(sys.get("spares_foundry_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
	var ord_msl_mult: float = 1.0 + 0.22 * float(ord_lv)
	var ord_spec_mult: float = 1.0 + 0.10 * float(ord_lv)
	var fnd_spr_mult: float = 1.0 + 0.25 * float(fnd_lv)
	var fnd_yard_mult: float = 1.0 + 0.06 * float(fnd_lv)
	var depot_msl_mult := 0.0 if depot_lv <= 0 else (1.0 + 0.25 * float(depot_lv - 1))
	var depot_spr_mult := 0.55 if depot_lv <= 0 else (1.0 + 0.25 * float(depot_lv - 1))
	var tech_yield := BuResType.logistics_yield_mult(emp)
	var raid_msl_mo := clampi(int(sys.get("raid_msl_months", 0)), 0, 12)
	var raid_spr_mo := clampi(int(sys.get("raid_spr_months", 0)), 0, 12)
	var raid_msl_mult := 0.50 if raid_msl_mo > 0 else 1.0
	var raid_spr_mult := 0.50 if raid_spr_mo > 0 else 1.0
	var raid_yard_mult := 0.65 if raid_spr_mo > 0 else 1.0
	var is_blockaded := str(sys.get("blockaded_by", "")) != ""
	var occ_mo := clampi(int(sys.get("occupied_months", 0)), 0, 24)
	var blk_out_mult := 0.25 if is_blockaded else 1.0
	var occ_out_mult := 0.50 if occ_mo > 0 else 1.0
	var status_mult := blk_out_mult * occ_out_mult
	var boons: Dictionary = MinorPolitiesType.boons_for(state, faction_id)
	var polity_econ := float(boons.get("econ_mult", 1.0))
	var polity_spr := float(boons.get("spares_mult", 1.0))
	var polity_sew := float(boons.get("stealth_ew_prod_mult", 1.0))
	var doc_m: Dictionary = DomesticFactionsType.empire_doctrine_modifiers(state, faction_id)
	var lane_b := TradeLanesType.system_trade_bonus(state, str(sys.get("id", "")), faction_id)
	var lane_cr_eff: float = float(lane_b["econ_cr"]) * float(doc_m.get("trade_mult", 1.0))
	var is_wh_hub: bool = bool(sys.get("wormhole_hub", false))
	var wh_mult: float = 1.28 if is_wh_hub else 1.0
	var wh_tolls_cr: float = (18.0 * status_mult) if is_wh_hub else 0.0
	var mono_cnt: int = 0
	if state != null and typeof(state.monopoles) == TYPE_DICTIONARY:
		var m_by_f = state.monopoles.get("collected_by_faction", {})
		if typeof(m_by_f) == TYPE_DICTIONARY:
			mono_cnt = int((m_by_f as Dictionary).get(faction_id, 0))
	var mono_econ_mult: float = 1.12 if mono_cnt >= 4 else (1.05 if mono_cnt >= 2 else 1.0)
	var mono_msl_mult: float = 1.15 if mono_cnt >= 4 else (1.06 if mono_cnt >= 2 else 1.0)
	var mod_econ_mult: float = _system_modifier_mult(sys, "econ_mult") * _empire_relic_mult(state, faction_id, "econ_mult") * mono_econ_mult
	var mod_msl_mult: float = _system_modifier_mult(sys, "msl_mult") * _empire_relic_mult(state, faction_id, "msl_mult") * mono_msl_mult
	var mod_spr_mult: float = _system_modifier_mult(sys, "spares_mult") * _empire_relic_mult(state, faction_id, "spares_mult")
	var econ_cr := (float(sys.get("econ", 0)) * float(fdef.get("trade_mult", 1.0)) * 0.19 * float(f_spec["econ_mult"]) * status_mult * polity_econ * float(doc_m.get("econ_mult", 1.0)) * wh_mult * mod_econ_mult) + wh_tolls_cr + lane_cr_eff
	var fp_b: float = EmpireIdentityType.get_float(faction_id, "free_port_transit_bonus", 0.0)
	if fp_b > 0.001:
		var has_ext_nb := false
		for nb_v in (sys.get("neighbors", []) as Array):
			var nb_s: Dictionary = state.systems.get(str(nb_v), {})
			var nb_own: String = str(nb_s.get("owner", ""))
			if nb_own != "" and nb_own != faction_id:
				has_ext_nb = true
				break
		if has_ext_nb:
			econ_cr *= (1.0 + fp_b)
	var base_msl := float(sys.get("msl_prod", 0)) * float(f_spec["msl_mult"]) * depot_msl_mult * ord_msl_mult * 0.75 * tech_yield * raid_msl_mult * status_mult * float(doc_m.get("msl_mult", 1.0)) * mod_msl_mult
	var bd := MissileTypesType.empty_stocks()
	for mt in MissileTypesType.ORDER:
		var pct := clampf(float(alloc.get(mt, 0.0)), 0.0, 100.0) / 100.0
		var mt_boon := polity_sew if (mt == "stealth" or mt == "ew") else 1.0
		var spec_m: float = ord_spec_mult if mt != "standard" else 1.0
		bd[mt] = roundi(base_msl * pct * MissileTypesType.prod_mult(mt) * mt_boon * spec_m)
	var msl := MissileTypesType.total_stocks(bd)
	var spr := roundi(float(sys.get("spares_prod", 0)) * float(f_spec["spares_mult"]) * depot_spr_mult * fnd_spr_mult * tech_yield * raid_spr_mult * status_mult * polity_spr * float(doc_m.get("spares_mult", 1.0)) * mod_spr_mult) + int(lane_b["spares"])
	return {
		"sys_id": str(sys.get("id", "")),
		"name": str(sys.get("name", "")),
		"focus": foc_id,
		"ordnance_line": oline,
		"ordnance_alloc": alloc.duplicate(true),
		"depot_level": depot_lv,
		"depot_build_job": (sys.get("depot_build_job", {}) as Dictionary).duplicate(true),
		"is_hub": is_industrial_hub(sys),
		"ordnance_works_lv": ord_lv,
		"spares_foundry_lv": fnd_lv,
		"industry_build_job": (sys.get("industry_build_job", {}) as Dictionary).duplicate(true),
		"econ_cr": econ_cr,
		"wormhole_hub": is_wh_hub,
		"wh_tolls_cr": wh_tolls_cr,
		"trade_lane_cr": lane_cr_eff,
		"trade_lane_spares": int(lane_b["spares"]),
		"missiles": msl,
		"missile_breakdown": bd,
		"spares": spr,
		"yard_mult": float(f_spec["yard_mult"]) * fnd_yard_mult * raid_yard_mult * (0.50 if is_blockaded else 1.0) * (0.65 if occ_mo > 0 else 1.0) * float(doc_m.get("yard_mult", 1.0)),
		"raid_msl_months": raid_msl_mo,
		"raid_spr_months": raid_spr_mo,
		"raid_msl_days": maxf(0.0, float(sys.get("raid_msl_days", float(raid_msl_mo) * 30.0))),
		"raid_spr_days": maxf(0.0, float(sys.get("raid_spr_days", float(raid_spr_mo) * 30.0))),
		"blockaded": is_blockaded,
		"occupied_months": occ_mo,
	}


static func projected_monthly_output(state, faction_id: String) -> Dictionary:
	var total_cr := 0.0
	var total_msl := 0
	var total_spr := 0
	var total_bd := MissileTypesType.empty_stocks()
	var rows: Array = []
	for sid in state.systems.keys():
		var sys: Dictionary = state.systems[sid]
		if str(sys.get("owner", "")) != faction_id:
			continue
		var row := system_monthly_output(state, sys, faction_id)
		total_cr += float(row["econ_cr"])
		total_msl += int(row["missiles"])
		total_spr += int(row["spares"])
		var rbd: Dictionary = row["missile_breakdown"]
		for mt in MissileTypesType.ORDER:
			total_bd[mt] = int(total_bd[mt]) + int(rbd.get(mt, 0))
		rows.append(row)
	var trade_bonus_mult := 1.0
	var pacts := 0
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != faction_id:
			var dk: String = str(state.diplo_key(faction_id, o_str))
			if str(state.treaties.get(dk, "")) == "trade":
				pacts += 1
	trade_bonus_mult += float(pacts) * EmpireIdentityType.get_float(faction_id, "trade_pact_bonus", 0.12)
	var emp: Dictionary = state.empires.get(faction_id, {})
	var pol: Dictionary = emp.get("politics", {})
	if int(pol.get("trade_subsidy_months", 0)) > 0:
		trade_bonus_mult += 0.20
	var tariff_cnt: int = 0
	if typeof(state.tariff_squeezes) == TYPE_DICTIONARY:
		for other_t in state.PLAYABLE_FACTIONS:
			var ot_str := str(other_t)
			if ot_str != faction_id:
				var tk: String = str(state.diplo_key(faction_id, ot_str))
				if bool((state.tariff_squeezes as Dictionary).get(tk, false)):
					tariff_cnt += 1
	if tariff_cnt > 0:
		trade_bonus_mult = maxf(0.65, trade_bonus_mult - 0.08 * float(tariff_cnt))
	trade_bonus_mult *= SolarianCrisisType.trade_tariff_mult(state, faction_id)
	total_cr *= trade_bonus_mult
	return {
		"econ_cr": total_cr,
		"missiles": total_msl,
		"missile_breakdown": total_bd,
		"spares": total_spr,
		"trade_bonus_mult": trade_bonus_mult,
		"tariff_squeezes": tariff_cnt,
		"by_system": rows,
	}


static func annual_depot_upkeep(state, faction_id: String) -> int:
	var total := 0
	for sid in state.systems.keys():
		var sys: Dictionary = state.systems[sid]
		if str(sys.get("owner", "")) == faction_id:
			var def_lv := 1 if bool(sys.get("shipyard", false)) else 0
			var lv := clampi(int(sys.get("depot_level", def_lv)), 0, MAX_DEPOT_LEVEL)
			total += int(DEPOT_ANNUAL_UPKEEP_BY_TIER.get(lv, 0))
	return roundi(float(total) * EmpireIdentityType.get_float(faction_id, "depot_upkeep_mult", 1.0))


static func annual_industry_upkeep(state, faction_id: String) -> int:
	var total: int = 0
	for sid in state.systems.keys():
		var sys: Dictionary = state.systems[sid]
		if str(sys.get("owner", "")) == faction_id:
			var ord_lv: int = clampi(int(sys.get("ordnance_works_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
			var fnd_lv: int = clampi(int(sys.get("spares_foundry_lv", 0)), 0, MAX_INDUSTRY_LEVEL)
			total += ord_lv * int((INDUSTRY_DEFS["ordnance"] as Dictionary).get("upkeep_per_lv", 65))
			total += fnd_lv * int((INDUSTRY_DEFS["spares"] as Dictionary).get("upkeep_per_lv", 55))
	return total


# Build 142 / Build 156: Depot-Tier Missile & Spares Storage Caps (base capacity + per-owned-system depot vaults).
const BASE_MISSILES_CAP := 1200
const BASE_SPARES_CAP := 220
const DEPOT_TIER_MISSILE_CAP := {0: 0, 1: 800, 2: 1800, 3: 3400}
const DEPOT_TIER_SPARES_CAP := {0: 0, 1: 140, 2: 320, 3: 600}


static func storage_caps(state, faction_id: String) -> Dictionary:
	var m_cap := BASE_MISSILES_CAP
	var s_cap := BASE_SPARES_CAP
	if state != null:
		for sid in state.systems.keys():
			var sys: Dictionary = state.systems[sid]
			if str(sys.get("owner", "")) == faction_id:
				var def_lv := 1 if bool(sys.get("shipyard", false)) else 0
				var lv := clampi(int(sys.get("depot_level", def_lv)), 0, MAX_DEPOT_LEVEL)
				m_cap += int(DEPOT_TIER_MISSILE_CAP.get(lv, 0))
				s_cap += int(DEPOT_TIER_SPARES_CAP.get(lv, 0))
	return {"missiles_cap": m_cap, "spares_cap": s_cap}


# Build 248: 4X Supply-Line Interdiction & Forward Fleet Readiness
static func evaluate_fleet_supply_line(state, flt: Dictionary) -> Dictionary:
	var out := {
		"status": "depot",
		"label": "In Supply (Depot)",
		"repair_mult": 1.0,
		"rearm_mult": 1.0,
		"wear_mult": 0.0,
		"supply_hops": 0,
		"depot_tier": 1,
		"blockaded": false,
	}
	if state == null or flt.is_empty():
		return out
	var fac := str(flt.get("faction", ""))
	var sid := str(flt.get("system_id", ""))
	var in_transit := str(flt.get("transit_to", "")) != ""
	var convoy_sustained := float(flt.get("convoy_supply_until_day", 0.0)) >= float(state.day_float)
	var sys: Dictionary = state.systems.get(sid, {})
	var is_friendly_sys: bool = (not sys.is_empty()) and (str(sys.get("owner", "")) == fac or bool(state.is_system_friendly_port(fac, sid)))
	var sys_blockaded := (not sys.is_empty()) and str(sys.get("blockaded_by", "")) != "" and str(sys.get("blockaded_by", "")) != fac
	var local_depot := int(sys.get("depot_level", 0)) if is_friendly_sys else 0
	var local_yard := bool(sys.get("shipyard", false)) if is_friendly_sys else false
	# Case 1: Friendly unblocked port with depot or shipyard
	if (not in_transit) and is_friendly_sys and (not sys_blockaded) and (local_yard or local_depot >= 1):
		var tier := maxi(1, local_depot) + (1 if local_yard else 0)
		var bonus := 1.0 + 0.15 * float(tier - 1)
		out["status"] = "depot"
		out["label"] = "In Supply (T%d Depot)" % maxi(1, local_depot) if not local_yard else "In Supply (Shipyard)"
		out["repair_mult"] = bonus
		out["rearm_mult"] = bonus
		out["wear_mult"] = 0.0
		out["supply_hops"] = 0
		out["depot_tier"] = tier
		return out
	# Case 2: Active convoy sustainment window (60d after friendly convoy delivery)
	if convoy_sustained:
		out["status"] = "convoy_sustained"
		out["label"] = "Convoy Sustained"
		out["repair_mult"] = 1.0
		out["rearm_mult"] = 1.0
		out["wear_mult"] = 0.35
		out["blockaded"] = sys_blockaded
		return out
	# Case 3: Current system is actively blockaded by an enemy
	if sys_blockaded:
		out["status"] = "cut_off"
		out["label"] = "CUT OFF (Blockaded)"
		out["repair_mult"] = 0.25
		out["rearm_mult"] = 0.25
		out["wear_mult"] = 1.75
		out["supply_hops"] = 99
		out["blockaded"] = true
		return out
	# Case 4: Trace shortest unblocked path back to nearest friendly depot/shipyard
	var best_hops := 999
	var best_tier := 0
	for d_sid_k in state.systems.keys():
		var d_sid := str(d_sid_k)
		var d_sys: Dictionary = state.systems[d_sid]
		if str(d_sys.get("owner", "")) != fac:
			continue
		if str(d_sys.get("blockaded_by", "")) != "":
			continue
		var d_lv := int(d_sys.get("depot_level", 0))
		var d_yd := bool(d_sys.get("shipyard", false))
		if d_lv < 1 and not d_yd:
			continue
		if d_sid == sid:
			best_hops = 0
			best_tier = maxi(1, d_lv) + (1 if d_yd else 0)
			break
		var path: Array = state.shortest_path(sid, d_sid, fac)
		if path.is_empty():
			continue
		var blocked_hop := false
		for hop_v in path:
			var hs := str(hop_v)
			var h_sys: Dictionary = state.systems.get(hs, {})
			if h_sys.is_empty():
				continue
			var h_own := str(h_sys.get("owner", ""))
			if h_own != "" and h_own != fac and state.is_hostile(fac, h_own):
				blocked_hop = true
				break
			if str(h_sys.get("blockaded_by", "")) != "" and str(h_sys.get("blockaded_by", "")) != fac:
				blocked_hop = true
				break
		if blocked_hop:
			continue
		var hops := path.size()
		var tier_d := maxi(1, d_lv) + (1 if d_yd else 0)
		if hops < best_hops or (hops == best_hops and tier_d > best_tier):
			best_hops = hops
			best_tier = tier_d
	if best_hops >= 999:
		out["status"] = "cut_off"
		out["label"] = "CUT OFF (No Supply Line)"
		out["repair_mult"] = 0.25
		out["rearm_mult"] = 0.25
		out["wear_mult"] = 1.75
		out["supply_hops"] = 99
		return out
	var reach := 2 + maxi(0, best_tier - 1) + EmpireIdentityType.get_int(fac, "supply_reach_bonus", 0)
	var away_rep_m: float = EmpireIdentityType.get_float(fac, "away_repair_mult", 1.0)
	var away_wear_m: float = EmpireIdentityType.get_float(fac, "wear_mult", 1.0)
	out["supply_hops"] = best_hops
	out["depot_tier"] = best_tier
	if best_hops <= reach:
		out["status"] = "extended"
		out["label"] = "Extended Line (%d hop%s)" % [best_hops, "" if best_hops == 1 else "s"]
		out["repair_mult"] = minf(1.25, 0.85 * away_rep_m)
		out["rearm_mult"] = 0.80
		out["wear_mult"] = 0.75 * away_wear_m
	else:
		out["status"] = "strained"
		out["label"] = "Strained Line (%d hops)" % best_hops
		out["repair_mult"] = minf(1.0, 0.55 * away_rep_m)
		out["rearm_mult"] = 0.55
		out["wear_mult"] = 1.25 * away_wear_m
	return out


static func empire_supply_summary(state, faction_id: String) -> Dictionary:
	var total := 0
	var in_supply := 0
	var strained := 0
	var cut_off := 0
	var notes := PackedStringArray()
	if state != null:
		for flt_id in state.fleets.keys():
			var flt: Dictionary = state.fleets[flt_id]
			if str(flt.get("faction", "")) != faction_id:
				continue
			total += 1
			var si := evaluate_fleet_supply_line(state, flt)
			var st := str(si.get("status", "depot"))
			if st == "cut_off":
				cut_off += 1
				notes.append("• %s — %s" % [str(flt.get("name", "Fleet")), str(si.get("label", "CUT OFF"))])
			elif st == "strained":
				strained += 1
				notes.append("• %s — %s" % [str(flt.get("name", "Fleet")), str(si.get("label", "Strained"))])
			else:
				in_supply += 1
	return {
		"total": total,
		"in_supply": in_supply,
		"strained": strained,
		"cut_off": cut_off,
		"notes": notes,
	}


# Packet 16 (Build 415): Late-game Anti-Tedium QOL — Empire Focus Presets & Fleet Ordnance Presets.
const FLEET_ORDNANCE_PRESETS := {
	"standard": {"label": "Standard Mix", "weights": {"standard": 0.65, "extended": 0.15, "stealth": 0.10, "ew": 0.06, "probe": 0.04}},
	"anti_missile": {"label": "Screen / EW", "weights": {"standard": 0.50, "extended": 0.10, "stealth": 0.10, "ew": 0.22, "probe": 0.08}},
	"heavy_strike": {"label": "Heavy Strike", "weights": {"standard": 0.45, "extended": 0.30, "stealth": 0.18, "ew": 0.05, "probe": 0.02}},
}


static func apply_empire_focus_preset(state, faction_id: String, preset_id: String) -> Dictionary:
	if not state.empires.has(faction_id):
		return {"ok": false, "changed": 0, "msg": "Invalid empire."}
	var changed := 0
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) != faction_id:
			continue
		var target_focus := "commerce"
		if preset_id == "wartime":
			if bool(s.get("shipyard", false)):
				target_focus = "hull_parts"
			elif int(s.get("msl_prod", 0)) >= 90 or int(s.get("depot_level", 0)) >= 1:
				target_focus = "munitions"
			else:
				target_focus = "spares"
		else:
			if bool(s.get("shipyard", false)):
				target_focus = "balanced"
			else:
				target_focus = "commerce"
		if str(s.get("prod_focus", "balanced")) != target_focus:
			var r := set_system_focus(state, faction_id, sid, target_focus)
			if bool(r.get("ok", false)):
				changed += 1
	var plbl := "Wartime Mobilization" if preset_id == "wartime" else "Peacetime Commerce"
	var msg := "%s focus preset applied (%d system(s) updated)." % [plbl, changed]
	if faction_id == state.player_faction:
		state.add_log("BuLog PRESET: %s" % msg, "info")
	return {"ok": true, "changed": changed, "msg": msg}


static func apply_fleet_ordnance_preset(state, faction_id: String, fleet_id: String, preset_id: String) -> Dictionary:
	if not FLEET_ORDNANCE_PRESETS.has(preset_id):
		return {"ok": false, "updated": 0, "msg": "Unknown ordnance preset."}
	if not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "updated": 0, "msg": "Invalid fleet or empire."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id or str(flt.get("transit_to", "")) != "":
		return {"ok": false, "updated": 0, "msg": "Fleet must be stationary at a friendly port to apply ordnance presets."}
	if not state.is_system_friendly_port(faction_id, str(flt.get("system_id", ""))):
		return {"ok": false, "updated": 0, "msg": "Fleet must orbit a friendly or allied star system to reload magazines."}
	var emp: Dictionary = state.empires[faction_id]
	var emp_stocks := ensure_missile_stocks(emp)
	var preset: Dictionary = FLEET_ORDNANCE_PRESETS[preset_id]
	var weights: Dictionary = preset["weights"]
	var updated := 0
	for sh_raw in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_raw
		var cap := ship_magazine_capacity(state, sh)
		if cap <= 0:
			continue
		var cur_ord := ensure_ship_ordnance(state, sh, faction_id)
		# Compute available pool (empire + currently loaded on this hull) per type.
		var desired := MissileTypesType.empty_stocks()
		var assigned_tot := 0
		for mt in MissileTypesType.ORDER:
			if mt == "standard":
				continue
			var want: int = roundi(float(cap) * float(weights.get(mt, 0.0)))
			var avail: int = int(emp_stocks.get(mt, 0)) + int(cur_ord.get(mt, 0))
			var take: int = mini(want, avail)
			desired[mt] = take
			assigned_tot += take
		var std_avail: int = int(emp_stocks.get("standard", 0)) + int(cur_ord.get("standard", 0))
		desired["standard"] = mini(maxi(0, cap - assigned_tot), std_avail)
		var res := load_ship_ordnance(state, faction_id, fleet_id, str(sh.get("uid", "")), desired)
		if bool(res.get("ok", false)):
			updated += 1
	if updated <= 0:
		return {"ok": false, "updated": 0, "msg": "No warships in %s could be reloaded." % str(flt.get("name", "Fleet"))}
	var msg := "Applied '%s' ordnance preset across %d warship(s) in %s." % [str(preset["label"]), updated, str(flt.get("name", "Fleet"))]
	if faction_id == state.player_faction:
		state.add_log("BuLog ORDNANCE: %s" % msg, "info")
	return {"ok": true, "updated": updated, "msg": msg}
