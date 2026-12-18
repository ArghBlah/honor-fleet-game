extends RefCounted
# Build 219: Scale-aware procedural battlespace backdrop & upgraded spectral starfield renderer.
# Caches all heavy procedural layers (nebula/galactic dust band, 3-layer spectral stars with
# hero star halos & diffraction spikes, shaded planets/limbs/atmospheres/rings/moons, distant sun
# corona, and background parallax asteroid silhouettes) once per battle context into ImageTextures
# so per-frame drawing is just a handful of GPU draw_texture_rect() calls (~0.2 ms/frame).

const NEBULA_W := 320
const NEBULA_H := 180
const STAR_W := 1280
const STAR_H := 720
const ASTEROID_W := 1024
const ASTEROID_H := 576

var _context_key: String = ""
var _spec: Dictionary = {}

var _nebula_tex: ImageTexture = null
var _sun_tex: ImageTexture = null
var _planet_tex: ImageTexture = null
var _moon_tex: ImageTexture = null
var _star_far_tex: ImageTexture = null
var _star_mid_tex: ImageTexture = null
var _star_near_tex: ImageTexture = null
var _asteroid_tex: ImageTexture = null


func draw_background(g: Control, g_size: Vector2, map_h: float, mid_world: Vector2, _px: float) -> void:
	if g_size.x <= 1.0 or map_h <= 1.0:
		return
	var key: String = _compute_context_key(g)
	if key != _context_key or _star_far_tex == null:
		_context_key = key
		_rebuild_for_context(g)

	# 1. Deep void base fill
	var void_col: Color = _spec.get("void_color", Color(0.010, 0.014, 0.028, 1.0)) as Color
	g.draw_rect(Rect2(0.0, 0.0, g_size.x, map_h), void_col, true)

	# 2. Multi-octave nebula & galactic dust band (subtle parallax)
	if _nebula_tex != null:
		var neb_ox: float = clampf(-mid_world.x * 0.03, -g_size.x * 0.06, g_size.x * 0.06)
		var neb_oy: float = clampf(-mid_world.y * 0.03, -map_h * 0.06, map_h * 0.06)
		var neb_rect := Rect2(-g_size.x * 0.07 + neb_ox, -map_h * 0.07 + neb_oy, g_size.x * 1.14, map_h * 1.14)
		g.draw_texture_rect(_nebula_tex, neb_rect, false)

	# 3. Far spectral star dust layer (slow parallax)
	_draw_tiled_layer(g, _star_far_tex, g_size.x, map_h, mid_world * 0.14)

	# 4. Distant sun / star corona glow
	if _sun_tex != null:
		var sun_anchor: Vector2 = _spec.get("sun_anchor", Vector2(0.86, 0.14)) as Vector2
		var sun_size_f: float = float(_spec.get("sun_size_frac", 0.42))
		var sun_diam: float = minf(g_size.x, map_h) * sun_size_f
		var sun_pos := Vector2(g_size.x * sun_anchor.x, map_h * sun_anchor.y) - mid_world * 0.025
		g.draw_texture_rect(_sun_tex, Rect2(sun_pos - Vector2(sun_diam * 0.5, sun_diam * 0.5), Vector2(sun_diam, sun_diam)), false)

	# 5. Mid spectral star layer
	_draw_tiled_layer(g, _star_mid_tex, g_size.x, map_h, mid_world * 0.34)

	# 6. Scale-appropriate celestial backdrop (giant orbital planet limb OR mid-system planet/ringed giant)
	var min_dim: float = minf(g_size.x, map_h)
	if _planet_tex != null:
		var p_anchor: Vector2 = _spec.get("planet_anchor", Vector2(0.18, 0.85)) as Vector2
		var p_diam_frac: float = float(_spec.get("planet_diam_frac", 0.36))
		var p_parallax: float = float(_spec.get("planet_parallax", 0.05))
		var p_diam: float = min_dim * p_diam_frac
		var p_center := Vector2(g_size.x * p_anchor.x, map_h * p_anchor.y) - mid_world * p_parallax
		# Keep giant orbital limbs anchored smoothly without drifting completely off-screen
		if str(_spec.get("scale_tier", "deep_space")) == "close_orbit":
			p_center = Vector2(g_size.x * p_anchor.x, map_h * p_anchor.y) + Vector2(
				clampf(-mid_world.x * p_parallax, -g_size.x * 0.12, g_size.x * 0.12),
				clampf(-mid_world.y * p_parallax, -map_h * 0.12, map_h * 0.12)
			)
		else:
			p_center = Vector2(g_size.x * p_anchor.x, map_h * p_anchor.y) + Vector2(
				clampf(-mid_world.x * p_parallax, -g_size.x * 0.20, g_size.x * 0.20),
				clampf(-mid_world.y * p_parallax, -map_h * 0.20, map_h * 0.20)
			)
		var p_rect := Rect2(p_center - Vector2(p_diam * 0.5, p_diam * 0.5), Vector2(p_diam, p_diam))
		g.draw_texture_rect(_planet_tex, p_rect, false)

	if _moon_tex != null:
		var m_anchor: Vector2 = _spec.get("moon_anchor", Vector2(0.32, 0.24)) as Vector2
		var m_diam: float = min_dim * float(_spec.get("moon_diam_frac", 0.085))
		var m_parallax: float = float(_spec.get("planet_parallax", 0.05)) * 1.45
		var m_center := Vector2(g_size.x * m_anchor.x, map_h * m_anchor.y) + Vector2(
			clampf(-mid_world.x * m_parallax, -g_size.x * 0.22, g_size.x * 0.22),
			clampf(-mid_world.y * m_parallax, -map_h * 0.22, map_h * 0.22)
		)
		g.draw_texture_rect(_moon_tex, Rect2(m_center - Vector2(m_diam * 0.5, m_diam * 0.5), Vector2(m_diam, m_diam)), false)

	# 7. Background parallax asteroid / debris silhouettes (clearly below tactical plane)
	if _asteroid_tex != null:
		_draw_tiled_layer(g, _asteroid_tex, g_size.x, map_h, mid_world * 0.22)

	# 8. Near hero star layer (crisp foreground parallax stars with subtle diffraction)
	_draw_tiled_layer(g, _star_near_tex, g_size.x, map_h, mid_world * 0.64)


