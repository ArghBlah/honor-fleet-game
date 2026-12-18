# Build 109 (Slice 2): Bureau of Research (BuRes) — Undirected R&D % Budget Sliders & Breakthroughs.
# Pure simulation logic with no SceneTree/Control dependencies.
class_name BuResSystem
extends RefCounted

const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")

const FIELD_ORDER := ["propulsion", "missiles", "energy", "defenses", "sensors", "logistics"]
const MAX_LEVEL := 5
const MIN_RD_BUDGET_PCT := 0.0
const MAX_RD_BUDGET_PCT := 35.0

const FIELD_DEFS := {
	"propulsion": {
		"label": "Propulsion & Impellers",
		"short": "Propulsion",
		"summary": "+4% transit speed/lv; +5% accel Lv 2 & 4; Lv 3 (+Log Lv 2) unlocks CLACs & Advanced LACs",
	},
	"missiles": {
		"label": "Missiles & Pods",
		"short": "Missiles",
		"summary": "+5% fleet power / lv; -1 salvo MQL & Pod-Layer (P) hulls at Lv 3; +10% endurance at Lv 5",
	},
	"energy": {
		"label": "Energy Weapons",
		"short": "Energy",
		"summary": "+4% fleet power / lv; +1 tactical beam damage at Lv 2 & 4",
	},
	"defenses": {
		"label": "Defenses & EW",
		"short": "Defenses",
		"summary": "+5% fleet survivability / lv; +1 ECM at Lv 2; +0.5 PD at Lv 4",
	},
	"sensors": {
		"label": "Sensors & Comms",
		"short": "Sensors",
		"summary": "Pirate sweep +10% sensor range/lv; Lv 4 (+Missiles Lv 3) unlocks Apollo FTL Fire-Control",
	},
	"logistics": {
		"label": "Logistics & Industry",
		"short": "Logistics",
		"summary": "+8% yard speed & +6% yield/lv; Lv 2 (+Prop Lv 3) unlocks CLAC Carriers & Carrier LACs",
	},
}

const FACTION_DOCTRINE_ALLOC := {
	"manticore": {"propulsion": 14.0, "missiles": 24.0, "energy": 14.0, "defenses": 22.0, "sensors": 14.0, "logistics": 12.0},
	"haven": {"propulsion": 20.0, "missiles": 18.0, "energy": 16.0, "defenses": 14.0, "sensors": 10.0, "logistics": 22.0},
	"andermani": {"propulsion": 22.0, "missiles": 16.0, "energy": 22.0, "defenses": 14.0, "sensors": 12.0, "logistics": 14.0},
	"silesia": {"propulsion": 16.0, "missiles": 14.0, "energy": 14.0, "defenses": 16.0, "sensors": 18.0, "logistics": 22.0},
}

