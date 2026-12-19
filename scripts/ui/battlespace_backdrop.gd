extends RefCounted
# Build 220: High-craft, scale-aware procedural battlespace backdrop & spectral starfield renderer.
# Features 10 distinct planetary themes (domain-warped clouds, smoothstep biomes, ocean specular
# glint, twilight terminator scattering, Jovian/Saturnian/Neptunian storm bands, volcanic night
# fissures, cryo ridges, Cassini rings), 8 nebula/galactic palettes, optional binary stars &
# distant star clusters, background parallax asteroid silhouettes, and a 3-layer spectral starfield.
# All heavy procedural layers bake once per battle context into cached ImageTextures (~0.2 ms/frame).

const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")

const NEBULA_W := 360
const NEBULA_H := 202
const STAR_W := 1280
const STAR_H := 720
const ASTEROID_W := 1024
const ASTEROID_H := 576

var _context_key: String = ""
var _spec: Dictionary = {}

var _nebula_tex: ImageTexture = null
var _sun_tex: ImageTexture = null
var _sun2_tex: ImageTexture = null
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
	var void_col: Color = _spec.get("void_color", Color(0.008, 0.012, 0.024, 1.0)) as Color
	g.draw_rect(Rect2(0.0, 0.0, g_size.x, map_h), void_col, true)

	# 2. Multi-octave nebula & galactic dust band (subtle parallax)
	if _nebula_tex != null:
		var neb_ox: float = clampf(-mid_world.x * 0.03, -g_size.x * 0.06, g_size.x * 0.06)
		var neb_oy: float = clampf(-mid_world.y * 0.03, -map_h * 0.06, map_h * 0.06)
		var neb_rect := Rect2(-g_size.x * 0.07 + neb_ox, -map_h * 0.07 + neb_oy, g_size.x * 1.14, map_h * 1.14)
		g.draw_texture_rect(_nebula_tex, neb_rect, false)

	# 3. Far spectral star dust layer (slow parallax)
	_draw_tiled_layer(g, _star_far_tex, g_size.x, map_h, mid_world * 0.14)

	# 4. Distant sun / binary companion corona glow
	var min_dim: float = minf(g_size.x, map_h)
	if _sun_tex != null:
		var sun_anchor: Vector2 = _spec.get("sun_anchor", Vector2(0.86, 0.14)) as Vector2
		var sun_size_f: float = float(_spec.get("sun_size_frac", 0.42))
		var sun_diam: float = min_dim * sun_size_f
		var sun_pos := Vector2(g_size.x * sun_anchor.x, map_h * sun_anchor.y) + Vector2(
			clampf(-mid_world.x * 0.022, -g_size.x * 0.08, g_size.x * 0.08),
			clampf(-mid_world.y * 0.022, -map_h * 0.08, map_h * 0.08)
		)
		g.draw_texture_rect(_sun_tex, Rect2(sun_pos - Vector2(sun_diam * 0.5, sun_diam * 0.5), Vector2(sun_diam, sun_diam)), false)
		if _sun2_tex != null:
			var s2_off: Vector2 = _spec.get("sun2_offset", Vector2(-0.07, 0.05)) as Vector2
			var s2_diam: float = sun_diam * 0.56
			var s2_pos: Vector2 = sun_pos + Vector2(g_size.x * s2_off.x, map_h * s2_off.y)
			g.draw_texture_rect(_sun2_tex, Rect2(s2_pos - Vector2(s2_diam * 0.5, s2_diam * 0.5), Vector2(s2_diam, s2_diam)), false)

	# 5. Mid spectral star layer
	_draw_tiled_layer(g, _star_mid_tex, g_size.x, map_h, mid_world * 0.34)

	# 6. Scale-appropriate celestial backdrop (giant orbital planet limb OR mid-system planet/ringed giant)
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
		g.draw_texture_rect(_planet_tex, p_rect, false)

	if _moon_tex != null:
		var m_anchor: Vector2 = _spec.get("moon_anchor", Vector2(0.32, 0.24)) as Vector2
		var m_diam: float = min_dim * float(_spec.get("moon_diam_frac", 0.085))
		var m_parallax: float = float(_spec.get("planet_parallax", 0.05)) * 1.45
		var m_center := Vector2(g_size.x * m_anchor.x, map_h * m_anchor.y) + Vector2(
			clampf(-mid_world.x * m_parallax, -g_size.x * 0.20, g_size.x * 0.20),
			clampf(-mid_world.y * m_parallax, -map_h * 0.20, map_h * 0.20)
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

	if _star_far_tex == null or _star_mid_tex == null or _star_near_tex == null:
		_build_star_layers(1905042)

	_nebula_tex = _paint_nebula_and_galaxy(seed_val, _spec)
	_sun_tex = _paint_sun_corona(_spec.get("sun_color", Color(1.0, 0.90, 0.72)) as Color, float(_spec.get("sun_intensity", 0.65)))
	if bool(_spec.get("is_binary", false)):
		_sun2_tex = _paint_sun_corona(_spec.get("sun2_color", Color(0.74, 0.88, 1.0)) as Color, float(_spec.get("sun_intensity", 0.65)) * 0.75)
	else:
		_sun2_tex = null

	var has_planet: bool = bool(_spec.get("has_planet", false))
	if has_planet:
		var scale_tier: String = str(_spec.get("scale_tier", "mid_system"))
		var tex_sz: int = 640 if scale_tier == "close_orbit" else 420
		_planet_tex = _paint_planet(seed_val + 77, tex_sz, _spec)
	else:
		_planet_tex = null

	if bool(_spec.get("has_moon", false)):
		_moon_tex = _paint_moon(seed_val + 313, 144, _spec.get("light_dir", Vector2(0.75, -0.55)) as Vector2)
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
		# Build 222: Inspect the real Orrery layout at the exact fleet contact coordinate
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
					elif kind_s == "asteroids":
						has_asteroids = true
		if blob.find("nebula") >= 0 or blob.find("dust") >= 0:
			has_nebula = true
		if blob.find("asteroid") >= 0 or blob.find("belt") >= 0 or blob.find("debris") >= 0 or blob.find("silesia") >= 0:
			has_asteroids = true
		if blob.find("basilisk") >= 0:
			# Medusa (Basilisk II): lush amber-clouded frontier world in close orbit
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
		has_rings = bool(local_override["has_rings"]) if local_override.has("has_rings") else (rng.randf() < 0.22)
		has_moon = bool(local_override["has_moon"]) if local_override.has("has_moon") else (rng.randf() < 0.55)
		if forced_style != "":
			planet_style = forced_style
			if not local_override.has("has_rings"):
				has_rings = false
		else:
			var orbit_styles: Array[String] = [
				"terran_manticore", "oceanic_archipelago", "desert_dune",
				"martian_rust", "cryo_europa", "jovian_amber", "neptunian_cobalt"
			]
			planet_style = orbit_styles[rng.randi_range(0, 3)] if inhabited else orbit_styles[rng.randi_range(0, orbit_styles.size() - 1)]
	elif scale_tier == "mid_system":
		planet_diam_frac = rng.randf_range(0.28, 0.44)
		planet_parallax = 0.048
		has_rings = bool(local_override["has_rings"]) if local_override.has("has_rings") else (rng.randf() < 0.58)
		has_moon = bool(local_override["has_moon"]) if local_override.has("has_moon") else (rng.randf() < 0.65)
		if forced_style != "":
			planet_style = forced_style
		else:
			var mid_styles: Array[String] = [
				"jovian_amber", "saturnian_gold", "neptunian_cobalt", "emerald_giant",
				"terran_manticore", "martian_rust", "volcanic_ember", "cryo_europa"
			]
			planet_style = mid_styles[rng.randi_range(0, mid_styles.size() - 1)]
			if planet_style == "saturnian_gold" or planet_style == "emerald_giant":
				has_rings = true
	else:
		has_planet = rng.randf() < 0.52
		planet_diam_frac = rng.randf_range(0.11, 0.18)
		planet_parallax = 0.032
		has_rings = has_planet and (rng.randf() < 0.50)
		has_moon = false
		var deep_styles: Array[String] = [
			"neptunian_cobalt", "saturnian_gold", "jovian_amber",
			"emerald_giant", "volcanic_ember", "cryo_europa", "martian_rust"
		]
		planet_style = deep_styles[rng.randi_range(0, deep_styles.size() - 1)]

	# 8 rich cosmic nebula palettes (deep & low-luminance so tactical ships & vectors stay razor-sharp)
	var neb_palettes: Array = [
		[Color(0.05, 0.16, 0.30), Color(0.16, 0.08, 0.26), Color(0.08, 0.18, 0.24)], # Sapphire & Nebula Violet
		[Color(0.05, 0.20, 0.24), Color(0.24, 0.14, 0.06), Color(0.10, 0.16, 0.26)], # Carina Teal & Gold Dust
		[Color(0.14, 0.08, 0.25), Color(0.25, 0.08, 0.15), Color(0.08, 0.12, 0.26)], # Orion Violet & Rose
		[Color(0.06, 0.18, 0.18), Color(0.08, 0.12, 0.28), Color(0.16, 0.20, 0.14)], # Veil Emerald & Indigo
		[Color(0.20, 0.07, 0.12), Color(0.06, 0.14, 0.28), Color(0.22, 0.14, 0.08)], # Trifid Crimson & Cobalt
		[Color(0.18, 0.11, 0.06), Color(0.10, 0.08, 0.20), Color(0.14, 0.16, 0.22)], # Horsehead Amber & Smoke
		[Color(0.04, 0.12, 0.24), Color(0.06, 0.18, 0.28), Color(0.08, 0.10, 0.20)], # Manticore Deep Azure
		[Color(0.06, 0.08, 0.15), Color(0.10, 0.08, 0.14), Color(0.08, 0.11, 0.18)], # Quiet Interstellar Void
	]
	var pal: Array = neb_palettes[rng.randi_range(0, neb_palettes.size() - 1)] as Array
	var neb_strength: float = 0.56 if has_nebula else (0.36 if scale_tier == "deep_space" else 0.26)

	return {
		"seed": seed_val,
		"scale_tier": scale_tier,
		"void_color": Color(0.007, 0.011, 0.022, 1.0),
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
		"sun_intensity": 0.58 if scale_tier != "deep_space" else 0.40,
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
		"has_asteroids": has_asteroids,
		"asteroid_density": 1.25 if has_asteroids else 0.0,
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


func _paint_nebula_and_galaxy(seed_val: int, spec: Dictionary) -> ImageTexture:
	var n_main := FastNoiseLite.new()
	n_main.seed = seed_val
	n_main.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_main.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_main.fractal_octaves = 4
	n_main.frequency = 0.013

	var n_detail := FastNoiseLite.new()
	n_detail.seed = seed_val + 409
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_detail.fractal_octaves = 3
	n_detail.frequency = 0.026

	var img_n1: Image = n_main.get_image(NEBULA_W, NEBULA_H)
	var img_n2: Image = n_detail.get_image(NEBULA_W, NEBULA_H)
	var out := Image.create_empty(NEBULA_W, NEBULA_H, false, Image.FORMAT_RGBA8)

	var col_a: Color = spec.get("neb_col_a", Color(0.06, 0.16, 0.30)) as Color
	var col_b: Color = spec.get("neb_col_b", Color(0.16, 0.08, 0.26)) as Color
	var band_col: Color = spec.get("neb_col_band", Color(0.10, 0.16, 0.26)) as Color
	var strength: float = float(spec.get("neb_strength", 0.34))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 17
	var band_slope: float = rng.randf_range(-0.62, 0.62)
	var band_offset: float = rng.randf_range(0.30, 0.70)

	for y in range(NEBULA_H):
		var vy: float = float(y) / float(NEBULA_H)
		for x in range(NEBULA_W):
			var vx: float = float(x) / float(NEBULA_W)
			var f1: float = img_n1.get_pixel(x, y).r
			var f2: float = img_n2.get_pixel(x, y).r

			var band_y: float = band_offset + (vx - 0.5) * band_slope + (f1 - 0.5) * 0.12
			var band_dist: float = absf(vy - band_y)
			var band_glow: float = exp(-band_dist * band_dist * 16.0) * (0.40 + 0.60 * f2) * 0.26

			var cloud_a: float = smoothstep(0.32, 0.84, f1) * strength
			var cloud_b: float = smoothstep(0.40, 0.88, f2) * strength * 0.82
			var dust_cut: float = clampf(1.0 - maxf(0.0, (0.40 - f1) * 1.9), 0.32, 1.0)

			var r: float = (col_a.r * cloud_a + col_b.r * cloud_b + band_col.r * band_glow) * dust_cut
			var g_c: float = (col_a.g * cloud_a + col_b.g * cloud_b + band_col.g * band_glow) * dust_cut
			var b: float = (col_a.b * cloud_a + col_b.b * cloud_b + band_col.b * band_glow) * dust_cut
			var a: float = clampf((cloud_a + cloud_b * 0.88 + band_glow) * dust_cut, 0.0, 0.72)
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


func _paint_planet(seed_val: int, sz: int, spec: Dictionary) -> ImageTexture:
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

	# Generate 3 seamless/rich C++ noise maps at full resolution for crisp domain-warped shading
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

	# Theme palettes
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
		_:
			# terran_manticore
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

			# Ring calculation (back half behind planet, front half in front)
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

			# Soft outer Rayleigh + Mie atmospheric halo
			if dist > p_rad * 0.97 and dist < p_rad * 1.17:
				var h_t: float = clampf((dist - p_rad * 0.97) / (p_rad * 0.20), 0.0, 1.0)
				var glow: float = pow(1.0 - h_t, 2.8)
				var dir_dot: float = clampf((px_f * l2.x + py_f * l2.y) / maxf(1.0, dist) * 0.62 + 0.44, 0.06, 1.0)
				var a_halo := Color(atmo_c.r, atmo_c.g, atmo_c.b, glow * dir_dot * 0.50)
				out_c = _alpha_over(a_halo, out_c)

			# Planet sphere surface
			if dist <= p_rad:
				var nx: float = px_f / p_rad
				var ny: float = py_f / p_rad
				var nz: float = sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
				var norm := Vector3(nx, ny, nz)

				# True spherical longitude/latitude projection (eliminates flat orthographic stretching)
				var lon_u: float = atan2(nx, nz) / TAU + 0.5 + spin_off
				var lat_v: float = asin(clampf(ny, -1.0, 1.0)) / PI + 0.5

				var n_base: float = _sample_bilinear(surf_img, lon_u, lat_v, nw_f, nh_f)
				var n_fine: float = _sample_bilinear(det_img, lon_u * 1.8, lat_v * 1.8, nw_f, nh_f)
				# Domain-warped cloud sampling for realistic swirling weather fronts
				var warp_u: float = lon_u + (n_base - 0.5) * 0.14
				var warp_v: float = clampf(lat_v + (n_fine - 0.5) * 0.10, 0.0, 1.0)
				var c_val: float = _sample_bilinear(cloud_img, warp_u, warp_v, nw_f, nh_f)

				var elev: float = n_base * 0.72 + n_fine * 0.28
				var surf_col: Color = deep_c
				var is_ocean: bool = false

				if is_gas:
					# Multi-band turbulent gas giant with smooth swirling eddies
					var lat_band: float = lat_v * 11.5 + (n_base - 0.5) * 1.65 + (n_fine - 0.5) * 0.55
					var b1: float = 0.5 + 0.5 * sin(lat_band * PI)
					var b2: float = 0.5 + 0.5 * cos(lat_band * 2.3 * PI + n_base * 3.0)
					surf_col = deep_c.lerp(shallow_c, b1)
					surf_col = surf_col.lerp(land_low, smoothstep(0.30, 0.78, b2))
					surf_col = surf_col.lerp(land_mid, smoothstep(0.55, 0.92, c_val) * 0.65)
					# Subtle oval anticyclone storm on Jovian/Neptunian giants
					var storm_dx: float = (lon_u - (0.58 + spin_off)) * 6.5
					var storm_dy: float = (lat_v - 0.62) * 12.0
					var storm_d: float = sqrt(storm_dx * storm_dx + storm_dy * storm_dy)
					if storm_d < 1.0:
						var sw: float = smoothstep(1.0, 0.15, storm_d)
						surf_col = surf_col.lerp(land_high, sw * 0.62)
				elif style == "cryo_europa":
					# Smooth fractured ice shell with dark tectonic lineae
					surf_col = land_low.lerp(land_high, smoothstep(0.25, 0.85, n_base))
					var crack: float = smoothstep(0.76, 0.93, n_fine)
					surf_col = surf_col.lerp(deep_c, crack * 0.65)
				elif style == "volcanic_ember":
					surf_col = deep_c.lerp(land_mid, smoothstep(0.25, 0.80, elev))
					surf_col = surf_col.lerp(land_high, smoothstep(0.68, 0.92, elev) * 0.6)
				else:
					# Smooth anti-aliased biome blending (zero jagged contour steps!)
					var sea_lvl: float = 0.54 if style == "oceanic_archipelago" else (0.28 if (style == "martian_rust" or style == "desert_dune") else 0.49)
					var coast_t: float = smoothstep(sea_lvl - 0.04, sea_lvl + 0.03, elev)
					var ocean_c: Color = deep_c.lerp(shallow_c, smoothstep(sea_lvl - 0.16, sea_lvl, elev))
					var land_c: Color = land_low.lerp(land_mid, smoothstep(sea_lvl + 0.03, sea_lvl + 0.16, elev))
					land_c = land_c.lerp(land_high, smoothstep(sea_lvl + 0.16, sea_lvl + 0.30, elev))
					surf_col = ocean_c.lerp(land_c, coast_t)
					is_ocean = (coast_t < 0.25) and has_ocean_spec
					# Soft polar frost caps
					var pole_f: float = smoothstep(0.76, 0.90, absf(ny) + (n_base - 0.5) * 0.10)
					if pole_f > 0.01:
						surf_col = surf_col.lerp(Color(0.86, 0.91, 0.96), pole_f * 0.78)

				# Day / night terminator with subtle sunset twilight warmth
				var ndotl: float = norm.dot(light3)
				var diffuse: float = smoothstep(-0.12, 0.78, ndotl)
				var lit: float = 0.038 + diffuse * 0.88

				# Subtle ocean specular sun glint
				var spec_add: float = 0.0
				if is_ocean and ndotl > 0.05:
					var ndoth: float = maxf(0.0, norm.dot(half_vec))
					spec_add = pow(ndoth, 28.0) * 0.24 * diffuse

				# Cloud layer with soft alpha & faint surface cloud shadow
				var cloud_alpha: float = 0.0
				if has_clouds:
					var cloud_thresh: float = 0.56 if style == "desert_dune" else 0.48
					cloud_alpha = smoothstep(cloud_thresh, cloud_thresh + 0.26, c_val) * (0.45 if style == "desert_dune" else 0.74)
					if cloud_alpha > 0.02:
						# Darken ground slightly under thick clouds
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

				# Warm atmospheric scattering right along the twilight terminator band
				var twi: float = exp(-pow((ndotl - 0.02) / 0.13, 2.0)) * (0.35 + 0.65 * (1.0 - nz))
				shaded = shaded.lerp(twilight_c, clampf(twi * 0.26, 0.0, 0.30))

				# Crisp 1-pixel warm city-light pinpricks on night-side land of inhabited worlds
				if inhabited and not is_gas and ndotl < -0.08 and elev > 0.51 and elev < 0.68 and cloud_alpha < 0.35:
					var h_city: float = _hash_2d(x, y, seed_val + 99)
					var cluster_mask: float = smoothstep(0.56, 0.74, n_fine)
					if h_city > (0.985 - cluster_mask * 0.035):
						var night_f: float = smoothstep(-0.08, -0.30, ndotl) * (1.0 - cloud_alpha * 1.6)
						var ci: float = clampf(night_f * 0.62, 0.0, 0.65)
						shaded = Color(
							clampf(shaded.r + 1.00 * ci, 0.0, 1.0),
							clampf(shaded.g + 0.78 * ci, 0.0, 1.0),
							clampf(shaded.b + 0.40 * ci, 0.0, 1.0),
							1.0
						)
				elif style == "volcanic_ember" and ndotl < 0.12 and n_fine > 0.78:
					# Subtle glowing magma veins on volcanic night side
					var lava_i: float = smoothstep(0.78, 0.94, n_fine) * smoothstep(0.12, -0.22, ndotl) * 0.70
					shaded = Color(
						clampf(shaded.r + 1.00 * lava_i, 0.0, 1.0),
						clampf(shaded.g + 0.34 * lava_i, 0.0, 1.0),
						clampf(shaded.b + 0.06 * lava_i, 0.0, 1.0),
						1.0
					)

				# Fresnel Rayleigh atmospheric limb glow
				var fresnel: float = pow(1.0 - nz, 2.8)
				var rim_lit: float = clampf(ndotl + 0.34, 0.05, 1.0)
				shaded = shaded.lerp(atmo_c, clampf(fresnel * rim_lit * 0.74, 0.0, 0.80))

				var edge_aa: float = clampf((p_rad - dist) * 0.95, 0.0, 1.0)
				shaded.a = edge_aa
				out_c = _alpha_over(shaded, out_c)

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

	return ImageTexture.create_from_image(img)


func _paint_asteroid_belt(seed_val: int, l2: Vector2, density: float) -> ImageTexture:
	var img := Image.create_empty(ASTEROID_W, ASTEROID_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var count: int = int(round(40.0 * clampf(density, 0.5, 1.8)))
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

	# Determine real Orrery contact position (midpoint of participating fleets)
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
		# Fallback for siege/station encounters without explicit fleet sys_pos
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
		out["planet_style"] = _map_orrery_planet_style(ptype, ringed)
		out["has_rings"] = ringed
		out["has_moon"] = int(nearest_planet.get("moons", 0)) >= 1
		out["inhabited"] = bool(nearest_planet.get("habitable", false)) or bool(nearest_planet.get("primary", false))

	# Check Orrery hazard annotations (asteroid belt / dust nebula)
	var hazards: Array = orrery.get("hazards", []) as Array
	for hz_item in hazards:
		var hz_s: String = str(hz_item).to_lower()
		if hz_s.find("asteroid") >= 0 or hz_s.find("belt") >= 0 or hz_s.find("debris") >= 0:
			out["has_asteroids"] = true
		if hz_s.find("nebula") >= 0 or hz_s.find("dust") >= 0:
			out["has_nebula"] = true

	return out