func _compute_context_key(g: Control) -> String:
	var enc_v: Variant = g.get("active_strategic_encounter")
	if enc_v is Dictionary and not (enc_v as Dictionary).is_empty():
		var enc: Dictionary = enc_v as Dictionary
		return "4x|%s|%s|%s" % [
			str(enc.get("system_id", "")),
			str(enc.get("encounter_kind", "")),
			str(enc.get("hostile_faction", "")),
		]
	var sc_v: Variant = g.get("selected_scenario")
	if sc_v is Dictionary and not (sc_v as Dictionary).is_empty():
		var sc: Dictionary = sc_v as Dictionary
		return "sc|%s|%s" % [str(sc.get("id", "")), str(sc.get("name", ""))]
	var dep_v: Variant = g.get("deploy")
	var dep_range: int = int(round(float((dep_v as Dictionary).get("range", 200.0)))) if dep_v is Dictionary else 200
	var fr_v: Variant = g.get("friendlies")
	var hs_v: Variant = g.get("hostiles")
	var fr_n: int = (fr_v as Array).size() if fr_v is Array else 0
	var hs_n: int = (hs_v as Array).size() if hs_v is Array else 0
	var first_name: String = ""
	if fr_v is Array and not (fr_v as Array).is_empty():
		var f0: Variant = (fr_v as Array)[0]
		if f0 is Dictionary:
			first_name = str((f0 as Dictionary).get("name", ""))
	return "skirmish|%d|%dv%d|%s" % [dep_range, fr_n, hs_n, first_name]


func _rebuild_for_context(g: Control) -> void:
	_spec = _classify_context(g)
	var seed_val: int = int(_spec.get("seed", 1905))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Build spectral starfield once (reused across battles or tinted subtly per seed)
	if _star_far_tex == null or _star_mid_tex == null or _star_near_tex == null:
		_build_star_layers(1905042)

	_nebula_tex = _paint_nebula_and_galaxy(seed_val, _spec)
	_sun_tex = _paint_sun_corona(_spec.get("sun_color", Color(1.0, 0.90, 0.72)) as Color, float(_spec.get("sun_intensity", 0.65)))

	var has_planet: bool = bool(_spec.get("has_planet", false))
	if has_planet:
		var scale_tier: String = str(_spec.get("scale_tier", "mid_system"))
		var tex_sz: int = 512 if scale_tier == "close_orbit" else 384
		_planet_tex = _paint_planet(seed_val + 77, tex_sz, _spec)
	else:
		_planet_tex = null

	if bool(_spec.get("has_moon", false)):
		_moon_tex = _paint_moon(seed_val + 313, 128, _spec.get("light_dir", Vector2(0.75, -0.55)) as Vector2)
	else:
		_moon_tex = null

	if bool(_spec.get("has_asteroids", false)):
		_asteroid_tex = _paint_asteroid_belt(seed_val + 911, _spec.get("light_dir", Vector2(0.75, -0.55)) as Vector2, float(_spec.get("asteroid_density", 1.0)))
	else:
		_asteroid_tex = null


