# Build 129: Strategic Fog of War & Intel Visibility.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
# Governs Galaxy Map visibility & Star System Orrery active/passive detection.
class_name FogOfWar
extends RefCounted

const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

const FLEET_SENSOR_RADIUS := 135.0
const ORBITAL_WATCH_RADIUS := 78.0
const PLANET_SENSOR_RADIUS := 72.0
const DEPOT_SENSOR_RADIUS := 62.0
const STATION_SENSOR_RADIUS := 80.0
const CLAIM_SENSOR_RADIUS := 50.0
const WORMHOLE_SENSOR_RADIUS := 66.0
const INTERCEPT_DURATION_DAYS := 45.0


static func installation_sensor_radius(kind: String) -> float:
	match kind:
		"shipyard", "fort":
			return STATION_SENSOR_RADIUS
		"depot":
			return DEPOT_SENSOR_RADIUS
		"claim_station":
			return CLAIM_SENSOR_RADIUS
		_:
			return 0.0


static func sanitize_state(state) -> void:
	if state == null:
		return
	if typeof(state.intel_intercepts) != TYPE_ARRAY:
		state.intel_intercepts = []
	var clean: Array = []
	for item in (state.intel_intercepts as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var rem := float(d.get("days_left", 0.0))
		if rem <= 0.01:
			continue
		clean.append({
			"viewer": str(d.get("viewer", "")),
			"target_faction": str(d.get("target_faction", "")),
			"target_sys_id": str(d.get("target_sys_id", "")),
			"days_left": rem,
			"days_total": maxf(rem, float(d.get("days_total", INTERCEPT_DURATION_DAYS))),
		})
	state.intel_intercepts = clean


static func grant_oni_intercept(state, viewer_faction: String, target_faction: String, target_sys_id: String = "", duration_days: float = INTERCEPT_DURATION_DAYS) -> void:
	if state == null or viewer_faction == "":
		return
	if typeof(state.intel_intercepts) != TYPE_ARRAY:
		state.intel_intercepts = []
	var dur := maxf(5.0, duration_days)
	for item in (state.intel_intercepts as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		if str(d.get("viewer", "")) == viewer_faction and str(d.get("target_faction", "")) == target_faction and str(d.get("target_sys_id", "")) == target_sys_id:
			d["days_left"] = maxf(float(d.get("days_left", 0.0)), dur)
			d["days_total"] = maxf(float(d.get("days_total", dur)), dur)
			return
	(state.intel_intercepts as Array).append({
		"viewer": viewer_faction,
		"target_faction": target_faction,
		"target_sys_id": target_sys_id,
		"days_left": dur,
		"days_total": dur,
	})


static func has_active_intercept(state, viewer_faction: String, sys_id: String = "", target_faction: String = "") -> bool:
	if state == null or typeof(state.intel_intercepts) != TYPE_ARRAY:
		return false
	for item in (state.intel_intercepts as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		if str(d.get("viewer", "")) != viewer_faction:
			continue
		if float(d.get("days_left", 0.0)) <= 0.01:
			continue
		var tf := str(d.get("target_faction", ""))
		var ts := str(d.get("target_sys_id", ""))
		if target_faction != "" and tf == target_faction:
			return true
		if sys_id != "" and ts == sys_id:
			return true
	return false


static func intercept_days_remaining(state, viewer_faction: String, target_faction: String) -> float:
	if state == null or typeof(state.intel_intercepts) != TYPE_ARRAY:
		return 0.0
	var best := 0.0
	for item in (state.intel_intercepts as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		if str(d.get("viewer", "")) == viewer_faction and str(d.get("target_faction", "")) == target_faction:
			best = maxf(best, float(d.get("days_left", 0.0)))
	return best


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0 or typeof(state.intel_intercepts) != TYPE_ARRAY:
		return
	var kept: Array = []
	for item in (state.intel_intercepts as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var rem := float(d.get("days_left", 0.0)) - dt_days
		if rem > 0.01:
			d["days_left"] = rem
			kept.append(d)
		else:
			if str(d.get("viewer", "")) == str(state.player_faction):
				var tf := str(d.get("target_faction", ""))
				var lbl := str((state.FACTION_DEFS.get(tf, {}) as Dictionary).get("short", tf.to_upper())) if tf != "" else str(d.get("target_sys_id", ""))
				state.add_log("ONI INTEL: Traffic & comms intercept window on %s has expired." % lbl, "intel")
	state.intel_intercepts = kept


static func fleet_sensor_radius(state, flt: Dictionary) -> float:
	var r := FLEET_SENSOR_RADIUS
	if state != null:
		var fac := str(flt.get("faction", ""))
		if state.empires.has(fac):
			var emp: Dictionary = state.empires[fac]
			var s_lvl: int = BuResType.field_level(emp, "sensors")
			r *= (1.0 + 0.10 * float(s_lvl))
	var adm_b := BuPersType.admiral_bonuses_for_fleet(flt)
	var sens_m := maxf(1.0, float(adm_b.get("sensor_mult", 1.0)))
	r *= sens_m
	# Build 204: Dedicated Manned Scout (Pathfinder SC) boosts task-force sensor sweep radius +35%
	for sh_s in (flt.get("ships", []) as Array):
		if str((sh_s as Dictionary).get("class_id", "")) == "pathfinder":
			r *= 1.35
			break
	var raw_inv: Variant = flt.get("investigate", {})
	if typeof(raw_inv) == TYPE_DICTIONARY and bool((raw_inv as Dictionary).get("active", false)) and str((raw_inv as Dictionary).get("phase", "")) == "sweeping":
		r *= 1.65
	else:
		var raw_pat: Variant = flt.get("patrol", {})
		if typeof(raw_pat) == TYPE_DICTIONARY and bool((raw_pat as Dictionary).get("active", false)) and not bool((raw_pat as Dictionary).get("paused", false)) and float((raw_pat as Dictionary).get("dwell_left", 0.0)) > 0.001:
			r *= 1.25
	return r


static func system_visibility(state, viewer_faction: String, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id):
		return {"visible": false, "level": "dark", "reason": "dark", "label": "No Intel", "fouled": false}
	var sys: Dictionary = state.systems[sys_id]
	var owner := str(sys.get("owner", ""))
	var fouled := float(sys.get("sensor_fouled_days", 0.0)) > 0.01

	# 1. Owned system
	if owner == viewer_faction:
		return {"visible": true, "level": "owned", "reason": "owned", "label": "Owned System", "fouled": fouled}

	# 2. Friendly fleet physically present in system
	for flt_item in state.fleets_in_system(sys_id):
		var fd: Dictionary = flt_item
		if str(fd.get("faction", "")) == viewer_faction:
			return {"visible": true, "level": "fleet", "reason": "fleet", "label": "Friendly Fleet", "fouled": fouled}

	# 3. Friendly or Allied Minor Polity (e.g., Grayson at 50+ Influence)
	if state.minor_polities.has(sys_id):
		if MinorPolitiesType.is_friendly(state, viewer_faction, sys_id) or MinorPolitiesType.is_allied(state, viewer_faction, sys_id):
			return {"visible": true, "level": "polity", "reason": "polity", "label": "Friendly Polity", "fouled": false}

	# 4. Diplomatic Sensor / Traffic Sharing Pact with system owner
	if owner != "" and DiplomacySystemType.has_sensor_pact(state, viewer_faction, owner):
		return {"visible": true, "level": "sensor_pact", "reason": "sensor_pact", "label": "Sensor Pact", "fouled": fouled}

	# 5. Active ONI Intel Intercept on system or system owner
	if has_active_intercept(state, viewer_faction, sys_id, owner):
		return {"visible": true, "level": "oni_intercept", "reason": "oni_intercept", "label": "ONI Intercept", "fouled": false}

	# 6. Build 204: Level 2 Sensor-Net Traffic Tap (ONI SIGINT Lv 2+ — visibility only, no net ownership)
	if SensorNetSystemType.has_traffic_tap(sys, viewer_faction):
		return {"visible": true, "level": "hack_tap", "reason": "hack_tap", "label": "Sensor Traffic Tap", "fouled": false}

	# 7. Build 264: Covert ONI Stealth Recon Beacon deployed in neutral/border system
	if _has_oni_recon_beacon(state, viewer_faction, sys_id):
		return {"visible": true, "level": "recon_beacon", "reason": "recon_beacon", "label": "ONI Recon Beacon", "fouled": false}

	return {"visible": false, "level": "dark", "reason": "dark", "label": "No Intel", "fouled": false}


static func _has_oni_recon_beacon(state, viewer_faction: String, sys_id: String) -> bool:
	if state == null or sys_id == "" or typeof(state.oni) != TYPE_DICTIONARY:
		return false
	var raw_b: Variant = (state.oni as Dictionary).get("recon_beacons", {})
	if typeof(raw_b) != TYPE_DICTIONARY:
		return false
	var bdict: Dictionary = raw_b as Dictionary
	if not bdict.has(sys_id):
		return false
	var rec: Dictionary = bdict[sys_id] as Dictionary
	return str(rec.get("faction", "")) == viewer_faction


static func _system_sensor_mod_mult(sys: Dictionary) -> float:
	var bonus: float = 0.0
	var mods_v: Variant = sys.get("modifiers", [])
	if mods_v is Array:
		for m_raw in (mods_v as Array):
			if m_raw is Dictionary:
				bonus += float((m_raw as Dictionary).get("sensor_bonus", 0.0))
	return 1.0 + clampf(bonus, -0.35, 0.75)


static func is_entity_detected_in_system(state, viewer_faction: String, sys_id: String, entity_pos: Vector2, entity_faction: String, orrery: Dictionary = {}, sim_time: float = 0.0, entity_stealth_mult: float = 1.0) -> bool:
	if state == null or not state.systems.has(sys_id):
		return false
	if entity_faction == viewer_faction:
		return true
	# Active tactical encounter in this system always reveals the engaged hostile faction during Orrery Recon
	if not state.pending_encounter.is_empty() and str(state.pending_encounter.get("system_id", "")) == sys_id:
		if str(state.pending_encounter.get("hostile_faction", "")) == entity_faction:
			return true
	var sys: Dictionary = state.systems[sys_id]
	var owner := str(sys.get("owner", ""))
	var s_mult: float = clampf(entity_stealth_mult, 0.35, 1.0)

	# Active ONI intercept on this system or the entity's faction reveals everything
	if has_active_intercept(state, viewer_faction, sys_id, entity_faction):
		return true

	# Friendly / Allied Minor Polity shares local traffic control
	if state.minor_polities.has(sys_id):
		if MinorPolitiesType.is_friendly(state, viewer_faction, sys_id) or MinorPolitiesType.is_allied(state, viewer_faction, sys_id):
			return true

	# Diplomatic Sensor Sharing Pact with system owner (if system net isn't fouled for this attacker)
	var shared_owner := (owner != "" and DiplomacySystemType.has_sensor_pact(state, viewer_faction, owner))

	# Friendly fleets physically in system check direct sensor radius (active sweeps pierce stealth)
	s_mult *= _system_sensor_mod_mult(sys)
	for flt_item in state.fleets_in_system(sys_id):
		var fd: Dictionary = flt_item
		if str(fd.get("faction", "")) != viewer_faction:
			continue
		var f_pos := Vector2(fd.get("sys_pos", Vector2.ZERO))
		var s_rad := fleet_sensor_radius(state, fd)
		var raw_inv: Variant = fd.get("investigate", {})
		var is_sweeping: bool = typeof(raw_inv) == TYPE_DICTIONARY and bool((raw_inv as Dictionary).get("active", false)) and str((raw_inv as Dictionary).get("phase", "")) == "sweeping"
		var eff_rad: float = s_rad if is_sweeping else s_rad * lerpf(s_mult, 1.0, 0.35)
		if f_pos.distance_to(entity_pos) <= eff_rad:
			return true

	# Owned (or Sensor-Pact) System Baseline Sensors (Planets, Depots, Shipyards, Forts, Wormhole) + Sensor Satellites
	if owner == viewer_faction or shared_owner:
		var sat_bypassed: bool = SensorNetSystemType.is_sat_bypassed_for(sys, entity_faction)
		if not orrery.is_empty():
			# 1. Habitable / primary planet orbital traffic-control sensors (NEVER bypassed by satellite hacks)
			for p_item in (orrery.get("planets", []) as Array):
				var pd: Dictionary = p_item
				if bool(pd.get("primary", false)) or bool(pd.get("habitable", false)):
					var pr_orb := float(pd.get("orbit_r", 120.0))
					var p_ang := float(pd.get("base_angle", 0.0)) + float(pd.get("angular_speed", 0.02)) * sim_time
					var p_pos := Vector2.from_angle(p_ang) * pr_orb
					if p_pos.distance_to(entity_pos) <= PLANET_SENSOR_RADIUS * s_mult:
						return true
			# 2. Owned installations (Shipyards, Forts, BuLog Depots, Claim Stations — NEVER bypassed by satellite hacks)
			for inst_item in (orrery.get("installations", []) as Array):
				var inst: Dictionary = inst_item
				var i_owner := str(inst.get("owner", ""))
				if i_owner == owner or i_owner == viewer_faction:
					var i_rad := installation_sensor_radius(str(inst.get("kind", "")))
					if i_rad > 0.0 and Vector2(inst.get("pos", Vector2.ZERO)).distance_to(entity_pos) <= i_rad * s_mult:
						return true
			# 3. Owned Wormhole Junction / Terminus traffic-control sensors
			var wh_n: Dictionary = orrery.get("wormhole_node", {})
			if not wh_n.is_empty() and Vector2(wh_n.get("pos", Vector2.ZERO)).distance_to(entity_pos) <= WORMHOLE_SENSOR_RADIUS * s_mult:
				return true
			# 4. Active-ping Sensor Satellite Domes (bypassed if ONI-fouled OR hacked by this attacker!)
			if not sat_bypassed:
				for sat_item in (orrery.get("satellites", []) as Array):
					var sat: Dictionary = sat_item
					var sp := Vector2(sat.get("pos", Vector2.ZERO))
					var pr := float(sat.get("ping_radius", 110.0))
					if sp.distance_to(entity_pos) <= pr * s_mult:
						return true
		else:
			# Fallback when no full orrery dict was passed: satellites detect unless bypassed; inner planets/stations still detect near core
			if entity_pos.length() <= PLANET_SENSOR_RADIUS * s_mult:
				return true
			if not sat_bypassed and SensorNetSystemType.effective_sat_count(sys) > 0:
				if s_mult >= 0.99 or int(sys.get("sensor_net_tier", 0)) >= 2:
					return true

	# Build 204: Level 2 Traffic Tap lets the hacker read satellite traffic in the compromised system (no net ownership)
	if SensorNetSystemType.has_traffic_tap(sys, viewer_faction) and SensorNetSystemType.effective_sat_count(sys) > 0:
		if not orrery.is_empty():
			for sat_item in (orrery.get("satellites", []) as Array):
				var sat: Dictionary = sat_item
				var sp := Vector2(sat.get("pos", Vector2.ZERO))
				var pr := float(sat.get("ping_radius", 110.0))
				if sp.distance_to(entity_pos) <= pr * s_mult:
					return true
		else:
			return true

	# Build 264: Covert ONI Recon Beacon monitors non-stealthed in-system traffic
	if _has_oni_recon_beacon(state, viewer_faction, sys_id) and s_mult >= 0.70:
		return true

	return false


static func is_fleet_visible_galaxy(state, viewer_faction: String, flt: Dictionary) -> bool:
	if state == null:
		return true
	var f_fac := str(flt.get("faction", ""))
	if f_fac == viewer_faction:
		return true
	# Build 204: False-flag captured hulls masquerade under their former colors until blown
	var ff_fac: String = str(flt.get("false_flag_faction", ""))
	if ff_fac != "" and (ff_fac == viewer_faction or not state.is_hostile(viewer_faction, ff_fac)):
		return false
	if has_active_intercept(state, viewer_faction, "", f_fac):
		return true
	if OfficerMoraleType.fleet_leaked_to_viewer(state, viewer_faction, flt):
		return true
	var t_to := str(flt.get("transit_to", ""))
	if t_to != "":
		var t_from := str(flt.get("transit_from", ""))
		var v_from := system_visibility(state, viewer_faction, t_from)
		if bool(v_from["visible"]):
			var s_from: Dictionary = state.systems.get(t_from, {})
			if not SensorNetSystemType.is_system_fouled_for(s_from, f_fac):
				return true
		var v_to := system_visibility(state, viewer_faction, t_to)
		if bool(v_to["visible"]):
			var s_to: Dictionary = state.systems.get(t_to, {})
			if not SensorNetSystemType.is_system_fouled_for(s_to, f_fac):
				return true
		return false
	var sid := str(flt.get("system_id", ""))
	var sv := system_visibility(state, viewer_faction, sid)
	if not bool(sv["visible"]):
		return false
	# Skirting raiders stay concealed from Galaxy passive intel until spotted by sensor domes, patrols, or active sweeps
	if str(flt.get("raider_mode", "")) == "skirt" and not bool(flt.get("raider_exposed", false)) and viewer_faction == str(state.player_faction):
		var spotted_ok: bool = float(flt.get("spotted_until_day", -1.0)) >= float(state.day_float)
		if not spotted_ok and flt.has("raider_detected_by_player") and not bool(flt["raider_detected_by_player"]):
			return false
	# If system's satellites are bypassed (ONI-fouled or Lv 1/2 hacked) for this faction, only reveal if near a friendly fleet OR near inner planets/stations
	var sys: Dictionary = state.systems.get(sid, {})
	if SensorNetSystemType.is_sat_bypassed_for(sys, f_fac):
		var e_pos := Vector2(flt.get("sys_pos", Vector2.ZERO))
		if str(sys.get("owner", "")) == viewer_faction and e_pos.length() <= PLANET_SENSOR_RADIUS * 1.1:
			return true
		for friendly_item in state.fleets_in_system(sid):
			var fd: Dictionary = friendly_item
			if str(fd.get("faction", "")) == viewer_faction:
				var f_pos := Vector2(fd.get("sys_pos", Vector2.ZERO))
				if f_pos.distance_to(e_pos) <= fleet_sensor_radius(state, fd):
					return true
		return false
	return true


static func is_convoy_visible_galaxy(state, viewer_faction: String, cnv: Dictionary) -> bool:
	if state == null:
		return true
	var c_fac := str(cnv.get("faction", ""))
	if c_fac == viewer_faction:
		return true
	if has_active_intercept(state, viewer_faction, "", c_fac):
		return true
	var t_to := str(cnv.get("transit_to", ""))
	if t_to != "":
		var t_from := str(cnv.get("transit_from", ""))
		return bool(system_visibility(state, viewer_faction, t_from)["visible"]) or bool(system_visibility(state, viewer_faction, t_to)["visible"])
	return bool(system_visibility(state, viewer_faction, str(cnv.get("system_id", "")))["visible"])


static func is_civilian_visible_galaxy(state, viewer_faction: String, civ: Dictionary) -> bool:
	if state == null:
		return true
	var c_fac := str(civ.get("faction", "neutral"))
	if c_fac == viewer_faction:
		return true
	var t_to := str(civ.get("transit_to", ""))
	if t_to != "":
		var t_from := str(civ.get("transit_from", ""))
		return bool(system_visibility(state, viewer_faction, t_from)["visible"]) or bool(system_visibility(state, viewer_faction, t_to)["visible"])
	return bool(system_visibility(state, viewer_faction, str(civ.get("system_id", "")))["visible"])