const BREAKTHROUGHS := {
	"propulsion": [
		{"name": "High-Efficiency Beta Nodes", "effect": "+4% hyper-lane transit speed"},
		{"name": "Compensator Harmonics", "effect": "+4% transit speed, +5% tactical acceleration"},
		{"name": "Hyper-Band Translation Tuning", "effect": "+4% transit speed; unlocks CLAC Carriers & Advanced Multi-Crew LACs with Logistics Lv 2"},
		{"name": "Rapid Wedge Alignment", "effect": "+4% transit speed, +10% total tactical accel"},
		{"name": "Apex Impeller Metallurgy", "effect": "+20% total hyper-lane transit speed"},
	],
	"missiles": [
		{"name": "Multi-Drive Telemetry Bus", "effect": "+5% missile combat effectiveness"},
		{"name": "Fission-Pumped X-Ray Lenses", "effect": "+10% total missile combat effectiveness"},
		{"name": "External Missile Pod Doctrine", "effect": "-1 tactical salvo MQL & unlocks Pod-Layer (P) hulls in BuShips"},
		{"name": "Extended-Burn Booster Fuel", "effect": "+20% total missile combat effectiveness"},
		{"name": "Keyhole Stand-Off Guidance", "effect": "+10% tactical missile powered endurance"},
	],
	"energy": [
		{"name": "Graser Focusing Cavities", "effect": "+4% beam combat effectiveness"},
		{"name": "Superconducting Capacitor Banks", "effect": "+1 tactical beam hit damage"},
		{"name": "Rapid-Cycle Thermal Sinks", "effect": "+12% total beam combat effectiveness"},
		{"name": "Coherent Beam Stabilization", "effect": "+2 total tactical beam hit damage"},
		{"name": "Heavy Broadside Graser Suite", "effect": "+20% total beam combat effectiveness"},
	],
	"defenses": [
		{"name": "Layered Sidewall Harmonics", "effect": "+5% fleet defensive resilience"},
		{"name": "Adaptive ECM Waveform Library", "effect": "+1 tactical ECM strength"},
		{"name": "Automated Counter-Missile Triage", "effect": "+15% total fleet defensive resilience"},
		{"name": "High-Cadence Laser Clusters", "effect": "+0.5 tactical point defense power"},
		{"name": "Burn-Through Shield Capacitors", "effect": "+25% total fleet defensive resilience"},
	],
	"sensors": [
		{"name": "Gravitic Array Interferometry", "effect": "+10% tactical sensor range, pirate sweep Lv 1"},
		{"name": "FTL Graviton Pulse Filtering", "effect": "+20% tactical sensor range; unlocks Gravitic Pulse Nets (instant FTL mid-cycle command in-system)"},
		{"name": "Long-Baseline Recon Drones", "effect": "+30% tactical sensor range, 2-hop scouting"},
		{"name": "Apollo FTL Grav-Relay Heuristics", "effect": "+40% sensor range, empire-wide instant FTL fleet command; unlocks Apollo Fire-Control with Missiles Lv 3"},
		{"name": "Ghost-Net Tactical Telemetry", "effect": "+50% tactical sensor range, deep sector sweep"},
	],
	"logistics": [
		{"name": "Standardized Hull Sub-Assemblies", "effect": "+8% shipyard speed, +6% munitions/spares"},
		{"name": "Carrier Hangar Logistics", "effect": "+16% yard speed, +12% yield; unlocks CLAC Carriers & Advanced LACs with Propulsion Lv 3"},
		{"name": "Modular Drydock Gantries", "effect": "+24% shipyard speed, +18% munitions/spares"},
		{"name": "Zero-G Fab Slipways", "effect": "+32% shipyard speed, +24% munitions/spares"},
		{"name": "Integrated Fleet Supply Doctrine", "effect": "+40% shipyard speed, +30% munitions/spares"},
	],
}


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
		levels[f] = clampi(int(levels.get(f, 0)), 0, MAX_LEVEL)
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


static func next_level_threshold(current_level: int, cost_mult: float = 1.0) -> float:
	return 65.0 * pow(1.65, float(maxi(0, current_level))) * maxf(1.0, cost_mult)


static func progress_band(invested_rp: float, current_level: int, alloc_pct: float = 10.0, cost_mult: float = 1.0) -> String:
	if current_level >= MAX_LEVEL:
		return "Mastered"
	if invested_rp <= 0.1 and alloc_pct <= 0.1:
		return "Idle"
	var ratio := invested_rp / maxf(1.0, next_level_threshold(current_level, cost_mult))
	if ratio < 0.25:
		return "Early Theory"
	if ratio < 0.60:
		return "Lab Trials"
	if ratio < 1.00:
		return "Promising Leads"
	return "Breakthrough Imminent"


static func monthly_breakthrough_chance(invested_rp: float, current_level: int, cost_mult: float = 1.0) -> float:
	if current_level >= MAX_LEVEL:
		return 0.0
	var ratio := invested_rp / maxf(1.0, next_level_threshold(current_level, cost_mult))
	if ratio < 0.20:
		return 0.0
	return clampf(0.015 + 0.24 * pow(ratio, 2.2), 0.01, 0.72)