func _classify_context(g: Control) -> Dictionary:
	var scale_tier: String = "deep_space"
	var has_nebula: bool = false
	var has_asteroids: bool = false
	var inhabited: bool = false
	var star_type: String = "G"
	var seed_str: String = _context_key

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
		elif ekind in ["convoy_ambush", "convoy", "flashpoint", "fleet"]:
			scale_tier = "mid_system"
		else:
			scale_tier = "mid_system"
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
					elif kind_s == "asteroids":
						has_asteroids = true
		if blob.find("nebula") >= 0 or blob.find("dust") >= 0:
			has_nebula = true
		if blob.find("asteroid") >= 0 or blob.find("belt") >= 0 or blob.find("debris") >= 0 or blob.find("silesia") >= 0:
			has_asteroids = true
		if has_station_t or blob.find("station") >= 0 or blob.find("orbit") >= 0 or blob.find("planet") >= 0 or blob.find("basilisk") >= 0 or blob.find("meridian") >= 0 or blob.find("homeworld") >= 0:
			scale_tier = "close_orbit"
			inhabited = true
		elif has_jump_t or blob.find("jump") >= 0 or blob.find("wormhole") >= 0 or blob.find("junction") >= 0 or blob.find("convoy") >= 0 or blob.find("escort") >= 0 or blob.find("gravitic") >= 0 or blob.find("minotaur") >= 0 or blob.find("lifeboat") >= 0 or blob.find("wayfarer") >= 0:
			scale_tier = "mid_system"
		else:
			scale_tier = "deep_space"
	else:
		# Custom Skirmish: deep space or distant outer system depending on range
		var dep_v: Variant = g.get("deploy")
		var dep_range: float = float((dep_v as Dictionary).get("range", 200.0)) if dep_v is Dictionary else 200.0
		if dep_range <= 120.0:
			scale_tier = "mid_system"
		else:
			scale_tier = "deep_space"

	var seed_val: int = absi(seed_str.hash())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Pick sun color from star type or seed
	var sun_col: Color = Color(1.0, 0.92, 0.76)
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
		]
		sun_col = sun_choices[rng.randi_range(0, sun_choices.size() - 1)]

	# Pick complementary corner placement for planet vs. sun so lighting matches!
	var corner_idx: int = rng.randi_range(0, 3)
	var planet_anchor := Vector2(0.14, 0.88)
	var sun_anchor := Vector2(0.88, 0.14)
	var moon_anchor := Vector2(0.38, 0.24)
	match corner_idx:
		0:
			planet_anchor = Vector2(0.08, 0.96) if scale_tier == "close_orbit" else Vector2(0.20, 0.78)
			sun_anchor = Vector2(0.88, 0.12)
			moon_anchor = Vector2(0.42, 0.26)
		1:
			planet_anchor = Vector2(0.92, 0.96) if scale_tier == "close_orbit" else Vector2(0.80, 0.76)
			sun_anchor = Vector2(0.12, 0.14)
			moon_anchor = Vector2(0.60, 0.22)
		2:
			planet_anchor = Vector2(0.06, 0.08) if scale_tier == "close_orbit" else Vector2(0.18, 0.22)
			sun_anchor = Vector2(0.88, 0.84)
			moon_anchor = Vector2(0.46, 0.72)
		_:
			planet_anchor = Vector2(0.94, 0.08) if scale_tier == "close_orbit" else Vector2(0.82, 0.24)
			sun_anchor = Vector2(0.12, 0.82)
			moon_anchor = Vector2(0.56, 0.74)

	var light_dir: Vector2 = (sun_anchor - planet_anchor).normalized()

	# Planet sizing strictly reflects battle scale
	var has_planet: bool = true
	var planet_diam_frac: float = 0.36
	var planet_parallax: float = 0.05
	var has_rings: bool = false
	var has_moon: bool = false
	var planet_style: String = "terran"

	if scale_tier == "close_orbit":
		# Giant curving planetary limb dominating one side of the viewport
		planet_diam_frac = rng.randf_range(1.45, 1.85)
		planet_parallax = 0.022
		has_rings = rng.randf() < 0.28
		has_moon = rng.randf() < 0.55
		var orbit_styles: Array[String] = ["terran", "oceanic", "arid", "gas_giant"]
		planet_style = orbit_styles[rng.randi_range(0, 2)] if inhabited else orbit_styles[rng.randi_range(0, 3)]
	elif scale_tier == "mid_system":
		# Medium-to-distant planet or ringed gas giant
		planet_diam_frac = rng.randf_range(0.28, 0.44)
		planet_parallax = 0.048
		has_rings = rng.randf() < 0.55
		has_moon = rng.randf() < 0.65
		var mid_styles: Array[String] = ["gas_giant", "ice_giant", "terran", "arid"]
		planet_style = mid_styles[rng.randi_range(0, mid_styles.size() - 1)]
	else:
		# Deep space: either no planet or a tiny distant world far in the background
		has_planet = rng.randf() < 0.48
		planet_diam_frac = rng.randf_range(0.11, 0.17)
		planet_parallax = 0.032
		has_rings = has_planet and (rng.randf() < 0.45)
		has_moon = false
		var deep_styles: Array[String] = ["ice_giant", "gas_giant", "arid"]
		planet_style = deep_styles[rng.randi_range(0, deep_styles.size() - 1)]

	# Nebula palette (kept deep and atmospheric so tactical markers stay razor-sharp)
	var neb_palettes: Array = [
		[Color(0.06, 0.16, 0.30), Color(0.16, 0.08, 0.26)], # Deep cyan-indigo & violet
		[Color(0.05, 0.20, 0.24), Color(0.22, 0.13, 0.07)], # Cosmic teal & warm amber dust
		[Color(0.14, 0.09, 0.24), Color(0.24, 0.08, 0.14)], # Royal nebula violet & muted crimson
		[Color(0.06, 0.14, 0.28), Color(0.08, 0.22, 0.22)], # Manticore sapphire & turquoise
	]
	var pal: Array = neb_palettes[rng.randi_range(0, neb_palettes.size() - 1)] as Array
	var neb_strength: float = 0.55 if has_nebula else (0.34 if scale_tier == "deep_space" else 0.24)

	return {
		"seed": seed_val,
		"scale_tier": scale_tier,
		"void_color": Color(0.008, 0.012, 0.025, 1.0),
		"neb_col_a": pal[0] as Color,
		"neb_col_b": pal[1] as Color,
		"neb_strength": neb_strength,
		"has_nebula": has_nebula,
		"sun_anchor": sun_anchor,
		"sun_color": sun_col,
		"sun_size_frac": 0.44 if scale_tier != "deep_space" else 0.34,
		"sun_intensity": 0.62 if scale_tier != "deep_space" else 0.40,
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
		"moon_diam_frac": rng.randf_range(0.065, 0.095) if scale_tier == "close_orbit" else rng.randf_range(0.045, 0.070),
		"has_asteroids": has_asteroids,
		"asteroid_density": 1.25 if has_asteroids else 0.0,
	}


