# Build 174: Battle-Map Sensor Satellites & Orbital Infrastructure Carryover.
# Pure RefCounted module — zero SceneTree/Control dependencies.
# Projects Star System Orrery sensor satellites, orbital defense stations, shipyards,
# depots, claim stations, and wormhole nodes onto tactical battle maps cleanly.
class_name BattleCarryover
extends RefCounted

const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")

const ORRERY_TO_HEX := 0.65
const INFRA_ORRERY_TO_HEX := 0.58
const SAT_LOCAL_RADIUS := 175.0
const INFRA_LOCAL_RADIUS := 190.0
const MAJOR_INFRA_RADIUS := 240.0
const WORMHOLE_LOCAL_RADIUS := 210.0
const MAX_BATTLE_SATS := 5
const MAX_TACTICAL_SAT_R := 132.0
const MAX_TACTICAL_INFRA_R := 112.0
const FORT_AURA_RANGE := 36.0
const FORT_PD_RANGE := 32.0


static func _zone_side_center(zones: Array, side: String, fallback: Vector2) -> Vector2:
	var sum_p := Vector2.ZERO
	var cnt := 0
	for z_item in zones:
		var zd: Dictionary = z_item
		if str(zd.get("side", "")) != side:
			continue
		var r_raw = zd.get("rect", {})
		if typeof(r_raw) == TYPE_DICTIONARY:
			var rd: Dictionary = r_raw
			var cx: float = float(rd.get("x", 0.0)) + float(rd.get("w", 0.0)) * 0.5
			var cy: float = float(rd.get("y", 0.0)) + float(rd.get("h", 0.0)) * 0.5
			sum_p += Vector2(cx, cy)
			cnt += 1
	if cnt > 0:
		return sum_p / float(cnt)
	return fallback


static func _nudge_clear_of_centers(p: Vector2, avoid_list: Array, min_dist: float) -> Vector2:
	var cur: Vector2 = p
	for a_item in avoid_list:
		var c: Vector2 = Vector2(a_item)
		var diff: Vector2 = cur - c
		var d: float = diff.length()
		if d < min_dist:
			var push_dir: Vector2 = (diff / d) if d >= 0.01 else Vector2(0.0, 1.0)
			cur = c + push_dir * min_dist
	return cur


static func _collect_orrery_centroid(state, enc: Dictionary, ids_key: String, id_key: String) -> Dictionary:
	var f_ids: Array = []
	var raw_arr = enc.get(ids_key, [])
	if typeof(raw_arr) == TYPE_ARRAY and not (raw_arr as Array).is_empty():
		for item in (raw_arr as Array):
			f_ids.append(str(item))
	elif str(enc.get(id_key, "")) != "":
		f_ids.append(str(enc.get(id_key, "")))
	var sum_p := Vector2.ZERO
	var cnt := 0
	for fid_raw in f_ids:
		var fid: String = str(fid_raw)
		if not state.fleets.has(fid):
			continue
		var flt: Dictionary = state.fleets[fid]
		var fpos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt)
		sum_p += fpos
		cnt += 1
	return {
		"valid": cnt > 0,
		"pos": (sum_p / float(cnt)) if cnt > 0 else Vector2.ZERO,
	}