static func monthly_tick(state) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var br := ensure_empire_bures(emp, fid)
		var alloc: Dictionary = br["alloc"]
		var levels: Dictionary = br["levels"]
		var invested: Dictionary = br["invested"]
		var discoveries: Array = br["discoveries"]
		var active_pct := 0.0
		for f_a in FIELD_ORDER:
			if int(levels[f_a]) < MAX_LEVEL:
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
			var rp_mult := 1.12 if fid == "manticore" else (1.05 if fid == "andermani" else 1.0)
			var doc_m: Dictionary = DomesticFactionsType.empire_doctrine_modifiers(state, fid)
			var bures_doc_m: float = float(doc_m.get("bures_mult", 1.0))
			var boons: Dictionary = MinorPolitiesType.boons_for(state, fid)
			var def_msl_boon := float(boons.get("res_def_msl_mult", 1.0))
			var sens_boon := float(boons.get("res_sens_mult", 1.0))
			for f in FIELD_ORDER:
				var lv := int(levels[f])
				if lv >= MAX_LEVEL:
					continue
				var pct := float(alloc[f])
				if funded and pct > 0.01:
					var field_boon := def_msl_boon if (f == "defenses" or f == "missiles") else (sens_boon if f == "sensors" else 1.0)
					var gained_rp := m_cost * (pct / 100.0) * rp_mult * field_boon * bures_doc_m
					invested[f] = float(invested[f]) + gained_rp
				var cur_inv := float(invested[f])
				if cur_inv <= 0.0:
					continue
				var span_mult := float((state.command_span_info(fid) as Dictionary).get("bures_cost_mult", 1.0))
				var prob := monthly_breakthrough_chance(cur_inv, lv, span_mult)
				if prob > 0.0 and state.rng.randf() <= prob:
					var next_lv := lv + 1
					levels[f] = next_lv
					var thresh := next_level_threshold(lv, span_mult)
					invested[f] = maxf(0.0, (cur_inv - thresh) * 0.25)
					var bt_list: Array = BREAKTHROUGHS.get(f, [])
					var bt_info: Dictionary = bt_list[mini(lv, bt_list.size() - 1)] if not bt_list.is_empty() else {"name": "Breakthrough Mk.%d" % next_lv, "effect": "+1 tier"}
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
						state.add_log("BuRes BREAKTHROUGH [%s Lv.%d]: %s — %s!" % [flbl, next_lv, str(bt_info["name"]), str(bt_info["effect"])], "alert")
						state.pending_breakthrough_pause = true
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
	for sid in state.systems.keys():
		var s_str := str(sid)
		var sys: Dictionary = state.systems[s_str]
		if not bool(sys.get("pirate_den", false)) or bool(sys.get("den_discovered", false)):
			continue
		if reachable.has(s_str) and state.rng.randf() <= detect_chance:
			sys["den_discovered"] = true
			state.add_log("BuRes GRAVITIC SWEEP: Long-range sensors unmasked a hidden Pirate Base in %s!" % str(sys["name"]), "alert")


static func field_level(emp: Dictionary, field: String) -> int:
	if emp.is_empty() or not emp.has("bures"):
		return 0
	var br: Dictionary = emp["bures"]
	var levels: Dictionary = br.get("levels", {})
	return clampi(int(levels.get(field, 0)), 0, MAX_LEVEL)


static func pod_layers_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "missiles") >= 3


static func apollo_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "sensors") >= 4 and field_level(emp, "missiles") >= 3


# Build 145: Basic LACs are available from Lv 0 for customs/merchant/system defense;
# CLAC Carriers & Advanced Multi-Crew LACs unlock at Propulsion Lv 3 + Logistics Lv 2.
static func clac_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "propulsion") >= 3 and field_level(emp, "logistics") >= 2


static func transit_speed_mult(emp: Dictionary) -> float:
	return 1.0 + 0.04 * float(field_level(emp, "propulsion"))


static func fleet_combat_mult(emp: Dictionary) -> float:
	var m := field_level(emp, "missiles")
	var e := field_level(emp, "energy")
	var d := field_level(emp, "defenses")
	return 1.0 + 0.05 * float(m) + 0.04 * float(e) + 0.05 * float(d)


static func yard_speed_mult(emp: Dictionary) -> float:
	return 1.0 + 0.08 * float(field_level(emp, "logistics"))


static func logistics_yield_mult(emp: Dictionary) -> float:
	return 1.0 + 0.06 * float(field_level(emp, "logistics"))


static func gravitic_pulse_unlocked(emp: Dictionary) -> bool:
	return field_level(emp, "sensors") >= 2


static func tactical_mods(emp: Dictionary) -> Dictionary:
	var prop_lv := field_level(emp, "propulsion")
	var msl_lv := field_level(emp, "missiles")
	var eng_lv := field_level(emp, "energy")
	var def_lv := field_level(emp, "defenses")
	var sen_lv := field_level(emp, "sensors")
	var accel_bonus := 1.0 + (0.05 if prop_lv >= 2 else 0.0) + (0.05 if prop_lv >= 4 else 0.0)
	var mql_mod := -1 if msl_lv >= 3 else 0
	var endurance_mult := 1.10 if msl_lv >= 5 else 1.0
	var beam_bonus := (1 if eng_lv >= 2 else 0) + (1 if eng_lv >= 4 else 0)
	var ecm_mod := 1 if def_lv >= 2 else 0
	var pd_mod := 0.5 if def_lv >= 4 else 0.0
	var sensor_mult := 1.0 + 0.10 * float(sen_lv)
	return {
		"accel_mult": accel_bonus,
		"mql_mod": mql_mod,
		"endurance_mult": endurance_mult,
		"beam_bonus": beam_bonus,
		"ecm_mod": ecm_mod,
		"pd_mod": pd_mod,
		"sensor_mult": sensor_mult,
		"apollo": apollo_unlocked(emp),
		"clac": clac_unlocked(emp),
		"gravitic_pulse": gravitic_pulse_unlocked(emp),
	}