func _build_star_layers(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Spectral star palette (O/B blue-white, A white, F warm white, G gold, K amber, M soft coral)
	var spectral: Array[Color] = [
		Color(0.74, 0.86, 1.00),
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

	# Far layer: 460 tiny pinprick background stars for deep astronomical texture
	for _i in range(460):
		var sx: int = rng.randi_range(0, STAR_W - 1)
		var sy: int = rng.randi_range(0, STAR_H - 1)
		var base_c: Color = spectral[rng.randi_range(0, spectral.size() - 1)]
		var alpha: float = rng.randf_range(0.18, 0.52)
		_blend_pixel_wrap(img_far, sx, sy, Color(base_c.r, base_c.g, base_c.b, alpha))
		if rng.randf() < 0.18:
			_blend_pixel_wrap(img_far, sx + 1, sy, Color(base_c.r, base_c.g, base_c.b, alpha * 0.35))
			_blend_pixel_wrap(img_far, sx, sy + 1, Color(base_c.r, base_c.g, base_c.b, alpha * 0.35))

	# Mid layer: 165 crisp stars with soft 1px anti-aliased halos
	for _j in range(165):
		var mx: int = rng.randi_range(0, STAR_W - 1)
		var my: int = rng.randi_range(0, STAR_H - 1)
		var mc: Color = spectral[rng.randi_range(0, spectral.size() - 1)]
		var ma: float = rng.randf_range(0.45, 0.85)
		_stamp_soft_star(img_mid, mx, my, mc, ma, rng.randf_range(1.2, 2.0), false)

	# Near layer: 52 bright stars + 12 hero stars with soft bloom and delicate diffraction spikes
	for k in range(52):
		var nx: int = rng.randi_range(0, STAR_W - 1)
		var ny: int = rng.randi_range(0, STAR_H - 1)
		var nc: Color = spectral[rng.randi_range(0, 5)]
		var is_hero: bool = k < 12
		var rad: float = rng.randf_range(2.6, 3.8) if is_hero else rng.randf_range(1.5, 2.3)
		var na: float = rng.randf_range(0.82, 1.0) if is_hero else rng.randf_range(0.62, 0.90)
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
			var falloff: float = pow(1.0 - float(s) / float(spike_len + 1), 2.1) * alpha * 0.55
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


func _paint_nebula_and_galaxy(seed_val: int, spec: Dictionary) -> ImageTexture:
	var n_main := FastNoiseLite.new()
	n_main.seed = seed_val
	n_main.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_main.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_main.fractal_octaves = 4
	n_main.frequency = 0.014

	var n_detail := FastNoiseLite.new()
	n_detail.seed = seed_val + 409
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_detail.fractal_octaves = 3
	n_detail.frequency = 0.028

	# Generate both noise maps in native C++ for fast startup
	var img_n1: Image = n_main.get_image(NEBULA_W, NEBULA_H)
	var img_n2: Image = n_detail.get_image(NEBULA_W, NEBULA_H)
	var out := Image.create_empty(NEBULA_W, NEBULA_H, false, Image.FORMAT_RGBA8)

	var col_a: Color = spec.get("neb_col_a", Color(0.06, 0.16, 0.30)) as Color
	var col_b: Color = spec.get("neb_col_b", Color(0.16, 0.08, 0.26)) as Color
	var strength: float = float(spec.get("neb_strength", 0.34))
	var band_col := Color(0.12, 0.17, 0.28)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 17
	var band_slope: float = rng.randf_range(-0.55, 0.55)
	var band_offset: float = rng.randf_range(0.32, 0.68)

	for y in range(NEBULA_H):
		var vy: float = float(y) / float(NEBULA_H)
		for x in range(NEBULA_W):
			var vx: float = float(x) / float(NEBULA_W)
			var f1: float = img_n1.get_pixel(x, y).r
			var f2: float = img_n2.get_pixel(x, y).r

			# Diagonal galactic dust band
			var band_y: float = band_offset + (vx - 0.5) * band_slope
			var band_dist: float = absf(vy - band_y)
			var band_glow: float = exp(-band_dist * band_dist * 18.0) * (0.45 + 0.55 * f2) * 0.24

			# Multi-hue nebula clouds
			var cloud_a: float = clampf((f1 - 0.34) * 1.95, 0.0, 1.0)
			cloud_a = cloud_a * cloud_a * strength
			var cloud_b: float = clampf((f2 - 0.42) * 2.15, 0.0, 1.0)
			cloud_b = cloud_b * cloud_b * strength * 0.85

			# Subtle dark dust lanes carving through the nebula for realistic depth
			var dust_cut: float = clampf(1.0 - maxf(0.0, (0.42 - f1) * 1.8), 0.35, 1.0)

			var r: float = (col_a.r * cloud_a + col_b.r * cloud_b + band_col.r * band_glow) * dust_cut
			var g_c: float = (col_a.g * cloud_a + col_b.g * cloud_b + band_col.g * band_glow) * dust_cut
			var b: float = (col_a.b * cloud_a + col_b.b * cloud_b + band_col.b * band_glow) * dust_cut
			var a: float = clampf((cloud_a + cloud_b * 0.9 + band_glow) * dust_cut, 0.0, 0.72)
			out.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g_c, 0.0, 1.0), clampf(b, 0.0, 1.0), a))

	return ImageTexture.create_from_image(out)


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
			var core: float = exp(-d * d * 42.0) * 0.95
			var mid: float = exp(-d * 4.2) * 0.42
			var outer: float = pow(1.0 - d, 2.6) * 0.16
			var v: float = clampf((core + mid + outer) * intensity, 0.0, 0.88)
			var w_mix: float = clampf(core * 0.85, 0.0, 1.0)
			img.set_pixel(x, y, Color(
				lerpf(sun_col.r, 1.0, w_mix),
				lerpf(sun_col.g, 1.0, w_mix),
				lerpf(sun_col.b, 1.0, w_mix),
				v
			))
	return ImageTexture.create_from_image(img)


