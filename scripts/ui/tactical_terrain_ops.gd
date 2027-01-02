# Falling Frontier-inspired context-driven tactical space terrain & unclosed LOS sensor shadows.
# Spawns deterministic terrain occluders (asteroids, moons) based on 4X/scenario battle context
# (leaving open deep-space battles uncluttered) and renders crisp sensor perimeters that bend
# around occluders and break open behind them without closing across the blind zone.
class_name TacticalTerrainOps
extends RefCounted

const TextureCacheLoaderType = preload("res://scripts/ui/texture_cache_loader.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const VectorVfxType = preload("res://scripts/ui/vector_vfx.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const TERRAIN_ROOT := "res://assets/terrain/"
const EXTENSIONS := [".webp", ".png"]

static var _tex_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()

var _context_key: String = ""
var _occluders: Array = []   # Array of {pos: Vector2, radius: float, tex_id: String, rot: float, kind: String}
var _has_gravity_wells: bool = false


func reset() -> void:
	_context_key = ""
	_occluders.clear()
	_has_gravity_wells = false


func has_gravity_wells() -> bool:
	return _has_gravity_wells


const GRAV_WELL_INNER_MULT := 1.0
const GRAV_WELL_OUTER_MULT := 2.2
const GRAV_WELL_SHIP_BOOST := 0.35
const GRAV_WELL_MISSILE_BOOST := 0.30


func get_occluders() -> Array:
	return _occluders


func is_los_blocked(from_world: Vector2, to_world: Vector2) -> bool:
	if _occluders.is_empty():
		return false
	var seg: Vector2 = to_world - from_world
	var seg_len2: float = seg.length_squared()
	if seg_len2 <= 0.0001:
		return false
	for occ_v in _occluders:
		var occ: Dictionary = occ_v as Dictionary
		var c: Vector2 = Vector2(occ["pos"])
		var r: float = float(occ["radius"]) * 0.94
		var r2: float = r * r
		# Skip if either endpoint sits inside the occluder radius.
		if from_world.distance_squared_to(c) <= r2 or to_world.distance_squared_to(c) <= r2:
			continue
		var t: float = clampf((c - from_world).dot(seg) / seg_len2, 0.0, 1.0)
		var closest: Vector2 = from_world + seg * t
		if closest.distance_squared_to(c) < r2:
			return true
	return false


# Build 411 (Packet 12): Moon / planetoid gravity well band (1.0x-2.2x radius) granting free
# slingshot delta-v & turn-rate boost to BOTH ships (even Silent/Dark!) and missiles.
func gravity_well_at(world_pos: Vector2) -> Dictionary:
	if _occluders.is_empty():
		return {"active": false}
	for occ_v in _occluders:
		var occ: Dictionary = occ_v as Dictionary
		if str(occ.get("kind", "")) != "moon":
			continue
		var c: Vector2 = Vector2(occ["pos"])
		var r: float = float(occ["radius"])
		var outer_r: float = r * GRAV_WELL_OUTER_MULT
		var d_sq: float = world_pos.distance_squared_to(c)
		if d_sq <= outer_r * outer_r and d_sq >= (r * r * 0.85):
			var d: float = maxf(0.01, sqrt(d_sq))
			var radial: Vector2 = (world_pos - c) / d
			var tang_ccw := Vector2(-radial.y, radial.x)
			var tang_cw := Vector2(radial.y, -radial.x)
			var depth_t: float = clampf(1.0 - (d - r) / maxf(0.1, outer_r - r), 0.25, 1.0)
			return {
				"active": true,
				"center": c,
				"radius": r,
				"outer_r": outer_r,
				"radial": radial,
				"tang_ccw": tang_ccw,
				"tang_cw": tang_cw,
				"depth": depth_t,
				"ship_boost": GRAV_WELL_SHIP_BOOST * lerpf(0.70, 1.15, depth_t),
				"missile_boost": GRAV_WELL_MISSILE_BOOST * lerpf(0.75, 1.15, depth_t),
			}
	return {"active": false}


# Build 411 (Packet 12): Hard-cover missile rock-scraping & impact check against solid occluders.
func missile_occluder_check(prev_pos: Vector2, cur_pos: Vector2, target_pos: Vector2, cur_vel: Vector2) -> Dictionary:
	if _occluders.is_empty():
		return {"hit": false, "skirt": false}
	var step_seg: Vector2 = cur_pos - prev_pos
	var step_len_sq: float = step_seg.length_squared()
	var to_tgt: Vector2 = target_pos - cur_pos
	var tgt_d: float = to_tgt.length()
	var fwd: Vector2 = cur_vel.normalized() if cur_vel.length_squared() > 0.0001 else (to_tgt.normalized() if tgt_d > 0.001 else Vector2.RIGHT)
	var look_d: float = minf(tgt_d, maxf(14.0, cur_vel.length() * 2.2))
	var look_end: Vector2 = cur_pos + fwd * look_d
	var look_seg: Vector2 = look_end - cur_pos
	var look_len_sq: float = maxf(0.0001, look_seg.length_squared())
	for occ_v in _occluders:
		var occ: Dictionary = occ_v as Dictionary
		var c: Vector2 = Vector2(occ["pos"])
		var r: float = float(occ["radius"])
		var t_hit: float = clampf((c - prev_pos).dot(step_seg) / maxf(0.0001, step_len_sq), 0.0, 1.0) if step_len_sq > 0.0001 else 1.0
		var hit_pt: Vector2 = prev_pos + step_seg * t_hit
		var d_hit: float = hit_pt.distance_to(c)
		if d_hit < r * 0.96:
			return {
				"hit": true,
				"deep_hit": d_hit < r * 0.62,
				"skirt": false,
				"pos": hit_pt,
				"occ_pos": c,
				"occ_rad": r,
			}
		var t_look: float = clampf((c - cur_pos).dot(look_seg) / look_len_sq, 0.0, 1.0)
		var near_pt: Vector2 = cur_pos + look_seg * t_look
		var clear_r: float = r + 3.2
		if t_look > 0.02 and near_pt.distance_squared_to(c) < clear_r * clear_r:
			var away: Vector2 = near_pt - c
			if away.length_squared() < 0.0001:
				away = Vector2(-fwd.y, fwd.x)
			else:
				away = away.normalized()
			var t_a := Vector2(-away.y, away.x)
			var t_b := Vector2(away.y, -away.x)
			var tang: Vector2 = t_a if t_a.dot(fwd) >= t_b.dot(fwd) else t_b
			var steer_dir: Vector2 = (tang * 0.72 + away * 0.58).normalized()
			return {
				"hit": false,
				"skirt": true,
				"steer_dir": steer_dir,
				"occ_pos": c,
				"occ_rad": r,
			}
	return {"hit": false, "skirt": false}


# Build 411 (Packet 12): Smooth tangent-repulsion steering so ships & AI formations never clip
# through moons or solid asteroids.
func avoid_occluders_heading(pos: Vector2, vel: Vector2, desired_heading: float, lookahead_hx: float = 20.0) -> Dictionary:
	if _occluders.is_empty():
		return {"adjusted": false, "heading": desired_heading}
	var des_dir := Vector2.from_angle(desired_heading)
	var steer_vec := des_dir
	var adjusted: bool = false
	var speed_bonus: float = clampf(vel.length() * 2.4, 0.0, 14.0)
	var look_d: float = maxf(10.0, lookahead_hx + speed_bonus)
	for occ_v in _occluders:
		var occ: Dictionary = occ_v as Dictionary
		var c: Vector2 = Vector2(occ["pos"])
		var r: float = float(occ["radius"])
		var margin: float = r + 5.0
		var to_c: Vector2 = c - pos
		var dist: float = to_c.length()
		if dist > look_d + margin:
			continue
		if dist < margin:
			var out_v: Vector2 = (-to_c / maxf(0.01, dist))
			var tang_a := Vector2(-out_v.y, out_v.x)
			var tang_b := Vector2(out_v.y, -out_v.x)
			var tang_best: Vector2 = tang_a if tang_a.dot(des_dir) >= tang_b.dot(des_dir) else tang_b
			var urg: float = clampf((margin - dist) / maxf(1.0, margin) + 0.85, 0.85, 2.2)
			steer_vec += (out_v * 1.15 + tang_best * 0.85) * urg
			adjusted = true
			continue
		var proj: float = to_c.dot(des_dir)
		if proj <= 0.0 or proj > look_d:
			continue
		var perp_v: Vector2 = (pos + des_dir * proj) - c
		var perp_d: float = perp_v.length()
		if perp_d < margin:
			var away_n: Vector2 = perp_v.normalized() if perp_d > 0.01 else Vector2(-des_dir.y, des_dir.x)
			var t_a := Vector2(-away_n.y, away_n.x)
			var t_b := Vector2(away_n.y, -away_n.x)
			var t_pick: Vector2 = t_a if t_a.dot(des_dir) >= t_b.dot(des_dir) else t_b
			var weight: float = clampf((margin - perp_d) / maxf(1.0, margin), 0.15, 1.0) * clampf(1.15 - proj / look_d, 0.25, 1.15)
			steer_vec += (t_pick * 1.15 + away_n * 0.95) * (weight * 1.65)
			adjusted = true
	if not adjusted or steer_vec.length_squared() < 0.0001:
		return {"adjusted": false, "heading": desired_heading}
	return {"adjusted": true, "heading": steer_vec.angle()}


static func _load_tex(rel_id: String) -> Texture2D:
	return TextureCacheLoaderType.try_load_cached(_tex_cache, TERRAIN_ROOT, rel_id, EXTENSIONS)


static func _to_vec2(val: Variant) -> Vector2:
	if val is Vector2:
		return val as Vector2
	if val is Vector2i:
		return Vector2(val as Vector2i)
	if val is Dictionary:
		var d: Dictionary = val as Dictionary
		return Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	if val is Array:
		var a: Array = val as Array
		if a.size() >= 2:
			return Vector2(float(a[0]), float(a[1]))
	return Vector2.ZERO


func ensure_for_context(g: Control, context_key: String, spec: Dictionary) -> void:
	if context_key == "" or context_key == _context_key:
		return
	_context_key = context_key
	_occluders.clear()

	var scale_tier: String = str(spec.get("scale_tier", "deep_space"))
	var has_asteroids: bool = bool(spec.get("has_asteroids", false))

	# Open interstellar deep space stays clean and uncluttered (no random rocks in the void).
	if scale_tier == "deep_space" and not has_asteroids:
		return

	# Collect living ship positions to determine battle center, span, and spawn clearance.
	var fleet_v: Variant = g.get("fleet")
	var ship_positions: Array[Vector2] = []
	var b_center := Vector2.ZERO
	var b_span: float = 120.0
	if fleet_v is Array and not (fleet_v as Array).is_empty():
		var first_pos: Vector2 = _to_vec2(((fleet_v as Array)[0] as Dictionary).get("pos", Vector2.ZERO))
		var rect := Rect2(first_pos, Vector2.ZERO)
		for s_raw in (fleet_v as Array):
			if s_raw is Dictionary:
				var sp: Vector2 = _to_vec2((s_raw as Dictionary).get("pos", Vector2.ZERO))
				ship_positions.append(sp)
				rect = rect.expand(sp)
		b_center = rect.get_center()
		b_span = clampf(maxf(rect.size.x, rect.size.y), 150.0, 520.0)

	var seed_val: int = absi((context_key + "|tactical_terrain_v1").hash())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Also include any explicit scenario asteroid/planet terrain objects if present.
	var sc_v: Variant = g.get("selected_scenario")
	if sc_v is Dictionary and not (sc_v as Dictionary).is_empty():
		var t_list_v: Variant = (sc_v as Dictionary).get("terrain", [])
		if t_list_v is Array:
			for t_raw in (t_list_v as Array):
				if t_raw is Dictionary:
					var td: Dictionary = t_raw as Dictionary
					var tkind: String = str(td.get("kind", "")).to_lower()
					if tkind == "asteroid" or tkind == "asteroids" or tkind == "moon" or tkind == "planetoid":
						var tpos: Vector2 = _to_vec2(td.get("pos", Vector2.ZERO))
						var rx: float = float(td.get("radius_x", td.get("radius", 10.0)))
						var ry: float = float(td.get("radius_y", td.get("radius", 10.0)))
						var rot_rad: float = deg_to_rad(float(td.get("rotation_deg", 0.0)))
						if (tkind == "asteroid" or tkind == "asteroids") and rx >= 20.0:
							# Populate density-scaled rock occluders inside the scenario's asteroid belt ellipse
							var tdens: String = str(td.get("density", "standard")).to_lower()
							var is_large_belt: bool = rx >= 65.0
							var rock_n: int = (7 if tdens == "dense" else (4 if tdens == "light" else 5)) if is_large_belt else (5 if tdens == "dense" else (3 if tdens == "light" else 4))
							var placed_local: Array[Vector2] = []
							for oi in range(rock_n):
								var frac_x: float = 0.0 if rock_n == 1 else lerpf(-0.62, 0.62, float(oi) / float(rock_n - 1))
								var w_p: Vector2 = Vector2.INF
								var max_rock_r: float = 16.5 if is_large_belt else 12.5
								var r_rock: float = clampf(minf(ry * 0.46, max_rock_r) * rng.randf_range(0.75, 1.15), 5.0, 16.5 if is_large_belt else 13.0)
								for _try_r in range(10):
									var local_p := Vector2(rx * (frac_x + rng.randf_range(-0.14, 0.14)), rng.randf_range(-ry * 0.44, ry * 0.44))
									var cand_p: Vector2 = tpos + local_p.rotated(rot_rad)
									var clear_ok: bool = true
									for sp_c in ship_positions:
										if cand_p.distance_to(sp_c) < (14.0 + r_rock):
											clear_ok = false
											break
									if clear_ok:
										for prev_lp in placed_local:
											if cand_p.distance_to(prev_lp) < (r_rock * 1.9 + 4.0):
												clear_ok = false
												break
									if clear_ok:
										w_p = cand_p
										break
								if not w_p.is_finite():
									continue
								placed_local.append(w_p)
								_occluders.append({
									"pos": w_p,
									"radius": r_rock,
									"tex_id": "asteroid_a" if (oi % 2 == 0) else "asteroid_b",
									"rot": rng.randf_range(0.0, TAU),
									"kind": "asteroid",
								})
						else:
							var trad: float = clampf(float(td.get("radius", 10.0)), 4.5, 18.0)
							var tid: String = "moon_cratered" if (tkind == "moon" or tkind == "planetoid") else ("asteroid_a" if rng.randf() < 0.5 else "asteroid_b")
							_occluders.append({
								"pos": tpos,
								"radius": trad,
								"tex_id": tid,
								"rot": rng.randf_range(0.0, TAU),
								"kind": "moon" if tid == "moon_cratered" else "asteroid",
							})

	# Build 411 (Packet 12): Expansive procedural terrain spread across inner engagement lanes
	# AND outer flanking corridors so long-range maneuvers have meaningful cover and moon slingshots.
	if _occluders.is_empty():
		var target_moons: int = 0
		var target_rocks: int = 0
		if has_asteroids:
			target_rocks = rng.randi_range(8, 12)
			target_moons = rng.randi_range(1, 2) if scale_tier == "close_orbit" else 1
		elif scale_tier == "close_orbit":
			target_moons = rng.randi_range(2, 3)
			target_rocks = rng.randi_range(4, 6)
		elif scale_tier == "mid_system":
			target_moons = rng.randi_range(1, 2)
			target_rocks = rng.randi_range(4, 7)

		var min_ship_clear: float = clampf(b_span * 0.12, 16.0, 32.0)
		var ring_min: float = b_span * 0.14
		var ring_max: float = b_span * 0.96
		var flank_max: float = b_span * 1.18

		for mi in range(target_moons):
			var m_rad: float = clampf(b_span * rng.randf_range(0.055, 0.095), 9.0, 21.0)
			var m_lo: float = ring_min * 1.2 if mi == 0 else b_span * 0.48
			var m_hi: float = ring_max * 0.85 if mi == 0 else flank_max
			var m_pos: Vector2 = _pick_clear_pos(rng, b_center, m_lo, m_hi, m_rad, ship_positions, min_ship_clear)
			if m_pos.is_finite():
				_occluders.append({
					"pos": m_pos,
					"radius": m_rad,
					"tex_id": "moon_cratered",
					"rot": rng.randf_range(0.0, TAU),
					"kind": "moon",
				})

		for ri in range(target_rocks):
			var r_rad: float = clampf(b_span * rng.randf_range(0.032, 0.068), 5.0, 15.0)
			var r_lo: float = ring_min if ri < 4 else b_span * 0.42
			var r_hi: float = ring_max if ri < 4 else flank_max
			var r_pos: Vector2 = _pick_clear_pos(rng, b_center, r_lo, r_hi, r_rad, ship_positions, min_ship_clear)
			if r_pos.is_finite():
				_occluders.append({
					"pos": r_pos,
					"radius": r_rad,
					"tex_id": "asteroid_a" if rng.randf() < 0.5 else "asteroid_b",
					"rot": rng.randf_range(0.0, TAU),
					"kind": "asteroid",
				})
	_has_gravity_wells = false
	for occ_gw_v in _occluders:
		if str((occ_gw_v as Dictionary).get("kind", "")) == "moon":
			_has_gravity_wells = true
			break


func _pick_clear_pos(rng: RandomNumberGenerator, center: Vector2, r_min: float, r_max: float, obj_rad: float, ship_positions: Array[Vector2], ship_clear: float) -> Vector2:
	for _attempt in range(36):
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(r_min, r_max)
		var cand: Vector2 = center + Vector2.from_angle(ang) * dist
		var ok: bool = true
		for sp in ship_positions:
			if cand.distance_to(sp) < (ship_clear + obj_rad):
				ok = false
				break
		if not ok:
			continue
		for prev_v in _occluders:
			var prev: Dictionary = prev_v as Dictionary
			var ppos: Vector2 = Vector2(prev["pos"])
			var prad: float = float(prev["radius"])
			if cand.distance_to(ppos) < (prad + obj_rad + 6.0):
				ok = false
				break
		if ok:
			return cand
	return Vector2.INF


func draw_terrain_and_los(g: Control, mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font, light_dir: Vector2 = Vector2(0.75, -0.55)) -> void:
	if _occluders.is_empty() or px <= 0.01:
		return
	var ldir: Vector2 = light_dir.normalized() if light_dir.length_squared() > 0.0001 else Vector2(0.75, -0.55)
	var lang: float = ldir.angle()

	# 1. Compute unclosed LOS sensor shadow wedges & perimeter arcs for the selected/active friendly ship.
	var active_ship: Dictionary = _resolve_sensor_ship(g)
	if not active_ship.is_empty():
		_draw_unclosed_sensor_los(g, active_ship, mid_world, mid_screen, px, view, font)

	# 2. Draw realistic starkly lit terrain sprites on top of the sensor shadow base so rock limbs
	# cleanly anchor the tangent rays.
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var use_sprite_terrain: bool = GameSettingsType.uses_sprite_assets()
	var hover_pt: Vector2 = Vector2(g.map_hover)
	for occ_v in _occluders:
		var occ: Dictionary = occ_v as Dictionary
		var wpos: Vector2 = Vector2(occ["pos"])
		var wrad: float = float(occ["radius"])
		var sc: Vector2 = mid_screen + (wpos - mid_world) * px
		var r_px: float = maxf(3.0, wrad * px)
		var is_moon: bool = str(occ["kind"]) == "moon"
		var grav_outer_px: float = r_px * GRAV_WELL_OUTER_MULT if is_moon else r_px
		if not view.grow(grav_outer_px + 20.0).has_point(sc):
			continue
		# Build 411 / Build 424: Batched Dashed Gravity Well Band (1.0x-2.2x radius) around moons/planetoids
		if is_moon and grav_outer_px >= 10.0:
			var gw_col: Color = Color(0.34, 0.88, 0.96, 0.24) if is_frontier else Color(0.44, 0.80, 1.0, 0.22)
			var gw_pts := PackedVector2Array()
			var gw_cols := PackedColorArray()
			var dash_n: int = 24
			var d_step: float = TAU / float(dash_n)
			for di in range(dash_n):
				var a0: float = float(di) * d_step
				var a_end: float = a0 + d_step * 0.56
				var p_prev: Vector2 = sc + Vector2.from_angle(a0) * grav_outer_px
				for sgi in range(1, 4):
					var p_cur: Vector2 = sc + Vector2.from_angle(lerpf(a0, a_end, float(sgi) / 3.0)) * grav_outer_px
					gw_pts.append(p_prev)
					gw_pts.append(p_cur)
					gw_cols.append(gw_col)
					p_prev = p_cur
			var mid_gw_px: float = r_px * 1.60
			var gw_in_col := Color(gw_col.r, gw_col.g, gw_col.b, gw_col.a * 0.55)
			for di2 in range(0, dash_n, 2):
				var a1: float = float(di2) * d_step + d_step * 0.25
				var a1_end: float = a1 + d_step * 0.65
				var p2_prev: Vector2 = sc + Vector2.from_angle(a1) * mid_gw_px
				for sgi2 in range(1, 4):
					var p2_cur: Vector2 = sc + Vector2.from_angle(lerpf(a1, a1_end, float(sgi2) / 3.0)) * mid_gw_px
					gw_pts.append(p2_prev)
					gw_pts.append(p2_cur)
					gw_cols.append(gw_in_col)
					p2_prev = p2_cur
			if not gw_pts.is_empty():
				g.draw_multiline_colors(gw_pts, gw_cols, 1.2)
		var tex: Texture2D = _load_tex(str(occ["tex_id"])) if use_sprite_terrain else null
		var rot: float = float(occ["rot"])
		if use_sprite_terrain and tex != null:
			# Unified starlight drop shadow opposite the system sun vector
			g.draw_circle(sc - ldir * (r_px * 0.16), r_px * 0.94, Color(0.005, 0.014, 0.022, 0.42))
			var side: float = r_px * 2.18
			var dest := Rect2(Vector2(-side * 0.5, -side * 0.5), Vector2(side, side))
			g.draw_set_transform(sc, rot, Vector2.ONE)
			g.draw_texture_rect(tex, dest, false, Color(1.38, 1.38, 1.40, 0.98))
			g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# Starlight rim highlight crescent + opposite nightside terminator shading
			g.draw_arc(sc, r_px * 0.96, lang - 1.05, lang + 1.05, 18, Color(0.88, 0.94, 1.0, 0.28), maxf(1.2, r_px * 0.06), true)
			g.draw_arc(sc, r_px * 0.92, lang + PI - 1.15, lang + PI + 1.15, 18, Color(0.01, 0.02, 0.04, 0.34), maxf(1.4, r_px * 0.10), true)
		else:
			# Vector (CAD) & Legacy mode: crisp tactical vector terrain contours & crater markings
			var v_fill := Color(0.06, 0.10, 0.14, 0.86)
			var v_edge: Color = Color(0.46, 0.88, 0.86, 0.82) if is_frontier else Color(0.52, 0.78, 0.96, 0.78)
			var v_inner := Color(v_edge.r, v_edge.g, v_edge.b, 0.34)
			if is_moon:
				g.draw_circle(sc, r_px, v_fill)
				g.draw_arc(sc, r_px, 0.0, TAU, 32, v_edge, 1.4, true)
				if r_px >= 9.0:
					g.draw_arc(sc + Vector2.from_angle(rot + 0.6) * (r_px * 0.32), r_px * 0.24, 0.0, TAU, 16, v_inner, 1.0, true)
					g.draw_arc(sc + Vector2.from_angle(rot + 2.5) * (r_px * 0.42), r_px * 0.16, 0.0, TAU, 14, v_inner, 1.0, true)
					g.draw_arc(sc + Vector2.from_angle(rot + 4.4) * (r_px * 0.26), r_px * 0.14, 0.0, TAU, 12, v_inner, 1.0, true)
			else:
				var poly := PackedVector2Array()
				var v_cnt: int = 8
				for vi in range(v_cnt):
					var va: float = rot + (TAU * float(vi) / float(v_cnt))
					var vr: float = r_px * (0.82 + 0.22 * sin(rot * 3.1 + float(vi) * 2.37))
					poly.append(sc + Vector2.from_angle(va) * vr)
				g.draw_colored_polygon(poly, v_fill)
				var poly_cl := poly.duplicate()
				poly_cl.append(poly[0])
				g.draw_polyline(poly_cl, v_edge, 1.35, true)
				if r_px >= 9.0:
					g.draw_arc(sc + Vector2.from_angle(rot + 1.1) * (r_px * 0.22), r_px * 0.19, 0.0, TAU, 12, v_inner, 1.0, true)
					g.draw_arc(sc + Vector2.from_angle(rot + 3.8) * (r_px * 0.30), r_px * 0.13, 0.0, TAU, 10, v_inner, 1.0, true)
			g.draw_arc(sc, r_px * 0.96, lang - 0.95, lang + 0.95, 16, Color(0.86, 0.96, 1.0, 0.42), 1.4, true)

		# Subtle tactical contour ring & label when hovered or zoomed close
		var ring_col: Color = Color(0.45, 0.90, 0.86, 0.24) if is_frontier else Color(0.55, 0.75, 0.92, 0.22)
		g.draw_arc(sc, r_px * 1.03, 0.0, TAU, 36, ring_col, 1.0, true)
		if sc.distance_to(hover_pt) <= maxf(22.0, (grav_outer_px if is_moon else r_px) + 8.0):
			var tag: String = "PLANETOID · LOS BLOCK · GRAV WELL +35%" if is_moon else "ASTEROID · LOS BLOCK"
			var tag_sz: Vector2 = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
			var tag_pos: Vector2 = sc + Vector2(r_px + 8.0, 4.0)
			var tag_rect: Rect2 = Rect2(tag_pos.x - 4.0, tag_pos.y - 11.0, tag_sz.x + 8.0, 15.0)
			g.draw_rect(tag_rect, Color(0.016, 0.040, 0.062, 0.82), true)
			g.draw_rect(tag_rect, Color(0.45, 0.82, 0.86, 0.38), false, 1.0)
			g.draw_string(font, tag_pos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.92, 0.94, 0.90))