static func build_battle_carryover(state, enc: Dictionary, dir_plan: Dictionary) -> Dictionary:
	var sys_id: String = str(enc.get("system_id", ""))
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return {
			"system_id": sys_id,
			"owner_faction": "",
			"owner_side": "",
			"fouled": false,
			"satellites": [],
			"terrain": [],
			"summary_notes": PackedStringArray(),
		}
	var sys_d: Dictionary = state.systems[sys_id]
	var sys_name: String = str(enc.get("system_name", sys_d.get("name", sys_id)))
	var sys_owner: String = str(sys_d.get("owner", ""))
	var p_faction: String = str(state.player_faction)
	var h_faction: String = str(enc.get("hostile_faction", "pirates"))
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))

	var owner_side: String = ""
	if sys_owner != "" and sys_owner == p_faction:
		owner_side = "friendly"
	elif sys_owner != "" and sys_owner == h_faction:
		owner_side = "hostile"

	var attacker_faction: String = h_faction if owner_side == "friendly" else p_faction
	var is_fouled: bool = (owner_side != "") and SensorNetSystemType.is_system_fouled_for(sys_d, attacker_faction)
	var orrery: Dictionary = SystemOrreryDataType.build_system_orrery(state, sys_id)

	var p_cent_info: Dictionary = _collect_orrery_centroid(state, enc, "player_fleet_ids", "player_fleet_id")
	var h_cent_info: Dictionary = _collect_orrery_centroid(state, enc, "hostile_fleet_ids", "hostile_fleet_id")
	var p_orr_valid: bool = bool(p_cent_info["valid"])
	var h_orr_valid: bool = bool(h_cent_info["valid"])
	var p_orr_cent: Vector2 = Vector2(p_cent_info["pos"])
	var h_orr_cent: Vector2 = Vector2(h_cent_info["pos"])

	var battle_orrery_pos: Vector2 = Vector2(float(orrery.get("primary_orbit_r", 132.0)), 0.0)
	var orrery_axis: float = 0.0
	if p_orr_valid and h_orr_valid:
		battle_orrery_pos = (p_orr_cent + h_orr_cent) * 0.5
		if p_orr_cent.distance_to(h_orr_cent) > 2.0:
			orrery_axis = (h_orr_cent - p_orr_cent).angle()
	elif p_orr_valid:
		battle_orrery_pos = p_orr_cent
	elif h_orr_valid:
		battle_orrery_pos = h_orr_cent

	var zones: Array = dir_plan.get("zones", []) as Array
	var f_tac_cent: Vector2 = _zone_side_center(zones, "friendly", Vector2(-82.5, 0.0))
	var h_tac_cent: Vector2 = _zone_side_center(zones, "hostile", Vector2(87.5, 0.0))
	var all_zone_centers: Array = []
	for z_item in zones:
		var zd: Dictionary = z_item
		var r_raw = zd.get("rect", {})
		if typeof(r_raw) == TYPE_DICTIONARY:
			var rd: Dictionary = r_raw as Dictionary
			all_zone_centers.append(Vector2(float(rd.get("x", 0.0)) + float(rd.get("w", 0.0)) * 0.5, float(rd.get("y", 0.0)) + float(rd.get("h", 0.0)) * 0.5))
	if all_zone_centers.is_empty():
		all_zone_centers = [f_tac_cent, h_tac_cent]
	var tac_mid: Vector2 = (f_tac_cent + h_tac_cent) * 0.5
	var tac_axis: float = (h_tac_cent - f_tac_cent).angle() if f_tac_cent.distance_to(h_tac_cent) > 1.0 else 0.0
	var rot_delta: float = tac_axis - orrery_axis

	var sc_terrain: Array = []
	var summary_notes := PackedStringArray()

	# 1. System Terrain & Orrery-Anchored Multi-Feature Generation (Build 332)
	var t_kind: String = str(sys_d.get("terrain", "open"))
	var sim_day: float = float(state.day_float) if state.get("day_float") != null else 0.0
	var planets_orr: Array = orrery.get("planets", []) as Array
	var nearest_pl: Dictionary = {}
	var nearest_pl_dist: float = 999999.0
	for pl_raw in planets_orr:
		if pl_raw is Dictionary:
			var pl_d: Dictionary = pl_raw as Dictionary
			var pl_pos: Vector2 = SystemOrreryDataType.planet_pos_at(pl_d, sim_day)
			var d_pl: float = battle_orrery_pos.distance_to(pl_pos)
			if d_pl < nearest_pl_dist:
				nearest_pl_dist = d_pl
				nearest_pl = pl_d
	var hyper_r_orr: float = float(orrery.get("hyper_limit_radius", 360.0))
	var at_hyper_limit: bool = battle_orrery_pos.length() >= (hyper_r_orr - 58.0)
	var scenery_ctx: Dictionary = {
		"nearest_planet_name": str(nearest_pl.get("name", "")),
		"nearest_planet_type": str(nearest_pl.get("type", "")),
		"ringed": bool(nearest_pl.get("ringed", false)),
		"moons": int(nearest_pl.get("moons", 0)),
		"habitable": bool(nearest_pl.get("habitable", false)),
		"system_terrain": t_kind,
		"nearest_dist": nearest_pl_dist,
	}

	var t_rng := RandomNumberGenerator.new()
	t_rng.seed = absi(hash("4x_terr|%s|%d,%d" % [sys_id, roundi(battle_orrery_pos.x * 0.1), roundi(battle_orrery_pos.y * 0.1)]))
	var axis_deg: float = rad_to_deg(tac_axis)
	var perp_tac: Vector2 = Vector2.from_angle(tac_axis + PI * 0.5)
	var fwd_tac: Vector2 = Vector2.from_angle(tac_axis)
	var gen_names := PackedStringArray()

	if t_kind == "nebula":
		var core_side: float = 1.0 if t_rng.randf() < 0.5 else -1.0
		var core_pos: Vector2 = _nudge_clear_of_centers(tac_mid + perp_tac * (core_side * t_rng.randf_range(10.0, 26.0)) + fwd_tac * t_rng.randf_range(-16.0, 16.0), all_zone_centers, 28.0)
		var core_rx: float = t_rng.randf_range(95.0, 135.0)
		var core_ry: float = t_rng.randf_range(65.0, 95.0)
		sc_terrain.append({
			"id": "neb_core",
			"kind": "nebula",
			"name": "%s Core Veil" % sys_name,
			"shape": "ellipse",
			"density": "dense",
			"pos": {"x": core_pos.x, "y": core_pos.y},
			"radius": maxf(core_rx, core_ry),
			"radius_x": core_rx,
			"radius_y": core_ry,
			"rotation_deg": axis_deg + t_rng.randf_range(-30.0, 30.0),
		})
		gen_names.append("%s Core Veil" % sys_name)
		var pocket_n: int = t_rng.randi_range(1, 2)
		for pi in range(pocket_n):
			var p_side: float = -core_side if pi == 0 else core_side
			var p_off: Vector2 = perp_tac * (p_side * t_rng.randf_range(55.0, 95.0)) + fwd_tac * t_rng.randf_range(-44.0, 44.0)
			var p_pos: Vector2 = _nudge_clear_of_centers(tac_mid + p_off, all_zone_centers, 28.0)
			var p_rx: float = t_rng.randf_range(72.0, 105.0)
			var p_ry: float = t_rng.randf_range(48.0, 74.0)
			var p_dens: String = "standard" if pi == 0 else "light"
			var p_name: String = "%s Ion Pocket %s" % [sys_name, "Alpha" if pi == 0 else "Beta"]
			sc_terrain.append({
				"id": "neb_p_%d" % pi,
				"kind": "nebula",
				"name": p_name,
				"shape": "ellipse",
				"density": p_dens,
				"pos": {"x": p_pos.x, "y": p_pos.y},
				"radius": maxf(p_rx, p_ry),
				"radius_x": p_rx,
				"radius_y": p_ry,
				"rotation_deg": axis_deg + t_rng.randf_range(-42.0, 42.0),
			})
			gen_names.append(p_name)
		if t_rng.randf() < 0.45:
			var d_pos: Vector2 = _nudge_clear_of_centers(tac_mid - perp_tac * (core_side * t_rng.randf_range(62.0, 96.0)) + fwd_tac * t_rng.randf_range(-30.0, 30.0), all_zone_centers, 28.0)
			var d_rx: float = t_rng.randf_range(68.0, 95.0)
			var d_ry: float = t_rng.randf_range(38.0, 56.0)
			var d_name: String = "%s Dust Shoal" % sys_name
			sc_terrain.append({
				"id": "ast_neb_flank",
				"kind": "asteroid",
				"name": d_name,
				"shape": "ellipse",
				"density": "light",
				"pos": {"x": d_pos.x, "y": d_pos.y},
				"radius": maxf(d_rx, d_ry),
				"radius_x": d_rx,
				"radius_y": d_ry,
				"rotation_deg": axis_deg + t_rng.randf_range(-28.0, 28.0),
			})
			gen_names.append(d_name)
	elif t_kind == "asteroid":
		var ridge_side: float = 1.0 if t_rng.randf() < 0.5 else -1.0
		var r_pos: Vector2 = _nudge_clear_of_centers(tac_mid + perp_tac * (ridge_side * t_rng.randf_range(8.0, 24.0)) + fwd_tac * t_rng.randf_range(-14.0, 14.0), all_zone_centers, 28.0)
		var r_rx: float = t_rng.randf_range(105.0, 145.0)
		var r_ry: float = t_rng.randf_range(48.0, 70.0)
		var r_dens: String = "dense" if t_rng.randf() < 0.55 else "standard"
		var r_name: String = "%s Main Ridge" % sys_name
		sc_terrain.append({
			"id": "ast_ridge",
			"kind": "asteroid",
			"name": r_name,
			"shape": "ellipse",
			"density": r_dens,
			"pos": {"x": r_pos.x, "y": r_pos.y},
			"radius": maxf(r_rx, r_ry),
			"radius_x": r_rx,
			"radius_y": r_ry,
			"rotation_deg": axis_deg + t_rng.randf_range(-38.0, 38.0),
		})
		gen_names.append(r_name)
		var shoal_n: int = t_rng.randi_range(1, 2)
		for si in range(shoal_n):
			var s_side: float = -ridge_side if si == 0 else ridge_side
			var s_off: Vector2 = perp_tac * (s_side * t_rng.randf_range(58.0, 98.0)) + fwd_tac * t_rng.randf_range(-48.0, 48.0)
			var s_pos: Vector2 = _nudge_clear_of_centers(tac_mid + s_off, all_zone_centers, 28.0)
			var s_rx: float = t_rng.randf_range(68.0, 96.0)
			var s_ry: float = t_rng.randf_range(38.0, 58.0)
			var s_dens: String = "standard" if si == 0 else "light"
			var s_name: String = "%s Belt Cluster %s" % [sys_name, "North" if s_side < 0.0 else "South"]
			sc_terrain.append({
				"id": "ast_shoal_%d" % si,
				"kind": "asteroid",
				"name": s_name,
				"shape": "ellipse",
				"density": s_dens,
				"pos": {"x": s_pos.x, "y": s_pos.y},
				"radius": maxf(s_rx, s_ry),
				"radius_x": s_rx,
				"radius_y": s_ry,
				"rotation_deg": axis_deg + t_rng.randf_range(-48.0, 48.0),
			})
			gen_names.append(s_name)
	else:
		var orr_hazards: Array = orrery.get("hazards", []) as Array
		var has_haz_ast: bool = false
		var has_haz_neb: bool = false
		for hz_v in orr_hazards:
			var hz_txt: String = str(hz_v).to_lower()
			if hz_txt.find("asteroid") >= 0 or hz_txt.find("belt") >= 0 or hz_txt.find("debris") >= 0:
				has_haz_ast = true
			if hz_txt.find("nebula") >= 0 or hz_txt.find("dust") >= 0:
				has_haz_neb = true
		var near_ringed: bool = not nearest_pl.is_empty() and bool(nearest_pl.get("ringed", false)) and nearest_pl_dist <= 95.0 and not at_hyper_limit
		if has_haz_ast or has_haz_neb or near_ringed:
			var feat_n: int = t_rng.randi_range(1, 2)
			for fi in range(feat_n):
				var f_side: float = 1.0 if (fi % 2 == 0) else -1.0
				if fi == 0 and t_rng.randf() < 0.5:
					f_side = -1.0
				var f_pos: Vector2 = _nudge_clear_of_centers(tac_mid + perp_tac * (f_side * t_rng.randf_range(44.0, 78.0)) + fwd_tac * t_rng.randf_range(-34.0, 34.0), all_zone_centers, 28.0)
				var is_neb_f: bool = (has_haz_neb and not has_haz_ast and not near_ringed) or (has_haz_neb and fi == 1)
				var f_rx: float = t_rng.randf_range(72.0, 105.0)
				var f_ry: float = t_rng.randf_range(42.0, 64.0)
				var f_dens: String = "standard" if (fi == 0 and (has_haz_ast or has_haz_neb)) else "light"
				var f_name: String = "Lagrangian Dust Veil" if is_neb_f else ("Ring Debris Shoal" if near_ringed else "Moonlet Cluster")
				sc_terrain.append({
					"id": "orr_feat_%d" % fi,
					"kind": "nebula" if is_neb_f else "asteroid",
					"name": f_name,
					"shape": "ellipse",
					"density": f_dens,
					"pos": {"x": f_pos.x, "y": f_pos.y},
					"radius": maxf(f_rx, f_ry),
					"radius_x": f_rx,
					"radius_y": f_ry,
					"rotation_deg": axis_deg + t_rng.randf_range(-35.0, 35.0),
				})
				gen_names.append(f_name)
		elif not nearest_pl.is_empty() and nearest_pl_dist <= 85.0 and not at_hyper_limit:
			var pl_type_l: String = str(nearest_pl.get("type", "")).to_lower()
			var local_ok: bool = bool(nearest_pl.get("habitable", false)) or pl_type_l in ["rocky", "ice", "arid", "terran", "ocean", "alpine"]
			if local_ok and t_rng.randf() < 0.55:
				var m_side: float = 1.0 if t_rng.randf() < 0.5 else -1.0
				var m_pos: Vector2 = _nudge_clear_of_centers(tac_mid + perp_tac * (m_side * t_rng.randf_range(48.0, 76.0)) + fwd_tac * t_rng.randf_range(-28.0, 28.0), all_zone_centers, 28.0)
				var m_rx: float = t_rng.randf_range(58.0, 82.0)
				var m_ry: float = t_rng.randf_range(36.0, 52.0)
				var m_name: String = "Moonlet Cluster"
				sc_terrain.append({
					"id": "orr_moonlet",
					"kind": "asteroid",
					"name": m_name,
					"shape": "ellipse",
					"density": "light",
					"pos": {"x": m_pos.x, "y": m_pos.y},
					"radius": maxf(m_rx, m_ry),
					"radius_x": m_rx,
					"radius_y": m_ry,
					"rotation_deg": axis_deg + t_rng.randf_range(-30.0, 30.0),
				})
				gen_names.append(m_name)
	if not gen_names.is_empty():
		summary_notes.append("[color=#b7d4e8]Battlespace terrain: %d feature(s) (%s) — degrades sensors, LOS, missiles & beams.[/color]" % [gen_names.size(), ", ".join(gen_names)])

	# 2. Orbital Infrastructure Carryover (skip for detached Flashpoints)
	if enc_kind != "flashpoint":
		var insts: Array = orrery.get("installations", []) as Array
		var infra_labels := PackedStringArray()
		var has_active_fort := false
		var fort_side_label := ""
		var max_fort_tier: int = 1
		for inst_item in insts:
			var inst: Dictionary = inst_item
			var ikind: String = str(inst.get("kind", ""))
			if ikind == "pirate_base":
				continue
			if ikind != "shipyard" and ikind != "depot" and ikind != "fort" and ikind != "claim_station":
				continue
			var ipos: Vector2 = Vector2(inst.get("pos", Vector2.ZERO))
			var idist: float = ipos.distance_to(battle_orrery_pos)
			var include_inst: bool = idist <= INFRA_LOCAL_RADIUS or ((ikind == "fort" or ikind == "shipyard") and idist <= MAJOR_INFRA_RADIUS)
			if not include_inst:
				continue
			var rel_i: Vector2 = (ipos - battle_orrery_pos).rotated(rot_delta) * INFRA_ORRERY_TO_HEX
			if rel_i.length() > MAX_TACTICAL_INFRA_R:
				rel_i = rel_i.normalized() * MAX_TACTICAL_INFRA_R
			var tac_ip: Vector2 = _nudge_clear_of_centers(tac_mid + rel_i, all_zone_centers, 24.0)
			var i_ow: String = str(inst.get("owner", sys_owner))
			var inst_side: String = "neutral"
			if i_ow != "" and i_ow == p_faction:
				inst_side = "friendly"
			elif i_ow != "" and i_ow == h_faction:
				inst_side = "hostile"
			var inst_tier: int = clampi(int(inst.get("tier", 1)), 1, 3)
			var s_rng: float = (85.0 + float(inst_tier - 1) * 20.0) if ikind == "fort" else (65.0 if (ikind == "shipyard" or ikind == "depot") else 45.0)
			var inst_fouled: bool = is_fouled if (inst_side == owner_side and owner_side != "") else false
			var inst_name: String = str(inst.get("name", "%s Station" % sys_name))
			sc_terrain.append({
				"id": str(inst.get("id", "infra_%d" % sc_terrain.size())),
				"kind": "station",
				"infra_kind": ikind,
				"name": inst_name,
				"owner_side": inst_side,
				"tier": inst_tier,
				"sensor_range": s_rng,
				"fouled": inst_fouled,
				"pos": {"x": tac_ip.x, "y": tac_ip.y},
				"radius": 16.0 if ikind == "fort" else 14.0,
			})
			if ikind == "fort":
				if not inst_fouled and (inst_side == "friendly" or inst_side == "hostile"):
					has_active_fort = true
					fort_side_label = "Friendly" if inst_side == "friendly" else "Enemy"
					max_fort_tier = maxi(max_fort_tier, inst_tier)
				infra_labels.append(inst_name)
			elif ikind == "shipyard" or ikind == "depot":
				infra_labels.append(inst_name)
		if has_active_fort:
			var pd_r_note: int = 32 + (max_fort_tier - 1) * 6
			var aura_r_note: int = 36 + (max_fort_tier - 1) * 8
			var mql_note: int = -2 if max_fort_tier >= 3 else -1
			summary_notes.append("[color=#66e0ff]%s Orbital Defense Fort (T%d) on grid: active PD intercepts (<%dhx) and %d MQL missile fire-control umbrella (<%dhx).[/color]" % [fort_side_label, max_fort_tier, pd_r_note, mql_note, aura_r_note])
		elif not infra_labels.is_empty():
			summary_notes.append("[color=#99e6ff]Orbital infrastructure in battlespace: %s.[/color]" % ", ".join(infra_labels))

		var wh_node: Dictionary = orrery.get("wormhole_node", {}) as Dictionary
		if not wh_node.is_empty():
			var wh_pos: Vector2 = Vector2(wh_node.get("pos", Vector2.ZERO))
			if bool(sys_d.get("wormhole_hub", false)) or wh_pos.distance_to(battle_orrery_pos) <= WORMHOLE_LOCAL_RADIUS:
				var rel_w: Vector2 = (wh_pos - battle_orrery_pos).rotated(rot_delta) * INFRA_ORRERY_TO_HEX
				if rel_w.length() > MAX_TACTICAL_INFRA_R:
					rel_w = rel_w.normalized() * MAX_TACTICAL_INFRA_R
				var tac_wp: Vector2 = _nudge_clear_of_centers(tac_mid + rel_w, all_zone_centers, 24.0)
				sc_terrain.append({
					"id": str(wh_node.get("id", "wh_jp")),
					"kind": "jump_point",
					"name": str(wh_node.get("name", "%s Junction" % sys_name)),
					"pos": {"x": tac_wp.x, "y": tac_wp.y},
					"radius": 18.0,
				})

	# 3. Sensor Satellites Carryover (skip for detached Flashpoints or unowned systems)
	var battle_sats: Array = []
	if owner_side != "" and enc_kind != "flashpoint":
		var raw_sats: Array = orrery.get("satellites", []) as Array
		var cands: Array = []
		for sat_item in raw_sats:
			var sat: Dictionary = sat_item
			var d: float = Vector2(sat.get("pos", Vector2.ZERO)).distance_to(battle_orrery_pos)
			cands.append({"sat": sat, "dist": d})
		cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))

		var chosen: Array = []
		for c_item in cands:
			var cd: Dictionary = c_item
			var sat: Dictionary = cd["sat"]
			var ping_r: float = float(sat.get("ping_radius", 110.0))
			if float(cd["dist"]) <= maxf(SAT_LOCAL_RADIUS, ping_r * 1.45):
				chosen.append(sat)
				if chosen.size() >= MAX_BATTLE_SATS:
					break
		if chosen.is_empty() and not cands.is_empty():
			var net_tier: int = clampi(int(sys_d.get("sensor_net_tier", 1)), 0, SensorNetSystemType.MAX_TIER)
			var fallback_cnt: int = 1 if net_tier <= 1 else 2
			for fi in range(mini(fallback_cnt, cands.size())):
				var fcd: Dictionary = cands[fi]
				chosen.append(fcd["sat"])

		var placed_sat_pts: Array = []
		for sat_raw in chosen:
			var sat: Dictionary = sat_raw
			var rel_s: Vector2 = (Vector2(sat.get("pos", Vector2.ZERO)) - battle_orrery_pos).rotated(rot_delta) * ORRERY_TO_HEX
			if rel_s.length() > MAX_TACTICAL_SAT_R:
				rel_s = rel_s.normalized() * MAX_TACTICAL_SAT_R
			var tac_sp: Vector2 = _nudge_clear_of_centers(tac_mid + rel_s, all_zone_centers, 18.0)
			if not placed_sat_pts.is_empty():
				tac_sp = _nudge_clear_of_centers(tac_sp, placed_sat_pts, 8.0)
			placed_sat_pts.append(tac_sp)
			var stier: int = clampi(int(sat.get("tier", 1)), 1, SensorNetSystemType.MAX_TIER)
			var tac_sr: float = 80.0 + float(stier - 1) * 14.0
			battle_sats.append({
				"orrery_sat_id": str(sat.get("id", "")),
				"name": str(sat.get("name", "Recon Buoy")),
				"role": str(sat.get("role", "Recon Buoy")),
				"side": owner_side,
				"tier": stier,
				"pos": tac_sp,
				"sensor_range": tac_sr,
				"fouled": is_fouled,
				"system_id": sys_id,
			})

		if not battle_sats.is_empty():
			var b_cnt: int = battle_sats.size()
			var plural: String = "" if b_cnt == 1 else "s"
			if is_fouled:
				if owner_side == "friendly":
					summary_notes.append("[color=#f070e8]ONI SENSOR FOULING: %d %s recon buoy%s on grid are blinded and offline![/color]" % [b_cnt, sys_name, plural])
				else:
					summary_notes.append("[color=#80ff99]ONI SENSOR FOULING: %d hostile %s recon buoy%s in sector are blinded![/color]" % [b_cnt, sys_name, plural])
			else:
				if owner_side == "friendly":
					summary_notes.append("[color=cyan]%d %s Sensor Constellation buoy%s active on the battlespace grid (reporting to flagship).[/color]" % [b_cnt, sys_name, plural])
				else:
					summary_notes.append("[color=orange]Intel Warning: %s operates %d orbital recon buoy%s in this sector — enemy sensor coverage active![/color]" % [sys_name, b_cnt, plural])

	return {
		"system_id": sys_id,
		"owner_faction": sys_owner,
		"owner_side": owner_side,
		"fouled": is_fouled,
		"satellites": battle_sats,
		"terrain": sc_terrain,
		"summary_notes": summary_notes,
		"scenery_context": scenery_ctx,
	}


static func apply_post_battle_satellite_losses(state, sys_id: String, lost_count: int) -> String:
	if state == null or sys_id == "" or lost_count <= 0:
		return ""
	var hit: int = SensorNetSystemType.damage_satellites(state, sys_id, lost_count)
	if hit <= 0:
		return ""
	var sys_name: String = sys_id
	if state.systems.has(sys_id):
		var sd: Dictionary = state.systems[sys_id]
		sys_name = str(sd.get("name", sys_id))
	var plural: String = "" if hit == 1 else "s"
	state.add_log("%s lost %d orbital recon buoy%s in battle — replace via the Star System Orrery." % [sys_name, hit, plural], "alert")
	return " %d system sensor buoy%s destroyed (replace via Orrery)." % [hit, plural]