func _paint_planet(seed_val: int, sz: int, spec: Dictionary) -> ImageTexture:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var style: String = str(spec.get("planet_style", "terran"))
	var has_rings: bool = bool(spec.get("has_rings", false))
	var ring_tilt: float = float(spec.get("ring_tilt", 0.22))
	var inhabited: bool = bool(spec.get("inhabited", false))
	var l2: Vector2 = (spec.get("light_dir", Vector2(0.75, -0.55)) as Vector2).normalized()
	var light3 := Vector3(l2.x, l2.y, 0.48).normalized()

	# Planet sphere occupies inner portion so atmosphere glow & optional rings fit cleanly
	var radius_frac: float = 0.50 if has_rings else 0.76
	var half: float = float(sz) * 0.5
	var p_rad: float = half * radius_frac

	# Surface + cloud procedural noise maps (generated in C++)
	var n_surf := FastNoiseLite.new()
	n_surf.seed = seed_val
	n_surf.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_surf.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_surf.fractal_octaves = 4
	n_surf.frequency = 0.024 if style != "gas_giant" else 0.015

	var n_cloud := FastNoiseLite.new()
	n_cloud.seed = seed_val + 551
	n_cloud.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_cloud.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_cloud.fractal_octaves = 3
	n_cloud.frequency = 0.032

	var surf_img: Image = n_surf.get_image(sz, sz)
	var cloud_img: Image = n_cloud.get_image(sz, sz)

	# Style palettes
	var deep_c := Color(0.05, 0.14, 0.30)
	var land_c := Color(0.18, 0.34, 0.24)
	var high_c := Color(0.46, 0.44, 0.36)
	var atmo_c := Color(0.28, 0.66, 1.00)
	var ring_c := Color(0.68, 0.64, 0.56)
	match style:
		"oceanic":
			deep_c = Color(0.04, 0.15, 0.34)
			land_c = Color(0.10, 0.34, 0.40)
			high_c = Color(0.54, 0.66, 0.70)
			atmo_c = Color(0.30, 0.78, 1.00)
		"arid":
			deep_c = Color(0.32, 0.18, 0.11)
			land_c = Color(0.56, 0.36, 0.22)
			high_c = Color(0.76, 0.58, 0.40)
			atmo_c = Color(0.95, 0.64, 0.36)
			ring_c = Color(0.74, 0.58, 0.44)
		"gas_giant":
			deep_c = Color(0.34, 0.22, 0.16)
			land_c = Color(0.62, 0.46, 0.32)
			high_c = Color(0.80, 0.72, 0.58)
			atmo_c = Color(0.88, 0.68, 0.46)
			ring_c = Color(0.76, 0.70, 0.58)
		"ice_giant":
			deep_c = Color(0.10, 0.26, 0.42)
			land_c = Color(0.24, 0.52, 0.66)
			high_c = Color(0.58, 0.80, 0.88)
			atmo_c = Color(0.42, 0.86, 1.00)
			ring_c = Color(0.62, 0.78, 0.86)
		_:
			pass

	var cos_t: float = cos(ring_tilt)
	var sin_t: float = sin(ring_tilt)
	var ring_inner: float = p_rad * 1.24
	var ring_outer: float = p_rad * 1.92

	for y in range(sz):
		for x in range(sz):
			var px_f: float = float(x) + 0.5 - half
			var py_f: float = float(y) + 0.5 - half
			var dist: float = sqrt(px_f * px_f + py_f * py_f)

			var out_c := Color(0.0, 0.0, 0.0, 0.0)

			# Ring calculation (split into back half behind sphere, front half in front of sphere)
			var has_ring_px: bool = false
			var ring_front: bool = false
			var ring_px_col := Color(0.0, 0.0, 0.0, 0.0)
			if has_rings:
				var rx: float = px_f * cos_t - py_f * sin_t
				var ry: float = px_f * sin_t + py_f * cos_t
				var r_ellip: float = sqrt(rx * rx + (ry * 3.2) * (ry * 3.2))
				if r_ellip >= ring_inner and r_ellip <= ring_outer:
					var t_r: float = (r_ellip - ring_inner) / maxf(1.0, ring_outer - ring_inner)
					# Multi-band Cassini-style ring texture
					var band: float = 0.55 + 0.35 * sin(t_r * 34.0) + 0.20 * cos(t_r * 78.0)
					var cassini: float = 0.22 if (t_r > 0.54 and t_r < 0.62) else 1.0
					var edge_fade: float = sin(clampf(t_r, 0.0, 1.0) * PI)
					var r_alpha: float = clampf(band * cassini * edge_fade * 0.52, 0.0, 0.65)
					if r_alpha > 0.02:
						# Planet shadow across the back/night side of the rings
						var proj_light: float = px_f * l2.x + py_f * l2.y
						var perp_light: float = absf(-px_f * l2.y + py_f * l2.x)
						var in_shadow: bool = proj_light < 0.0 and perp_light < p_rad * 0.96
						var shade: float = 0.20 if in_shadow else 0.86
						ring_px_col = Color(ring_c.r * shade, ring_c.g * shade, ring_c.b * shade, r_alpha)
						has_ring_px = true
						ring_front = ry > 0.0

			# Back half of rings
			if has_ring_px and not ring_front:
				out_c = ring_px_col

			# Outer Rayleigh atmosphere halo
			if dist > p_rad * 0.96 and dist < p_rad * 1.18:
				var h_t: float = clampf((dist - p_rad * 0.96) / (p_rad * 0.22), 0.0, 1.0)
				var glow: float = pow(1.0 - h_t, 2.5)
				var dir_dot: float = clampf((px_f * l2.x + py_f * l2.y) / maxf(1.0, dist) * 0.65 + 0.45, 0.08, 1.0)
				var a_halo := Color(atmo_c.r, atmo_c.g, atmo_c.b, glow * dir_dot * 0.52)
				out_c = _alpha_over(a_halo, out_c)

			# Planet sphere surface
			if dist <= p_rad:
				var nx: float = px_f / p_rad
				var ny: float = py_f / p_rad
				var nz: float = sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
				var norm := Vector3(nx, ny, nz)

				# Spherical-ish sample coordinates for subtle curvature
				var u_i: int = clampi(int((nx * 0.42 + 0.5) * float(sz - 1)), 0, sz - 1)
				var v_i: int = clampi(int((ny * 0.42 + 0.5) * float(sz - 1)), 0, sz - 1)
				var n_val: float = surf_img.get_pixel(u_i, v_i).r
				var c_val: float = cloud_img.get_pixel(u_i, v_i).r

				var surf_col: Color = deep_c
				if style == "gas_giant" or style == "ice_giant":
					var lat: float = ny * 5.8 + (n_val - 0.5) * 1.35 + (c_val - 0.5) * 0.45
					var band_v: float = 0.5 + 0.5 * sin(lat * PI)
					surf_col = deep_c.lerp(land_c, band_v).lerp(high_c, clampf((c_val - 0.48) * 1.6, 0.0, 0.7))
				else:
					if n_val < 0.48:
						surf_col = deep_c.lerp(deep_c.lightened(0.18), n_val / 0.48)
					elif n_val < 0.70:
						surf_col = land_c.lerp(high_c, (n_val - 0.48) / 0.22)
					else:
						surf_col = high_c.lerp(Color(0.84, 0.86, 0.90), (n_val - 0.70) / 0.30)
					# Polar ice caps on terran/oceanic worlds
					if absf(ny) + (n_val - 0.5) * 0.14 > 0.80:
						surf_col = surf_col.lerp(Color(0.84, 0.90, 0.96), 0.72)
					# Cloud layer
					var cl_a: float = clampf((c_val - 0.50) * 2.2, 0.0, 0.72)
					surf_col = surf_col.lerp(Color(0.92, 0.95, 0.98), cl_a)

				# Day / night terminator & limb darkening
				var ndotl: float = norm.dot(light3)
				var diffuse: float = smoothstep(-0.14, 0.75, ndotl)
				var night_ambient: float = 0.045
				var lit: float = night_ambient + diffuse * 0.88

				var shaded := Color(surf_col.r * lit, surf_col.g * lit, surf_col.b * lit, 1.0)

				# Subtle warm city-light clusters on the night side of inhabited/orbital worlds
				if inhabited and ndotl < -0.06 and n_val > 0.50 and n_val < 0.68 and c_val < 0.56:
					var city_n: float = cloud_img.get_pixel((u_i * 3) % sz, (v_i * 3) % sz).r
					if city_n > 0.73:
						var city_i: float = clampf((city_n - 0.73) * 5.0, 0.0, 1.0) * clampf((-ndotl - 0.06) * 3.0, 0.0, 1.0) * 0.55
						shaded = Color(
							clampf(shaded.r + 1.00 * city_i, 0.0, 1.0),
							clampf(shaded.g + 0.78 * city_i, 0.0, 1.0),
							clampf(shaded.b + 0.42 * city_i, 0.0, 1.0),
							1.0
						)

				# Fresnel atmospheric rim scatter on lit limb
				var fresnel: float = pow(1.0 - nz, 2.6)
				var rim_lit: float = clampf(ndotl + 0.35, 0.06, 1.0)
				shaded = shaded.lerp(atmo_c, clampf(fresnel * rim_lit * 0.72, 0.0, 0.78))

				# Anti-aliased sphere edge
				var edge_aa: float = clampf((p_rad - dist) * 0.85, 0.0, 1.0)
				shaded.a = edge_aa
				out_c = _alpha_over(shaded, out_c)

			# Front half of rings
			if has_ring_px and ring_front:
				out_c = _alpha_over(ring_px_col, out_c)

			img.set_pixel(x, y, out_c)

	return ImageTexture.create_from_image(img)


