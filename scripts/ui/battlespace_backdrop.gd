extends RefCounted
# Build 220 / Build 232: High-craft, scale-aware procedural battlespace backdrop & Honorverse vista renderer.
# Features deep-contrast Homeworld-style painterly color-field nebulae (capped in luminance for CIC vector clarity),
# above-the-ecliptic gas-giant ring horizons, wormhole junction grav-lensing shimmer, 3-layer craggy asteroid belts,
# binary star twilight/accretion bands, live subtle orbital traffic corridors, 10 planetary themes, and a 3-layer
# spectral starfield. All heavy procedural layers bake once per battle context into cached ImageTextures (~0.25 ms/frame).

const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const NEBULA_W := 480
const NEBULA_H := 270
const STAR_W := 1280
const STAR_H := 720
const ASTEROID_W := 512
const ASTEROID_H := 288
const VISTA_W := 640
const VISTA_H := 360
const MAX_CACHED_CONTEXTS := 6

var _context_key: String = ""
var _spec: Dictionary = {}

var _nebula_tex: ImageTexture = null
var _sun_tex: ImageTexture = null
var _sun2_tex: ImageTexture = null
var _planet_tex: ImageTexture = null
var _moon_tex: ImageTexture = null
var _moon2_tex: ImageTexture = null
var _star_far_tex: ImageTexture = null
var _star_mid_tex: ImageTexture = null
var _star_near_tex: ImageTexture = null
var _asteroid_far_tex: ImageTexture = null
var _asteroid_tex: ImageTexture = null
var _asteroid_near_tex: ImageTexture = null
var _vista_ring_tex: ImageTexture = null
var _vista_wh_tex: ImageTexture = null
var _ambient_traffic: Array = []
var _dust_motes: Array = []

# Build 234: LRU context cache + background WorkerThreadPool image baking to eliminate battle-entry hitches.
var _context_cache: Dictionary = {}
var _context_cache_order: Array[String] = []
var _bake_task_id: int = -1
var _bake_key: String = ""
var _bake_result: Dictionary = {}
var _shutdown_requested: bool = false
var _bake_gen: int = 0


func shutdown() -> void:
	_shutdown_requested = true
	if _bake_task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_bake_task_id)
		_bake_task_id = -1
	_bake_result = {}


func poll_bake(g: Control) -> bool:
	if _bake_task_id < 0:
		return false
	if not WorkerThreadPool.is_task_completed(_bake_task_id):
		return false
	_poll_pending_bake(g)
	return true


func get_spec() -> Dictionary:
	return _spec


func get_light_dir() -> Vector2:
	var raw_ld: Variant = _spec.get("light_dir", Vector2(0.75, -0.55))
	var ld: Vector2 = raw_ld if typeof(raw_ld) == TYPE_VECTOR2 else Vector2(0.75, -0.55)
	return ld.normalized() if ld.length_squared() > 0.0001 else Vector2(0.75, -0.55).normalized()


func get_context_key() -> String:
	return _context_key


func resolve_context_info(g: Control) -> Dictionary:
	return {
		"key": _compute_context_key(g),
		"spec": _classify_context(g),
	}


func draw_background(g: Control, g_size: Vector2, map_h: float, mid_world: Vector2, _px: float) -> void:
	if g_size.x <= 1.0 or map_h <= 1.0:
		return
	_poll_pending_bake(g)
	var key: String = _compute_context_key(g)
	if key != _context_key or _star_far_tex == null:
		_context_key = key
		_rebuild_for_context(g)

	var bi_mult: float = GameSettingsType.backdrop_intensity_mult()
	var gt_cur: float = float(g.game_time)
	var has_gpu_neb: bool = (g.vector_vfx != null and g.vector_vfx.nebula_canvas != null)

	var mw_q := Vector2(snappedf(mid_world.x, 0.25), snappedf(mid_world.y, 0.25))
	var gt_q: float = snappedf(gt_cur, 0.30)

	# Build 404 / Build 424: Quantize nebula & backdrop updates to ~3.3 Hz so both SubViewports stay UPDATE_DISABLED on most frames.
	if has_gpu_neb and g.vector_vfx.backdrop_vp != null:
		g.vector_vfx.sync_nebula_backdrop(Vector2(g_size.x, map_h), _spec, mw_q, gt_q, bi_mult)
		var c_sz := Vector2(clampi(roundi(g_size.x), 480, 1920), clampi(roundi(map_h), 270, 1080))
		var bd_sig: String = "%s|%d|%.2f,%.2f|%.2f|%.2f" % [_context_key, _bake_gen, mw_q.x, mw_q.y, bi_mult, gt_q]
		g.vector_vfx.sync_battlespace_backdrop(Vector2(g_size.x, map_h), bd_sig, func(c: CanvasItem) -> void:
			_draw_backdrop_layers(c, c_sz, c_sz.y, mw_q, bi_mult, gt_q, false)
		)
		return

	if has_gpu_neb:
		g.vector_vfx.sync_nebula_backdrop(Vector2(g_size.x, map_h), _spec, mw_q, gt_q, bi_mult)
	_draw_backdrop_layers(g, g_size, map_h, mid_world, bi_mult, gt_cur, not has_gpu_neb)


func _draw_backdrop_layers(canvas: CanvasItem, g_size: Vector2, map_h: float, mid_world: Vector2, bi_mult: float, gt_d: float, draw_fallback_neb: bool) -> void:
	var vista_mod := Color(1.0, 1.0, 1.0, clampf(0.65 + 0.35 * bi_mult, 0.55, 1.18))
	if draw_fallback_neb:
		var void_col: Color = _spec.get("void_color", Color(0.024, 0.055, 0.082, 1.0)) as Color
		canvas.draw_rect(Rect2(0.0, 0.0, g_size.x, map_h), void_col, true)
		if _nebula_tex != null:
			var neb_mod := Color(1.0, 1.0, 1.0, clampf(bi_mult, 0.45, 1.38))
			var neb_ox: float = clampf(-mid_world.x * 0.03, -g_size.x * 0.06, g_size.x * 0.06)
			var neb_oy: float = clampf(-mid_world.y * 0.03, -map_h * 0.06, map_h * 0.06)
			var neb_rect := Rect2(-g_size.x * 0.07 + neb_ox, -map_h * 0.07 + neb_oy, g_size.x * 1.14, map_h * 1.14)
			canvas.draw_texture_rect(_nebula_tex, neb_rect, false, neb_mod)

	# 3. Far spectral star dust layer (slow parallax)
	_draw_tiled_layer(canvas, _star_far_tex, g_size.x, map_h, mid_world * 0.14)

	# 4. Distant sun / binary companion corona glow (+ subtle binary accretion bridge)
	var min_dim: float = minf(g_size.x, map_h)
	if _sun_tex != null:
		var sun_anchor: Vector2 = _spec.get("sun_anchor", Vector2(0.86, 0.14)) as Vector2
		var sun_size_f: float = float(_spec.get("sun_size_frac", 0.42))
		var sun_diam: float = min_dim * sun_size_f
		var sun_pos := Vector2(g_size.x * sun_anchor.x, map_h * sun_anchor.y) + Vector2(
			clampf(-mid_world.x * 0.022, -g_size.x * 0.08, g_size.x * 0.08),
			clampf(-mid_world.y * 0.022, -map_h * 0.08, map_h * 0.08)
		)
		canvas.draw_texture_rect(_sun_tex, Rect2(sun_pos - Vector2(sun_diam * 0.5, sun_diam * 0.5), Vector2(sun_diam, sun_diam)), false, vista_mod)
		if _sun2_tex != null:
			var s2_off: Vector2 = _spec.get("sun2_offset", Vector2(-0.07, 0.05)) as Vector2
			var s2_diam: float = sun_diam * 0.56
			var s2_pos: Vector2 = sun_pos + Vector2(g_size.x * s2_off.x, map_h * s2_off.y)
			var bridge_col: Color = (_spec.get("sun_color", Color(1.0, 0.88, 0.72)) as Color).lerp(_spec.get("sun2_color", Color(0.74, 0.88, 1.0)) as Color, 0.5)
			canvas.draw_line(sun_pos, s2_pos, Color(bridge_col.r, bridge_col.g, bridge_col.b, clampf(0.11 * bi_mult, 0.04, 0.18)), maxf(2.0, min_dim * 0.012), true)
			canvas.draw_texture_rect(_sun2_tex, Rect2(s2_pos - Vector2(s2_diam * 0.5, s2_diam * 0.5), Vector2(s2_diam, s2_diam)), false, vista_mod)

	# 5. Mid spectral star layer
	_draw_tiled_layer(canvas, _star_mid_tex, g_size.x, map_h, mid_world * 0.34)

	# 5b. Honorverse Wormhole Junction grav-lensing shimmer vista (when near a wormhole terminus)
	if _vista_wh_tex != null:
		var wh_anchor: Vector2 = _spec.get("wh_anchor", Vector2(0.74, 0.30)) as Vector2
		var wh_diam: float = min_dim * 0.62
		var wh_center := Vector2(g_size.x * wh_anchor.x, map_h * wh_anchor.y) + Vector2(
			clampf(-mid_world.x * 0.038, -g_size.x * 0.10, g_size.x * 0.10),
			clampf(-mid_world.y * 0.038, -map_h * 0.10, map_h * 0.10)
		)
		canvas.draw_texture_rect(_vista_wh_tex, Rect2(wh_center - Vector2(wh_diam * 0.5, wh_diam * 0.5), Vector2(wh_diam, wh_diam)), false, vista_mod)

	# 6. Scale-appropriate celestial backdrop (ring horizon vista OR orbital planet limb / mid-system planet)
	if _vista_ring_tex != null:
		var rh_ox: float = clampf(-mid_world.x * 0.032, -g_size.x * 0.07, g_size.x * 0.07)
		var rh_oy: float = clampf(-mid_world.y * 0.028, -map_h * 0.06, map_h * 0.06)
		var rh_rect := Rect2(-g_size.x * 0.06 + rh_ox, -map_h * 0.05 + rh_oy, g_size.x * 1.12, map_h * 1.10)
		canvas.draw_texture_rect(_vista_ring_tex, rh_rect, false, vista_mod)

	if _planet_tex != null:
		var p_anchor: Vector2 = _spec.get("planet_anchor", Vector2(0.18, 0.85)) as Vector2
		var p_diam_frac: float = float(_spec.get("planet_diam_frac", 0.36))
		var p_parallax: float = float(_spec.get("planet_parallax", 0.05))
		var p_diam: float = min_dim * p_diam_frac
		var max_shift_x: float = g_size.x * (0.10 if str(_spec.get("scale_tier", "deep_space")) == "close_orbit" else 0.18)
		var max_shift_y: float = map_h * (0.10 if str(_spec.get("scale_tier", "deep_space")) == "close_orbit" else 0.18)
		var p_center := Vector2(g_size.x * p_anchor.x, map_h * p_anchor.y) + Vector2(
			clampf(-mid_world.x * p_parallax, -max_shift_x, max_shift_x),
			clampf(-mid_world.y * p_parallax, -max_shift_y, max_shift_y)
		)
		var p_rect := Rect2(p_center - Vector2(p_diam * 0.5, p_diam * 0.5), Vector2(p_diam, p_diam))
		canvas.draw_texture_rect(_planet_tex, p_rect, false, vista_mod)

	if _moon_tex != null:
		var m_anchor: Vector2 = _spec.get("moon_anchor", Vector2(0.32, 0.24)) as Vector2
		var m_diam: float = min_dim * float(_spec.get("moon_diam_frac", 0.085))
		var m_parallax: float = float(_spec.get("planet_parallax", 0.05)) * 1.45
		var m_center := Vector2(g_size.x * m_anchor.x, map_h * m_anchor.y) + Vector2(
			clampf(-mid_world.x * m_parallax, -g_size.x * 0.20, g_size.x * 0.20),
			clampf(-mid_world.y * m_parallax, -map_h * 0.20, map_h * 0.20)
		)
		canvas.draw_texture_rect(_moon_tex, Rect2(m_center - Vector2(m_diam * 0.5, m_diam * 0.5), Vector2(m_diam, m_diam)), false, vista_mod)
	if _moon2_tex != null:
		var m2_anchor: Vector2 = _spec.get("moon2_anchor", Vector2(0.68, 0.72)) as Vector2
		var m2_diam: float = min_dim * float(_spec.get("moon2_diam_frac", 0.048))
		var m2_parallax: float = float(_spec.get("planet_parallax", 0.05)) * 1.65
		var m2_center := Vector2(g_size.x * m2_anchor.x, map_h * m2_anchor.y) + Vector2(
			clampf(-mid_world.x * m2_parallax, -g_size.x * 0.22, g_size.x * 0.22),
			clampf(-mid_world.y * m2_parallax, -map_h * 0.22, map_h * 0.22)
		)
		canvas.draw_texture_rect(_moon2_tex, Rect2(m2_center - Vector2(m2_diam * 0.5, m2_diam * 0.5), Vector2(m2_diam, m2_diam)), false, vista_mod)

	# 6b. Subtle distant orbital traffic corridor & station beacons in close-orbit inhabited systems
	if not _ambient_traffic.is_empty():
		_draw_ambient_traffic(canvas, g_size, map_h, mid_world, bi_mult, gt_d)

	# 7. Subtle background parallax asteroid belt depth (suppressing blurry near-layer wash)
	if _asteroid_far_tex != null:
		_draw_tiled_layer(canvas, _asteroid_far_tex, g_size.x, map_h, mid_world * 0.12, Color(1.0, 1.0, 1.0, clampf(0.45 * bi_mult, 0.22, 0.62)))
	if _asteroid_tex != null:
		_draw_tiled_layer(canvas, _asteroid_tex, g_size.x, map_h, mid_world * 0.24, Color(1.0, 1.0, 1.0, clampf(0.38 * bi_mult, 0.18, 0.55)))

	# 8. Near hero star layer (crisp foreground parallax stars with subtle diffraction)
	_draw_tiled_layer(canvas, _star_near_tex, g_size.x, map_h, mid_world * 0.64)

	# 9. Build 399 (Packet 06): Subtle foreground drifting parallax space dust motes (1.15x-1.35x parallax)
	if not _dust_motes.is_empty():
		var dust_a_scale: float = clampf(bi_mult, 0.45, 1.25)
		for mote_v in _dust_motes:
			var mote: Dictionary = mote_v as Dictionary
			var dep: float = float(mote["depth"])
			var dv: Vector2 = mote["drift"] as Vector2
			var mx: float = fposmod(float(mote["x"]) * g_size.x - mid_world.x * dep * 0.85 + dv.x * gt_d, g_size.x)
			var my: float = fposmod(float(mote["y"]) * map_h - mid_world.y * dep * 0.85 + dv.y * gt_d, map_h)
			var mc: Color = Color(0.95, 0.88, 0.74) if bool(mote["warm"]) else Color(0.68, 0.86, 1.0)
			canvas.draw_circle(Vector2(mx, my), float(mote["r"]), Color(mc.r, mc.g, mc.b, float(mote["alpha"]) * dust_a_scale))