func _resolve_sensor_ship(g: Control) -> Dictionary:
	var sel_id: String = str(g.get("selected_ship"))
	if sel_id != "" and g.has_method("_ship"):
		var s: Dictionary = g._ship(sel_id)
		if not s.is_empty() and bool(s.get("alive", false)) and not bool(g._is_hostile(s)):
			return s
	if g.has_method("_active_friendly"):
		var af: Dictionary = g._active_friendly()
		if not af.is_empty() and bool(af.get("alive", false)):
			return af
	return {}


func _draw_unclosed_sensor_los(g: Control, ship: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	var s_world: Vector2 = Vector2(ship["pos"])
	var s_screen: Vector2 = mid_screen + (s_world - mid_world) * px
	var base_range: float = float(g.get("PASSIVE_SHIP_RANGE")) if g.get("PASSIVE_SHIP_RANGE") != null else 120.0
	if g.has_method("_detect_range"):
		base_range = float(g._detect_range(base_range, ship))
	# Clamp tactical display radius so LOS occlusion reads clearly across the terrain field.
	var r_world: float = clampf(base_range, 65.0, 260.0)
	var r_px: float = r_world * px
	if r_px < 18.0:
		return

	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var arc_col: Color = Color(0.58, 0.94, 0.90, 0.62) if is_frontier else Color(0.45, 0.85, 1.0, 0.54)
	var ray_col: Color = Color(0.84, 0.98, 0.96, 0.80) if is_frontier else Color(0.68, 0.92, 1.0, 0.72)
	var rim_col: Color = Color(0.86, 0.99, 0.97, 0.88) if is_frontier else Color(0.66, 0.92, 1.0, 0.78)
	var shadow_fill: Color = Color(0.004, 0.012, 0.020, 0.54)

	# Collect angular occlusion intervals [a0, a1] in [0, TAU] and draw each shadow wedge + batched rays/rims.
	var blocked_intervals: Array = []
	var los_glow_pts := PackedVector2Array()
	var los_glow_cols := PackedColorArray()
	var los_core_pts := PackedVector2Array()
	var los_core_cols := PackedColorArray()
	var ray_glow := Color(ray_col.r, ray_col.g, ray_col.b, 0.22)
	var rim_glow := Color(rim_col.r, rim_col.g, rim_col.b, 0.24)
	for occ_v in _occluders:
		var occ: Dictionary = occ_v as Dictionary
		var c_world: Vector2 = Vector2(occ["pos"])
		var r_occ: float = float(occ["radius"])
		var delta_w: Vector2 = c_world - s_world
		var dist_w: float = delta_w.length()
		if dist_w <= r_occ * 1.02 or dist_w >= r_world:
			continue
		var theta: float = delta_w.angle()
		var half_a: float = asin(clampf(r_occ / dist_w, 0.0, 0.996))
		var a_lo: float = theta - half_a
		var a_hi: float = theta + half_a
		_append_wrapped_interval(blocked_intervals, a_lo, a_hi)

		# Exact tangent contact points on the rock's limb and projected outer shadow-ray endpoints.
		var t_dist_w: float = sqrt(maxf(0.0, dist_w * dist_w - r_occ * r_occ))
		var dir_lo := Vector2.from_angle(a_lo)
		var dir_hi := Vector2.from_angle(a_hi)
		var t1_s: Vector2 = s_screen + dir_lo * (t_dist_w * px)
		var t2_s: Vector2 = s_screen + dir_hi * (t_dist_w * px)
		var p1_s: Vector2 = s_screen + dir_lo * r_px
		var p2_s: Vector2 = s_screen + dir_hi * r_px

		# 1) Subtle dark shadow cone behind the occluder (open at the outer perimeter).
		var wedge_pts := PackedVector2Array()
		wedge_pts.append(t1_s)
		wedge_pts.append(p1_s)
		var arc_steps: int = maxi(4, int(ceil((a_hi - a_lo) / 0.12)))
		for si in range(1, arc_steps):
			var sa: float = lerpf(a_lo, a_hi, float(si) / float(arc_steps))
			wedge_pts.append(s_screen + Vector2.from_angle(sa) * r_px)
		wedge_pts.append(p2_s)
		wedge_pts.append(t2_s)
		g.draw_colored_polygon(wedge_pts, shadow_fill)

		# 2) Two crisp tangent rays peeling off the asteroid toward the sensor ring (batched).
		los_glow_pts.append(t1_s)
		los_glow_pts.append(p1_s)
		los_glow_cols.append(ray_glow)
		los_glow_pts.append(t2_s)
		los_glow_pts.append(p2_s)
		los_glow_cols.append(ray_glow)
		los_core_pts.append(t1_s)
		los_core_pts.append(p1_s)
		los_core_cols.append(ray_col)
		los_core_pts.append(t2_s)
		los_core_pts.append(p2_s)
		los_core_cols.append(ray_col)

		# 3) Lit-side sensor rim hugging the front contour of the asteroid between T1 and T2 (batched).
		var c_screen: Vector2 = mid_screen + (c_world - mid_world) * px
		var occ_r_px: float = r_occ * px
		var front_a1: float = (t1_s - c_screen).angle()
		var front_a2: float = (t2_s - c_screen).angle()
		var diff_front: float = wrapf(front_a2 - front_a1, -PI, PI)
		var mid_front: Vector2 = c_screen + Vector2.from_angle(front_a1 + diff_front * 0.5) * occ_r_px
		if mid_front.distance_squared_to(s_screen) > c_screen.distance_squared_to(s_screen):
			diff_front = (diff_front - TAU) if diff_front > 0.0 else (diff_front + TAU)
		var rim_r: float = occ_r_px * 1.02
		var rim_prev: Vector2 = c_screen + Vector2.from_angle(front_a1) * rim_r
		for rsi in range(1, 17):
			var rim_cur: Vector2 = c_screen + Vector2.from_angle(front_a1 + diff_front * (float(rsi) / 16.0)) * rim_r
			los_glow_pts.append(rim_prev)
			los_glow_pts.append(rim_cur)
			los_glow_cols.append(rim_glow)
			los_core_pts.append(rim_prev)
			los_core_pts.append(rim_cur)
			los_core_cols.append(rim_col)
			rim_prev = rim_cur
	if not los_glow_pts.is_empty():
		g.draw_multiline_colors(los_glow_pts, los_glow_cols, 4.4)
		g.draw_multiline_colors(los_core_pts, los_core_cols, 1.45)

	# Draw the sensor perimeter ONLY along unoccluded angular segments (leaves open gaps behind rocks!).
	if not VectorVfxType.circle_perimeter_intersects_rect(s_screen, r_px, view):
		return
	var arc_glow := Color(arc_col.r, arc_col.g, arc_col.b, 0.18 if is_frontier else 0.12)
	var merged: Array = _merge_intervals(blocked_intervals)
	if merged.is_empty():
		g.draw_arc(s_screen, r_px, 0.0, TAU, 96, arc_glow, 4.4, true)
		g.draw_arc(s_screen, r_px, 0.0, TAU, 96, Color(arc_col.r, arc_col.g, arc_col.b, arc_col.a * 0.85), 1.35, true)
	else:
		var cursor: float = 0.0
		for iv_v in merged:
			var iv: Vector2 = iv_v as Vector2
			if iv.x > cursor + 0.004:
				var segs: int = maxi(4, int(ceil((iv.x - cursor) * 20.0)))
				g.draw_arc(s_screen, r_px, cursor, iv.x, segs, arc_glow, 4.6, true)
				g.draw_arc(s_screen, r_px, cursor, iv.x, segs, arc_col, 1.45, true)
			cursor = maxf(cursor, iv.y)
		if cursor < TAU - 0.004:
			var tail_segs: int = maxi(4, int(ceil((TAU - cursor) * 20.0)))
			g.draw_arc(s_screen, r_px, cursor, TAU, tail_segs, arc_glow, 4.6, true)
			g.draw_arc(s_screen, r_px, cursor, TAU, tail_segs, arc_col, 1.45, true)

	# Crisp sensor perimeter label near top of ring (routed through unified de-overlap solver)
	var ov_preset: String = str(g.map_overlay.preset) if g.get("map_overlay") != null else "clean"
	if ov_preset == "minimal":
		return
	var lbl_pt: Vector2 = s_screen + Vector2(8.0, -r_px - 5.0)
	if view.has_point(lbl_pt):
		var occ_note: String = "  [%d LOS SHADOWS]" % blocked_intervals.size() if not blocked_intervals.is_empty() else ""
		var los_txt: String = "SENSOR LOS · %d hx%s" % [roundi(r_world), occ_note]
		var los_col := Color(arc_col.r, arc_col.g, arc_col.b, 0.88)
		var frame_lbls_var = g.get("_frame_ship_labels")
		if frame_lbls_var is Array:
			var lsz: Vector2 = font.get_string_size(los_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
			var box_w: float = lsz.x + 10.0
			(frame_lbls_var as Array).append({
				"id": "sys:sensor_los",
				"kind": "sensor_los",
				"anchor": s_screen + Vector2(0.0, -r_px),
				"ring": 4.0,
				"pos": lbl_pt,
				"alt_x": s_screen.x - box_w - 8.0,
				"text": los_txt,
				"w": box_w,
				"h": 15.0,
				"font_size": 10,
				"color": los_col,
				"priority": 30,
				"droppable": true,
				"max_disp": 64.0,
			})
		else:
			g.draw_string(font, lbl_pt, los_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, los_col)


static func _append_wrapped_interval(out: Array, a_lo: float, a_hi: float) -> void:
	var lo: float = fposmod(a_lo, TAU)
	var hi: float = fposmod(a_hi, TAU)
	if a_hi - a_lo >= TAU - 0.001:
		out.append(Vector2(0.0, TAU))
		return
	if lo <= hi:
		out.append(Vector2(lo, hi))
	else:
		out.append(Vector2(lo, TAU))
		out.append(Vector2(0.0, hi))


static func _merge_intervals(intervals: Array) -> Array:
	if intervals.is_empty():
		return []
	var sorted: Array = intervals.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var merged: Array = [sorted[0]]
	for i in range(1, sorted.size()):
		var cur: Vector2 = sorted[i] as Vector2
		var last: Vector2 = merged[merged.size() - 1] as Vector2
		if cur.x <= last.y + 0.002:
			merged[merged.size() - 1] = Vector2(last.x, maxf(last.y, cur.y))
		else:
			merged.append(cur)
	return merged