func _paint_moon(seed_val: int, sz: int, l2: Vector2) -> ImageTexture:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var n_moon := FastNoiseLite.new()
	n_moon.seed = seed_val
	n_moon.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_moon.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_moon.fractal_octaves = 3
	n_moon.frequency = 0.055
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
			var albedo: float = lerpf(0.32, 0.66, nv)
			var lit: float = 0.05 + smoothstep(-0.12, 0.72, Vector3(nx, ny, nz).dot(light3)) * 0.82
			var v: float = albedo * lit
			var aa: float = clampf((rad - dist) * 0.9, 0.0, 1.0)
			img.set_pixel(x, y, Color(v * 0.94, v * 0.96, v, aa))

	return ImageTexture.create_from_image(img)


func _paint_asteroid_belt(seed_val: int, l2: Vector2, density: float) -> ImageTexture:
	var img := Image.create_empty(ASTEROID_W, ASTEROID_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var count: int = int(round(38.0 * clampf(density, 0.5, 1.8)))
	for _i in range(count):
		var cx: int = rng.randi_range(0, ASTEROID_W - 1)
		var cy: int = rng.randi_range(0, ASTEROID_H - 1)
		var rx: float = rng.randf_range(3.5, 12.0)
		var ry: float = rx * rng.randf_range(0.55, 0.95)
		var ang: float = rng.randf_range(0.0, TAU)
		var cos_a: float = cos(ang)
		var sin_a: float = sin(ang)
		var wobble_p: float = rng.randf_range(0.0, TAU)
		var r_max: int = int(ceil(maxf(rx, ry) * 1.25))
		var base_albedo: float = rng.randf_range(0.14, 0.24)
		for dy in range(-r_max, r_max + 1):
			for dx in range(-r_max, r_max + 1):
				var lx: float = float(dx) * cos_a - float(dy) * sin_a
				var ly: float = float(dx) * sin_a + float(dy) * cos_a
				var theta: float = atan2(ly, lx)
				var crag: float = 1.0 + 0.16 * sin(theta * 3.0 + wobble_p) + 0.10 * cos(theta * 5.0 - wobble_p)
				var nd: float = sqrt((lx / (rx * crag)) * (lx / (rx * crag)) + (ly / (ry * crag)) * (ly / (ry * crag)))
				if nd > 1.0:
					continue
				var rim: float = clampf((float(dx) * l2.x + float(dy) * l2.y) / maxf(1.0, rx), -1.0, 1.0)
				var shade: float = base_albedo * (0.55 + 0.65 * clampf(rim * 0.5 + 0.5, 0.0, 1.0))
				var aa: float = clampf((1.0 - nd) * 4.0, 0.0, 1.0) * 0.68
				_blend_pixel_wrap(img, cx + dx, cy + dy, Color(shade * 1.05, shade * 0.98, shade * 0.92, aa))
	return ImageTexture.create_from_image(img)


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


func _draw_tiled_layer(g: Control, tex: ImageTexture, w: float, h: float, scroll: Vector2) -> void:
	if tex == null or w <= 1.0 or h <= 1.0:
		return
	var ox: float = fposmod(-scroll.x, w)
	var oy: float = fposmod(-scroll.y, h)
	g.draw_texture_rect(tex, Rect2(ox - w, oy - h, w, h), false)
	g.draw_texture_rect(tex, Rect2(ox, oy - h, w, h), false)
	g.draw_texture_rect(tex, Rect2(ox - w, oy, w, h), false)
	g.draw_texture_rect(tex, Rect2(ox, oy, w, h), false)