func _compute_context_key(g: Control) -> String:
	var enc_v: Variant = g.get("active_strategic_encounter")
	if enc_v is Dictionary and not (enc_v as Dictionary).is_empty():
		var enc: Dictionary = enc_v as Dictionary
		var bpos_key: String = ""
		var st_k: Variant = g.get("strategic_state")
		if st_k != null:
			var flts_k: Variant = st_k.get("fleets")
			if flts_k is Dictionary:
				var pf_id_k: String = str(enc.get("player_fleet_id", ""))
				if (flts_k as Dictionary).has(pf_id_k):
					var pfk: Dictionary = (flts_k as Dictionary)[pf_id_k]
					var pk_pos := Vector2(pfk.get("sys_pos", Vector2.ZERO))
					bpos_key = "%d,%d" % [roundi(pk_pos.x * 0.1), roundi(pk_pos.y * 0.1)]
		return "4x|%s|%s|%s|%s" % [
			str(enc.get("system_id", "")),
			str(enc.get("encounter_kind", "")),
			str(enc.get("hostile_faction", "")),
			bpos_key,
		]
	var sc_v: Variant = g.get("selected_scenario")
	if sc_v is Dictionary and not (sc_v as Dictionary).is_empty():
		var sc: Dictionary = sc_v as Dictionary
		return "sc|%s|%s" % [str(sc.get("id", "")), str(sc.get("name", ""))]
	var dep_v: Variant = g.get("deploy")
	var dep_d: Dictionary = dep_v as Dictionary if dep_v is Dictionary else {}
	var dep_range: int = int(round(float(dep_d.get("range", 200.0))))
	var dep_fr: Array = dep_d.get("friendly", []) if dep_d.get("friendly", []) is Array else []
	var dep_hs: Array = dep_d.get("hostile", []) if dep_d.get("hostile", []) is Array else []
	var first_path: String = str(dep_fr[0]) if not dep_fr.is_empty() else ""
	if first_path == "":
		var fr_v: Variant = g.get("friendlies")
		if fr_v is Array and not (fr_v as Array).is_empty():
			var f0: Variant = (fr_v as Array)[0]
			if f0 is Dictionary:
				first_path = str((f0 as Dictionary).get("name", ""))
	return "skirmish|%d|%dv%d|%s" % [dep_range, dep_fr.size(), dep_hs.size(), first_path]


func _apply_cached_bundle(bundle: Dictionary) -> void:
	_nebula_tex = bundle.get("nebula", null) as ImageTexture
	_sun_tex = bundle.get("sun", null) as ImageTexture
	_sun2_tex = bundle.get("sun2", null) as ImageTexture
	_vista_ring_tex = bundle.get("vista_ring", null) as ImageTexture
	_planet_tex = bundle.get("planet", null) as ImageTexture
	_vista_wh_tex = bundle.get("vista_wh", null) as ImageTexture
	_moon_tex = bundle.get("moon", null) as ImageTexture
	_moon2_tex = bundle.get("moon2", null) as ImageTexture
	_asteroid_far_tex = bundle.get("asteroid_far", null) as ImageTexture
	_asteroid_tex = bundle.get("asteroid", null) as ImageTexture
	_asteroid_near_tex = bundle.get("asteroid_near", null) as ImageTexture


func _store_cached_bundle(key: String, bundle: Dictionary) -> void:
	_context_cache[key] = bundle
	_context_cache_order.erase(key)
	_context_cache_order.append(key)
	while _context_cache_order.size() > MAX_CACHED_CONTEXTS:
		var oldest_key: String = _context_cache_order[0]
		_context_cache_order.remove_at(0)
		_context_cache.erase(oldest_key)


func _poll_pending_bake(g: Control) -> void:
	if _bake_task_id < 0:
		return
	if not WorkerThreadPool.is_task_completed(_bake_task_id):
		return
	WorkerThreadPool.wait_for_task_completion(_bake_task_id)
	_bake_task_id = -1
	var done_key: String = _bake_key
	var imgs: Dictionary = _bake_result
	_bake_result = {}
	if done_key != _context_key:
		return
	var bundle := {
		"nebula": ImageTexture.create_from_image(imgs["nebula"] as Image) if imgs.get("nebula", null) is Image else null,
		"sun": _sun_tex,
		"sun2": _sun2_tex,
		"vista_ring": ImageTexture.create_from_image(imgs["vista_ring"] as Image) if imgs.get("vista_ring", null) is Image else null,
		"planet": ImageTexture.create_from_image(imgs["planet"] as Image) if imgs.get("planet", null) is Image else null,
		"vista_wh": ImageTexture.create_from_image(imgs["vista_wh"] as Image) if imgs.get("vista_wh", null) is Image else null,
		"moon": ImageTexture.create_from_image(imgs["moon"] as Image) if imgs.get("moon", null) is Image else null,
		"moon2": ImageTexture.create_from_image(imgs["moon2"] as Image) if imgs.get("moon2", null) is Image else null,
		"asteroid_far": ImageTexture.create_from_image(imgs["asteroid_far"] as Image) if imgs.get("asteroid_far", null) is Image else null,
		"asteroid": ImageTexture.create_from_image(imgs["asteroid"] as Image) if imgs.get("asteroid", null) is Image else null,
		"asteroid_near": ImageTexture.create_from_image(imgs["asteroid_near"] as Image) if imgs.get("asteroid_near", null) is Image else null,
	}
	_apply_cached_bundle(bundle)
	_store_cached_bundle(done_key, bundle)
	_bake_gen += 1
	if is_instance_valid(g):
		g.queue_redraw()


func _rebuild_for_context(g: Control) -> void:
	_bake_gen += 1
	_spec = _classify_context(g)
	var seed_val: int = int(_spec.get("seed", 1905))

	if _star_far_tex == null or _star_mid_tex == null or _star_near_tex == null:
		_build_star_layers(1905042)

	_ambient_traffic.clear()
	if str(_spec.get("scale_tier", "deep_space")) == "close_orbit" and bool(_spec.get("inhabited", false)):
		_build_ambient_traffic(seed_val + 1237)
	_build_dust_motes(seed_val + 4099)

	if _context_cache.has(_context_key):
		_apply_cached_bundle(_context_cache[_context_key] as Dictionary)
		return

	# Fast synchronous layers (sun corona is small) so frame 1 is never blank.
	_sun_tex = _paint_sun_corona(_spec.get("sun_color", Color(1.0, 0.90, 0.72)) as Color, float(_spec.get("sun_intensity", 0.65)))
	if bool(_spec.get("is_binary", false)):
		_sun2_tex = _paint_sun_corona(_spec.get("sun2_color", Color(0.74, 0.88, 1.0)) as Color, float(_spec.get("sun_intensity", 0.65)) * 0.75)
	else:
		_sun2_tex = null
	_nebula_tex = null
	_vista_ring_tex = null
	_planet_tex = null
	_vista_wh_tex = null
	_moon_tex = null
	_moon2_tex = null
	_asteroid_far_tex = null
	_asteroid_tex = null
	_asteroid_near_tex = null

	# Finish any superseded background task before starting a new one.
	if _bake_task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_bake_task_id)
		_bake_task_id = -1

	var spec_copy: Dictionary = _spec.duplicate(true)
	var target_key: String = _context_key
	if _shutdown_requested:
		return
	var out_imgs: Dictionary = {}
	_bake_key = target_key
	_bake_result = out_imgs
	_bake_task_id = WorkerThreadPool.add_task(func() -> void:
		if _shutdown_requested:
			return
		# Build 399: Full-res GPU shader replaces the legacy 480x270 CPU nebula bake for instant frame-1 crispness.
		if _shutdown_requested:
			return
		var vista_mode: String = str(spec_copy.get("vista_mode", "standard"))
		var has_planet: bool = bool(spec_copy.get("has_planet", false))
		if vista_mode == "ring_horizon":
			out_imgs["vista_ring"] = _paint_ring_horizon_vista_img(seed_val + 419, spec_copy)
		elif has_planet:
			var scale_tier: String = str(spec_copy.get("scale_tier", "mid_system"))
			var tex_sz: int = 640 if scale_tier == "close_orbit" else 420
			out_imgs["planet"] = _paint_planet_img(seed_val + 77, tex_sz, spec_copy)
		if _shutdown_requested:
			return
		if vista_mode == "wormhole_junction" or bool(spec_copy.get("has_wormhole", false)):
			out_imgs["vista_wh"] = _paint_wormhole_vista_img(seed_val + 617, spec_copy)
		if bool(spec_copy.get("has_moon", false)):
			out_imgs["moon"] = _paint_moon_img(seed_val + 313, 144, spec_copy.get("light_dir", Vector2(0.75, -0.55)) as Vector2)
		if bool(spec_copy.get("has_moon2", false)):
			out_imgs["moon2"] = _paint_moon_img(seed_val + 521, 96, spec_copy.get("light_dir", Vector2(0.75, -0.55)) as Vector2)
		if _shutdown_requested:
			return
		if bool(spec_copy.get("has_asteroids", false)):
			var l2: Vector2 = spec_copy.get("light_dir", Vector2(0.75, -0.55)) as Vector2
			var dens: float = float(spec_copy.get("asteroid_density", 1.0))
			out_imgs["asteroid_far"] = _paint_asteroid_belt_layer_img(seed_val + 881, l2, dens * 1.15, 0)
			out_imgs["asteroid"] = _paint_asteroid_belt_layer_img(seed_val + 911, l2, dens, 1)
			out_imgs["asteroid_near"] = _paint_asteroid_belt_layer_img(seed_val + 947, l2, dens * 0.72, 2)
	)


func _build_dust_motes(seed_val: int) -> void:
	_dust_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for _i in range(75):
		_dust_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"depth": rng.randf_range(1.15, 1.35),
			"r": rng.randf_range(0.95, 2.25),
			"alpha": rng.randf_range(0.06, 0.16),
			"drift": Vector2(rng.randf_range(-2.6, 2.6), rng.randf_range(-1.8, 1.8)),
			"warm": rng.randf() < 0.38,
		})


func _build_ambient_traffic(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	# Build 330: Distinct tiny civilian spaceships (freighter, liner, shuttle) + orbital beacons
	for _i in range(10):
		var lane_y: float = rng.randf_range(0.14, 0.86)
		var dir_x: float = 1.0 if rng.randf() < 0.5 else -1.0
		_ambient_traffic.append({
			"kind": "ship",
			"x0": rng.randf_range(0.0, 1.0),
			"y0": lane_y,
			"vx": dir_x * rng.randf_range(0.0025, 0.0065),
			"vy": rng.randf_range(-0.0008, 0.0008),
			"phase": rng.randf_range(0.0, 100.0),
			"warm": rng.randf() < 0.45,
			"hull_style": rng.randi_range(0, 2),
			"scale": rng.randf_range(0.85, 1.30),
		})
	for _b in range(4):
		_ambient_traffic.append({
			"kind": "beacon",
			"x0": rng.randf_range(0.12, 0.88),
			"y0": rng.randf_range(0.16, 0.84),
			"phase": rng.randf_range(0.0, TAU),
			"period": rng.randf_range(2.6, 4.4),
		})


func _draw_ambient_traffic(canvas: CanvasItem, g_size: Vector2, map_h: float, mid_world: Vector2, bi_mult: float, t_s: float) -> void:
	var alpha_cap: float = clampf(0.28 * bi_mult, 0.12, 0.36)
	var par_x: float = clampf(-mid_world.x * 0.04, -g_size.x * 0.08, g_size.x * 0.08)
	var par_y: float = clampf(-mid_world.y * 0.04, -map_h * 0.08, map_h * 0.08)
	for item_v in _ambient_traffic:
		var item: Dictionary = item_v as Dictionary
		if str(item["kind"]) == "ship":
			var sx: float = fposmod(float(item["x0"]) + float(item["vx"]) * (t_s + float(item["phase"])), 1.0) * g_size.x + par_x
			var sy: float = fposmod(float(item["y0"]) + float(item["vy"]) * (t_s + float(item["phase"])), 1.0) * map_h + par_y
			var p := Vector2(sx, sy)
			var vel_v := Vector2(float(item["vx"]), float(item["vy"]))
			var fwd: Vector2 = vel_v.normalized() if vel_v.length_squared() > 0.0000001 else Vector2.RIGHT
			var perp := Vector2(-fwd.y, fwd.x)
			var sc: float = float(item.get("scale", 1.0))
			var h_style: int = int(item.get("hull_style", 0))
			var glow_col := Color(0.96, 0.78, 0.48, alpha_cap) if bool(item["warm"]) else Color(0.54, 0.86, 1.0, alpha_cap)
			var body_col := Color(0.20, 0.27, 0.34, alpha_cap * 0.95)
			var rim_col := Color(glow_col.r, glow_col.g, glow_col.b, alpha_cap * 0.82)
			var hl: float = 6.2 * sc
			var pts: PackedVector2Array
			if h_style == 0:
				# Bulk cargo freighter with twin side cargo pods
				pts = PackedVector2Array([
					p + fwd * (hl * 1.10),
					p + fwd * (hl * 0.55) + perp * (1.8 * sc),
					p + fwd * (hl * 0.40) + perp * (3.2 * sc),
					p - fwd * (hl * 0.55) + perp * (3.2 * sc),
					p - fwd * (hl * 0.85) + perp * (2.0 * sc),
					p - fwd * (hl * 0.85) - perp * (2.0 * sc),
					p - fwd * (hl * 0.55) - perp * (3.2 * sc),
					p + fwd * (hl * 0.40) - perp * (3.2 * sc),
					p + fwd * (hl * 0.55) - perp * (1.8 * sc),
				])
			elif h_style == 1:
				# Sleek passenger liner with swept rear fins
				pts = PackedVector2Array([
					p + fwd * (hl * 1.35),
					p + fwd * (hl * 0.45) + perp * (1.6 * sc),
					p - fwd * (hl * 0.45) + perp * (2.0 * sc),
					p - fwd * (hl * 0.95) + perp * (3.6 * sc),
					p - fwd * (hl * 0.80) + perp * (1.2 * sc),
					p - fwd * (hl * 0.80) - perp * (1.2 * sc),
					p - fwd * (hl * 0.95) - perp * (3.6 * sc),
					p - fwd * (hl * 0.45) - perp * (2.0 * sc),
					p + fwd * (hl * 0.45) - perp * (1.6 * sc),
				])
			else:
				# Orbital shuttle / tug with blunt bow and wide stern drive block
				pts = PackedVector2Array([
					p + fwd * (hl * 0.90) + perp * (1.1 * sc),
					p + fwd * (hl * 0.15) + perp * (2.2 * sc),
					p - fwd * (hl * 0.70) + perp * (3.0 * sc),
					p - fwd * (hl * 0.70) - perp * (3.0 * sc),
					p + fwd * (hl * 0.15) - perp * (2.2 * sc),
					p + fwd * (hl * 0.90) - perp * (1.1 * sc),
				])
			# Soft ion engine plume trail behind stern
			var stern_p: Vector2 = p - fwd * (hl * 0.78)
			canvas.draw_line(stern_p, stern_p - fwd * (8.5 * sc), Color(glow_col.r, glow_col.g, glow_col.b, alpha_cap * 0.55), maxf(1.2, 1.8 * sc), true)
			canvas.draw_colored_polygon(pts, body_col)
			var loop_pts: PackedVector2Array = pts.duplicate()
			loop_pts.append(pts[0])
			canvas.draw_polyline(loop_pts, rim_col, 1.0, true)
			# Tiny bow nav/cockpit glint and stern thruster core
			canvas.draw_circle(p + fwd * (hl * 0.65), maxf(0.9, 1.1 * sc), Color(0.92, 0.97, 1.0, alpha_cap * 0.90))
			canvas.draw_circle(stern_p, maxf(1.1, 1.3 * sc), Color(glow_col.r, glow_col.g, glow_col.b, alpha_cap * 0.95))
		else:
			var bx: float = float(item["x0"]) * g_size.x + par_x
			var by: float = float(item["y0"]) * map_h + par_y
			var pulse: float = pow(0.5 + 0.5 * sin(t_s * (TAU / float(item["period"])) + float(item["phase"])), 4.0)
			if pulse > 0.12:
				var ba: float = alpha_cap * pulse * 0.75
				canvas.draw_circle(Vector2(bx, by), 2.8, Color(0.45, 0.85, 1.0, ba * 0.45))
				canvas.draw_circle(Vector2(bx, by), 1.2, Color(0.85, 0.96, 1.0, ba))


func _classify_context(g: Control) -> Dictionary:
	var scale_tier: String = "deep_space"
	var has_nebula: bool = false
	var has_asteroids: bool = false
	var has_wormhole: bool = false
	var inhabited: bool = false
	var star_type: String = "G"
	var sys_owner: String = ""
	var seed_str: String = _context_key
	var forced_style: String = ""
	var local_override: Dictionary = {}

	var enc_v: Variant = g.get("active_strategic_encounter")
	var enc: Dictionary = enc_v as Dictionary if enc_v is Dictionary else {}
	var sc_v: Variant = g.get("selected_scenario")
	var sc: Dictionary = sc_v as Dictionary if sc_v is Dictionary else {}

	if not enc.is_empty():
		var sys_id: String = str(enc.get("system_id", ""))
		var ekind: String = str(enc.get("encounter_kind", "fleet")).to_lower()
		seed_str = "4x:" + sys_id + ":" + ekind
		var st_v: Variant = g.get("strategic_state")
		var sys: Dictionary = {}
		if st_v != null:
			var systems_v: Variant = st_v.get("systems")
			if systems_v is Dictionary and (systems_v as Dictionary).has(sys_id):
				var raw_sys: Variant = (systems_v as Dictionary)[sys_id]
				if raw_sys is Dictionary:
					sys = raw_sys as Dictionary
		star_type = str(sys.get("star_type", sys.get("type", "G"))).to_upper()
		sys_owner = str(sys.get("owner", "")).to_lower()
		var haz_str: String = str(sys.get("hazard", sys.get("hazards", ""))).to_lower()
		if haz_str.find("nebula") >= 0 or haz_str.find("dust") >= 0:
			has_nebula = true
		if haz_str.find("asteroid") >= 0 or haz_str.find("belt") >= 0 or haz_str.find("debris") >= 0:
			has_asteroids = true
		var has_yard: bool = bool(sys.get("has_shipyard", false)) or int(sys.get("shipyard_tier", 0)) > 0
		var is_cap: bool = bool(sys.get("is_capital", false))
		var pop: int = int(sys.get("population", sys.get("economy", 0)))
		inhabited = has_yard or is_cap or pop >= 3
		if ekind in ["siege", "orbital_siege", "station", "pirate_base"] or is_cap or has_yard:
			scale_tier = "close_orbit"
		else:
			scale_tier = "mid_system"
		var terrain_sys: String = str(sys.get("terrain", "open")).to_lower()
		if terrain_sys.find("nebula") >= 0 or terrain_sys.find("dust") >= 0:
			has_nebula = true
		if terrain_sys.find("asteroid") >= 0 or terrain_sys.find("belt") >= 0 or terrain_sys.find("debris") >= 0:
			has_asteroids = true
		if st_v != null and sys_id != "":
			var orr: Dictionary = SystemOrreryDataType.build_system_orrery(st_v, sys_id)
			if not orr.is_empty():
				local_override = _resolve_4x_local_area(st_v, enc, orr)
				if local_override.has("scale_tier"):
					scale_tier = str(local_override["scale_tier"])
				if bool(local_override.get("has_asteroids", false)):
					has_asteroids = true
				if bool(local_override.get("has_nebula", false)):
					has_nebula = true
				if bool(local_override.get("has_wormhole", false)):
					has_wormhole = true
				if local_override.has("inhabited"):
					inhabited = bool(local_override["inhabited"])
				if str(local_override.get("planet_style", "")) != "":
					forced_style = str(local_override["planet_style"])
	elif not sc.is_empty():
		var sc_id: String = str(sc.get("id", "")).to_lower()
		var sc_name: String = str(sc.get("name", "")).to_lower()
		var sc_desc: String = str(sc.get("description", "")).to_lower()
		var blob: String = sc_id + " " + sc_name + " " + sc_desc
		seed_str = "sc:" + sc_id + ":" + sc_name
		var has_station_t: bool = false
		var has_jump_t: bool = false
		var terrain_v: Variant = sc.get("terrain", [])
		if terrain_v is Array:
			for t_raw in (terrain_v as Array):
				if t_raw is Dictionary:
					var kind_s: String = str((t_raw as Dictionary).get("kind", "")).to_lower()
					if kind_s == "station":
						has_station_t = true
					elif kind_s == "jump_point":
						has_jump_t = true
					elif kind_s == "nebula":
						has_nebula = true
					elif kind_s == "asteroid" or kind_s == "asteroids":
						has_asteroids = true
		if blob.find("nebula") >= 0 or blob.find("dust") >= 0:
			has_nebula = true
		if blob.find("asteroid") >= 0 or blob.find("belt") >= 0 or blob.find("debris") >= 0 or blob.find("silesia") >= 0:
			has_asteroids = true
		if has_jump_t or blob.find("wormhole") >= 0 or blob.find("junction") >= 0 or blob.find("terminus") >= 0:
			has_wormhole = true
		if blob.find("basilisk") >= 0:
			scale_tier = "close_orbit"
			inhabited = true
			forced_style = "terran_manticore"
		elif has_station_t or blob.find("station") >= 0 or blob.find("orbit") >= 0 or blob.find("planet") >= 0 or blob.find("meridian") >= 0 or blob.find("homeworld") >= 0:
			scale_tier = "close_orbit"
			inhabited = true
		elif has_jump_t or blob.find("jump") >= 0 or blob.find("wormhole") >= 0 or blob.find("junction") >= 0 or blob.find("convoy") >= 0 or blob.find("escort") >= 0 or blob.find("gravitic") >= 0 or blob.find("minotaur") >= 0 or blob.find("lifeboat") >= 0 or blob.find("wayfarer") >= 0:
			scale_tier = "mid_system"
		else:
			scale_tier = "deep_space"
	else:
		var dep_v: Variant = g.get("deploy")
		var dep_range: float = float((dep_v as Dictionary).get("range", 200.0)) if dep_v is Dictionary else 200.0
		if dep_range <= 120.0:
			scale_tier = "mid_system"
		else:
			scale_tier = "deep_space"

	var seed_val: int = absi(seed_str.hash())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Pick sun color & optional binary companion
	var sun_col: Color = Color(1.0, 0.92, 0.76)
	var sun2_col: Color = Color(0.76, 0.88, 1.0)
	if star_type.begins_with("B") or star_type.begins_with("A"):
		sun_col = Color(0.76, 0.88, 1.0)
	elif star_type.begins_with("K"):
		sun_col = Color(1.0, 0.78, 0.54)
	elif star_type.begins_with("M"):
		sun_col = Color(1.0, 0.56, 0.42)
	else:
		var sun_choices: Array[Color] = [
			Color(1.0, 0.92, 0.76),
			Color(0.80, 0.90, 1.0),
			Color(1.0, 0.82, 0.60),
			Color(1.0, 0.72, 0.52),
		]
		sun_col = sun_choices[rng.randi_range(0, sun_choices.size() - 1)]
	var is_binary: bool = rng.randf() < 0.24
	if local_override.has("sun_color"):
		sun_col = local_override["sun_color"] as Color
	if local_override.has("is_binary"):
		is_binary = bool(local_override["is_binary"])
	if is_binary:
		if local_override.has("sun2_color"):
			sun2_col = local_override["sun2_color"] as Color
		else:
			sun2_col = Color(1.0, 0.76, 0.50) if sun_col.b > 0.85 else Color(0.74, 0.88, 1.0)

	# Complementary corner placement for planet vs. sun so lighting matches
	var corner_idx: int = rng.randi_range(0, 3)
	var planet_anchor := Vector2(0.14, 0.88)
	var sun_anchor := Vector2(0.88, 0.14)
	var moon_anchor := Vector2(0.38, 0.24)
	match corner_idx:
		0:
			planet_anchor = Vector2(0.08, 0.96) if scale_tier == "close_orbit" else Vector2(0.20, 0.78)
			sun_anchor = Vector2(0.88, 0.12)
			moon_anchor = Vector2(0.42, 0.24)
		1:
			planet_anchor = Vector2(0.92, 0.96) if scale_tier == "close_orbit" else Vector2(0.80, 0.76)
			sun_anchor = Vector2(0.12, 0.14)
			moon_anchor = Vector2(0.60, 0.22)
		2:
			planet_anchor = Vector2(0.06, 0.06) if scale_tier == "close_orbit" else Vector2(0.18, 0.22)
			sun_anchor = Vector2(0.88, 0.84)
			moon_anchor = Vector2(0.46, 0.74)
		_:
			planet_anchor = Vector2(0.94, 0.06) if scale_tier == "close_orbit" else Vector2(0.82, 0.24)
			sun_anchor = Vector2(0.12, 0.82)
			moon_anchor = Vector2(0.56, 0.74)

	var light_dir: Vector2 = (sun_anchor - planet_anchor).normalized()

	var has_planet: bool = true
	var planet_diam_frac: float = 0.36
	var planet_parallax: float = 0.05
	var has_rings: bool = false
	var has_moon: bool = false
	var planet_style: String = "terran_manticore"

	if scale_tier == "close_orbit":
		planet_diam_frac = rng.randf_range(1.42, 1.78)
		planet_parallax = 0.022
		has_rings = bool(local_override["has_rings"]) if local_override.has("has_rings") else (rng.randf() < 0.24)
		has_moon = bool(local_override["has_moon"]) if local_override.has("has_moon") else (rng.randf() < 0.55)
		if forced_style != "":
			planet_style = forced_style
			if not local_override.has("has_rings"):
				has_rings = false
		else:
			var orbit_styles: Array[String] = [
				"terran_manticore", "oceanic_archipelago", "desert_dune",
				"martian_rust", "cryo_europa", "toxic_venusian", "crimson_dusk", "jovian_amber", "neptunian_cobalt"
			]
			planet_style = orbit_styles[rng.randi_range(0, 3)] if inhabited else orbit_styles[rng.randi_range(0, orbit_styles.size() - 1)]
	elif scale_tier == "mid_system":
		planet_diam_frac = rng.randf_range(0.28, 0.44)
		planet_parallax = 0.048
		has_rings = bool(local_override["has_rings"]) if local_override.has("has_rings") else (rng.randf() < 0.62)
		has_moon = bool(local_override["has_moon"]) if local_override.has("has_moon") else (rng.randf() < 0.65)
		if forced_style != "":
			planet_style = forced_style
		else:
			var mid_styles: Array[String] = [
				"jovian_amber", "saturnian_gold", "neptunian_cobalt", "emerald_giant",
				"terran_manticore", "martian_rust", "volcanic_ember", "cryo_europa", "toxic_venusian", "crimson_dusk"
			]
			planet_style = mid_styles[rng.randi_range(0, mid_styles.size() - 1)]
			if planet_style == "saturnian_gold" or planet_style == "emerald_giant":
				has_rings = true
	else:
		has_planet = rng.randf() < (0.72 if not enc.is_empty() else 0.56)
		planet_diam_frac = rng.randf_range(0.10, 0.16)
		planet_parallax = 0.032
		has_rings = has_planet and (rng.randf() < 0.55)
		has_moon = false
		var deep_styles: Array[String] = [
			"neptunian_cobalt", "saturnian_gold", "jovian_amber",
			"emerald_giant", "volcanic_ember", "cryo_europa", "martian_rust", "toxic_venusian", "crimson_dusk"
		]
		planet_style = deep_styles[rng.randi_range(0, deep_styles.size() - 1)]

	# Select Honorverse vista mode:
	# - ring_horizon: above-the-ecliptic ringed gas/ice giant horizon with sweeping perspective ring plane
	# - wormhole_junction: grav-lensing shimmer near wormhole terminus / jump point
	# - standard: classic planet + deep-contrast painterly nebula
	var is_gas_style: bool = planet_style in ["saturnian_gold", "jovian_amber", "neptunian_cobalt", "emerald_giant"]
	var vista_mode: String = "standard"
	if has_wormhole:
		vista_mode = "wormhole_junction"
	elif has_planet and has_rings and is_gas_style and (scale_tier == "mid_system" or scale_tier == "close_orbit"):
		vista_mode = "ring_horizon"

	# 12 Homeworld-inspired rich cosmic color-field palettes (faction-weighted for 4X, strict CIC luminance cap)
	var neb_palettes: Array = [
		[Color(0.05, 0.18, 0.36), Color(0.18, 0.08, 0.30), Color(0.08, 0.22, 0.30)], # 0: Sapphire & Violet
		[Color(0.04, 0.22, 0.26), Color(0.28, 0.14, 0.05), Color(0.10, 0.18, 0.28)], # 1: Carina Teal & Burnished Gold
		[Color(0.18, 0.07, 0.28), Color(0.30, 0.08, 0.16), Color(0.08, 0.14, 0.30)], # 2: Haven Crimson & Indigo
		[Color(0.05, 0.22, 0.20), Color(0.08, 0.13, 0.32), Color(0.18, 0.24, 0.14)], # 3: Andermani Emerald & Cobalt
		[Color(0.26, 0.09, 0.06), Color(0.06, 0.15, 0.30), Color(0.26, 0.16, 0.07)], # 4: Kharak Ochre & Void Blue
		[Color(0.22, 0.12, 0.05), Color(0.12, 0.08, 0.24), Color(0.16, 0.18, 0.24)], # 5: Silesia Amber & Smoke
		[Color(0.04, 0.14, 0.28), Color(0.06, 0.22, 0.32), Color(0.09, 0.12, 0.24)], # 6: Manticore Deep Azure
		[Color(0.06, 0.09, 0.18), Color(0.12, 0.09, 0.18), Color(0.09, 0.13, 0.22)], # 7: Quiet Interstellar Void
		[Color(0.05, 0.16, 0.34), Color(0.24, 0.20, 0.08), Color(0.08, 0.20, 0.32)], # 8: Manticore Azure & Gold
		[Color(0.28, 0.10, 0.08), Color(0.24, 0.16, 0.06), Color(0.14, 0.08, 0.16)], # 9: Havenite Crimson-Amber
		[Color(0.06, 0.14, 0.32), Color(0.16, 0.20, 0.28), Color(0.10, 0.18, 0.30)], # 10: Solarian Sapphire-Silver
		[Color(0.20, 0.11, 0.08), Color(0.04, 0.20, 0.22), Color(0.12, 0.14, 0.18)], # 11: Frontier Burnt-Sienna & Teal
	]
	var pal_idx: int = rng.randi_range(0, neb_palettes.size() - 1)
	if not enc.is_empty() and rng.randf() < 0.72:
		if sys_owner == "manticore":
			pal_idx = 8 if rng.randf() < 0.55 else 6
		elif sys_owner == "haven":
			pal_idx = 9 if rng.randf() < 0.55 else 2
		elif sys_owner == "silesia":
			pal_idx = 5 if rng.randf() < 0.55 else 4
		elif sys_owner == "andermani":
			pal_idx = 3 if rng.randf() < 0.55 else 1
		elif sys_owner == "solarian":
			pal_idx = 10 if rng.randf() < 0.65 else 0
		elif sys_owner == "":
			pal_idx = 11 if rng.randf() < 0.60 else 7
	var pal: Array = neb_palettes[pal_idx] as Array
	var neb_strength: float = 0.62 if has_nebula else (0.48 if (scale_tier == "deep_space" and not enc.is_empty()) else (0.44 if scale_tier == "deep_space" else 0.32))
	var has_moon2: bool = bool(local_override.get("has_moon2", false)) and has_moon and scale_tier != "deep_space"
	var moon2_anchor := Vector2(1.0 - moon_anchor.x, clampf(moon_anchor.y + 0.42, 0.18, 0.84))

	var wh_anchor := Vector2(0.76, 0.28) if sun_anchor.x < 0.5 else Vector2(0.24, 0.28)

	return {
		"seed": seed_val,
		"scale_tier": scale_tier,
		"vista_mode": vista_mode,
		"has_wormhole": has_wormhole,
		"wh_anchor": wh_anchor,
		"void_color": Color(0.024, 0.055, 0.082, 1.0),
		"neb_col_a": pal[0] as Color,
		"neb_col_b": pal[1] as Color,
		"neb_col_band": pal[2] as Color,
		"neb_strength": neb_strength,
		"has_nebula": has_nebula,
		"has_cluster": rng.randf() < 0.45,
		"sun_anchor": sun_anchor,
		"sun_color": sun_col,
		"is_binary": is_binary,
		"sun2_color": sun2_col,
		"sun2_offset": Vector2(rng.randf_range(-0.08, 0.08), rng.randf_range(0.04, 0.09)),
		"sun_size_frac": 0.42 if scale_tier != "deep_space" else 0.34,
		"sun_intensity": 0.58 if scale_tier != "deep_space" else 0.42,
		"light_dir": light_dir,
		"has_planet": has_planet,
		"planet_anchor": planet_anchor,
		"planet_diam_frac": planet_diam_frac,
		"planet_parallax": planet_parallax,
		"planet_style": planet_style,
		"has_rings": has_rings,
		"ring_tilt": rng.randf_range(-0.42, 0.42),
		"inhabited": inhabited,
		"has_moon": has_moon,
		"moon_anchor": moon_anchor,
		"moon_diam_frac": rng.randf_range(0.062, 0.092) if scale_tier == "close_orbit" else rng.randf_range(0.045, 0.072),
		"has_moon2": has_moon2,
		"moon2_anchor": moon2_anchor,
		"moon2_diam_frac": rng.randf_range(0.036, 0.056),
		"has_asteroids": has_asteroids,
		"asteroid_density": 1.25 if has_asteroids else 0.0,
		"is_4x_deep": (scale_tier == "deep_space" and not enc.is_empty()),
	}


func _build_star_layers(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var spectral: Array[Color] = [
		Color(0.72, 0.85, 1.00),
		Color(0.84, 0.91, 1.00),
		Color(0.95, 0.97, 1.00),
		Color(1.00, 0.96, 0.88),
		Color(1.00, 0.89, 0.72),
		Color(1.00, 0.76, 0.56),
		Color(0.98, 0.64, 0.54),
	]

	var img_far := Image.create_empty(STAR_W, STAR_H, false, Image.FORMAT_RGBA8)
	var img_mid := Image.create_empty(STAR_W, STAR_H, false, Image.FORMAT_RGBA8)
	var img_near := Image.create_empty(STAR_W, STAR_H, false, Image.FORMAT_RGBA8)
	img_far.fill(Color(0.0, 0.0, 0.0, 0.0))
	img_mid.fill(Color(0.0, 0.0, 0.0, 0.0))
	img_near.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Far layer: 520 pinprick background stars + 2 subtle distant star clusters
	for _i in range(520):
		var sx: int = rng.randi_range(0, STAR_W - 1)
		var sy: int = rng.randi_range(0, STAR_H - 1)
		var base_c: Color = spectral[rng.randi_range(0, spectral.size() - 1)]
		var alpha: float = rng.randf_range(0.16, 0.50)
		_blend_pixel_wrap(img_far, sx, sy, Color(base_c.r, base_c.g, base_c.b, alpha))
		if rng.randf() < 0.16:
			_blend_pixel_wrap(img_far, sx + 1, sy, Color(base_c.r, base_c.g, base_c.b, alpha * 0.32))
			_blend_pixel_wrap(img_far, sx, sy + 1, Color(base_c.r, base_c.g, base_c.b, alpha * 0.32))

	for _cl in range(2):
		var cl_x: float = rng.randf_range(120.0, float(STAR_W - 120))
		var cl_y: float = rng.randf_range(100.0, float(STAR_H - 100))
		var cl_col: Color = spectral[rng.randi_range(0, 4)]
		for _st in range(42):
			var ang: float = rng.randf_range(0.0, TAU)
			var dist_c: float = pow(rng.randf(), 1.8) * 44.0
			var px_c: int = int(round(cl_x + cos(ang) * dist_c))
			var py_c: int = int(round(cl_y + sin(ang) * dist_c))
			var ca: float = clampf((1.0 - dist_c / 48.0) * rng.randf_range(0.28, 0.72), 0.12, 0.78)
			_blend_pixel_wrap(img_far, px_c, py_c, Color(cl_col.r, cl_col.g, cl_col.b, ca))

	# Mid layer: 175 crisp stars with soft anti-aliased halos
	for _j in range(175):
		var mx: int = rng.randi_range(0, STAR_W - 1)
		var my: int = rng.randi_range(0, STAR_H - 1)
		var mc: Color = spectral[rng.randi_range(0, spectral.size() - 1)]
		var ma: float = rng.randf_range(0.45, 0.86)
		_stamp_soft_star(img_mid, mx, my, mc, ma, rng.randf_range(1.2, 2.0), false)

	# Near layer: 54 bright stars + 12 hero stars with delicate diffraction spikes
	for k in range(54):
		var nx: int = rng.randi_range(0, STAR_W - 1)
		var ny: int = rng.randi_range(0, STAR_H - 1)
		var nc: Color = spectral[rng.randi_range(0, 5)]
		var is_hero: bool = k < 12
		var rad: float = rng.randf_range(2.5, 3.6) if is_hero else rng.randf_range(1.4, 2.2)
		var na: float = rng.randf_range(0.82, 1.0) if is_hero else rng.randf_range(0.60, 0.88)
		_stamp_soft_star(img_near, nx, ny, nc, na, rad, is_hero)

	_star_far_tex = ImageTexture.create_from_image(img_far)
	_star_mid_tex = ImageTexture.create_from_image(img_mid)
	_star_near_tex = ImageTexture.create_from_image(img_near)


func _stamp_soft_star(img: Image, cx: int, cy: int, col: Color, alpha: float, radius: float, with_spikes: bool) -> void:
	var r_int: int = int(ceil(radius * 1.8))
	for dy in range(-r_int, r_int + 1):
		for dx in range(-r_int, r_int + 1):
			var dist: float = sqrt(float(dx * dx + dy * dy))
			if dist > radius * 1.8:
				continue
			var core: float = exp(-dist * dist / maxf(0.25, radius * 0.55))
			var halo: float = 0.28 * exp(-dist / maxf(0.6, radius * 0.95))
			var v: float = clampf((core + halo) * alpha, 0.0, 1.0)
			if v > 0.02:
				var whiten: float = clampf(core * 0.75, 0.0, 1.0)
				var pc := Color(
					lerpf(col.r, 1.0, whiten),
					lerpf(col.g, 1.0, whiten),
					lerpf(col.b, 1.0, whiten),
					v
				)
				_blend_pixel_wrap(img, cx + dx, cy + dy, pc)
	if with_spikes:
		var spike_len: int = int(round(radius * 3.4))
		for s in range(1, spike_len + 1):
			var falloff: float = pow(1.0 - float(s) / float(spike_len + 1), 2.1) * alpha * 0.52
			if falloff <= 0.02:
				break
			var sc := Color(lerpf(col.r, 1.0, 0.45), lerpf(col.g, 1.0, 0.45), lerpf(col.b, 1.0, 0.45), falloff)
			_blend_pixel_wrap(img, cx + s, cy, sc)
			_blend_pixel_wrap(img, cx - s, cy, sc)
			_blend_pixel_wrap(img, cx, cy + s, sc)
			_blend_pixel_wrap(img, cx, cy - s, sc)


func _blend_pixel_wrap(img: Image, x: int, y: int, src: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var wx: int = posmod(x, w)
	var wy: int = posmod(y, h)
	var dst: Color = img.get_pixel(wx, wy)
	var out_a: float = clampf(dst.a + src.a * (1.0 - dst.a), 0.0, 1.0)
	if out_a <= 0.0001:
		return
	var r: float = clampf((src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a, 0.0, 1.0)
	var g_c: float = clampf((src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a, 0.0, 1.0)
	var b: float = clampf((src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a, 0.0, 1.0)
	img.set_pixel(wx, wy, Color(r, g_c, b, out_a))


func _paint_nebula_and_galaxy_img(seed_val: int, spec: Dictionary) -> Image:
	# Homeworld-inspired deep-contrast painterly color-field nebula with directional star-glow
	# rim lighting and dark dust lanes, strictly capped in luminance for CIC vector clarity.
	var n_main := FastNoiseLite.new()
	n_main.seed = seed_val
	n_main.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_main.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_main.fractal_octaves = 4
	n_main.frequency = 0.009

	var n_detail := FastNoiseLite.new()
	n_detail.seed = seed_val + 409
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_detail.fractal_octaves = 4
	n_detail.frequency = 0.020

	var n_ridge := FastNoiseLite.new()
	n_ridge.seed = seed_val + 733
	n_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_ridge.fractal_octaves = 3
	n_ridge.frequency = 0.015

	var img_n1: Image = n_main.get_image(NEBULA_W, NEBULA_H)
	var img_n2: Image = n_detail.get_image(NEBULA_W, NEBULA_H)
	var img_n3: Image = n_ridge.get_image(NEBULA_W, NEBULA_H)
	var out := Image.create_empty(NEBULA_W, NEBULA_H, false, Image.FORMAT_RGBA8)

	var col_a: Color = spec.get("neb_col_a", Color(0.05, 0.18, 0.34)) as Color
	var col_b: Color = spec.get("neb_col_b", Color(0.18, 0.08, 0.28)) as Color
	var band_col: Color = spec.get("neb_col_band", Color(0.10, 0.18, 0.28)) as Color
	var sun_col: Color = spec.get("sun_color", Color(1.0, 0.90, 0.72)) as Color
	var sun_anchor: Vector2 = spec.get("sun_anchor", Vector2(0.86, 0.14)) as Vector2
	var strength: float = float(spec.get("neb_strength", 0.38))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 17
	var band_slope: float = rng.randf_range(-0.58, 0.58)
	var band_offset: float = rng.randf_range(0.28, 0.72)

	for y in range(NEBULA_H):
		var vy: float = float(y) / float(NEBULA_H)
		for x in range(NEBULA_W):
			var vx: float = float(x) / float(NEBULA_W)
			var f1: float = img_n1.get_pixel(x, y).r
			var f2: float = img_n2.get_pixel(x, y).r
			var f3: float = img_n3.get_pixel(x, y).r

			# Sweeping painterly galactic dust band (stronger in 4X deep-space intercepts)
			var band_boost: float = 0.42 if bool(spec.get("is_4x_deep", false)) else 0.30
			var band_y: float = band_offset + (vx - 0.5) * band_slope + (f1 - 0.5) * 0.15
			var band_dist: float = absf(vy - band_y)
			var band_glow: float = exp(-band_dist * band_dist * 14.0) * (0.38 + 0.62 * f2) * band_boost

			# Bold color-field clouds + dark absorption rifts for deep Homeworld contrast
			var cloud_a: float = smoothstep(0.28, 0.84, f1) * strength
			var cloud_b: float = smoothstep(0.36, 0.88, f2) * strength * 0.86
			var filament: float = smoothstep(0.62, 0.94, f3) * strength * 0.52
			var dust_cut: float = clampf(1.0 - maxf(0.0, (0.42 - f1) * 2.15), 0.24, 1.0)

			# Subtle directional star-glow rim lighting on filament edges near the system star
			var d_sun: float = Vector2(vx, vy).distance_to(sun_anchor)
			var star_rim: float = exp(-d_sun * 2.2) * filament * 0.32

			var r: float = (col_a.r * cloud_a + col_b.r * cloud_b + band_col.r * band_glow + sun_col.r * star_rim) * dust_cut
			var g_c: float = (col_a.g * cloud_a + col_b.g * cloud_b + band_col.g * band_glow + sun_col.g * star_rim) * dust_cut
			var b: float = (col_a.b * cloud_a + col_b.b * cloud_b + band_col.b * band_glow + sun_col.b * star_rim) * dust_cut

			# Strict CIC luminance ceiling so tactical vector ships/missiles never wash out
			var lum: float = r * 0.299 + g_c * 0.587 + b * 0.114
			if lum > 0.24:
				var sc_lum: float = 0.24 / lum
				r *= sc_lum
				g_c *= sc_lum
				b *= sc_lum
			var a: float = clampf((cloud_a + cloud_b * 0.84 + band_glow + filament * 0.45) * dust_cut, 0.0, 0.76)
			out.set_pixel(x, y, Color(clampf(r, 0.0, 0.42), clampf(g_c, 0.0, 0.42), clampf(b, 0.0, 0.46), a))

	return out


func _paint_ring_horizon_vista_img(seed_val: int, spec: Dictionary) -> Image:
	# Above-the-ecliptic gas-giant horizon vista: towering curved planetary limb below/beside
	# the battlespace with a sweeping perspective translucent multi-band ring plane + icy dust shimmer.
	var img := Image.create_empty(VISTA_W, VISTA_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var style: String = str(spec.get("planet_style", "saturnian_gold"))
	var deep_c := Color(0.28, 0.24, 0.16)
	var mid_c := Color(0.58, 0.50, 0.36)
	var high_c := Color(0.76, 0.68, 0.52)
	var atmo_c := Color(0.88, 0.78, 0.52)
	var ring_c := Color(0.80, 0.74, 0.60)
	match style:
		"jovian_amber":
			deep_c = Color(0.26, 0.14, 0.10)
			mid_c = Color(0.54, 0.34, 0.20)
			high_c = Color(0.74, 0.56, 0.40)
			atmo_c = Color(0.90, 0.66, 0.40)
			ring_c = Color(0.74, 0.64, 0.52)
		"neptunian_cobalt":
			deep_c = Color(0.05, 0.14, 0.34)
			mid_c = Color(0.12, 0.30, 0.58)
			high_c = Color(0.28, 0.56, 0.80)
			atmo_c = Color(0.36, 0.78, 1.00)
			ring_c = Color(0.58, 0.76, 0.90)
		"emerald_giant":
			deep_c = Color(0.04, 0.18, 0.22)
			mid_c = Color(0.10, 0.36, 0.38)
			high_c = Color(0.28, 0.58, 0.56)
			atmo_c = Color(0.32, 0.86, 0.78)
			ring_c = Color(0.62, 0.82, 0.80)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var flip_x: bool = rng.randf() < 0.5
	var cx: float = float(VISTA_W) * (0.86 if flip_x else 0.14)
	var cy: float = float(VISTA_H) * 1.38
	var p_rad: float = float(VISTA_H) * 0.96
	var tilt: float = rng.randf_range(-0.14, -0.05) if not flip_x else rng.randf_range(0.05, 0.14)
	var cos_t: float = cos(tilt)
	var sin_t: float = sin(tilt)
	var l2: Vector2 = (spec.get("light_dir", Vector2(0.75, -0.55)) as Vector2).normalized()
	var light3 := Vector3(l2.x, l2.y, 0.42).normalized()

	var n_band := FastNoiseLite.new()
	n_band.seed = seed_val + 31
	n_band.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_band.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_band.fractal_octaves = 4
	n_band.frequency = 0.018
	var band_img: Image = n_band.get_image(VISTA_W, VISTA_H)

	var ring_in: float = p_rad * 1.14
	var ring_out: float = p_rad * 2.18

	for y in range(VISTA_H):
		for x in range(VISTA_W):
			var dx: float = float(x) + 0.5 - cx
			var dy: float = float(y) + 0.5 - cy
			var dist: float = sqrt(dx * dx + dy * dy)
			var out_c := Color(0.0, 0.0, 0.0, 0.0)

			# Sweeping perspective ring plane (viewed from slightly above the ecliptic)
			var rx: float = dx * cos_t - dy * sin_t
			var ry: float = dx * sin_t + dy * cos_t
			var r_ellip: float = sqrt(rx * rx + (ry * 3.85) * (ry * 3.85))
			var has_ring_px: bool = false
			var ring_front: bool = ry > -p_rad * 0.16
			var ring_col := Color(0.0, 0.0, 0.0, 0.0)
			if r_ellip >= ring_in and r_ellip <= ring_out:
				var ring_t: float = (r_ellip - ring_in) / maxf(1.0, ring_out - ring_in)
				var b_wave: float = 0.48 + 0.28 * sin(ring_t * 46.0) + 0.16 * cos(ring_t * 112.0) + 0.08 * sin(ring_t * 210.0)
				var cassini: float = 0.12 if (ring_t > 0.52 and ring_t < 0.60) else (0.35 if (ring_t > 0.24 and ring_t < 0.27) else 1.0)
				var edge_f: float = sin(clampf(ring_t, 0.0, 1.0) * PI)
				var grain: float = 0.85 + 0.30 * _hash_2d(x, y, seed_val + 77)
				var ra: float = clampf(b_wave * cassini * edge_f * grain * 0.44, 0.0, 0.56)
				if ra > 0.012:
					var proj_l: float = dx * l2.x + dy * l2.y
					var perp_l: float = absf(-dx * l2.y + dy * l2.x)
					var in_sh: bool = proj_l < 0.0 and perp_l < p_rad * 0.96
					var sh: float = 0.18 if in_sh else 0.82
					ring_col = Color(ring_c.r * sh, ring_c.g * sh, ring_c.b * sh, ra)
					has_ring_px = true

			if has_ring_px and not ring_front:
				out_c = ring_col

			# Soft outer atmospheric horizon glow
			if dist > p_rad * 0.98 and dist < p_rad * 1.12:
				var ht: float = clampf((dist - p_rad * 0.98) / (p_rad * 0.14), 0.0, 1.0)
				var glow: float = pow(1.0 - ht, 2.7)
				var ddot: float = clampf((dx * l2.x + dy * l2.y) / maxf(1.0, dist) * 0.55 + 0.50, 0.10, 1.0)
				out_c = _alpha_over(Color(atmo_c.r, atmo_c.g, atmo_c.b, glow * ddot * 0.44), out_c)

			# Giant planetary limb
			if dist <= p_rad:
				var nx: float = dx / p_rad
				var ny: float = dy / p_rad
				var nz: float = sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
				var nv: float = band_img.get_pixel(x, y).r
				var lat_b: float = (ny * 10.5) + (nv - 0.5) * 1.55
				var bw1: float = 0.5 + 0.5 * sin(lat_b * PI)
				var bw2: float = 0.5 + 0.5 * cos(lat_b * 2.2 * PI + nv * 2.4)
				var surf: Color = deep_c.lerp(mid_c, bw1).lerp(high_c, smoothstep(0.35, 0.85, bw2) * 0.65)
				var ndotl: float = Vector3(nx, ny, nz).dot(light3)
				var lit: float = 0.045 + smoothstep(-0.14, 0.78, ndotl) * 0.72
				var shaded := Color(surf.r * lit, surf.g * lit, surf.b * lit, 1.0)
				var fres: float = pow(1.0 - nz, 2.6)
				shaded = shaded.lerp(atmo_c, clampf(fres * clampf(ndotl + 0.36, 0.08, 1.0) * 0.68, 0.0, 0.74))
				shaded.a = clampf((p_rad - dist) * 0.85, 0.0, 1.0)
				out_c = _alpha_over(shaded, out_c)

			if has_ring_px and ring_front:
				out_c = _alpha_over(ring_col, out_c)

			img.set_pixel(x, y, out_c)

	return img


func _paint_wormhole_vista_img(seed_val: int, spec: Dictionary) -> Image:
	# Subtle concentric grav-lensing shimmer & warped starlight halo for Honorverse wormhole junctions.
	var sz: int = 256
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var half: float = float(sz) * 0.5
	var n_wh := FastNoiseLite.new()
	n_wh.seed = seed_val
	n_wh.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_wh.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_wh.fractal_octaves = 3
	n_wh.frequency = 0.035
	var n_img: Image = n_wh.get_image(sz, sz)
	var col_core := Color(0.46, 0.86, 1.0)
	var col_outer := Color(0.42, 0.32, 0.86)
	var _unused: Variant = spec

	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				continue
			var ang: float = atan2(dy, dx)
			var nv: float = n_img.get_pixel(x, y).r
			# Concentric gravitic lensing ripples + Einstein ring
			var einstein: float = exp(-pow((d - 0.34) / 0.048, 2.0)) * 0.42
			var ripple1: float = exp(-pow((d - 0.56) / 0.065, 2.0)) * (0.20 + 0.14 * sin(ang * 5.0 + nv * 4.0))
			var ripple2: float = exp(-pow((d - 0.78) / 0.080, 2.0)) * 0.12
			var void_well: float = smoothstep(0.28, 0.12, d) * 0.58
			var glow: float = clampf((einstein + ripple1 + ripple2) * (0.72 + 0.45 * nv), 0.0, 0.52)
			var mix_c: Color = col_core.lerp(col_outer, smoothstep(0.30, 0.82, d))
			var out_c := Color(mix_c.r, mix_c.g, mix_c.b, glow)
			if void_well > 0.01:
				out_c = _alpha_over(Color(0.005, 0.009, 0.022, void_well), out_c)
			img.set_pixel(x, y, out_c)

	return img


func _paint_sun_corona(sun_col: Color, intensity: float) -> ImageTexture:
	var sz: int = 192
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var core: float = exp(-d * d * 48.0) * 0.96
			var mid: float = exp(-d * 4.4) * 0.40
			var outer: float = pow(1.0 - d, 2.8) * 0.15
			var v: float = clampf((core + mid + outer) * intensity, 0.0, 0.86)
			var w_mix: float = clampf(core * 0.85, 0.0, 1.0)
			img.set_pixel(x, y, Color(
				lerpf(sun_col.r, 1.0, w_mix),
				lerpf(sun_col.g, 1.0, w_mix),
				lerpf(sun_col.b, 1.0, w_mix),
				v
			))
	return ImageTexture.create_from_image(img)


static func _sample_bilinear(img: Image, u: float, v: float, w_f: float, h_f: float) -> float:
	var fx: float = fposmod(u, 1.0) * (w_f - 1.0)
	var fy: float = clampf(v, 0.0, 1.0) * (h_f - 1.0)
	var x0: int = int(floor(fx))
	var y0: int = int(floor(fy))
	var x1: int = mini(x0 + 1, int(w_f) - 1)
	var y1: int = mini(y0 + 1, int(h_f) - 1)
	var tx: float = fx - float(x0)
	var ty: float = fy - float(y0)
	var v00: float = img.get_pixel(x0, y0).r
	var v10: float = img.get_pixel(x1, y0).r
	var v01: float = img.get_pixel(x0, y1).r
	var v11: float = img.get_pixel(x1, y1).r
	return lerpf(lerpf(v00, v10, tx), lerpf(v01, v11, tx), ty)


static func _hash_2d(ix: int, iy: int, seed_val: int) -> float:
	var n: int = (ix * 374761393 + iy * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


func _paint_planet_img(seed_val: int, sz: int, spec: Dictionary) -> Image:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var style: String = str(spec.get("planet_style", "terran_manticore"))
	var has_rings: bool = bool(spec.get("has_rings", false))
	var ring_tilt: float = float(spec.get("ring_tilt", 0.22))
	var inhabited: bool = bool(spec.get("inhabited", false))
	var l2: Vector2 = (spec.get("light_dir", Vector2(0.75, -0.55)) as Vector2).normalized()
	var light3 := Vector3(l2.x, l2.y, 0.44).normalized()
	var half_vec := (light3 + Vector3(0.0, 0.0, 1.0)).normalized()

	var radius_frac: float = 0.50 if has_rings else 0.78
	var half: float = float(sz) * 0.5
	var p_rad: float = half * radius_frac

	var n_map_w: int = 256
	var n_map_h: int = 256
	var nw_f: float = float(n_map_w)
	var nh_f: float = float(n_map_h)

	var n_surf := FastNoiseLite.new()
	n_surf.seed = seed_val
	n_surf.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_surf.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_surf.fractal_octaves = 5
	n_surf.fractal_lacunarity = 2.15
	n_surf.fractal_gain = 0.52
	n_surf.frequency = 0.014 if (style == "jovian_amber" or style == "saturnian_gold" or style == "neptunian_cobalt" or style == "emerald_giant") else 0.022

	var n_detail := FastNoiseLite.new()
	n_detail.seed = seed_val + 271
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.fractal_type = FastNoiseLite.FRACTAL_RIDGED if (style == "cryo_europa" or style == "volcanic_ember") else FastNoiseLite.FRACTAL_FBM
	n_detail.fractal_octaves = 4
	n_detail.frequency = 0.052

	var n_cloud := FastNoiseLite.new()
	n_cloud.seed = seed_val + 551
	n_cloud.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_cloud.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_cloud.fractal_octaves = 5
	n_cloud.fractal_gain = 0.54
	n_cloud.frequency = 0.026

	var surf_img: Image = n_surf.get_image(n_map_w, n_map_h)
	var det_img: Image = n_detail.get_image(n_map_w, n_map_h)
	var cloud_img: Image = n_cloud.get_image(n_map_w, n_map_h)

	var deep_c := Color(0.03, 0.11, 0.25)
	var shallow_c := Color(0.07, 0.24, 0.42)
	var land_low := Color(0.13, 0.27, 0.18)
	var land_mid := Color(0.32, 0.34, 0.22)
	var land_high := Color(0.54, 0.50, 0.44)
	var atmo_c := Color(0.28, 0.68, 1.00)
	var twilight_c := Color(0.86, 0.42, 0.18)
	var ring_c := Color(0.72, 0.66, 0.56)
	var has_clouds: bool = true
	var is_gas: bool = false
	var has_ocean_spec: bool = true

	match style:
		"oceanic_archipelago":
			deep_c = Color(0.02, 0.10, 0.26)
			shallow_c = Color(0.06, 0.30, 0.44)
			land_low = Color(0.14, 0.38, 0.34)
			land_mid = Color(0.34, 0.48, 0.42)
			land_high = Color(0.74, 0.80, 0.84)
			atmo_c = Color(0.26, 0.80, 1.00)
			twilight_c = Color(0.70, 0.42, 0.26)
		"jovian_amber":
			is_gas = true
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.30, 0.18, 0.12)
			shallow_c = Color(0.56, 0.36, 0.22)
			land_low = Color(0.74, 0.58, 0.42)
			land_mid = Color(0.84, 0.74, 0.58)
			land_high = Color(0.64, 0.30, 0.18)
			atmo_c = Color(0.92, 0.72, 0.46)
			twilight_c = Color(0.76, 0.34, 0.16)
			ring_c = Color(0.76, 0.66, 0.54)
		"saturnian_gold":
			is_gas = true
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.38, 0.32, 0.22)
			shallow_c = Color(0.62, 0.54, 0.38)
			land_low = Color(0.78, 0.72, 0.54)
			land_mid = Color(0.88, 0.82, 0.66)
			land_high = Color(0.54, 0.44, 0.30)
			atmo_c = Color(0.92, 0.82, 0.56)
			twilight_c = Color(0.78, 0.52, 0.24)
			ring_c = Color(0.82, 0.76, 0.62)
		"neptunian_cobalt":
			is_gas = true
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.06, 0.16, 0.38)
			shallow_c = Color(0.12, 0.30, 0.58)
			land_low = Color(0.22, 0.50, 0.76)
			land_mid = Color(0.52, 0.78, 0.92)
			land_high = Color(0.10, 0.22, 0.48)
			atmo_c = Color(0.34, 0.76, 1.00)
			twilight_c = Color(0.24, 0.40, 0.76)
			ring_c = Color(0.56, 0.72, 0.86)
		"emerald_giant":
			is_gas = true
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.05, 0.20, 0.24)
			shallow_c = Color(0.10, 0.36, 0.38)
			land_low = Color(0.22, 0.54, 0.52)
			land_mid = Color(0.48, 0.74, 0.70)
			land_high = Color(0.08, 0.28, 0.32)
			atmo_c = Color(0.32, 0.88, 0.80)
			twilight_c = Color(0.18, 0.48, 0.52)
			ring_c = Color(0.62, 0.80, 0.78)
		"martian_rust":
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.24, 0.12, 0.08)
			shallow_c = Color(0.40, 0.20, 0.12)
			land_low = Color(0.56, 0.30, 0.18)
			land_mid = Color(0.68, 0.42, 0.26)
			land_high = Color(0.80, 0.62, 0.46)
			atmo_c = Color(0.92, 0.56, 0.34)
			twilight_c = Color(0.80, 0.34, 0.16)
			ring_c = Color(0.72, 0.54, 0.42)
		"desert_dune":
			has_clouds = true
			has_ocean_spec = false
			deep_c = Color(0.30, 0.20, 0.12)
			shallow_c = Color(0.48, 0.34, 0.20)
			land_low = Color(0.64, 0.48, 0.30)
			land_mid = Color(0.76, 0.62, 0.42)
			land_high = Color(0.86, 0.76, 0.58)
			atmo_c = Color(0.94, 0.74, 0.44)
			twilight_c = Color(0.86, 0.44, 0.20)
		"volcanic_ember":
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.10, 0.08, 0.09)
			shallow_c = Color(0.18, 0.14, 0.13)
			land_low = Color(0.26, 0.20, 0.18)
			land_mid = Color(0.36, 0.28, 0.24)
			land_high = Color(0.48, 0.38, 0.32)
			atmo_c = Color(0.94, 0.44, 0.18)
			twilight_c = Color(0.92, 0.30, 0.10)
		"cryo_europa":
			has_clouds = false
			has_ocean_spec = true
			deep_c = Color(0.32, 0.40, 0.48)
			shallow_c = Color(0.52, 0.62, 0.70)
			land_low = Color(0.68, 0.76, 0.84)
			land_mid = Color(0.80, 0.86, 0.92)
			land_high = Color(0.90, 0.94, 0.98)
			atmo_c = Color(0.56, 0.84, 1.00)
			twilight_c = Color(0.42, 0.62, 0.82)
		"toxic_venusian":
			has_clouds = true
			has_ocean_spec = false
			deep_c = Color(0.28, 0.24, 0.10)
			shallow_c = Color(0.46, 0.40, 0.16)
			land_low = Color(0.62, 0.54, 0.22)
			land_mid = Color(0.76, 0.68, 0.32)
			land_high = Color(0.44, 0.56, 0.30)
			atmo_c = Color(0.88, 0.80, 0.36)
			twilight_c = Color(0.56, 0.66, 0.28)
			ring_c = Color(0.74, 0.68, 0.44)
		"crimson_dusk":
			has_clouds = false
			has_ocean_spec = false
			deep_c = Color(0.18, 0.08, 0.09)
			shallow_c = Color(0.34, 0.16, 0.13)
			land_low = Color(0.48, 0.24, 0.16)
			land_mid = Color(0.64, 0.36, 0.22)
			land_high = Color(0.78, 0.52, 0.34)
			atmo_c = Color(0.94, 0.42, 0.28)
			twilight_c = Color(0.88, 0.24, 0.18)
			ring_c = Color(0.70, 0.48, 0.40)
		_:
			pass

	var cos_t: float = cos(ring_tilt)
	var sin_t: float = sin(ring_tilt)
	var ring_inner: float = p_rad * 1.24
	var ring_outer: float = p_rad * 1.92
	var spin_off: float = float(seed_val % 1000) * 0.001

	for y in range(sz):
		for x in range(sz):
			var px_f: float = float(x) + 0.5 - half
			var py_f: float = float(y) + 0.5 - half
			var dist: float = sqrt(px_f * px_f + py_f * py_f)

			var out_c := Color(0.0, 0.0, 0.0, 0.0)

			var has_ring_px: bool = false
			var ring_front: bool = false
			var ring_px_col := Color(0.0, 0.0, 0.0, 0.0)
			if has_rings:
				var rx: float = px_f * cos_t - py_f * sin_t
				var ry: float = px_f * sin_t + py_f * cos_t
				var r_ellip: float = sqrt(rx * rx + (ry * 3.1) * (ry * 3.1))
				if r_ellip >= ring_inner and r_ellip <= ring_outer:
					var t_r: float = (r_ellip - ring_inner) / maxf(1.0, ring_outer - ring_inner)
					var band: float = 0.52 + 0.30 * sin(t_r * 38.0) + 0.18 * cos(t_r * 86.0)
					var cassini: float = 0.16 if (t_r > 0.54 and t_r < 0.62) else 1.0
					var edge_fade: float = sin(clampf(t_r, 0.0, 1.0) * PI)
					var r_alpha: float = clampf(band * cassini * edge_fade * 0.54, 0.0, 0.68)
					if r_alpha > 0.015:
						var proj_light: float = px_f * l2.x + py_f * l2.y
						var perp_light: float = absf(-px_f * l2.y + py_f * l2.x)
						var in_shadow: bool = proj_light < 0.0 and perp_light < p_rad * 0.97
						var shade: float = 0.16 if in_shadow else 0.88
						ring_px_col = Color(ring_c.r * shade, ring_c.g * shade, ring_c.b * shade, r_alpha)
						has_ring_px = true
						ring_front = ry > 0.0

			if has_ring_px and not ring_front:
				out_c = ring_px_col

			if dist > p_rad * 0.97 and dist < p_rad * 1.17:
				var h_t: float = clampf((dist - p_rad * 0.97) / (p_rad * 0.20), 0.0, 1.0)
				var glow: float = pow(1.0 - h_t, 2.8)
				var dir_dot: float = clampf((px_f * l2.x + py_f * l2.y) / maxf(1.0, dist) * 0.62 + 0.44, 0.06, 1.0)
				var a_halo := Color(atmo_c.r, atmo_c.g, atmo_c.b, glow * dir_dot * 0.50)
				out_c = _alpha_over(a_halo, out_c)

			if dist <= p_rad:
				var nx: float = px_f / p_rad
				var ny: float = py_f / p_rad
				var nz: float = sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
				var norm := Vector3(nx, ny, nz)

				var lon_u: float = atan2(nx, nz) / TAU + 0.5 + spin_off
				var lat_v: float = asin(clampf(ny, -1.0, 1.0)) / PI + 0.5

				var n_base: float = _sample_bilinear(surf_img, lon_u, lat_v, nw_f, nh_f)
				var n_fine: float = _sample_bilinear(det_img, lon_u * 1.8, lat_v * 1.8, nw_f, nh_f)
				var warp_u: float = lon_u + (n_base - 0.5) * 0.14
				var warp_v: float = clampf(lat_v + (n_fine - 0.5) * 0.10, 0.0, 1.0)
				var c_val: float = _sample_bilinear(cloud_img, warp_u, warp_v, nw_f, nh_f)

				var elev: float = n_base * 0.72 + n_fine * 0.28
				var surf_col: Color = deep_c
				var is_ocean: bool = false

				if is_gas:
					var lat_band: float = lat_v * 11.5 + (n_base - 0.5) * 1.65 + (n_fine - 0.5) * 0.55
					var b1: float = 0.5 + 0.5 * sin(lat_band * PI)
					var b2: float = 0.5 + 0.5 * cos(lat_band * 2.3 * PI + n_base * 3.0)
					surf_col = deep_c.lerp(shallow_c, b1)
					surf_col = surf_col.lerp(land_low, smoothstep(0.30, 0.78, b2))
					surf_col = surf_col.lerp(land_mid, smoothstep(0.55, 0.92, c_val) * 0.65)
					var storm_dx: float = (lon_u - (0.58 + spin_off)) * 6.5
					var storm_dy: float = (lat_v - 0.62) * 12.0
					var storm_d: float = sqrt(storm_dx * storm_dx + storm_dy * storm_dy)
					if storm_d < 1.0:
						var sw: float = smoothstep(1.0, 0.15, storm_d)
						surf_col = surf_col.lerp(land_high, sw * 0.62)
				elif style == "cryo_europa":
					surf_col = land_low.lerp(land_high, smoothstep(0.25, 0.85, n_base))
					var crack: float = smoothstep(0.76, 0.93, n_fine)
					surf_col = surf_col.lerp(deep_c, crack * 0.65)
				elif style == "volcanic_ember":
					surf_col = deep_c.lerp(land_mid, smoothstep(0.25, 0.80, elev))
					surf_col = surf_col.lerp(land_high, smoothstep(0.68, 0.92, elev) * 0.6)
				else:
					var sea_lvl: float = 0.54 if style == "oceanic_archipelago" else (0.28 if (style == "martian_rust" or style == "desert_dune") else 0.49)
					var coast_t: float = smoothstep(sea_lvl - 0.04, sea_lvl + 0.03, elev)
					var ocean_c: Color = deep_c.lerp(shallow_c, smoothstep(sea_lvl - 0.16, sea_lvl, elev))
					var land_c: Color = land_low.lerp(land_mid, smoothstep(sea_lvl + 0.03, sea_lvl + 0.16, elev))
					land_c = land_c.lerp(land_high, smoothstep(sea_lvl + 0.16, sea_lvl + 0.30, elev))
					surf_col = ocean_c.lerp(land_c, coast_t)
					is_ocean = (coast_t < 0.25) and has_ocean_spec
					var pole_f: float = smoothstep(0.76, 0.90, absf(ny) + (n_base - 0.5) * 0.10)
					if pole_f > 0.01:
						surf_col = surf_col.lerp(Color(0.86, 0.91, 0.96), pole_f * 0.78)

				var ndotl: float = norm.dot(light3)
				var diffuse: float = smoothstep(-0.12, 0.78, ndotl)
				var lit: float = 0.038 + diffuse * 0.88

				var spec_add: float = 0.0
				if is_ocean and ndotl > 0.05:
					var ndoth: float = maxf(0.0, norm.dot(half_vec))
					spec_add = pow(ndoth, 28.0) * 0.24 * diffuse

				var cloud_alpha: float = 0.0
				if has_clouds:
					var cloud_thresh: float = 0.56 if style == "desert_dune" else 0.48
					cloud_alpha = smoothstep(cloud_thresh, cloud_thresh + 0.26, c_val) * (0.45 if style == "desert_dune" else 0.74)
					if cloud_alpha > 0.02:
						surf_col = surf_col.darkened(cloud_alpha * 0.14)
						spec_add *= (1.0 - cloud_alpha)

				var shaded := Color(
					clampf(surf_col.r * lit + spec_add * 0.90, 0.0, 1.0),
					clampf(surf_col.g * lit + spec_add * 0.95, 0.0, 1.0),
					clampf(surf_col.b * lit + spec_add * 1.00, 0.0, 1.0),
					1.0
				)

				if cloud_alpha > 0.01:
					var cl_lit: float = 0.045 + smoothstep(-0.08, 0.72, ndotl) * 0.90
					var cl_col := Color(0.93 * cl_lit, 0.95 * cl_lit, 0.99 * cl_lit, 1.0)
					shaded = shaded.lerp(cl_col, cloud_alpha)

				var twi: float = exp(-pow((ndotl - 0.02) / 0.13, 2.0)) * (0.35 + 0.65 * (1.0 - nz))
				shaded = shaded.lerp(twilight_c, clampf(twi * 0.26, 0.0, 0.30))

				if inhabited and not is_gas and ndotl < -0.10 and elev > 0.50 and elev < 0.70 and cloud_alpha < 0.38:
					var h_city: float = _hash_2d(x, y, seed_val + 99)
					var cluster_mask: float = smoothstep(0.52, 0.72, n_fine)
					if h_city > (0.981 - cluster_mask * 0.044):
						var night_f: float = smoothstep(-0.10, -0.32, ndotl) * (1.0 - cloud_alpha * 1.5)
						var ci: float = clampf(night_f * 0.74, 0.0, 0.76)
						shaded = Color(
							clampf(shaded.r + 1.00 * ci, 0.0, 1.0),
							clampf(shaded.g + 0.80 * ci, 0.0, 1.0),
							clampf(shaded.b + 0.42 * ci, 0.0, 1.0),
							1.0
						)
				elif style == "volcanic_ember" and ndotl < 0.12 and n_fine > 0.78:
					var lava_i: float = smoothstep(0.78, 0.94, n_fine) * smoothstep(0.12, -0.22, ndotl) * 0.70
					shaded = Color(
						clampf(shaded.r + 1.00 * lava_i, 0.0, 1.0),
						clampf(shaded.g + 0.34 * lava_i, 0.0, 1.0),
						clampf(shaded.b + 0.06 * lava_i, 0.0, 1.0),
						1.0
					)

				# Subtle CIC topographic contour overlay on close-orbit planets (Falling Frontier tactical look)
				if sz >= 500 and not is_gas:
					var topo_band: float = absf(fposmod(elev * 14.0, 1.0) - 0.5)
					if topo_band < 0.042:
						var topo_a: float = (1.0 - topo_band / 0.042) * 0.16 * clampf(nz * 1.1, 0.25, 1.0)
						shaded = shaded.lerp(Color(0.38, 0.86, 0.88, 1.0), topo_a)
				var fresnel: float = pow(1.0 - nz, 2.8)
				var rim_lit: float = clampf(ndotl + 0.34, 0.05, 1.0)
				shaded = shaded.lerp(atmo_c, clampf(fresnel * rim_lit * 0.74, 0.0, 0.80))

				var edge_aa: float = clampf((p_rad - dist) * 0.95, 0.0, 1.0)
				shaded.a = edge_aa
				out_c = _alpha_over(shaded, out_c)

			if has_ring_px and ring_front:
				out_c = _alpha_over(ring_px_col, out_c)

			img.set_pixel(x, y, out_c)

	return img


func _paint_moon_img(seed_val: int, sz: int, l2: Vector2) -> Image:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var n_moon := FastNoiseLite.new()
	n_moon.seed = seed_val
	n_moon.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_moon.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_moon.fractal_octaves = 4
	n_moon.frequency = 0.048
	var m_img: Image = n_moon.get_image(sz, sz)
	var half: float = float(sz) * 0.5
	var rad: float = half * 0.84
	var light3 := Vector3(l2.x, l2.y, 0.42).normalized()

	for y in range(sz):
		for x in range(sz):
			var px_f: float = float(x) + 0.5 - half
			var py_f: float = float(y) + 0.5 - half
			var dist: float = sqrt(px_f * px_f + py_f * py_f)
			if dist > rad:
				continue
			var nx: float = px_f / rad
			var ny: float = py_f / rad
			var nz: float = sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
			var nv: float = m_img.get_pixel(x, y).r
			var albedo: float = lerpf(0.30, 0.68, nv)
			var lit: float = 0.045 + smoothstep(-0.12, 0.72, Vector3(nx, ny, nz).dot(light3)) * 0.82
			var v: float = albedo * lit
			var aa: float = clampf((rad - dist) * 0.9, 0.0, 1.0)
			img.set_pixel(x, y, Color(v * 0.94, v * 0.96, v, aa))

	return img


func _paint_asteroid_belt_layer_img(seed_val: int, l2: Vector2, density: float, depth_layer: int) -> Image:
	# 3-layer craggy asteroid belt:
	# depth_layer 0 = distant dusty ribbon + fine rubble
	# depth_layer 1 = mid sunlit craggy asteroid clusters
	# depth_layer 2 = near rim-lit dark boulders (low count, crisp silhouette)
	var img := Image.create_empty(ASTEROID_W, ASTEROID_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	if depth_layer == 0:
		# Subtle diagonal rocky dust ribbon + micro rubble
		var slope: float = rng.randf_range(-0.32, 0.32)
		var y_mid: float = rng.randf_range(0.35, 0.65) * float(ASTEROID_H)
		for _d in range(int(round(260.0 * clampf(density, 0.5, 1.8)))):
			var dx_i: int = rng.randi_range(0, ASTEROID_W - 1)
			var band_c: float = y_mid + (float(dx_i) - float(ASTEROID_W) * 0.5) * slope
			var dy_i: int = int(round(band_c + rng.randfn(0.0, float(ASTEROID_H) * 0.16)))
			var r_dot: float = rng.randf_range(1.2, 3.0)
			var sh: float = rng.randf_range(0.18, 0.30)
			var da: float = rng.randf_range(0.16, 0.36)
			for oy in range(-int(ceil(r_dot)), int(ceil(r_dot)) + 1):
				for ox in range(-int(ceil(r_dot)), int(ceil(r_dot)) + 1):
					var dd: float = sqrt(float(ox * ox + oy * oy))
					if dd <= r_dot:
						_blend_pixel_wrap(img, dx_i + ox, dy_i + oy, Color(sh * 1.06, sh * 0.96, sh * 0.88, da * (1.0 - dd / r_dot)))
		return img

	var count: int = int(round((34.0 if depth_layer == 1 else 14.0) * clampf(density, 0.5, 1.8)))
	var min_r: float = 4.2 if depth_layer == 1 else 9.0
	var max_r: float = 11.5 if depth_layer == 1 else 19.5
	var base_alpha: float = 0.62 if depth_layer == 1 else 0.50

	for _i in range(count):
		var cx: int = rng.randi_range(0, ASTEROID_W - 1)
		var cy: int = rng.randi_range(0, ASTEROID_H - 1)
		var rx: float = rng.randf_range(min_r, max_r)
		var ry: float = rx * rng.randf_range(0.52, 0.92)
		var ang: float = rng.randf_range(0.0, TAU)
		var cos_a: float = cos(ang)
		var sin_a: float = sin(ang)
		var wobble_p: float = rng.randf_range(0.0, TAU)
		var wobble_p2: float = rng.randf_range(0.0, TAU)
		var r_max: int = int(ceil(maxf(rx, ry) * 1.32))
		var base_albedo: float = rng.randf_range(0.13, 0.22) if depth_layer == 1 else rng.randf_range(0.10, 0.17)
		for dy in range(-r_max, r_max + 1):
			for dx in range(-r_max, r_max + 1):
				var lx: float = float(dx) * cos_a - float(dy) * sin_a
				var ly: float = float(dx) * sin_a + float(dy) * cos_a
				var theta: float = atan2(ly, lx)
				var crag: float = 1.0 + 0.18 * sin(theta * 3.0 + wobble_p) + 0.12 * cos(theta * 5.0 - wobble_p2) + 0.06 * sin(theta * 7.0 + wobble_p)
				var nd: float = sqrt((lx / (rx * crag)) * (lx / (rx * crag)) + (ly / (ry * crag)) * (ly / (ry * crag)))
				if nd > 1.0:
					continue
				var rim: float = clampf((float(dx) * l2.x + float(dy) * l2.y) / maxf(1.0, rx), -1.0, 1.0)
				var edge_rim: float = smoothstep(0.62, 0.98, nd) * maxf(0.0, rim) * 0.26
				var shade: float = base_albedo * (0.48 + 0.72 * clampf(rim * 0.5 + 0.5, 0.0, 1.0)) + edge_rim
				var aa: float = clampf((1.0 - nd) * 4.2, 0.0, 1.0) * base_alpha
				_blend_pixel_wrap(img, cx + dx, cy + dy, Color(clampf(shade * 1.06, 0.0, 0.52), clampf(shade * 0.98, 0.0, 0.48), clampf(shade * 0.90, 0.0, 0.45), aa))
	return img


func _alpha_over(src: Color, dst: Color) -> Color:
	var out_a: float = clampf(src.a + dst.a * (1.0 - src.a), 0.0, 1.0)
	if out_a <= 0.0001:
		return Color(0.0, 0.0, 0.0, 0.0)
	return Color(
		(src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a,
		(src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a,
		(src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a,
		out_a
	)


func _draw_tiled_layer(canvas: CanvasItem, tex: ImageTexture, w: float, h: float, scroll: Vector2, modulate_col: Color = Color.WHITE) -> void:
	if tex == null or w <= 1.0 or h <= 1.0:
		return
	var ox: float = fposmod(-scroll.x, w)
	var oy: float = fposmod(-scroll.y, h)
	canvas.draw_texture_rect(tex, Rect2(ox - w, oy - h, w, h), false, modulate_col)
	canvas.draw_texture_rect(tex, Rect2(ox, oy - h, w, h), false, modulate_col)
	canvas.draw_texture_rect(tex, Rect2(ox - w, oy, w, h), false, modulate_col)
	canvas.draw_texture_rect(tex, Rect2(ox, oy, w, h), false, modulate_col)


static func _map_orrery_planet_style(ptype: String, ringed: bool) -> String:
	match ptype.strip_edges().to_lower():
		"terran":
			return "terran_manticore"
		"ocean":
			return "oceanic_archipelago"
		"alpine":
			return "terran_manticore"
		"arid":
			return "desert_dune"
		"rocky":
			return "martian_rust"
		"ice":
			return "cryo_europa"
		"gas_giant":
			return "saturnian_gold" if ringed else "jovian_amber"
		"ice_giant":
			return "neptunian_cobalt"
		_:
			return "terran_manticore"


static func _resolve_4x_local_area(state, enc: Dictionary, orrery: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var stars: Array = orrery.get("stars", []) as Array
	if not stars.is_empty():
		var s0: Dictionary = stars[0] as Dictionary
		if s0.has("color") and typeof(s0["color"]) == TYPE_COLOR:
			out["sun_color"] = s0["color"] as Color
		out["is_binary"] = (stars.size() >= 2)
		if stars.size() >= 2:
			var s1: Dictionary = stars[1] as Dictionary
			if s1.has("color") and typeof(s1["color"]) == TYPE_COLOR:
				out["sun2_color"] = s1["color"] as Color

	var bpos := Vector2.ZERO
	var got_pos: bool = false
	var flts_v: Variant = state.get("fleets")
	if flts_v is Dictionary:
		var flts: Dictionary = flts_v as Dictionary
		var pf_id: String = str(enc.get("player_fleet_id", ""))
		var hf_id: String = str(enc.get("hostile_fleet_id", ""))
		var has_pf: bool = flts.has(pf_id)
		var has_hf: bool = flts.has(hf_id)
		if has_pf and has_hf:
			var p0 := Vector2((flts[pf_id] as Dictionary).get("sys_pos", Vector2.ZERO))
			var h0 := Vector2((flts[hf_id] as Dictionary).get("sys_pos", Vector2.ZERO))
			bpos = (p0 + h0) * 0.5
			got_pos = true
		elif has_pf:
			bpos = Vector2((flts[pf_id] as Dictionary).get("sys_pos", Vector2.ZERO))
			got_pos = true
		elif has_hf:
			bpos = Vector2((flts[hf_id] as Dictionary).get("sys_pos", Vector2.ZERO))
			got_pos = true

	# Check proximity to system wormhole terminus node (if present)
	var wh_node_v: Variant = orrery.get("wormhole_node", null)
	if got_pos and wh_node_v is Dictionary and not (wh_node_v as Dictionary).is_empty():
		var wh_d: Dictionary = wh_node_v as Dictionary
		var wh_pos := Vector2(wh_d.get("pos", Vector2.ZERO))
		if bpos.distance_to(wh_pos) <= 95.0:
			out["has_wormhole"] = true

	var ekind: String = str(enc.get("encounter_kind", "fleet")).to_lower()
	var sim_day: float = float(state.get("day_float")) if state.get("day_float") != null else 0.0
	var planets: Array = orrery.get("planets", []) as Array
	var nearest_planet: Dictionary = {}
	var nearest_dist: float = 999999.0

	if got_pos and not planets.is_empty():
		for pl_item in planets:
			if pl_item is Dictionary:
				var pl: Dictionary = pl_item as Dictionary
				var pl_pos: Vector2 = SystemOrreryDataType.planet_pos_at(pl, sim_day)
				var d: float = bpos.distance_to(pl_pos)
				if d < nearest_dist:
					nearest_dist = d
					nearest_planet = pl
	elif not planets.is_empty():
		for pl_item in planets:
			if pl_item is Dictionary and bool((pl_item as Dictionary).get("primary", false)):
				nearest_planet = pl_item as Dictionary
				nearest_dist = 20.0
				break

	var hyper_r: float = float(orrery.get("hyper_limit_radius", 360.0))
	var at_hyper_limit: bool = got_pos and bpos.length() >= (hyper_r - 58.0)

	if ekind in ["siege", "orbital_siege", "station", "pirate_base"]:
		out["scale_tier"] = "close_orbit"
	elif at_hyper_limit and nearest_dist > 110.0:
		out["scale_tier"] = "deep_space"
	elif not nearest_planet.is_empty() and nearest_dist <= 62.0:
		out["scale_tier"] = "close_orbit"
	elif not nearest_planet.is_empty() and nearest_dist <= 155.0:
		out["scale_tier"] = "mid_system"
	else:
		out["scale_tier"] = "deep_space"

	if not nearest_planet.is_empty() and str(out.get("scale_tier", "deep_space")) != "deep_space":
		var ptype: String = str(nearest_planet.get("type", "terran"))
		var ringed: bool = bool(nearest_planet.get("ringed", false))
		var pl_hab: bool = bool(nearest_planet.get("habitable", false))
		var pl_style: String = _map_orrery_planet_style(ptype, ringed)
		var pl_hash: int = absi(str(nearest_planet.get("name", "")).hash()) % 100
		if not pl_hab and (ptype == "arid" or ptype == "rocky") and pl_hash < 35:
			pl_style = "toxic_venusian"
		elif not pl_hab and out.has("sun_color"):
			var sc_l: Color = out["sun_color"] as Color
			if sc_l.r > 0.92 and sc_l.b < 0.62 and pl_hash < 55:
				pl_style = "crimson_dusk"
		out["planet_style"] = pl_style
		out["has_rings"] = ringed
		var m_cnt: int = int(nearest_planet.get("moons", 0))
		out["has_moon"] = m_cnt >= 1
		out["has_moon2"] = m_cnt >= 2
		out["inhabited"] = pl_hab or bool(nearest_planet.get("primary", false))

	var hazards: Array = orrery.get("hazards", []) as Array
	for hz_item in hazards:
		var hz_s: String = str(hz_item).to_lower()
		if hz_s.find("asteroid") >= 0 or hz_s.find("belt") >= 0 or hz_s.find("debris") >= 0:
			out["has_asteroids"] = true
		if hz_s.find("nebula") >= 0 or hz_s.find("dust") >= 0:
			out["has_nebula"] = true

	return out
