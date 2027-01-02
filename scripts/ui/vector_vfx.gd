# Build 104: Modern Vector Graphics, GPU HDR 2D Bloom, Additive Neon Layer, Reactive Warp Grid,
# Persistent Hull Breaches, Active Hull Fires/Venting/Close-Zoom Bodies, and Multi-Piece Ship Breakup.
class_name VectorVfx
extends RefCounted

const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")
const ShipBreakupVfxType = preload("res://scripts/combat/ship_breakup_vfx.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const ShipSpriteLayerType = preload("res://scripts/ui/ship_sprite_layer.gd")
const Ship3DLayerType = preload("res://scripts/ui/ship_3d_layer.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const SHOCKWAVE_SHADER = preload("res://shaders/shockwave_overlay.gdshader")
const SPACE_NEBULA_SHADER = preload("res://shaders/space_nebula_backdrop.gdshader")

const MAX_BREACHES_PER_SHIP := 14
const MAX_EMBERS := 800
const MAX_VENT_BODIES := 90
const MAX_WRECK_CHUNKS := 80
const MAX_WARP_WAVES := 16
const MAX_IMPACT_PUFFS := 96
const CLOSE_ZOOM_PX := 32.0        # zoom threshold for venting frost & tumbling EVA/crew silhouettes
const BREACH_COOL_S := 18.0        # molten crater rim cools to scorched steel over 18 s


class NeonCanvas:
	extends Node2D
	var owner_vfx

	func _draw() -> void:
		if owner_vfx != null:
			owner_vfx.draw_neon_layer(self)


class ShockwaveCanvas:
	extends Node2D
	var vp_size := Vector2(1920.0, 1080.0)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, vp_size), Color.WHITE)


class VignetteCanvas:
	extends Node2D
	var vp_size := Vector2(1920.0, 1080.0)
	var vignette_tex: Texture2D = null

	func _draw() -> void:
		if vignette_tex != null:
			draw_texture_rect(vignette_tex, Rect2(Vector2.ZERO, vp_size), false)


class NebulaBackdropCanvas:
	extends Node2D
	var vp_size := Vector2(1920.0, 1080.0)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, vp_size), Color.WHITE)


class BackdropCompositeCanvas:
	extends Node2D
	var draw_cb: Callable = Callable()

	func _draw() -> void:
		if draw_cb.is_valid():
			draw_cb.call(self)


class LabelOverlayCanvas:
	extends Node2D
	var host_ctrl: Control = null

	func _draw() -> void:
		if host_ctrl != null and host_ctrl.tactical_map_draw_ops != null:
			host_ctrl.tactical_map_draw_ops.draw_deferred_ship_labels(self)


var g: Control
var world_env: WorldEnvironment
var ship_sprite_layer: ShipSpriteLayerType
var ship_3d_layer: Ship3DLayerType
var neon_canvas: NeonCanvas
var back_buffer_copy: BackBufferCopy
var shockwave_canvas: ShockwaveCanvas
var vignette_canvas: VignetteCanvas
var nebula_vp: SubViewport = null
var nebula_sprite: Sprite2D = null
var nebula_canvas: NebulaBackdropCanvas
var backdrop_vp: SubViewport = null
var backdrop_canvas: BackdropCompositeCanvas = null
var backdrop_sprite: Sprite2D = null
var label_overlay_canvas: LabelOverlayCanvas
var shockwave_mat: ShaderMaterial
var vignette_mat: ShaderMaterial
var vignette_tex: ImageTexture = null
var nebula_mat: ShaderMaterial
var _last_neb_vp_size := Vector2i.ZERO
var _nebula_gen: int = 0
var _last_backdrop_sig: String = ""
var _last_backdrop_vp_size := Vector2i.ZERO
var breakup_vfx: ShipBreakupVfxType = ShipBreakupVfxType.new()
var bloom_enabled := false
var warp_grid_enabled := true

# Camera snapshot synced each frame from playtest._draw()
var cam_mid_world := Vector2.ZERO
var cam_mid_screen := Vector2.ZERO
var cam_px := 10.0
var cam_map_h := 600.0
var visual_time := 0.0
var _shake_time := 0.0
var idle_redraw_accum := 0.0
var _last_nebula_sig: String = ""
var _last_vignette_size: Vector2 = Vector2.ZERO
var _last_neon_sig: String = ""

# Persistent hull damage & breakup state (reset each battle)
var breaches_by_ship: Dictionary = {}   # ship_id -> Array of breach dicts
var embers: Array = []                  # trailing fire sparks & molten droplets from breaches & wrecks
var ember_cursor := 0
var vent_bodies: Array = []             # close-zoom venting atmosphere puffs & tumbling EVA silhouettes
var vent_cursor := 0
var wreck_chunks: Array = []            # multi-piece broken vector hull sections of destroyed ships
var wrecked_ship_ids: Dictionary = {}   # ship_id -> true (suppresses legacy grey circle)
var warp_waves: Array = []              # Geometry Wars space-time ripple impulses
var impact_puffs: Array = []            # tactile contained dust/vapor puffs + core flash on hull impact
var puff_cursor := 0
var vfx_rng := RandomNumberGenerator.new()
# Build 421 / Build 424: Reusable indexed-triangle & warp-grid buffers + contrail color cache.
var _ct_pts := PackedVector2Array()
var _ct_cols := PackedColorArray()
var _ct_idx := PackedInt32Array()
var _warp_flat_pts := PackedVector2Array()
var _contrail_col_cache: Dictionary = {}
var _contrail_col_fleet_cnt: int = -1

static var _unit_circle_cache: Dictionary = {}


static func unit_circle(segs: int) -> PackedVector2Array:
	var n := maxi(3, segs)
	if _unit_circle_cache.has(n):
		return _unit_circle_cache[n] as PackedVector2Array
	var pts := PackedVector2Array()
	pts.resize(n + 1)
	var step := TAU / float(n)
	for i in range(n):
		var a := step * float(i)
		pts[i] = Vector2(cos(a), sin(a))
	pts[n] = pts[0]
	_unit_circle_cache[n] = pts
	return pts


func _init(host: Control = null) -> void:
	g = host
	vfx_rng.seed = 19050104


func set_battle_seed(seed_val: int) -> void:
	var base_s: int = absi(seed_val) if seed_val != 0 else 19050104
	vfx_rng.seed = absi(base_s ^ 0x517CC1B7)
	if breakup_vfx != null:
		breakup_vfx.set_seed(absi(base_s ^ 0x2F6E2B1))


func reset() -> void:
	breaches_by_ship = {}
	embers = []
	ember_cursor = 0
	vent_bodies = []
	vent_cursor = 0
	wreck_chunks = []
	wrecked_ship_ids = {}
	warp_waves = []
	impact_puffs = []
	puff_cursor = 0
	_shake_time = 0.0
	_last_nebula_sig = ""
	_last_backdrop_sig = ""
	_last_vignette_size = Vector2.ZERO
	_last_neon_sig = ""
	_contrail_col_cache.clear()
	_contrail_col_fleet_cnt = -1
	if breakup_vfx != null:
		breakup_vfx.reset()
	if ship_sprite_layer != null:
		ship_sprite_layer.clear_all()
	if ship_3d_layer != null:
		ship_3d_layer.clear_all()
	if back_buffer_copy != null:
		back_buffer_copy.visible = false
	if shockwave_canvas != null:
		shockwave_canvas.visible = false
	if vignette_canvas != null:
		vignette_canvas.visible = false
	set_nebula_visible(false)
	if label_overlay_canvas != null:
		label_overlay_canvas.queue_redraw()


func trim_battle_pools(warm_floor: int = 4) -> void:
	if ship_3d_layer != null:
		ship_3d_layer.trim_unused_pools(warm_floor)


func shutdown() -> void:
	reset()
	trim_battle_pools(0)
	if neon_canvas != null and is_instance_valid(neon_canvas):
		neon_canvas.owner_vfx = null
	if label_overlay_canvas != null and is_instance_valid(label_overlay_canvas):
		label_overlay_canvas.host_ctrl = null
	shockwave_mat = null
	vignette_mat = null
	vignette_tex = null
	nebula_mat = null
	nebula_sprite = null
	nebula_vp = null
	if backdrop_canvas != null:
		backdrop_canvas.draw_cb = Callable()
	backdrop_canvas = null
	backdrop_sprite = null
	backdrop_vp = null
	_last_neb_vp_size = Vector2i.ZERO
	_last_backdrop_vp_size = Vector2i.ZERO
	_last_backdrop_sig = ""
	_last_nebula_sig = ""
	_last_vignette_size = Vector2.ZERO
	_last_neon_sig = ""
	g = null


static func _build_vignette_texture() -> ImageTexture:
	const SZ := 128
	var img: Image = Image.create_empty(SZ, SZ, false, Image.FORMAT_RGBA8)
	var inv_max: float = 1.0 / float(SZ - 1)
	for py in range(SZ):
		var vy: float = float(py) * inv_max * 2.0 - 1.0
		for px in range(SZ):
			var vx: float = (float(px) * inv_max * 2.0 - 1.0) * 1.15
			var d: float = sqrt(vx * vx + vy * vy)
			var t: float = clampf((d - 0.68) / (1.48 - 0.68), 0.0, 1.0)
			var vig: float = t * t * (3.0 - 2.0 * t)
			img.set_pixel(px, py, Color(0.012, 0.022, 0.042, vig * 0.26))
	return ImageTexture.create_from_image(img)


func set_nebula_visible(on: bool) -> void:
	if backdrop_sprite != null:
		backdrop_sprite.visible = on
	if nebula_sprite != null:
		nebula_sprite.visible = on
	if not on:
		if nebula_vp != null:
			nebula_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if backdrop_vp != null:
			backdrop_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ---------- GPU HDR 2D Bloom & Additive Neon Layer Setup ----------

func setup_gpu_bloom() -> void:
	if g == null:
		return
	bloom_enabled = GameSettingsType.hdr_bloom_enabled()
	var vp: Viewport = g.get_viewport()
	if vp != null:
		vp.use_hdr_2d = bloom_enabled
	if world_env == null:
		world_env = WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_CANVAS
		# Build 398 (Packet 05): Unified main-viewport ACES tonemap, 5-mip optical HDR bloom & subtle filmic grade
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = 1.08
		env.tonemap_white = 4.5
		env.glow_enabled = bloom_enabled
		env.glow_normalized = true
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_hdr_threshold = 1.12
		env.glow_hdr_scale = 1.5
		env.glow_intensity = 0.56
		env.glow_strength = 0.88
		env.glow_bloom = 0.0
		env.set_glow_level(0, 0.0)
		env.set_glow_level(1, 0.60)
		env.set_glow_level(2, 0.85)
		env.set_glow_level(3, 0.45)
		env.set_glow_level(4, 0.0)
		env.adjustment_enabled = true
		env.adjustment_brightness = 1.02
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.08
		world_env.environment = env
		g.add_child(world_env)
	if ship_sprite_layer == null:
		ship_sprite_layer = ShipSpriteLayerType.new()
		ship_sprite_layer.name = "ShaderShipSpriteLayer"
		g.add_child(ship_sprite_layer)
	if ship_3d_layer == null:
		ship_3d_layer = Ship3DLayerType.new()
		ship_3d_layer.name = "Ship3DLayer"
		ship_3d_layer.set_hdr_passthrough(bloom_enabled)
		g.add_child(ship_3d_layer)
	if neon_canvas == null:
		neon_canvas = NeonCanvas.new()
		neon_canvas.owner_vfx = self
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		neon_canvas.material = mat
		g.add_child(neon_canvas)
	if back_buffer_copy == null:
		back_buffer_copy = BackBufferCopy.new()
		back_buffer_copy.name = "ShockwaveBackBuffer"
		back_buffer_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		back_buffer_copy.visible = false
		g.add_child(back_buffer_copy)
	if shockwave_canvas == null:
		shockwave_canvas = ShockwaveCanvas.new()
		shockwave_canvas.name = "ShockwaveOverlay"
		shockwave_mat = ShaderMaterial.new()
		shockwave_mat.shader = SHOCKWAVE_SHADER
		shockwave_canvas.material = shockwave_mat
		shockwave_canvas.visible = false
		g.add_child(shockwave_canvas)
	if vignette_canvas == null:
		vignette_canvas = VignetteCanvas.new()
		vignette_canvas.name = "TacticalVignetteOverlay"
		vignette_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if vignette_tex == null:
			vignette_tex = _build_vignette_texture()
		vignette_canvas.vignette_tex = vignette_tex
		vignette_canvas.visible = false
		g.add_child(vignette_canvas)
	if nebula_vp == null:
		nebula_vp = SubViewport.new()
		nebula_vp.name = "SpaceNebulaSubViewport"
		nebula_vp.transparent_bg = false
		nebula_vp.use_hdr_2d = false
		nebula_vp.msaa_2d = Viewport.MSAA_DISABLED
		nebula_vp.handle_input_locally = false
		nebula_vp.gui_disable_input = true
		nebula_vp.size = Vector2i(960, 540)
		nebula_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		g.add_child(nebula_vp)
	if nebula_canvas == null:
		nebula_canvas = NebulaBackdropCanvas.new()
		nebula_canvas.name = "SpaceNebulaBackdrop"
		nebula_canvas.vp_size = Vector2(960.0, 540.0)
		nebula_mat = ShaderMaterial.new()
		nebula_mat.shader = SPACE_NEBULA_SHADER
		nebula_canvas.material = nebula_mat
		nebula_vp.add_child(nebula_canvas)
	if backdrop_vp == null:
		backdrop_vp = SubViewport.new()
		backdrop_vp.name = "BattlespaceBackdropSubViewport"
		backdrop_vp.transparent_bg = false
		backdrop_vp.use_hdr_2d = false
		backdrop_vp.msaa_2d = Viewport.MSAA_DISABLED
		backdrop_vp.handle_input_locally = false
		backdrop_vp.gui_disable_input = true
		backdrop_vp.size = Vector2i(1280, 720)
		backdrop_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		g.add_child(backdrop_vp)
	if nebula_sprite == null:
		nebula_sprite = Sprite2D.new()
		nebula_sprite.name = "SpaceNebulaComposite"
		nebula_sprite.centered = false
		nebula_sprite.position = Vector2.ZERO
		nebula_sprite.texture = nebula_vp.get_texture()
		nebula_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		nebula_sprite.visible = true
		backdrop_vp.add_child(nebula_sprite)
	if backdrop_canvas == null:
		backdrop_canvas = BackdropCompositeCanvas.new()
		backdrop_canvas.name = "BattlespaceBackdropCanvas"
		backdrop_vp.add_child(backdrop_canvas)
	if backdrop_sprite == null:
		backdrop_sprite = Sprite2D.new()
		backdrop_sprite.name = "BattlespaceBackdropComposite"
		backdrop_sprite.centered = false
		backdrop_sprite.position = Vector2.ZERO
		backdrop_sprite.texture = backdrop_vp.get_texture()
		backdrop_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		backdrop_sprite.show_behind_parent = true
		backdrop_sprite.z_index = -10
		backdrop_sprite.visible = false
		g.add_child(backdrop_sprite)
	if label_overlay_canvas == null:
		label_overlay_canvas = LabelOverlayCanvas.new()
		label_overlay_canvas.name = "TacticalLabelOverlay"
		label_overlay_canvas.host_ctrl = g
		g.add_child(label_overlay_canvas)
	# Deterministic z-order strictly behind all HUD Controls:
	# 0: backdrop_sprite (z=-10, behind playtest._draw) | nebula_vp before backdrop_vp for same-frame texture dependency
	# 1: ship_sprite_layer | 2: ship_3d_layer | 3: titanic_vfx_layer | 4: neon_canvas | 5: BackBufferCopy | 6: ShockwaveOverlay | 7: VignetteOverlay | 8: LabelOverlayCanvas
	g.move_child(backdrop_sprite, 0)
	g.move_child(nebula_vp, 1)
	g.move_child(backdrop_vp, 2)
	g.move_child(ship_sprite_layer, 3)
	g.move_child(ship_3d_layer, 4)
	var next_idx: int = 5
	if g.titanic_vfx_layer != null and g.titanic_vfx_layer.get_parent() == g:
		g.move_child(g.titanic_vfx_layer, next_idx)
		next_idx += 1
	g.move_child(neon_canvas, next_idx)
	g.move_child(back_buffer_copy, next_idx + 1)
	g.move_child(shockwave_canvas, next_idx + 2)
	g.move_child(vignette_canvas, next_idx + 3)
	g.move_child(label_overlay_canvas, next_idx + 4)


func set_bloom_enabled(on: bool) -> void:
	bloom_enabled = on
	if g != null:
		var vp: Viewport = g.get_viewport()
		if vp != null:
			vp.use_hdr_2d = on
	if ship_3d_layer != null:
		ship_3d_layer.set_hdr_passthrough(on)
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = on
	_last_neon_sig = ""
	if neon_canvas != null:
		neon_canvas.queue_redraw()


func set_warp_grid_enabled(on: bool) -> void:
	warp_grid_enabled = on
	if g != null:
		g.queue_redraw()


func sync_overlay(mid_world: Vector2, mid_screen: Vector2, px: float, map_h: float) -> void:
	cam_mid_world = mid_world
	cam_mid_screen = mid_screen
	cam_px = px
	cam_map_h = map_h
	var show_battle_vfx: bool = not bool(g.replay_mode) and str(g.state) != "edit_scenario" and (g.main_menu_ui == null or not bool(g.main_menu_ui.visible)) and (g.strategic_ui == null or not bool(g.strategic_ui.visible))
	if ship_sprite_layer != null:
		ship_sprite_layer.visible = show_battle_vfx
	if ship_3d_layer != null:
		ship_3d_layer.visible = show_battle_vfx
	if neon_canvas != null:
		var was_neon_vis: bool = neon_canvas.visible
		neon_canvas.visible = show_battle_vfx
		if neon_canvas.visible:
			var cur_state_v: String = str(g.state)
			var neon_sig: String = "%d,%d|%d,%d|%.2f|%.0f|%.3f|%.3f|%d|%d|%d|%d|%d|%d|%d|%s" % [
				roundi(mid_world.x * 4.0),
				roundi(mid_world.y * 4.0),
				roundi(mid_screen.x * 2.0),
				roundi(mid_screen.y * 2.0),
				px,
				map_h,
				visual_time,
				float(g.game_time),
				1 if bloom_enabled else 0,
				(g.beam_effects as Array).size(),
				(g.laser_head_effects as Array).size(),
				(g.explosion_effects as Array).size(),
				embers.size(),
				warp_waves.size(),
				wreck_chunks.size(),
				cur_state_v,
			]
			if cur_state_v == "exec" or not was_neon_vis or neon_sig != _last_neon_sig:
				_last_neon_sig = neon_sig
				neon_canvas.queue_redraw()
	if vignette_canvas != null:
		var was_vig_vis: bool = vignette_canvas.visible
		vignette_canvas.visible = show_battle_vfx
		if vignette_canvas.visible:
			var vp_sz_v: Vector2 = g.size
			if not was_vig_vis or vp_sz_v != _last_vignette_size:
				_last_vignette_size = vp_sz_v
				vignette_canvas.vp_size = vp_sz_v
				vignette_canvas.queue_redraw()
	if nebula_sprite != null:
		set_nebula_visible(show_battle_vfx)
	if label_overlay_canvas != null:
		label_overlay_canvas.visible = show_battle_vfx
		if label_overlay_canvas.visible:
			label_overlay_canvas.queue_redraw()


func sync_nebula_backdrop(vp_size: Vector2, spec: Dictionary, mid_world: Vector2, sim_time: float, intensity: float) -> bool:
	if nebula_vp == null or nebula_canvas == null or nebula_sprite == null or nebula_mat == null:
		return false
	var sz := Vector2(maxf(64.0, vp_size.x), maxf(64.0, vp_size.y))
	var target_vp := Vector2i(clampi(roundi(sz.x * 0.5), 480, 960), clampi(roundi(sz.y * 0.5), 270, 540))
	nebula_sprite.visible = true
	var seed_f: float = float(absi(int(spec.get("seed", 1905))) % 10000)
	var void_col: Color = spec.get("void_color", Color(0.024, 0.055, 0.082, 1.0)) as Color
	var neb_a: Color = spec.get("neb_col_a", Color(0.09, 0.22, 0.34, 1.0)) as Color
	var neb_b: Color = spec.get("neb_col_b", Color(0.24, 0.16, 0.30, 1.0)) as Color
	var neb_band: Color = spec.get("neb_col_band", Color(0.32, 0.28, 0.24, 1.0)) as Color
	var neb_str: float = float(spec.get("neb_strength", 0.48))
	var clamped_int: float = clampf(intensity, 0.45, 1.35)
	var cam_off := Vector2(mid_world.x * 0.00055, mid_world.y * 0.00055)
	var neb_sig: String = "%dx%d|%.0f|%.3f|%.3f|%.4f,%.4f|%.3f|%s|%s|%s|%s" % [
		target_vp.x,
		target_vp.y,
		seed_f,
		clamped_int,
		sim_time,
		cam_off.x,
		cam_off.y,
		neb_str,
		void_col.to_html(false),
		neb_a.to_html(false),
		neb_b.to_html(false),
		neb_band.to_html(false),
	]
	if neb_sig == _last_nebula_sig and target_vp == _last_neb_vp_size:
		nebula_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return false
	_last_nebula_sig = neb_sig
	_nebula_gen += 1
	if target_vp != _last_neb_vp_size:
		_last_neb_vp_size = target_vp
		nebula_vp.size = target_vp
	var target_vp_f := Vector2(target_vp)
	nebula_canvas.vp_size = target_vp_f
	nebula_mat.set_shader_parameter("u_void_col", void_col)
	nebula_mat.set_shader_parameter("u_neb_a", neb_a)
	nebula_mat.set_shader_parameter("u_neb_b", neb_b)
	nebula_mat.set_shader_parameter("u_neb_band", neb_band)
	nebula_mat.set_shader_parameter("u_neb_strength", neb_str)
	nebula_mat.set_shader_parameter("u_intensity", clamped_int)
	nebula_mat.set_shader_parameter("u_seed", seed_f)
	nebula_mat.set_shader_parameter("u_sim_time", sim_time)
	nebula_mat.set_shader_parameter("u_cam_offset", cam_off)
	nebula_mat.set_shader_parameter("u_aspect", sz.x / sz.y)
	nebula_mat.set_shader_parameter("u_vp_size", target_vp_f)
	nebula_mat.set_shader_parameter("u_band_slope", clampf(sin(seed_f * 0.17) * 0.42, -0.45, 0.45))
	nebula_mat.set_shader_parameter("u_band_offset", 0.36 + fmod(seed_f * 0.037, 0.28))
	nebula_canvas.queue_redraw()
	nebula_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true


func sync_battlespace_backdrop(vp_size: Vector2, sig: String, draw_cb: Callable) -> bool:
	if backdrop_vp == null or backdrop_canvas == null or backdrop_sprite == null:
		return false
	var sz := Vector2(maxf(64.0, vp_size.x), maxf(64.0, vp_size.y))
	var target_vp := Vector2i(clampi(roundi(sz.x), 480, 1920), clampi(roundi(sz.y), 270, 1080))
	backdrop_sprite.visible = true
	backdrop_sprite.scale = Vector2(sz.x / float(target_vp.x), sz.y / float(target_vp.y))
	if nebula_sprite != null and nebula_vp != null and nebula_vp.size.x > 0 and nebula_vp.size.y > 0:
		nebula_sprite.scale = Vector2(float(target_vp.x) / float(nebula_vp.size.x), float(target_vp.y) / float(nebula_vp.size.y))
	var full_sig: String = "%dx%d|%d|%s" % [target_vp.x, target_vp.y, _nebula_gen, sig]
	if full_sig == _last_backdrop_sig and target_vp == _last_backdrop_vp_size:
		backdrop_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return true
	_last_backdrop_sig = full_sig
	if target_vp != _last_backdrop_vp_size:
		_last_backdrop_vp_size = target_vp
		backdrop_vp.size = target_vp
	backdrop_canvas.draw_cb = draw_cb
	backdrop_canvas.queue_redraw()
	backdrop_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true


func has_wreck(ship_id: String) -> bool:
	return wrecked_ship_ids.has(ship_id)


# ---------- Pure Geometry & Breach Builders (Headlessly Testable) ----------

# Build 106: Liang-Barsky 2D segment-to-rect clipper so zoomed-in dashed links never emit
# thousands of off-screen dashes. Returns [p0, p1] if visible, or [] if completely outside rect.
static func clip_segment_to_rect(a: Vector2, b: Vector2, rect: Rect2) -> Array:
	var dx := b.x - a.x
	var dy := b.y - a.y
	var t0 := 0.0
	var t1 := 1.0
	var p_arr := PackedFloat32Array([-dx, dx, -dy, dy])
	var q_arr := PackedFloat32Array([a.x - rect.position.x, rect.end.x - a.x, a.y - rect.position.y, rect.end.y - a.y])
	for i in range(4):
		var p: float = p_arr[i]
		var q: float = q_arr[i]
		if absf(p) < 0.00001:
			if q < 0.0:
				return []
		else:
			var r := q / p
			if p < 0.0:
				if r > t1:
					return []
				if r > t0:
					t0 = r
			else:
				if r < t0:
					return []
				if r < t1:
					t1 = r
	return [a + Vector2(dx, dy) * t0, a + Vector2(dx, dy) * t1]


# Build 106: true only if a circle's perimeter can intersect `rect` (skips huge zoomed-in arcs
# whose center is inside the screen and whose perimeter lies completely outside all 4 corners).
static func circle_perimeter_intersects_rect(center: Vector2, radius: float, rect: Rect2) -> bool:
	if radius <= 0.5:
		return false
	var near_x := clampf(center.x, rect.position.x, rect.end.x)
	var near_y := clampf(center.y, rect.position.y, rect.end.y)
	var near_dx := center.x - near_x
	var near_dy := center.y - near_y
	if near_dx * near_dx + near_dy * near_dy > radius * radius:
		return false
	var far_x := maxf(absf(center.x - rect.position.x), absf(center.x - rect.end.x))
	var far_y := maxf(absf(center.y - rect.position.y), absf(center.y - rect.end.y))
	if far_x * far_x + far_y * far_y < radius * radius:
		return false
	return true


static func make_jagged_crater(radius_frac: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 9
	for i in range(n):
		var a := TAU * float(i) / float(n)
		var rr := radius_frac * rng.randf_range(0.62, 1.28)
		pts.append(Vector2(cos(a) * rr, sin(a) * rr))
	return pts


static func breach_local_anchor(side: String, heft: float, rng: RandomNumberGenerator) -> Vector2:
	var fwd := lerpf(0.26, 0.40, heft)
	var waist := lerpf(0.08, 0.15, heft)
	var x := rng.randf_range(-0.85, 0.85)
	var edge_y := fwd if absf(x) > 0.48 else waist
	match side:
		"port":
			return Vector2(x, -edge_y * rng.randf_range(0.75, 1.05))
		"starboard":
			return Vector2(x, edge_y * rng.randf_range(0.75, 1.05))
		"forward", "fore":
			return Vector2(rng.randf_range(0.62, 0.96), rng.randf_range(-fwd * 0.7, fwd * 0.7))
		"aft":
			return Vector2(rng.randf_range(-0.96, -0.62), rng.randf_range(-fwd * 0.7, fwd * 0.7))
	var sign_y := -1.0 if rng.randf() < 0.5 else 1.0
	return Vector2(x, sign_y * edge_y * rng.randf_range(0.45, 0.95))


# Splits a ship's Honorverse dumbbell silhouette into 3-4 jagged hull sections for multi-piece breakup.
static func make_wreck_polygons(tons: int, exploded: bool, rng: RandomNumberGenerator) -> Array:
	var h := ShipSilhouetteType.heft(tons)
	var fwd := lerpf(0.26, 0.40, h)
	var aft := fwd * 0.86
	var waist := lerpf(0.08, 0.15, h)
	var head := lerpf(0.36, 0.30, h)
	var fwd_s := 1.0 - head
	var aft_s := -1.0 + head * 0.9
	var jag := func(x_base: float, y_lo: float, y_hi: float) -> Array:
		var out: Array = []
		var steps := 3
		for k in range(steps + 1):
			var yf := lerpf(y_lo, y_hi, float(k) / float(steps))
			var xf := x_base + rng.randf_range(-0.09, 0.09)
			out.append(Vector2(xf, yf))
		return out
	# Piece 1: Forward hammerhead sheared off at neck
	var p_fwd := PackedVector2Array([
		Vector2(1.0, fwd * 0.52), Vector2(1.0 - head * 0.3, fwd), Vector2(fwd_s, fwd),
	])
	for jp in jag.call(fwd_s - 0.05, fwd * 0.75, -fwd * 0.75):
		p_fwd.append(jp)
	p_fwd.append(Vector2(fwd_s, -fwd))
	p_fwd.append(Vector2(1.0 - head * 0.3, -fwd))
	p_fwd.append(Vector2(1.0, -fwd * 0.52))
	# Piece 2: Central spine (torn both ends)
	var p_mid := PackedVector2Array()
	for jp2 in jag.call(fwd_s - 0.08, -waist * 1.1, waist * 1.1):
		p_mid.append(jp2)
	for jp3 in jag.call(aft_s + 0.08, waist * 1.1, -waist * 1.1):
		p_mid.append(jp3)
	# Piece 3: Aft hammerhead sheared at aft neck
	var p_aft := PackedVector2Array()
	for jp4 in jag.call(aft_s + 0.05, -aft * 0.75, aft * 0.75):
		p_aft.append(jp4)
	p_aft.append(Vector2(aft_s, aft))
	p_aft.append(Vector2(-1.0 + head * 0.15, aft))
	p_aft.append(Vector2(-1.0, aft * 0.7))
	p_aft.append(Vector2(-1.0, -aft * 0.7))
	p_aft.append(Vector2(-1.0 + head * 0.15, -aft))
	p_aft.append(Vector2(aft_s, -aft))
	var pieces: Array = [
		{"poly": p_fwd, "local_off": Vector2(0.55, 0.0), "burn_edge": Vector2(fwd_s - 0.05, 0.0)},
		{"poly": p_mid, "local_off": Vector2(0.0, 0.0), "burn_edge": Vector2(0.0, 0.0)},
		{"poly": p_aft, "local_off": Vector2(-0.55, 0.0), "burn_edge": Vector2(aft_s + 0.05, 0.0)},
	]
	if exploded:
		# Extra sheared armor slab when reactor/wreck blows apart violently
		var slab := PackedVector2Array([
			Vector2(-0.22, -0.14), Vector2(0.26, -0.09), Vector2(0.18, 0.16), Vector2(-0.19, 0.11),
		])
		pieces.append({"poly": slab, "local_off": Vector2(0.25, rng.randf_range(-0.25, 0.25)), "burn_edge": Vector2(0.0, 0.0)})
	return pieces


# ---------- Event Recorders (Called from playtest.gd) ----------

func add_warp_impulse(world_pos: Vector2, strength: float, radius_hx: float, col: Color = Color(0.35, 0.85, 1.0)) -> void:
	if not warp_grid_enabled:
		return
	var entry := {"pos": world_pos, "strength": strength, "radius": radius_hx, "col": col, "age": 0.0, "duration": 1.15}
	if warp_waves.size() >= MAX_WARP_WAVES:
		var oldest_idx := 0
		var oldest_age := -1.0
		for i in range(warp_waves.size()):
			var a := float((warp_waves[i] as Dictionary).get("age", 0.0))
			if a > oldest_age:
				oldest_age = a
				oldest_idx = i
		warp_waves[oldest_idx] = entry
	else:
		warp_waves.append(entry)


func record_hull_breach(ship: Dictionary, side: String, hull_damage: int, hits: int) -> void:
	if ship.is_empty() or hull_damage <= 0:
		return
	var sid := str(ship.get("id", ""))
	if sid == "":
		return
	var tons: int = int(g._ship_tons(ship)) if g != null else 150000
	var heft := ShipSilhouetteType.heft(tons)
	if not breaches_by_ship.has(sid):
		breaches_by_ship[sid] = []
	var list: Array = breaches_by_ship[sid]
	var add_count := clampi(1 + int(hull_damage / 18) + (1 if hits >= 4 else 0), 1, 3)
	for _i in range(add_count):
		var rad_frac := clampf(0.09 + float(hull_damage) * 0.0028, 0.09, 0.23)
		var lpos := breach_local_anchor(side, heft, vfx_rng)
		var crater_pts := make_jagged_crater(rad_frac, vfx_rng)
		var crater_combined := PackedVector2Array()
		crater_combined.resize(crater_pts.size())
		for ci in range(crater_pts.size()):
			crater_combined[ci] = lpos + crater_pts[ci]
		var breach := {
			"local": lpos,
			"local_dir": lpos.normalized() if lpos.length_squared() > 0.0001 else Vector2.RIGHT,
			"radius": rad_frac,
			"crater": crater_pts,
			"crater_combined": crater_combined,
			"heat": 1.0,
			"fire": clampf(0.45 + float(hull_damage) * 0.015, 0.45, 1.0),
			"phase": vfx_rng.randf_range(0.0, TAU),
		}
		if list.size() >= MAX_BREACHES_PER_SHIP:
			list[vfx_rng.randi_range(0, list.size() - 1)] = breach
		else:
			list.append(breach)
		# Spawn immediate close-zoom venting frost, GPU turbulent impact puff, hot core flash & flying armor shards!
		var ship_pos := Vector2(ship.get("pos", Vector2.ZERO))
		var ship_vel := Vector2(ship.get("vel", Vector2.ZERO))
		var out_raw: Vector2 = lpos.rotated(float(ship.get("facing", 0.0)))
		var out_dir: Vector2 = out_raw.normalized() if out_raw.length_squared() > 1e-6 else Vector2.from_angle(float(ship.get("facing", 0.0)))
		var impact_w := ship_pos + out_dir * 0.45
		if breakup_vfx != null:
			var imp_scale: float = clampf(0.48 + float(hull_damage) * 0.020, 0.48, 1.55)
			# Twin-layer plasma detonation: hot white pinch core + wider fiery amber bloom
			breakup_vfx.add_fireball(impact_w, ship_vel * 0.4 + out_dir * 0.14, imp_scale * 0.25, imp_scale * 0.85, 0.26, Color(1.0, 0.96, 0.82, 0.98), 2.5, 2.0)
			breakup_vfx.add_fireball(impact_w, ship_vel * 0.38 + out_dir * 0.10, imp_scale * 0.42, imp_scale * 1.38, 0.50, Color(1.0, 0.72, 0.28, 0.94), 2.2, 2.0)
			# 2-3 billowing dark/ember smoke plumes drifting off the impact site
			var cloud_n: int = 3 if hull_damage >= 24 else 2
			for _cl in range(cloud_n):
				var c_dir: Vector2 = out_dir.rotated(vfx_rng.randf_range(-0.65, 0.65))
				var c_spd: float = vfx_rng.randf_range(0.14, 0.48)
				var c_col := Color(0.50, 0.54, 0.60, 0.62) if _cl == 0 else Color(0.32, 0.34, 0.38, 0.52)
				breakup_vfx.add_smoke_puff(impact_w, ship_vel * 0.35 + c_dir * c_spd, imp_scale * 0.34, imp_scale * vfx_rng.randf_range(1.25, 1.75), vfx_rng.randf_range(1.5, 2.8), c_col, 0.85 if _cl == 0 else 0.52)
		else:
			_add_impact_puff(impact_w, ship_vel * 0.35 + out_dir * vfx_rng.randf_range(0.08, 0.32), clampf(6.0 + float(hull_damage) * 0.14, 6.0, 18.0), vfx_rng.randf_range(0.85, 1.45))
		var shard_n := clampi(8 + int(hull_damage / 6), 8, 18)
		for _sh in range(shard_n):
			var spread_a := out_dir.angle() + vfx_rng.randf_range(-1.15, 1.15)
			var is_hot := vfx_rng.randf() < 0.72
			var spd_s: float = vfx_rng.randf_range(1.15, 3.65) if is_hot else vfx_rng.randf_range(0.85, 2.35)
			var s_vel := ship_vel * 0.4 + Vector2.from_angle(spread_a) * spd_s
			var s_col := Color(2.6, vfx_rng.randf_range(1.05, 1.85), 0.34) if is_hot else Color(0.86, 0.92, 0.98)
			_add_ember(impact_w, s_vel, s_col, vfx_rng.randf_range(0.55, 1.55))
		for _v in range(3):
			_add_vent_body(ship_pos, ship_vel + out_dir * vfx_rng.randf_range(0.18, 0.75) + Vector2.from_angle(vfx_rng.randf_range(0.0, TAU)) * 0.15, _v == 0)
	add_warp_impulse(Vector2(ship.get("pos", Vector2.ZERO)), clampf(8.0 + float(hull_damage) * 0.35, 8.0, 26.0), 22.0, Color(1.0, 0.55, 0.25))
	add_camera_trauma(clampf(0.08 + float(hull_damage) * 0.0045 + float(hits) * 0.015, 0.08, 0.36), Vector2(ship.get("pos", Vector2.ZERO)), 0.12)
	if g != null and g.tactical_map_draw_ops != null and g.tactical_map_draw_ops.has_method("trigger_hull_shudder"):
		var s_hit_dir: Vector2 = -Vector2.from_angle(float(ship.get("facing", 0.0)))
		if side == "port":
			s_hit_dir = Vector2.from_angle(float(ship.get("facing", 0.0)) + PI * 0.5)
		elif side == "starboard":
			s_hit_dir = Vector2.from_angle(float(ship.get("facing", 0.0)) - PI * 0.5)
		g.tactical_map_draw_ops.trigger_hull_shudder(sid, s_hit_dir)


func spawn_ship_breakup(ship: Dictionary, col: Color, exploded: bool) -> void:
	var sid := str(ship.get("id", ""))
	if sid == "":
		return
	wrecked_ship_ids[sid] = true
	var tons: int = int(g._ship_tons(ship)) if g != null else 150000
	var heft: float = ShipSilhouetteType.heft(tons)
	var pos := Vector2(ship.get("pos", Vector2.ZERO))
	var vel := Vector2(ship.get("vel", Vector2.ZERO))
	var facing := float(ship.get("facing", 0.0))
	var ship_name := str(ship.get("name", "Ship"))
	if breakup_vfx != null:
		var is_host: bool = bool(g._is_hostile(ship)) if g != null else false
		var fb_fac: String = str(g._side_faction(is_host)) if g != null else "manticore"
		var fac: String = ShipSpriteLibraryType.resolve_faction(ship, fb_fac)
		var tier: String = ShipSpriteLibraryType.resolve_tier(ship, tons, false)
		var data_raw: Variant = ship.get("data", {})
		var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
		var cid: String = str(data_d.get("id", ship.get("class_id", "")))
		var init_roll_deg: float = 0.0
		if g != null and g.get("tactical_map_draw_ops") != null:
			var rmap: Variant = g.tactical_map_draw_ops.get("_ship_roll_deg")
			if typeof(rmap) == TYPE_DICTIONARY:
				init_roll_deg = float((rmap as Dictionary).get(sid, 0.0))
		breakup_vfx.spawn_breakup(sid, ship_name, fac, tier, cid, tons, pos, vel, facing, col, exploded, heft, init_roll_deg)
	else:
		var pieces := make_wreck_polygons(tons, exploded, vfx_rng)
		for i in range(pieces.size()):
			var pc: Dictionary = pieces[i]
			var sep_dir := Vector2(pc["local_off"]).rotated(facing)
			if sep_dir.length_squared() < 0.001:
				sep_dir = Vector2.from_angle(vfx_rng.randf_range(0.0, TAU))
			else:
				sep_dir = sep_dir.normalized()
			var kick := vfx_rng.randf_range(0.65, 1.95) if exploded else vfx_rng.randf_range(0.25, 0.85)
			var sec_times: Array = []
			for k in range(3 if exploded else 2):
				sec_times.append(vfx_rng.randf_range(0.4 + float(k) * 1.1, 1.3 + float(k) * 1.6))
			var chunk := {
				"ship_id": sid,
				"name": ship_name if i == 0 else "",
				"tons": tons,
				"col": col.darkened(0.32),
				"pos": pos + sep_dir * vfx_rng.randf_range(0.25, 0.85),
				"vel": vel * 0.72 + sep_dir * kick,
				"facing": facing,
				"spin": vfx_rng.randf_range(-0.65, 0.65) * (1.8 if exploded else 1.0),
				"poly": pc["poly"],
				"burn_edge": Vector2(pc["burn_edge"]),
				"age": 0.0,
				"fire_life": vfx_rng.randf_range(16.0, 26.0),
				"sec_times": sec_times,
				"sec_flash": 0.0,
			}
			wreck_chunks.append(chunk)
		if wreck_chunks.size() > MAX_WRECK_CHUNKS:
			wreck_chunks = wreck_chunks.slice(wreck_chunks.size() - MAX_WRECK_CHUNKS)
	# Dramatic space-time shockwave, radial armor shrapnel sparks & venting bodies!
	var burst_n: int = 22 if exploded else 10
	for _b in range(burst_n):
		var ba: float = vfx_rng.randf_range(0.0, TAU)
		var b_vel: Vector2 = vel * 0.45 + Vector2.from_angle(ba) * vfx_rng.randf_range(0.8, 3.8 if exploded else 2.2)
		var b_col := Color(2.8, vfx_rng.randf_range(1.1, 2.0), 0.35) if vfx_rng.randf() < 0.75 else Color(0.85, 0.94, 1.0)
		_add_ember(pos, b_vel, b_col, vfx_rng.randf_range(0.55, 1.45))
	add_warp_impulse(pos, 52.0 if exploded else 28.0, 56.0 if exploded else 34.0, Color(1.0, 0.65, 0.25) if exploded else Color(0.55, 0.9, 1.0))
	for j in range(8 if exploded else 5):
		var a := vfx_rng.randf_range(0.0, TAU)
		_add_vent_body(pos, vel * 0.5 + Vector2.from_angle(a) * vfx_rng.randf_range(0.25, 1.1), j < 3)


func trigger_ship_explosion(ship: Dictionary, heft: float, is_reactor_breach: bool, blast_radius_hx: float = 28.0) -> void:
	var pos := Vector2(ship.get("pos", Vector2.ZERO))
	var vel := Vector2(ship.get("vel", Vector2.ZERO))
	if breakup_vfx != null:
		breakup_vfx.trigger_detonation(pos, vel, heft, blast_radius_hx, is_reactor_breach, true)
	add_warp_impulse(pos, 58.0, maxf(36.0, blast_radius_hx * 2.1), Color(1.0, 0.62, 0.22))


func add_camera_trauma(amount: float, world_pos: Vector2 = Vector2.INF, min_offscreen_scale: float = 0.15) -> void:
	if breakup_vfx == null or amount <= 0.0:
		return
	if not GameSettingsType.screen_shake_enabled():
		return
	var scale_f: float = 1.0
	var blast_dir := Vector2.ZERO
	if world_pos.is_finite() and g != null and cam_px > 0.01:
		var sp: Vector2 = cam_mid_screen + (world_pos - cam_mid_world) * cam_px
		var vp_rect := Rect2(Vector2.ZERO, Vector2(g.size.x, cam_map_h))
		var from_center: Vector2 = cam_mid_screen - sp
		if from_center.length_squared() > 4.0:
			blast_dir = from_center.normalized()
		if not vp_rect.has_point(sp):
			var near_p := Vector2(clampf(sp.x, 0.0, vp_rect.size.x), clampf(sp.y, 0.0, vp_rect.size.y))
			var off_px: float = sp.distance_to(near_p)
			var span: float = maxf(400.0, vp_rect.size.length() * 0.85)
			scale_f = clampf(1.0 - (off_px / span) * 0.85, min_offscreen_scale, 1.0)
	if blast_dir != Vector2.ZERO:
		breakup_vfx.add_directional_trauma(amount * scale_f, blast_dir)
	else:
		breakup_vfx.add_trauma(amount * scale_f)


func get_camera_shake_offset() -> Vector2:
	if breakup_vfx == null:
		return Vector2.ZERO
	if not GameSettingsType.screen_shake_enabled():
		return Vector2.ZERO
	return breakup_vfx.get_shake_offset(_shake_time)


func _add_impact_puff(pos: Vector2, vel: Vector2, max_r_px: float, life: float) -> void:
	var pf := {"pos": pos, "vel": vel, "max_r": max_r_px, "age": 0.0, "life": life, "seed": vfx_rng.randf_range(0.0, TAU)}
	if impact_puffs.size() >= MAX_IMPACT_PUFFS:
		impact_puffs[puff_cursor % MAX_IMPACT_PUFFS] = pf
		puff_cursor = (puff_cursor + 1) % MAX_IMPACT_PUFFS
	else:
		impact_puffs.append(pf)


func _add_ember(pos: Vector2, vel: Vector2, col: Color, life: float) -> void:
	var e := {"pos": pos, "vel": vel, "col": col, "age": 0.0, "life": life}
	if embers.size() >= MAX_EMBERS:
		embers[ember_cursor % MAX_EMBERS] = e
		ember_cursor = (ember_cursor + 1) % MAX_EMBERS
	else:
		embers.append(e)


func spawn_pod_eject_puff(world_pos: Vector2, vel: Vector2) -> void:
	for i in range(3):
		var a: float = vfx_rng.randf_range(0.0, TAU)
		var spread: Vector2 = Vector2.from_angle(a) * vfx_rng.randf_range(0.18, 0.55)
		var puff_col: Color = Color(0.75, 2.0, 2.5) if i < 2 else Color(2.1, 1.55, 0.65)
		_add_ember(world_pos, vel * 0.45 + spread, puff_col, vfx_rng.randf_range(0.32, 0.62))


func spawn_pod_ignite_flash(world_pos: Vector2, col: Color = Color(1.0, 0.92, 0.55)) -> void:
	if g != null and g.has_method("_fx_ring"):
		g._fx_ring({}, world_pos, Vector2.ZERO, col, 6, 3.0, 22.0, 0.42, 3.2, 0.0, 2.2)
	for _i in range(5):
		var a: float = vfx_rng.randf_range(0.0, TAU)
		var sv: Vector2 = Vector2.from_angle(a) * vfx_rng.randf_range(0.65, 2.15)
		_add_ember(world_pos, sv, Color(col.r * 2.6, col.g * 2.4, col.b * 1.8), vfx_rng.randf_range(0.28, 0.54))
	add_warp_impulse(world_pos, 6.0, 11.0, col)


func spawn_qship_unmask_flash(world_pos: Vector2, heading: float) -> void:
	# 4 flying metallic hull-panel sparks jettisoning outward (2 port, 2 starboard) + bright amber/cyan activation rings!
	var fwd := Vector2.from_angle(heading)
	var stbd := fwd.rotated(PI * 0.5)
	var panel_dirs: Array = [
		(stbd * 0.92 + fwd * 0.35).normalized(),
		(stbd * 0.92 - fwd * 0.35).normalized(),
		(-stbd * 0.92 + fwd * 0.35).normalized(),
		(-stbd * 0.92 - fwd * 0.35).normalized(),
	]
	for p_item in panel_dirs:
		var pdir: Vector2 = p_item
		var start_p := world_pos + pdir * 0.45
		var panel_v := pdir * vfx_rng.randf_range(1.6, 2.8)
		_add_ember(start_p, panel_v, Color(2.8, 1.95, 0.42), vfx_rng.randf_range(0.65, 1.15))
		_add_ember(start_p, panel_v * 0.65 + Vector2.from_angle(vfx_rng.randf_range(0.0, TAU)) * 0.4, Color(0.75, 2.35, 2.9), vfx_rng.randf_range(0.35, 0.68))
	if g != null and g.has_method("_fx_ring"):
		g._fx_ring({}, world_pos, Vector2.ZERO, Color(1.0, 0.78, 0.20), 12, 4.0, 38.0, 0.55, 2.5, 0.0, 2.6)
		g._fx_ring({}, world_pos, Vector2.ZERO, Color(0.35, 0.95, 1.0), 8, 2.0, 24.0, 0.40, -3.4, 0.0, 2.0)
	add_warp_impulse(world_pos, 18.0, 24.0, Color(1.0, 0.80, 0.25))


func _add_vent_body(pos: Vector2, vel: Vector2, is_body: bool) -> void:
	var entry := {
		"pos": pos, "vel": vel, "is_body": is_body,
		"angle": vfx_rng.randf_range(0.0, TAU),
		"spin": vfx_rng.randf_range(-1.8, 1.8),
		"age": 0.0, "life": vfx_rng.randf_range(14.0, 28.0) if is_body else vfx_rng.randf_range(4.0, 8.5),
	}
	if vent_bodies.size() >= MAX_VENT_BODIES:
		vent_bodies[vent_cursor % MAX_VENT_BODIES] = entry
		vent_cursor = (vent_cursor + 1) % MAX_VENT_BODIES
	else:
		vent_bodies.append(entry)


# ---------- Per-Frame Real-Time Visual Step ----------

func step(real_dt: float, vfx_dt: float, sim_running: bool) -> void:
	if not sim_running:
		if breakup_vfx != null and breakup_vfx.step_pause_shake_decay(real_dt):
			_shake_time += real_dt
			if g != null:
				g.queue_redraw()
		return
	_shake_time += real_dt
	if vfx_dt <= 0.0:
		return
	visual_time += vfx_dt
	var delta: float = vfx_dt
	var sim_dt: float = vfx_dt
	# Step warp waves (in-place compaction — zero per-frame Array allocation)
	if not warp_waves.is_empty():
		var write_w := 0
		for i in range(warp_waves.size()):
			var w: Dictionary = warp_waves[i]
			var next_age := float(w["age"]) + delta
			w["age"] = next_age
			if next_age < float(w["duration"]):
				warp_waves[write_w] = w
				write_w += 1
		warp_waves.resize(write_w)
	# Cool molten breach rims & spawn trailing hull-fire embers on damaged ships (frozen when paused)
	for sid in breaches_by_ship.keys():
		var list: Array = breaches_by_ship[sid]
		var ship: Dictionary = g._ship(str(sid)) if g != null else {}
		var emit_ok := not ship.is_empty() and (bool(ship.get("alive", false)) or bool(ship.get("struck", false)) or bool(ship.get("hulked", false)) or bool(ship.get("going_critical", false))) and not bool(ship.get("withdrawn", false))
		for b in list:
			if float(b["heat"]) > 0.0:
				b["heat"] = maxf(0.0, float(b["heat"]) - delta / BREACH_COOL_S)
			if emit_ok and vfx_rng.randf() < clampf(delta * 4.2 * float(b["fire"]), 0.0, 0.85):
				var world_off := Vector2(b["local"]).rotated(float(ship["facing"])) * 0.9
				var spos := Vector2(ship["pos"]) + world_off
				var svel := Vector2(ship["vel"])
				var trail_v := -svel * 0.35 + Vector2.from_angle(vfx_rng.randf_range(0.0, TAU)) * vfx_rng.randf_range(0.15, 0.55)
				var is_arc := vfx_rng.randf() < 0.18
				var ecol := Color(0.7, 1.9, 2.8) if is_arc else Color(2.6, vfx_rng.randf_range(0.85, 1.55), 0.25)
				_add_ember(spos, trail_v, ecol, vfx_rng.randf_range(0.7, 1.8))
	# Step decoupled UV-sliced breakup engine (runs strictly at vfx_dt so pause freezes & speed scales match)
	var breakup_active: bool = false
	if breakup_vfx != null:
		breakup_active = breakup_vfx.step(vfx_dt, sim_dt)
		for ae_v in breakup_vfx.pending_audio_events:
			var ae: Dictionary = ae_v as Dictionary
			var aep: Vector2 = Vector2(ae.get("pos", Vector2.ZERO))
			add_warp_impulse(aep, 14.0, 18.0, Color(1.0, 0.55, 0.2))
			if g != null and g.tactical_audio != null:
				g.tactical_audio.play("cookoff", aep, 0.85)
			for _ak in range(8):
				var aa: float = vfx_rng.randf_range(0.0, TAU)
				_add_ember(aep, Vector2.from_angle(aa) * vfx_rng.randf_range(0.55, 2.2), Color(2.8, 1.4, 0.3), vfx_rng.randf_range(0.55, 1.35))
		for ch_b_v in breakup_vfx.wreck_chunks:
			var ch_b: Dictionary = ch_b_v as Dictionary
			if float(ch_b["age"]) < float(ch_b["fire_life"]) and vfx_rng.randf() < clampf(delta * 4.5, 0.0, 0.75):
				var seam_b: PackedVector2Array = ch_b["seam_pts"]
				if not seam_b.is_empty():
					var sp_idx: int = vfx_rng.randi_range(0, seam_b.size() - 1)
					var s_off: Vector2 = seam_b[sp_idx].rotated(float(ch_b["facing"])) * 0.45
					var bpos_b: Vector2 = Vector2(ch_b["pos"]) + s_off
					var evel_b: Vector2 = Vector2(ch_b["vel"]) * 0.3 + Vector2.from_angle(vfx_rng.randf_range(0.0, TAU)) * vfx_rng.randf_range(0.15, 0.70)
					_add_ember(bpos_b, evel_b, Color(2.4, vfx_rng.randf_range(0.7, 1.4), 0.2), vfx_rng.randf_range(0.75, 1.85))
	# Drift & spin legacy fallback broken wreck chunks + trigger secondary hull explosions!
	for ch in wreck_chunks:
		ch["age"] = float(ch["age"]) + sim_dt
		ch["pos"] = Vector2(ch["pos"]) + Vector2(ch["vel"]) * sim_dt
		ch["facing"] = float(ch["facing"]) + float(ch["spin"]) * sim_dt
		ch["sec_flash"] = maxf(0.0, float(ch["sec_flash"]) - delta * 2.4)
		var sec_list: Array = ch["sec_times"]
		if not sec_list.is_empty():
			var rem_sec: Array = []
			for st in sec_list:
				if float(ch["age"]) >= float(st):
					ch["sec_flash"] = 1.0
					add_warp_impulse(Vector2(ch["pos"]), 14.0, 18.0, Color(1.0, 0.55, 0.2))
					if g != null and g.tactical_audio != null:
						g.tactical_audio.play("hull_impact", Vector2(ch["pos"]), 0.72)
					for _k in range(7):
						var a := vfx_rng.randf_range(0.0, TAU)
						_add_ember(Vector2(ch["pos"]), Vector2(ch["vel"]) * 0.5 + Vector2.from_angle(a) * vfx_rng.randf_range(0.5, 1.9), Color(2.8, 1.4, 0.3), vfx_rng.randf_range(0.6, 1.4))
				else:
					rem_sec.append(st)
			ch["sec_times"] = rem_sec
		# Active bulkhead fires while wreck is still burning
		if float(ch["age"]) < float(ch["fire_life"]) and vfx_rng.randf() < clampf(delta * 5.0, 0.0, 0.8):
			var bpos := Vector2(ch["pos"]) + Vector2(ch["burn_edge"]).rotated(float(ch["facing"])) * 0.6
			var evel := Vector2(ch["vel"]) * 0.3 + Vector2.from_angle(vfx_rng.randf_range(0.0, TAU)) * vfx_rng.randf_range(0.15, 0.65)
			_add_ember(bpos, evel, Color(2.4, vfx_rng.randf_range(0.7, 1.4), 0.2), vfx_rng.randf_range(0.8, 1.9))
	# Step embers & venting bodies (in-place compaction — zero per-frame Array allocation)
	if not embers.is_empty():
		var write_e := 0
		for i in range(embers.size()):
			var e: Dictionary = embers[i]
			var next_age := float(e["age"]) + delta
			e["age"] = next_age
			if next_age < float(e["life"]):
				e["pos"] = Vector2(e["pos"]) + Vector2(e["vel"]) * sim_dt
				embers[write_e] = e
				write_e += 1
		embers.resize(write_e)
	if not vent_bodies.is_empty():
		var write_v := 0
		for i in range(vent_bodies.size()):
			var vb: Dictionary = vent_bodies[i]
			var next_age := float(vb["age"]) + sim_dt
			vb["age"] = next_age
			if next_age < float(vb["life"]):
				vb["pos"] = Vector2(vb["pos"]) + Vector2(vb["vel"]) * sim_dt
				vb["angle"] = float(vb["angle"]) + float(vb["spin"]) * delta
				vent_bodies[write_v] = vb
				write_v += 1
		vent_bodies.resize(write_v)
	if not impact_puffs.is_empty():
		var write_p := 0
		for i in range(impact_puffs.size()):
			var pf: Dictionary = impact_puffs[i]
			var next_age := float(pf["age"]) + delta
			pf["age"] = next_age
			if next_age < float(pf["life"]):
				pf["pos"] = Vector2(pf["pos"]) + Vector2(pf["vel"]) * sim_dt
				impact_puffs[write_p] = pf
				write_p += 1
		impact_puffs.resize(write_p)
	if g != null and (breakup_active or not warp_waves.is_empty() or not embers.is_empty() or not wreck_chunks.is_empty() or not impact_puffs.is_empty()):
		g.queue_redraw()


# ---------- 1. Reactive Geometry Wars Space-Time Warp Grid ----------

# Build 105: fast warp grid — draws ~30 full-span static lines when calm, and uses a coarsened
# 20x14 mesh with precomputed wave parameters & AABB rejection when shockwaves are active.
func draw_warp_grid(canvas: CanvasItem, mid_world: Vector2, mid_screen: Vector2, px: float, map_h: float) -> void:
	if not warp_grid_enabled or px <= 0.01:
		return
	var sz: Vector2 = g.size
	var base_col := Color(0.16, 0.38, 0.48, 0.028)
	if warp_waves.is_empty():
		var spacing_idle := 80.0
		var step_idle := spacing_idle / px
		var tl_idle := mid_world - mid_screen / px
		var x_start := (floorf(tl_idle.x / step_idle) * step_idle - mid_world.x) * px + mid_screen.x
		var y_start := (floorf(tl_idle.y / step_idle) * step_idle - mid_world.y) * px + mid_screen.y
		var x_cnt: int = int(floorf((sz.x + spacing_idle - x_start) / spacing_idle)) + 1 if x_start <= sz.x + spacing_idle else 0
		var y_cnt: int = int(floorf((map_h + spacing_idle - y_start) / spacing_idle)) + 1 if y_start <= map_h + spacing_idle else 0
		var needed_v: int = maxi(0, (x_cnt + y_cnt) * 2)
		if needed_v > 0:
			_warp_flat_pts.resize(needed_v)
			var w_i: int = 0
			var x_cur := x_start
			while x_cur <= sz.x + spacing_idle and w_i + 1 < needed_v:
				_warp_flat_pts[w_i] = Vector2(x_cur, 0.0)
				_warp_flat_pts[w_i + 1] = Vector2(x_cur, map_h)
				w_i += 2
				x_cur += spacing_idle
			var y_cur := y_start
			while y_cur <= map_h + spacing_idle and w_i + 1 < needed_v:
				_warp_flat_pts[w_i] = Vector2(0.0, y_cur)
				_warp_flat_pts[w_i + 1] = Vector2(sz.x, y_cur)
				w_i += 2
				y_cur += spacing_idle
			if w_i != needed_v:
				_warp_flat_pts.resize(w_i)
			if w_i > 0:
				canvas.draw_multiline(_warp_flat_pts, base_col, 1.0)
		return
	var spacing_px := 88.0
	var cols := clampi(int(ceil(sz.x / spacing_px)) + 2, 8, 20)
	var rows := clampi(int(ceil(map_h / spacing_px)) + 2, 6, 14)
	var step_w := spacing_px / px
	var world_tl := mid_world - mid_screen / px
	var gx0 := floorf(world_tl.x / step_w) * step_w
	var gy0 := floorf(world_tl.y / step_w) * step_w
	var pre_waves: Array = []
	for w in warp_waves:
		var t := float(w["age"]) / float(w["duration"])
		var rad := float(w["radius"])
		var ring_r := rad * (0.2 + 1.3 * t)
		var band := maxf(8.0, rad * 0.35)
		pre_waves.append({
			"pos": Vector2(w["pos"]),
			"ring_r": ring_r,
			"band": band,
			"outer": ring_r + band,
			"inv_band": 1.0 / band,
			"fade": 1.0 - t,
			"strength": float(w["strength"]),
		})
	var grid_pts := PackedVector2Array()
	grid_pts.resize(cols * rows)
	var grid_heat := PackedFloat32Array()
	grid_heat.resize(cols * rows)
	for r in range(rows):
		var wy := gy0 + float(r) * step_w
		var sy := mid_screen.y + (wy - mid_world.y) * px
		for c in range(cols):
			var wx := gx0 + float(c) * step_w
			var sx := mid_screen.x + (wx - mid_world.x) * px
			var sp := Vector2(sx, sy)
			var heat := 0.0
			for pw in pre_waves:
				var wp: Vector2 = pw["pos"]
				var dx := wx - wp.x
				var dy := wy - wp.y
				var outer_r := float(pw["outer"])
				if absf(dx) > outer_r or absf(dy) > outer_r:
					continue
				var d := sqrt(dx * dx + dy * dy)
				var diff := absf(d - float(pw["ring_r"]))
				if diff < float(pw["band"]) and d > 0.05:
					var fall := (1.0 - diff * float(pw["inv_band"])) * float(pw["fade"])
					var inv_d := fall * float(pw["strength"]) / d
					sp.x += dx * inv_d
					sp.y += dy * inv_d
					heat = maxf(heat, fall)
			var idx := r * cols + c
			grid_pts[idx] = sp
			grid_heat[idx] = heat
	var seg_pts := PackedVector2Array()
	var seg_cols := PackedColorArray()
	var hot_col := Color(0.45, 1.35, 1.85, 0.42)
	for r in range(rows):
		for c in range(cols):
			var idx := r * cols + c
			var p0: Vector2 = grid_pts[idx]
			var h0: float = grid_heat[idx]
			if c + 1 < cols:
				var h_avg := maxf(h0, grid_heat[idx + 1])
				seg_pts.append(p0)
				seg_pts.append(grid_pts[idx + 1])
				seg_cols.append(base_col.lerp(hot_col, h_avg) if h_avg > 0.01 else base_col)
			if r + 1 < rows:
				var h_avg2 := maxf(h0, grid_heat[idx + cols])
				seg_pts.append(p0)
				seg_pts.append(grid_pts[idx + cols])
				seg_cols.append(base_col.lerp(hot_col, h_avg2) if h_avg2 > 0.01 else base_col)
	if not seg_pts.is_empty():
		canvas.draw_multiline_colors(seg_pts, seg_cols, 1.0)


# ---------- 2. Persistent Hull Breaches ("Chunks Blown Out") on Ship Silhouettes ----------

func is_3d_ships_active() -> bool:
	# Build 362: 3D warships render object-space battle damage and engine-bell-anchored
	# overthrust plumes directly on the .glb mesh; suppress legacy 2D screen-space overlays.
	return GameSettingsType.ship_render_mode() == "roll3d" and ship_3d_layer != null and ship_3d_layer.visible


func draw_hull_breaches(canvas: CanvasItem, ship: Dictionary, sc: Vector2, facing: float, half_len: float) -> void:
	if is_3d_ships_active():
		return
	if half_len < 7.0:
		return
	var sid := str(ship.get("id", ""))
	if not breaches_by_ship.has(sid):
		return
	var list: Array = breaches_by_ship[sid]
	if list.is_empty():
		return
	# Build 117: compute ship rotation basis ONCE per ship and use precomputed crater offsets (0 trig per breach).
	var cos_s := cos(facing) * half_len
	var sin_s := sin(facing) * half_len
	var rim_w := maxf(1.2, half_len * 0.045)
	var void_col := Color(0.015, 0.018, 0.032, 0.96)
	var cool_rim := Color(0.28, 0.24, 0.24, 0.85)
	var hot_rim := Color(1.9, 0.72, 0.18, 0.98)
	for b in list:
		var combined_arr: PackedVector2Array
		if b.has("crater_combined"):
			combined_arr = b["crater_combined"]
		else:
			var lpos := Vector2(b["local"])
			var crater_local: PackedVector2Array = b["crater"]
			combined_arr = PackedVector2Array()
			combined_arr.resize(crater_local.size())
			for ci in range(crater_local.size()):
				combined_arr[ci] = lpos + crater_local[ci]
			b["crater_combined"] = combined_arr
		var n := combined_arr.size()
		if n < 3:
			continue
		var pts := PackedVector2Array()
		pts.resize(n)
		var ring := PackedVector2Array()
		ring.resize(n + 1)
		for i in range(n):
			var v: Vector2 = combined_arr[i]
			var sp := Vector2(sc.x + v.x * cos_s - v.y * sin_s, sc.y + v.x * sin_s + v.y * cos_s)
			pts[i] = sp
			ring[i] = sp
		ring[n] = pts[0]
		# Deep dark void cutout makes a visible chunk look blown straight out of the hull
		canvas.draw_colored_polygon(pts, void_col)
		var heat := float(b["heat"])
		var rim_col := cool_rim.lerp(hot_rim, heat)
		canvas.draw_polyline(ring, rim_col, rim_w)


# ---------- 3. UV-Sliced Textured Hull Wreck Chunks (Base Layer) ----------

func _chunk_sprite_dims(tier: String, tex: Texture2D, half_len: float) -> Vector2:
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return Vector2(half_len * 2.55, half_len)
	var draw_w: float = half_len * 2.55
	var draw_h: float = draw_w * (th / tw)
	if tier == "station" or tier == "platform":
		var side: float = half_len * 1.95
		draw_w = side
		draw_h = side * (th / tw)
	elif tier == "lac":
		var lac_side: float = half_len * 2.25
		draw_w = lac_side
		draw_h = lac_side * (th / tw)
	return Vector2(draw_w, draw_h)


func draw_wreck_chunks(canvas: CanvasItem, mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	var ship_scale: float = float(g._ship_scale(px))
	var use_3d_chunks: bool = is_3d_ships_active()
	if breakup_vfx != null and not breakup_vfx.wreck_chunks.is_empty():
		for ch_v in breakup_vfx.wreck_chunks:
			var ch: Dictionary = ch_v as Dictionary
			var cs: Vector2 = mid_screen + (Vector2(ch["pos"]) - mid_world) * px
			if not view.has_point(cs):
				continue
			var half_len: float = float(g._ship_half_length(int(ch["tons"]), ship_scale))
			var facing: float = float(ch["facing"])
			var age_c: float = float(ch["age"])
			var cool_t: float = clampf(age_c / 18.0, 0.0, 1.0)
			var fac: String = str(ch.get("faction", "manticore"))
			var tier: String = str(ch.get("tier", "cruiser"))
			var cid: String = str(ch.get("class_id", ""))
			# Build 383: Render true 3D shattered & tumbling hull sections in Ship3DLayer when 3D ships are active
			var drew_3d: bool = false
			if use_3d_chunks:
				var m3d_path: String = ShipSpriteLibraryType.resolve_model_path(fac, tier, cid)
				if m3d_path != "":
					var draw_len_3d: float = ShipSpriteLibraryType.model3d_draw_length(tier, half_len)
					var seam_heat_3d: float = clampf(1.0 - age_c / maxf(1.0, float(ch.get("seam_cool_s", 16.0))), 0.0, 1.0)
					var s_bounds: Vector4 = ch.get("slice_bounds", Vector4(-1.0, 1.0, -1.0, 1.0)) as Vector4
					var c_mask: Vector4 = ch.get("cut_mask", Vector4.ZERO) as Vector4
					drew_3d = ship_3d_layer.add_wreck_chunk(
						m3d_path,
						cs,
						facing,
						float(ch.get("roll_deg", 0.0)),
						float(ch.get("pitch_deg", 0.0)),
						draw_len_3d,
						s_bounds,
						c_mask,
						seam_heat_3d,
						cool_t,
						float(ch.get("sec_flash", 0.0)),
						float(ch.get("dmg_seed", 0.0)),
						float(ch.get("z_depth", 0.0))
					)
			if not drew_3d:
				var local_pts: PackedVector2Array = ch["local_pts"]
				var uvs: PackedVector2Array = ch["uvs"]
				if local_pts.size() < 3:
					continue
				var tex: Texture2D = ShipSpriteLibraryType.load_sprite(fac, tier, cid)
				var dims: Vector2 = _chunk_sprite_dims(tier, tex, half_len) if tex != null else Vector2(half_len * 2.55, half_len * 1.0)
				var half_d: Vector2 = dims * 0.5
				var cos_f: float = cos(facing)
				var sin_f: float = sin(facing)
				var screen_pts := PackedVector2Array()
				screen_pts.resize(local_pts.size())
				for pi in range(local_pts.size()):
					var lp: Vector2 = local_pts[pi]
					var sx_l: float = lp.x * half_d.x
					var sy_l: float = lp.y * half_d.y
					screen_pts[pi] = Vector2(cs.x + sx_l * cos_f - sy_l * sin_f, cs.y + sx_l * sin_f + sy_l * cos_f)
				# Darken hull progressively as power dies & armor chars
				var shade: float = lerpf(0.86, 0.42, cool_t)
				var base_tint: Color = ch.get("tint_col", Color.WHITE) as Color
				var chunk_mod := Color(
					lerpf(shade, base_tint.r * shade, 0.16),
					lerpf(shade * 0.94, base_tint.g * shade * 0.94, 0.16),
					lerpf(shade * 0.90, base_tint.b * shade * 0.90, 0.16),
					0.94
				)
				if tex != null:
					canvas.draw_polygon(screen_pts, PackedColorArray([chunk_mod]), uvs, tex)
				else:
					canvas.draw_colored_polygon(screen_pts, base_tint.darkened(0.45))
				# Crisp faint charred hull outline for readability against dark deep space
				var closed := screen_pts.duplicate()
				closed.append(screen_pts[0])
				canvas.draw_polyline(closed, Color(0.16, 0.18, 0.22, 0.55), 1.0)
			var label_name: String = str(ch.get("name", ""))
			var show_w_lbl: bool = (g.map_overlay == null) or (not bool(g.map_overlay.names_hover_only)) or (Vector2(g.map_hover).distance_to(cs) <= maxf(24.0, half_len + 12.0))
			if label_name != "" and show_w_lbl:
				canvas.draw_string(font, cs + Vector2(maxf(12.0, half_len * 0.5), 4.0), "%s (wreck)" % label_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.62, 0.66, 0.72, 0.78))
	if wreck_chunks.is_empty():
		return
	for ch_leg_v in wreck_chunks:
		var ch_leg: Dictionary = ch_leg_v as Dictionary
		var cs_leg: Vector2 = mid_screen + (Vector2(ch_leg["pos"]) - mid_world) * px
		if not view.has_point(cs_leg):
			continue
		var hl_leg: float = float(g._ship_half_length(int(ch_leg["tons"]), ship_scale))
		var fac_leg: float = float(ch_leg["facing"])
		var placed: PackedVector2Array = ShipSilhouetteType.place_points(ch_leg["poly"], cs_leg, fac_leg, hl_leg)
		var col_leg: Color = ch_leg["col"] as Color
		canvas.draw_colored_polygon(placed, Color(col_leg.r, col_leg.g, col_leg.b, 0.82))
		var closed_leg := placed.duplicate()
		closed_leg.append(placed[0])
		canvas.draw_polyline(closed_leg, Color(0.55, 0.58, 0.65, 0.55), 1.0)
		var lbl_leg: String = str(ch_leg.get("name", ""))
		var show_leg_lbl: bool = (g.map_overlay == null) or (not bool(g.map_overlay.names_hover_only)) or (Vector2(g.map_hover).distance_to(cs_leg) <= maxf(24.0, hl_leg + 12.0))
		if lbl_leg != "" and show_leg_lbl:
			canvas.draw_string(font, cs_leg + Vector2(maxf(12.0, hl_leg * 0.5), 4.0), "%s (wreck)" % lbl_leg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.62, 0.66, 0.72, 0.78))


func sync_gpu_vfx(titanic_layer: Node, mid_world: Vector2, mid_screen: Vector2, px: float, map_h: float, view: Rect2) -> void:
	if breakup_vfx == null or g == null:
		return
	# 1. Push procedural turbulent smoke & HDR fireballs into TitanicMultiMeshLayer (2 draw calls total)
	# Clamp screen-space radii so close-zoom detonations don't trigger full-screen fbm3 HDR overdraw.
	if titanic_layer != null:
		var max_vfx_r: float = minf(g.size.y * 0.45, 420.0)
		var max_fb_r: float = max_vfx_r * 0.85
		for sp_v in breakup_vfx.smoke_puffs:
			var sp: Dictionary = sp_v as Dictionary
			var s_pos: Vector2 = mid_screen + (Vector2(sp["pos"]) - mid_world) * px
			if not view.has_point(s_pos):
				continue
			var t_s: float = clampf(float(sp["age"]) / maxf(0.1, float(sp["life"])), 0.0, 1.0)
			var r_s: float = minf(max_vfx_r, lerpf(float(sp["r0"]), float(sp["r1"]), 1.0 - pow(1.0 - t_s, 2.1)) * px)
			titanic_layer.add_smoke_puff(s_pos, r_s, float(sp["rot"]), sp["col"] as Color, t_s, float(sp["seed"]), float(sp["ember"]))
		for fb_v in breakup_vfx.fireballs:
			var fb: Dictionary = fb_v as Dictionary
			var f_pos: Vector2 = mid_screen + (Vector2(fb["pos"]) - mid_world) * px
			if not view.has_point(f_pos):
				continue
			var t_f: float = clampf(float(fb["age"]) / maxf(0.05, float(fb["life"])), 0.0, 1.0)
			var r_f: float = minf(max_fb_r, lerpf(float(fb["r0"]), float(fb["r1"]), 1.0 - pow(1.0 - t_f, 2.4)) * px)
			titanic_layer.add_fireball(f_pos, r_f, float(fb["rot"]), fb["col"] as Color, t_f, float(fb["seed"]), float(fb["hdr"]), float(fb["mode"]))
	# 2. Zero-copy additive shockwave rings (Build 421: eliminates mid-frame BackBufferCopy HDR resolve)
	if back_buffer_copy != null:
		back_buffer_copy.visible = false
	if shockwave_canvas != null:
		shockwave_canvas.visible = false
	if titanic_layer == null:
		return
	var hide_sw: bool = breakup_vfx.shockwaves.is_empty() or bool(g.replay_mode) or str(g.state) == "edit_scenario" or (g.main_menu_ui != null and bool(g.main_menu_ui.visible)) or (g.strategic_ui != null and bool(g.strategic_ui.visible))
	if hide_sw:
		return
	var vp: Viewport = g.get_viewport()
	var vp_sz: Vector2 = vp.get_visible_rect().size if vp != null else g.size
	if vp_sz.y <= 1.0:
		return
	var max_n: int = mini(ShipBreakupVfxType.MAX_SHOCKWAVES, breakup_vfx.shockwaves.size())
	var sw_hdr: float = 1.65 if bloom_enabled else 1.0
	var rf_mult: float = 0.45 if GameSettingsType.reduce_flashes() else 1.0
	for wi in range(max_n):
		var sw: Dictionary = breakup_vfx.shockwaves[wi] as Dictionary
		var t_w: float = clampf(float(sw["age"]) / maxf(0.1, float(sw["duration"])), 0.0, 1.0)
		var sc_w: Vector2 = mid_screen + (Vector2(sw["pos"]) - mid_world) * px
		if sc_w.x < -vp_sz.x * 0.5 or sc_w.x > vp_sz.x * 1.5 or sc_w.y < -vp_sz.y * 0.5 or sc_w.y > map_h + vp_sz.y * 0.5:
			continue
		var grow_w: float = 1.0 - pow(1.0 - t_w, 2.3)
		var r_px: float = minf(vp_sz.y * 0.55, float(sw["max_radius"]) * px * grow_w)
		var str_w: float = float(sw["strength"]) * pow(1.0 - t_w, 1.25) * rf_mult
		if r_px > 4.0 and str_w > 0.01:
			var wc: Color = sw["col"] as Color
			var thick_norm: float = clampf(float(sw.get("thickness_frac", 0.22)), 0.06, 0.42)
			titanic_layer.add_shockwave_ring(sc_w, r_px, wc, thick_norm, str_w, sw_hdr)


func draw_impact_puffs(canvas: CanvasItem, mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2) -> void:
	if impact_puffs.is_empty():
		return
	for pf_v in impact_puffs:
		var pf: Dictionary = pf_v as Dictionary
		var ps: Vector2 = mid_screen + (Vector2(pf["pos"]) - mid_world) * px
		if not view.has_point(ps):
			continue
		var t: float = clampf(float(pf["age"]) / maxf(0.05, float(pf["life"])), 0.0, 1.0)
		var max_r: float = float(pf["max_r"]) * clampf(px / 18.0, 0.65, 1.8)
		var cur_r: float = lerpf(2.5, max_r, 1.0 - pow(1.0 - t, 2.2))
		var smoke_a: float = 0.30 * sin(clampf(t, 0.0, 1.0) * PI) * (1.0 - t * 0.35)
		if smoke_a > 0.01:
			var ang: float = float(pf["seed"])
			var off1 := Vector2.from_angle(ang) * (cur_r * 0.28)
			var off2 := Vector2.from_angle(ang + 2.2) * (cur_r * 0.24)
			canvas.draw_circle(ps, cur_r, Color(0.70, 0.76, 0.80, smoke_a))
			canvas.draw_circle(ps + off1, cur_r * 0.68, Color(0.60, 0.66, 0.72, smoke_a * 0.75))
			canvas.draw_circle(ps + off2, cur_r * 0.55, Color(0.76, 0.82, 0.86, smoke_a * 0.65))
		if t < 0.22:
			var fk: float = 1.0 - t / 0.22
			canvas.draw_circle(ps, maxf(2.4, max_r * 0.42 * fk), Color(1.0, 0.82, 0.42, 0.82 * fk))
			canvas.draw_circle(ps, maxf(1.4, max_r * 0.22 * fk), Color(1.0, 0.98, 0.92, 0.95 * fk))


# ---------- 4. Additive HDR Neon Layer (GPU Bloom Target — Drawn via NeonCanvas) ----------

func draw_neon_layer(canvas: CanvasItem) -> void:
	if g == null or cam_px <= 0.01:
		return
	var mid_world := cam_mid_world
	var mid_screen := cam_mid_screen
	var px := cam_px
	var view := Rect2(Vector2.ZERO, Vector2(g.size.x, cam_map_h)).grow(140.0)
	var hdr_boost := 1.55 if bloom_enabled else 1.0
	if GameSettingsType.reduce_flashes():
		hdr_boost = minf(hdr_boost, 1.05)

	var _prof_on: bool = bool(g.get("perf_profile_enabled"))
	var _prof_t_start: int = Time.get_ticks_usec() if _prof_on else 0
	var _prof_t_c0: int = _prof_t_start

	# 0. Homeworld Tapered HDR Stern Engine Contrails (drawn beneath beams/flares)
	_draw_hdr_ship_contrails(canvas, mid_world, mid_screen, px, view, hdr_boost)
	var _prof_t_c1: int = Time.get_ticks_usec() if _prof_on else 0
	if _prof_on:
		var pd_c: Dictionary = g.get("perf_profile_draw") as Dictionary
		pd_c["neon_contrails"] = int(pd_c.get("neon_contrails", 0)) + (_prof_t_c1 - _prof_t_c0)

	# A. Theatrical 3-Phase Flank-Anchored Beams (beam-perpendicular multi-barrel offsets)
	var beam_halo_pts := PackedVector2Array()
	var beam_halo_cols := PackedColorArray()
	var beam_core_pts := PackedVector2Array()
	var beam_core_cols := PackedColorArray()
	var beam_punch_pts := PackedVector2Array()
	var beam_punch_cols := PackedColorArray()
	for effect in g.beam_effects:
		var from_ship: Dictionary = effect["from"]
		var to_ship: Dictionary = effect["to"]
		var a: Vector2 = mid_screen + (Vector2(from_ship["pos"]) - mid_world) * px
		var b_center: Vector2 = mid_screen + (Vector2(to_ship["pos"]) - mid_world) * px
		if not view.intersects(Rect2(a, Vector2.ZERO).expand(b_center)):
			continue
		var dur_b: float = maxf(0.05, float(effect.get("duration", 0.45)))
		var age_b: float = float(effect.get("age", 0.0))
		var t_norm: float = clampf(age_b / dur_b, 0.0, 1.0)
		var shooter_half: float = float(g._ship_screen_half_length(from_ship, px))
		a = g._muzzle_screen(from_ship, Vector2(to_ship["pos"]), a, float(from_ship["facing"]), shooter_half, int(g._ship_tons(from_ship)))
		# Anchor onto the struck flank/sidewall with subtle longitudinal hull-walk drift
		var tgt_hl: float = float(g._ship_screen_half_length(to_ship, px))
		var t_fwd: Vector2 = Vector2.from_angle(float(to_ship.get("facing", 0.0)))
		var t_right := Vector2(-t_fwd.y, t_fwd.x)
		var side_sign: float = 1.0 if (a - b_center).dot(t_right) >= 0.0 else -1.0
		var walk_seed: float = float(absi(hash(str(from_ship.get("id", "")))) & 31)
		var b: Vector2 = b_center + t_right * (side_sign * minf(tgt_hl * 0.34, 24.0)) + t_fwd * (sin(t_norm * 4.5 + walk_seed) * minf(tgt_hl * 0.24, 18.0))
		var b_dir: Vector2 = (b - a).normalized() if a.distance_squared_to(b) > 1.0 else Vector2.RIGHT
		var b_perp := Vector2(-b_dir.y, b_dir.x)
		# 3-phase beam envelope: ignition punch -> sustained plasma lance -> cooling filament
		var is_punch: bool = (age_b < 0.05)
		var alpha: float = 1.0
		var env_hdr: float = hdr_boost
		if is_punch:
			alpha = 1.0
			env_hdr = hdr_boost * 1.15
		elif age_b < 0.28:
			var p2_t: float = clampf((age_b - 0.05) / 0.23, 0.0, 1.0)
			alpha = lerpf(1.0, 0.84, p2_t)
			env_hdr = hdr_boost * (0.86 + 0.10 * sin(age_b * 75.0))
		else:
			var p3_t: float = clampf((age_b - 0.28) / maxf(0.05, dur_b - 0.28), 0.0, 1.0)
			alpha = (1.0 - p3_t) * 0.80
			env_hdr = hdr_boost * lerpf(0.84, 0.42, p3_t)
		var is_graser := bool(effect.get("graser", false))
		var is_et: bool = bool(effect.get("energy_torpedo", false))
		var is_gl: bool = bool(effect.get("grav_lance", false))
		var core_col: Color = Color(1.65 * env_hdr, 0.46 * env_hdr, 1.85 * env_hdr, alpha) if is_et else (Color(1.15 * env_hdr, 1.75 * env_hdr, 1.95 * env_hdr, alpha) if is_gl else (Color(1.65 * env_hdr, 1.45 * env_hdr, 0.78 * env_hdr, alpha) if is_graser else Color(0.62 * env_hdr, 1.25 * env_hdr, 1.75 * env_hdr, alpha)))
		var halo_col: Color = Color(1.15 * env_hdr, 0.22 * env_hdr, 1.45 * env_hdr, 0.36 * alpha) if is_et else (Color(0.42 * env_hdr, 1.25 * env_hdr, 1.65 * env_hdr, 0.36 * alpha) if is_gl else (Color(1.25 * env_hdr, 0.72 * env_hdr, 0.20 * env_hdr, 0.34 * alpha) if is_graser else Color(0.18 * env_hdr, 0.68 * env_hdr, 1.28 * env_hdr, 0.32 * alpha)))
		if is_punch:
			core_col = core_col.lerp(Color(1.9 * env_hdr, 1.9 * env_hdr, 1.9 * env_hdr, 1.0), 0.48)
		var beam_n: int = mini(5, maxi(1, int(effect["count"])))
		var sep_px: float = clampf(px * 0.16, 1.8, 4.4)
		for bi in range(beam_n):
			var off: Vector2 = b_perp * ((float(bi) - float(beam_n - 1) * 0.5) * sep_px)
			if is_punch:
				beam_punch_pts.append(a + off)
				beam_punch_pts.append(b + off)
				beam_punch_cols.append(core_col)
			beam_halo_pts.append(a + off)
			beam_halo_pts.append(b + off)
			beam_halo_cols.append(halo_col)
			beam_core_pts.append(a + off)
			beam_core_pts.append(b + off)
			beam_core_cols.append(core_col)
		# Directional turret muzzle light-splash & tight contained flank impact flash
		var muzzle_r: float = clampf(shooter_half * 0.24, 3.0, 9.5) * alpha
		canvas.draw_circle(a, muzzle_r * (1.45 if is_punch else 1.25), Color(halo_col.r, halo_col.g, halo_col.b, 0.30 * alpha))
		canvas.draw_circle(a + b_dir * (muzzle_r * 0.42), muzzle_r * 0.55, core_col)
		canvas.draw_circle(b, (8.2 if is_punch else 5.8) * alpha, Color(halo_col.r, halo_col.g, halo_col.b, 0.36 * alpha))
		canvas.draw_circle(b, (4.8 if is_punch else 3.2) * alpha, core_col)
	if not beam_halo_pts.is_empty():
		canvas.draw_multiline_colors(beam_halo_pts, beam_halo_cols, 5.2)
		canvas.draw_multiline_colors(beam_core_pts, beam_core_cols, 1.9)
	if not beam_punch_pts.is_empty():
		canvas.draw_multiline_colors(beam_punch_pts, beam_punch_cols, 3.4)

	# A2. Build 399 (Packet 06): HDR Laser-Head Pinch Flashes & Bomb-Pumped X-Ray Lances
	var lh_list: Array = g.laser_head_effects
	if not lh_list.is_empty():
		var lh_hdr: float = (1.8 if bloom_enabled else 1.15)
		if GameSettingsType.reduce_flashes():
			lh_hdr = minf(lh_hdr, 1.05)
		var lh_glow_pts := PackedVector2Array()
		var lh_glow_cols := PackedColorArray()
		var lh_core_pts := PackedVector2Array()
		var lh_core_cols := PackedColorArray()
		var pinch_pts := PackedVector2Array()
		var pinch_cols := PackedColorArray()
		for lh_raw in lh_list:
			var lh: Dictionary = lh_raw as Dictionary
			var tgt_lh: Dictionary = lh.get("target", {}) as Dictionary
			if tgt_lh.is_empty():
				continue
			if bool(g._is_hostile(tgt_lh)) and not bool(g._detected_ship(tgt_lh)):
				continue
			var tc_lh: Vector2 = mid_screen + (Vector2(tgt_lh.get("pos", Vector2.ZERO)) - mid_world) * px
			if not view.has_point(tc_lh):
				continue
			var ship_hl_lh: float = maxf(12.0, float(g._ship_screen_half_length(tgt_lh, px)))
			var from_dir_lh: Vector2 = Vector2(lh.get("from_dir", Vector2.RIGHT))
			if from_dir_lh.length_squared() < 0.0001:
				from_dir_lh = Vector2.RIGHT
			var is_host_lh: bool = bool(lh.get("hostile", false))
			var beam_tint: Color = Color(1.0, 0.78, 0.34) if is_host_lh else Color(0.42, 0.96, 1.0)
			var pen_n_lh: int = int(lh.get("penetrated", 0))
			var age_lh: float = float(lh.get("age", 0.0))
			var det_n_lh: int = clampi(int(lh.get("hits", 1)), 1, 10)
			var lh_rng := RandomNumberGenerator.new()
			lh_rng.seed = absi(int(lh.get("seed", 17)) * 41)
			for hi in range(det_n_lh):
				var stagger: float = float(hi) * 0.032
				var lt: float = clampf((age_lh - stagger) / 0.62, 0.0, 1.0)
				if age_lh < stagger or lt >= 1.0:
					continue
				var ang_off: float = lh_rng.randf_range(-0.62, 0.62)
				var stand_r: float = ship_hl_lh * lh_rng.randf_range(1.45, 2.65)
				var pinch_dir: Vector2 = from_dir_lh.rotated(ang_off)
				var pinch_s: Vector2 = tc_lh + pinch_dir * stand_r
				var perp_p := Vector2(-pinch_dir.y, pinch_dir.x)
				if lt < 0.38:
					var pf_lh: float = 1.0 - lt / 0.38
					var star_r: float = lerpf(6.0, 22.0, 1.0 - pf_lh) * clampf(px / 10.0, 0.85, 1.65)
					var pcol_hdr := Color(beam_tint.r * lh_hdr, beam_tint.g * lh_hdr, beam_tint.b * lh_hdr, 0.92 * pf_lh)
					var dcol_hdr := Color(1.0 * lh_hdr, 1.0 * lh_hdr, 0.96 * lh_hdr, 0.90 * pf_lh)
					pinch_pts.append(pinch_s + Vector2(-star_r, 0.0))
					pinch_pts.append(pinch_s + Vector2(star_r, 0.0))
					pinch_cols.append(pcol_hdr)
					pinch_pts.append(pinch_s + Vector2(0.0, -star_r))
					pinch_pts.append(pinch_s + Vector2(0.0, star_r))
					pinch_cols.append(pcol_hdr)
					var diag_r: float = star_r * 0.62
					pinch_pts.append(pinch_s + Vector2(-diag_r, -diag_r))
					pinch_pts.append(pinch_s + Vector2(diag_r, diag_r))
					pinch_cols.append(dcol_hdr)
					pinch_pts.append(pinch_s + Vector2(-diag_r, diag_r))
					pinch_pts.append(pinch_s + Vector2(diag_r, -diag_r))
					pinch_cols.append(dcol_hdr)
					canvas.draw_circle(pinch_s, maxf(3.0, star_r * 0.42), dcol_hdr)
				if lt >= 0.03 and lt <= 0.72:
					var bf_lh: float = sin(clampf((lt - 0.03) / 0.69, 0.0, 1.0) * PI)
					for li in range(4):
						var aim_lat: float = (float(li) - 1.5) * ship_hl_lh * 0.24 + lh_rng.randf_range(-2.5, 2.5)
						var hit_depth: float = ship_hl_lh * (0.28 if hi < pen_n_lh else 0.78)
						var aim_s: Vector2 = tc_lh + pinch_dir * hit_depth + perp_p * aim_lat
						lh_glow_pts.append(pinch_s)
						lh_glow_pts.append(aim_s)
						lh_glow_cols.append(Color(beam_tint.r * lh_hdr, beam_tint.g * lh_hdr, beam_tint.b * lh_hdr, 0.62 * bf_lh))
						lh_core_pts.append(pinch_s)
						lh_core_pts.append(aim_s)
						lh_core_cols.append(Color(1.0 * lh_hdr, 1.0 * lh_hdr, 0.98 * lh_hdr, 0.98 * bf_lh))
						if lt >= 0.08:
							var imp_col: Color = Color(1.0 * lh_hdr, 0.74 * lh_hdr, 0.30 * lh_hdr, 0.90 * bf_lh) if hi < pen_n_lh else Color(0.42 * lh_hdr, 0.96 * lh_hdr, 1.0 * lh_hdr, 0.85 * bf_lh)
							canvas.draw_circle(aim_s, maxf(1.8, 3.8 * bf_lh), imp_col)
		if not lh_glow_pts.is_empty():
			canvas.draw_multiline_colors(lh_glow_pts, lh_glow_cols, 3.8)
			canvas.draw_multiline_colors(lh_core_pts, lh_core_cols, 1.25)
		if not pinch_pts.is_empty():
			canvas.draw_multiline_colors(pinch_pts, pinch_cols, 1.8)

	# B. Additive HDR Missile Drive Flares & Overthrust Impeller Surges
	var msl_pts := PackedVector2Array()
	var msl_cols := PackedColorArray()
	for m in g.missiles:
		if bool(m["dead"]) or not bool(m.get("powered", true)):
			continue
		if bool(g._is_hostile_salvo(m)) and not bool(g._detected(m)):
			continue
		var ms: Vector2 = mid_screen + (Vector2(m["pos"]) - mid_world) * px
		if not view.has_point(ms):
			continue
		var mv := Vector2(m["vel"])
		var mdir := mv.normalized() if mv.length_squared() > 0.001 else Vector2.RIGHT
		# Build 376: Tone down additive HDR missile drive flare by ~50% and anchor aft of hull so missiles stay crisp.
		var mcol := Color(1.15 * hdr_boost, 0.34 * hdr_boost, 0.16 * hdr_boost, 0.36) if bool(g._is_hostile_salvo(m)) else Color(0.22 * hdr_boost, 0.92 * hdr_boost, 1.25 * hdr_boost, 0.36)
		msl_pts.append(ms - mdir * 2.5)
		msl_pts.append(ms - mdir * clampf(6.0 + px * 0.14, 6.0, 16.0))
		msl_cols.append(mcol)
	if not msl_pts.is_empty():
		canvas.draw_multiline_colors(msl_pts, msl_cols, 1.8)

	# Build 362: Suppress legacy 2D overthrust streaks & 2D breach flames when 3D hulls are active.
	var use_3d_ships: bool = is_3d_ships_active()

	# Build 352: Subtle engine & impeller-emitter anchored overthrust VFX (2D/sprite fallback only)
	if not use_3d_ships:
		for s in g.fleet:
			if not bool(s["alive"]) or not bool(s.get("overthrust", false)):
				continue
			if bool(g._is_hostile(s)) and not bool(g._detected_ship(s)):
				continue
			var sc: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
			if not view.has_point(sc):
				continue
			var hl: float = float(g._ship_screen_half_length(s, px))
			var fac_ot: float = float(s["facing"])
			var fwd_ot := Vector2(cos(fac_ot), sin(fac_ot))
			var rgt_ot := Vector2(-fwd_ot.y, fwd_ot.x)
			var pulse := 0.86 + 0.14 * sin(float(g.game_time) * 14.0)
			var aft_base: Vector2 = sc - fwd_ot * (hl * 0.90)
			var plume_len: float = clampf(hl * 0.40, 5.5, 22.0) * pulse
			var side_off: float = clampf(hl * 0.14, 1.5, 5.5)
			var core_r: float = clampf(hl * 0.08, 1.3, 3.2)
			var glow_col := Color(1.35 * hdr_boost, 0.88 * hdr_boost, 0.38 * hdr_boost, 0.24 * pulse)
			var core_col := Color(1.55 * hdr_boost, 1.28 * hdr_boost, 0.78 * hdr_boost, 0.52 * pulse)
			var ring_col := Color(1.25 * hdr_boost, 0.95 * hdr_boost, 0.48 * hdr_boost, 0.22 * pulse)
			# Twin aft thruster exhaust streaks + slim centerline core strictly behind the stern
			for sgn in [-1.0, 1.0]:
				var p0: Vector2 = aft_base + rgt_ot * (side_off * float(sgn))
				var p1: Vector2 = p0 - fwd_ot * (plume_len * 0.82)
				canvas.draw_line(p0, p1, glow_col, clampf(hl * 0.11, 1.8, 4.2), true)
				canvas.draw_line(p0, p0 - fwd_ot * (plume_len * 0.48), core_col, clampf(hl * 0.055, 1.0, 2.0), true)
				canvas.draw_circle(p0, core_r * 0.72, core_col)
			canvas.draw_line(aft_base, aft_base - fwd_ot * plume_len, glow_col, clampf(hl * 0.09, 1.5, 3.4), true)
			canvas.draw_line(aft_base, aft_base - fwd_ot * (plume_len * 0.58), core_col, clampf(hl * 0.045, 0.9, 1.8), true)
			canvas.draw_circle(aft_base, core_r, core_col)
			# Subtle fore & aft impeller-ring emitter node accents
			var tick_w: float = clampf(hl * 0.22, 2.2, 7.2)
			for end_s in [-0.74, 0.74]:
				var ec: Vector2 = sc + fwd_ot * (hl * float(end_s))
				canvas.draw_line(ec - rgt_ot * tick_w, ec + rgt_ot * tick_w, ring_col, clampf(hl * 0.04, 1.0, 1.8), true)

	# C. Additive HDR Light Show Rings & Sparks (true Geometry Wars neon!)
	if not (g.fx_rings as Array).is_empty() or not (g.fx_sparks as Array).is_empty():
		var grow := clampf(px / 28.0, 0.35, 2.2)
		var max_ring_r := minf(float(g.size.x), cam_map_h) * 0.35
		var ring_pts := PackedVector2Array()
		var ring_glow_cols := PackedColorArray()
		var ring_core_cols := PackedColorArray()
		var static_tick: int = floori(float(g.game_time) * 14.0)
		for r in g.fx_rings:
			var age := float(r["age"])
			if age < 0.0:
				continue
			var t := clampf(age / float(r["life"]), 0.0, 1.0)
			var c: Vector2 = g._fx_centre(r, mid_world, mid_screen, px) + Vector2(r["off"]) * grow
			if not view.has_point(c):
				continue
			var radius := minf(max_ring_r, lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - t, 2.0)) * grow)
			var col: Color = r["col"]
			var alpha := 1.0 - t
			var arc_half: float = float(r.get("arc_half", PI))
			var glow_c := Color(col.r * hdr_boost, col.g * hdr_boost, col.b * hdr_boost, 0.25 * alpha)
			var core_c := Color(minf(3.0, col.r * hdr_boost * 1.15 + 0.25), minf(3.0, col.g * hdr_boost * 1.15 + 0.25), minf(3.0, col.b * hdr_boost * 1.15 + 0.25), 0.95 * alpha)
			if arc_half < PI - 0.01:
				var arc_center: float = float(r.get("arc_center", 0.0))
				var a0: float = arc_center - arc_half
				var a1: float = arc_center + arc_half
				var segs_a: int = 16
				var prev_a: Vector2 = c + Vector2.from_angle(a0) * radius
				for ai in range(1, segs_a + 1):
					var ang_i: float = lerpf(a0, a1, float(ai) / float(segs_a))
					var nxt_a: Vector2 = c + Vector2.from_angle(ang_i) * radius
					ring_pts.append(prev_a)
					ring_pts.append(nxt_a)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev_a = nxt_a
				# Build 332: Crisp radar-static interference ticks along the directional EM wavefront
				var t_rng := RandomNumberGenerator.new()
				t_rng.seed = absi(int(round(float(r.get("rot0", 0.0)) * 1000.0)) + static_tick * 53)
				var tick_glow := Color(col.r * hdr_boost, col.g * hdr_boost, col.b * hdr_boost, 0.20 * alpha)
				var tick_core := Color(minf(3.0, col.r * hdr_boost * 1.25 + 0.35), minf(3.0, col.g * hdr_boost * 1.25 + 0.35), minf(3.0, col.b * hdr_boost * 1.25 + 0.35), 0.85 * alpha)
				for _ti in range(5):
					var ta: float = t_rng.randf_range(a0 + 0.06, a1 - 0.06)
					var dir_t: Vector2 = Vector2.from_angle(ta)
					var t_len: float = t_rng.randf_range(2.8, 6.5) * grow
					var r_off: float = radius + t_rng.randf_range(-1.5, 2.0) * grow
					ring_pts.append(c + dir_t * maxf(2.0, r_off - t_len * 0.4))
					ring_pts.append(c + dir_t * (r_off + t_len * 0.6))
					ring_glow_cols.append(tick_glow)
					ring_core_cols.append(tick_core)
			else:
				var segs := 20 if int(r["sides"]) >= 10 else int(r["sides"])
				var rot := 0.0 if int(r["sides"]) >= 10 else float(r["rot0"]) + float(r["spin"]) * age
				# Build 117: transform cached unit-circle table instead of calling Vector2.from_angle() per segment.
				var unit_pts := unit_circle(segs)
				if absf(rot) < 0.0001:
					var prev := c + unit_pts[0] * radius
					for i in range(1, segs + 1):
						var nxt := c + unit_pts[i] * radius
						ring_pts.append(prev)
						ring_pts.append(nxt)
						ring_glow_cols.append(glow_c)
						ring_core_cols.append(core_c)
						prev = nxt
				else:
					var cr := cos(rot) * radius
					var sr := sin(rot) * radius
					var u0: Vector2 = unit_pts[0]
					var prev := Vector2(c.x + u0.x * cr - u0.y * sr, c.y + u0.x * sr + u0.y * cr)
					for i in range(1, segs + 1):
						var ui: Vector2 = unit_pts[i]
						var nxt := Vector2(c.x + ui.x * cr - ui.y * sr, c.y + ui.x * sr + ui.y * cr)
						ring_pts.append(prev)
						ring_pts.append(nxt)
						ring_glow_cols.append(glow_c)
						ring_core_cols.append(core_c)
						prev = nxt
		if not ring_pts.is_empty():
			canvas.draw_multiline_colors(ring_pts, ring_glow_cols, 5.0)
			canvas.draw_multiline_colors(ring_pts, ring_core_cols, 1.6)

		var spark_pts := PackedVector2Array()
		var spark_cols := PackedColorArray()
		for p in g.fx_sparks:
			var age := float(p["age"])
			if age < 0.0:
				continue
			var c: Vector2 = g._fx_centre(p, mid_world, mid_screen, px) + Vector2(p["off"]) * grow
			if not view.has_point(c):
				continue
			var alpha := 1.0 - clampf(age / float(p["life"]), 0.0, 1.0)
			var vel: Vector2 = Vector2(p["vel"]) * grow
			var vlen_sq := vel.length_squared()
			var tail: Vector2 = c - (vel * 0.038 if vlen_sq > 2025.0 else (vel.normalized() * 1.8 if vlen_sq > 0.001 else Vector2(1.8, 0.0)))
			var col: Color = p["col"]
			spark_pts.append(c)
			spark_pts.append(tail)
			spark_cols.append(Color(col.r * hdr_boost * 1.2, col.g * hdr_boost * 1.2, col.b * hdr_boost * 1.2, alpha))
		if not spark_pts.is_empty():
			canvas.draw_multiline_colors(spark_pts, spark_cols, 2.0)

		# Build 326/394: Crisp HDR 4-point white/cyan diamond PD/CM intercept bursts
		var burst_pts := PackedVector2Array()
		var burst_cols := PackedColorArray()
		for r_d in g.fx_rings:
			var age_d: float = float(r_d["age"])
			var life_d: float = float(r_d["life"])
			if age_d < 0.0 or age_d > life_d * 0.55 or not bool(r_d.get("is_intercept", false)):
				continue
			var cd: Vector2 = g._fx_centre(r_d, mid_world, mid_screen, px) + Vector2(r_d["off"]) * grow
			if not view.has_point(cd):
				continue
			var fd: float = clampf(1.0 - age_d / maxf(0.01, life_d * 0.55), 0.0, 1.0)
			var sr_d: float = lerpf(5.0, 16.0, 1.0 - fd) * grow
			var cr_d: float = sr_d * 0.42
			var dcol_outer := Color(0.55 * hdr_boost * 1.2, 0.96 * hdr_boost * 1.2, 1.0 * hdr_boost * 1.2, fd * 0.92)
			var dcol_core := Color(1.0 * hdr_boost * 1.35, 1.0 * hdr_boost * 1.35, 1.0 * hdr_boost * 1.35, fd * 0.98)
			burst_pts.append(cd + Vector2(-sr_d, 0.0))
			burst_pts.append(cd + Vector2(sr_d, 0.0))
			burst_cols.append(dcol_outer)
			burst_pts.append(cd + Vector2(0.0, -sr_d))
			burst_pts.append(cd + Vector2(0.0, sr_d))
			burst_cols.append(dcol_outer)
			var dp0 := cd + Vector2(0.0, -cr_d)
			var dp1 := cd + Vector2(cr_d, 0.0)
			var dp2 := cd + Vector2(0.0, cr_d)
			var dp3 := cd + Vector2(-cr_d, 0.0)
			burst_pts.append(dp0)
			burst_pts.append(dp1)
			burst_cols.append(dcol_core)
			burst_pts.append(dp1)
			burst_pts.append(dp2)
			burst_cols.append(dcol_core)
			burst_pts.append(dp2)
			burst_pts.append(dp3)
			burst_cols.append(dcol_core)
			burst_pts.append(dp3)
			burst_pts.append(dp0)
			burst_cols.append(dcol_core)
		if not burst_pts.is_empty():
			canvas.draw_multiline_colors(burst_pts, burst_cols, 1.8)

	# D. Active Hull Breach Flames, Electrical Arcs & Wreck Secondary Cook-Offs
	var flame_pts := PackedVector2Array()
	var flame_cols := PackedColorArray()
	if not use_3d_ships:
		for sid in breaches_by_ship.keys():
			var ship: Dictionary = g._ship(str(sid))
			if ship.is_empty() or bool(ship.get("withdrawn", false)) or (not bool(ship["alive"]) and not bool(ship.get("struck", false)) and not bool(ship.get("hulked", false)) and not bool(ship.get("going_critical", false))):
				continue
			if bool(g._is_hostile(ship)) and not bool(g._detected_ship(ship)):
				continue
			var sc: Vector2 = mid_screen + (Vector2(ship["pos"]) - mid_world) * px
			if not view.has_point(sc):
				continue
			var hl: float = float(g._ship_screen_half_length(ship, px))
			if hl < 6.0:
				continue
			var facing := float(ship["facing"])
			var cos_f := cos(facing)
			var sin_f := sin(facing)
			var svel := Vector2(ship["vel"])
			var sweep := -svel.normalized() if svel.length_squared() > 0.01 else Vector2(-cos_f, -sin_f)
			for b in breaches_by_ship[sid]:
				var lpos := Vector2(b["local"])
				var rot_l := Vector2(lpos.x * cos_f - lpos.y * sin_f, lpos.x * sin_f + lpos.y * cos_f)
				var bp := sc + rot_l * hl
				var anim_t: float = float(g.game_time)
				var flick := 0.65 + 0.35 * sin(anim_t * 24.0 + float(b["phase"]))
				var flen := clampf(hl * 0.24 * float(b["fire"]) * flick, 3.0, 22.0)
				var ldir: Vector2 = rot_l.normalized() if rot_l.length_squared() > 0.0001 else Vector2(cos_f, sin_f)
				var fdir := (sweep * 0.7 + ldir * 0.5).normalized()
				flame_pts.append(bp)
				flame_pts.append(bp + fdir * flen)
				flame_cols.append(Color(2.2 * hdr_boost, 0.95 * hdr_boost, 0.22 * hdr_boost, 0.85 * flick))
				# Intermittent blue-white electrical arcs along damaged bulkheads
				if sin(anim_t * 31.0 + float(b["phase"]) * 3.0) > 0.86:
					var arc_end := bp + Vector2.from_angle(float(b["phase"]) + anim_t * 9.0) * (flen * 0.85)
					flame_pts.append(bp)
					flame_pts.append(arc_end)
					flame_cols.append(Color(0.8 * hdr_boost, 1.8 * hdr_boost, 2.6 * hdr_boost, 0.9))

	# Glowing molten torn seams & secondary micro-explosions on UV-sliced textured wreck chunks
	if breakup_vfx != null and not breakup_vfx.wreck_chunks.is_empty():
		var ship_scale_n: float = float(g._ship_scale(px))
		var is_3d_n: bool = is_3d_ships_active()
		var hot_seam := Color(2.4 * hdr_boost, 0.82 * hdr_boost, 0.22 * hdr_boost, 0.92)
		var cool_seam := Color(0.35, 0.14, 0.08, 0.35)
		for ch_n_v in breakup_vfx.wreck_chunks:
			var ch_n: Dictionary = ch_n_v as Dictionary
			var cs_n: Vector2 = mid_screen + (Vector2(ch_n["pos"]) - mid_world) * px
			if not view.has_point(cs_n):
				continue
			var hl_n: float = float(g._ship_half_length(int(ch_n["tons"]), ship_scale_n))
			var seam_pts: PackedVector2Array = ch_n["seam_pts"]
			var age_n: float = float(ch_n["age"])
			var heat_n: float = clampf(1.0 - age_n / maxf(1.0, float(ch_n.get("seam_cool_s", 16.0))), 0.0, 1.0)
			var fac_n: String = str(ch_n.get("faction", "manticore"))
			var tier_n: String = str(ch_n.get("tier", "cruiser"))
			var cid_n: String = str(ch_n.get("class_id", ""))
			# Build 383: Skip flat 2D neon seam polylines when the chunk renders its molten edge in true 3D
			var skip_2d_seam: bool = is_3d_n and ShipSpriteLibraryType.resolve_model_path(fac_n, tier_n, cid_n) != ""
			if not skip_2d_seam and seam_pts.size() >= 2 and heat_n > 0.05:
				var tex_n: Texture2D = ShipSpriteLibraryType.load_sprite(fac_n, tier_n, cid_n)
				var dims_n: Vector2 = _chunk_sprite_dims(tier_n, tex_n, hl_n) if tex_n != null else Vector2(hl_n * 2.55, hl_n)
				var half_dn: Vector2 = dims_n * 0.5
				var f_n: float = float(ch_n["facing"])
				var cf_n: float = cos(f_n)
				var sf_n: float = sin(f_n)
				var scol_n: Color = cool_seam.lerp(hot_seam, heat_n)
				for si_n in range(seam_pts.size() - 1):
					var p0_l: Vector2 = seam_pts[si_n]
					var p1_l: Vector2 = seam_pts[si_n + 1]
					var a_s := Vector2(cs_n.x + p0_l.x * half_dn.x * cf_n - p0_l.y * half_dn.y * sf_n, cs_n.y + p0_l.x * half_dn.x * sf_n + p0_l.y * half_dn.y * cf_n)
					var b_s := Vector2(cs_n.x + p1_l.x * half_dn.x * cf_n - p1_l.y * half_dn.y * sf_n, cs_n.y + p1_l.x * half_dn.x * sf_n + p1_l.y * half_dn.y * cf_n)
					flame_pts.append(a_s)
					flame_pts.append(b_s)
					flame_cols.append(scol_n)
			var sf_n_fl: float = float(ch_n["sec_flash"])
			if sf_n_fl > 0.01:
				canvas.draw_circle(cs_n, clampf(hl_n * 0.45 * sf_n_fl, 4.0, 26.0), Color(2.6 * hdr_boost, 1.45 * hdr_boost, 0.35 * hdr_boost, sf_n_fl))

	# Burning edges & secondary micro-explosions on legacy drifting broken hull pieces
	for ch in wreck_chunks:
		var cs: Vector2 = mid_screen + (Vector2(ch["pos"]) - mid_world) * px
		if not view.has_point(cs):
			continue
		var hl_c: float = float(g._ship_half_length(int(ch["tons"]), float(g._ship_scale(px))))
		var b_pt := cs + Vector2(ch["burn_edge"]).rotated(float(ch["facing"])) * hl_c
		if float(ch["age"]) < float(ch["fire_life"]):
			var fade_f := 1.0 - float(ch["age"]) / float(ch["fire_life"])
			var flick2 := 0.6 + 0.4 * sin(float(g.game_time) * 21.0 + float(ch["facing"]) * 4.0)
			var f_end := b_pt + Vector2.from_angle(float(ch["facing"]) + PI * 0.5) * clampf(hl_c * 0.28 * flick2, 3.0, 18.0)
			flame_pts.append(b_pt)
			flame_pts.append(f_end)
			flame_cols.append(Color(2.2 * hdr_boost, 0.78 * hdr_boost, 0.18 * hdr_boost, 0.8 * fade_f))
		var sf := float(ch["sec_flash"])
		if sf > 0.01:
			canvas.draw_circle(b_pt, clampf(hl_c * 0.45 * sf, 4.0, 26.0), Color(2.6 * hdr_boost, 1.45 * hdr_boost, 0.35 * hdr_boost, sf))

	# Trailing fire embers & sparks from damaged ships and burning wrecks (micro-particle culled at px < 1.5)
	if px >= 1.5:
		for e in embers:
			var es: Vector2 = mid_screen + (Vector2(e["pos"]) - mid_world) * px
			if not view.has_point(es):
				continue
			var fade_e := 1.0 - clampf(float(e["age"]) / float(e["life"]), 0.0, 1.0)
			var ev := Vector2(e["vel"])
			var edir := ev.normalized() if ev.length_squared() > 0.001 else Vector2.RIGHT
			var ec: Color = e["col"]
			flame_pts.append(es)
			flame_pts.append(es - edir * clampf(4.0 + px * 0.11, 4.0, 14.0))
			flame_cols.append(Color(ec.r, ec.g, ec.b, 0.90 * fade_e))
			if fade_e > 0.55:
				canvas.draw_circle(es, clampf(1.2 + px * 0.02, 1.2, 2.6), Color(1.0, 0.96, 0.84, 0.88 * fade_e))

	if not flame_pts.is_empty():
		canvas.draw_multiline_colors(flame_pts, flame_cols, 2.2)

	# D2. Build 366: Beat 1 Critical Reactor Breach — accelerating amber/white containment flare & venting arcs
	for s_crit_v in g.fleet:
		var s_crit: Dictionary = s_crit_v as Dictionary
		if not bool(s_crit.get("going_critical", false)):
			continue
		if bool(g._is_hostile(s_crit)) and not bool(g._detected_ship(s_crit)):
			continue
		var c_sc: Vector2 = mid_screen + (Vector2(s_crit["pos"]) - mid_world) * px
		if not view.has_point(c_sc):
			continue
		var c_dur: float = maxf(0.2, float(s_crit.get("critical_dur", 2.8)))
		var c_prog: float = clampf(float(s_crit.get("critical_t", 0.0)) / c_dur, 0.0, 1.0)
		var c_hl: float = maxf(10.0, float(g._ship_screen_half_length(s_crit, px)))
		var pulse_f: float = lerpf(8.0, 34.0, c_prog * c_prog)
		var pulse_w: float = 0.55 + 0.45 * sin(float(g.game_time) * pulse_f)
		var core_r_c: float = c_hl * lerpf(0.32, 0.92, c_prog) * (0.85 + 0.30 * pulse_w)
		var outer_col := Color(2.4 * hdr_boost, lerpf(0.85, 1.85, c_prog) * hdr_boost, lerpf(0.18, 1.15, c_prog) * hdr_boost, (0.34 + 0.36 * c_prog) * pulse_w)
		var inner_col := Color(2.6 * hdr_boost, lerpf(1.7, 2.5, c_prog) * hdr_boost, lerpf(0.75, 2.4, c_prog) * hdr_boost, 0.72 + 0.25 * c_prog)
		canvas.draw_circle(c_sc, core_r_c * 1.65, outer_col)
		canvas.draw_circle(c_sc, core_r_c * 0.78, inner_col)
		var ring_r_c: float = c_hl * lerpf(1.65, 0.75, c_prog) + 6.0 * pulse_w
		canvas.draw_arc(c_sc, ring_r_c, 0.0, TAU, 36, Color(2.2 * hdr_boost, 0.62 * hdr_boost, 0.24 * hdr_boost, 0.55 + 0.40 * c_prog), 2.2)
		var arc_pts := PackedVector2Array()
		var arc_cols := PackedColorArray()
		var arc_n: int = 4 + int(c_prog * 5.0)
		for ai in range(arc_n):
			var aa: float = float(ai) * (TAU / float(arc_n)) + float(g.game_time) * (3.2 + 5.0 * c_prog)
			var a_len: float = c_hl * lerpf(0.65, 1.55, c_prog) * (0.7 + 0.3 * sin(aa * 3.0 + float(g.game_time) * 19.0))
			arc_pts.append(c_sc)
			arc_pts.append(c_sc + Vector2.from_angle(aa) * a_len)
			arc_cols.append(Color(1.2 * hdr_boost, 2.1 * hdr_boost, 2.8 * hdr_boost, 0.62 + 0.32 * c_prog))
		if not arc_pts.is_empty():
			canvas.draw_multiline_colors(arc_pts, arc_cols, 1.8)

	# E. Close-Zoom Only (px >= 32): Atmosphere Venting Frost & Tumbling EVA/Crew Silhouettes
	if px >= CLOSE_ZOOM_PX and not vent_bodies.is_empty():
		var body_pts := PackedVector2Array()
		var body_cols := PackedColorArray()
		for vb in vent_bodies:
			var vs: Vector2 = mid_screen + (Vector2(vb["pos"]) - mid_world) * px
			if not view.has_point(vs):
				continue
			var fade_v := 1.0 - clampf(float(vb["age"]) / float(vb["life"]), 0.0, 1.0)
			if bool(vb["is_body"]):
				var ang := float(vb["angle"])
				var spine := Vector2.from_angle(ang) * 2.6
				var arms := Vector2.from_angle(ang + PI * 0.5) * 1.9
				var bcol := Color(0.85, 0.92, 1.0, 0.78 * fade_v)
				body_pts.append(vs - spine)
				body_pts.append(vs + spine)
				body_cols.append(bcol)
				body_pts.append(vs - arms)
				body_pts.append(vs + arms)
				body_cols.append(bcol)
			else:
				var puff_r := lerpf(2.0, 9.0, clampf(float(vb["age"]) / float(vb["life"]), 0.0, 1.0))
				canvas.draw_circle(vs, puff_r, Color(0.75, 0.90, 1.0, 0.16 * fade_v))
		if not body_pts.is_empty():
			canvas.draw_multiline_colors(body_pts, body_cols, 1.2)
	if _prof_on:
		var _prof_t_end: int = Time.get_ticks_usec()
		var pd_e: Dictionary = g.get("perf_profile_draw") as Dictionary
		pd_e["neon_beams_fx"] = int(pd_e.get("neon_beams_fx", 0)) + (_prof_t_end - _prof_t_c1)
		pd_e["neon_total_us"] = int(pd_e.get("neon_total_us", 0)) + (_prof_t_end - _prof_t_start)


# Build 399 / Build 421 / Build 422 / Build 423 (Phase 3): Single pre-sized indexed-triangle ribbon
# reading directly from TacticalSimStore flat ring buffers (zero Dictionary lookups, interpolated head).
func _draw_hdr_ship_contrails(canvas: CanvasItem, mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, hdr_boost: float) -> void:
	if g == null or px < 1.5:
		return
	var store = g.sim_store
	var use_soa: bool = (store != null and store.ship_count > 0)
	var tr_dict: Dictionary = g.trails
	if not use_soa and tr_dict.is_empty():
		return
	var now_t: float = float(g.game_time)
	var interp_a: float = float(g._sim_interp_alpha) if str(g.state) == "exec" else 1.0
	var trail_life: float = maxf(1.0, float(g.TRAIL_MAX) * float(g.TRAIL_STEP))
	var vis_life: float = maxf(1.0, trail_life * 0.62)
	var inv_vis_life: float = 1.0 / vis_life
	var core_hdr: float = minf(2.0, hdr_boost * 1.12)
	var base_w_scale: float = clampf(px * 0.22, 1.4, 5.2)
	var ct_stride: int = 1 if px >= 6.0 else (2 if px >= 3.2 else (3 if px >= 1.8 else 4))
	var min_len_sq: float = 0.25 if px >= 6.0 else 2.25
	var draw_core_hair: bool = (px >= 4.5)
	var fleet_list: Array = g.fleet as Array
	var det_cache: Dictionary = g.frame_detected_cache
	if fleet_list.size() != _contrail_col_fleet_cnt or _contrail_col_cache.size() > 256:
		_contrail_col_cache.clear()
		_contrail_col_fleet_cnt = fleet_list.size()
	var v_cap: int = maxi(1024, _ct_pts.size())
	if _ct_pts.size() < v_cap:
		_ct_pts.resize(v_cap)
		_ct_cols.resize(v_cap)
		_ct_idx.resize((v_cap >> 2) * 6)
	var v_cnt: int = 0
	var i_cnt: int = 0
	var cap_ring: int = store.TRAIL_CAP if use_soa else 80
	for s_raw in fleet_list:
		var s: Dictionary = s_raw as Dictionary
		var sid_c: String = str(s.get("id", ""))
		if bool(g._is_hostile(s)) and not bool(det_cache.get(sid_c, false)):
			continue
		var si: int = int(s.get("_soa_i", -1)) if use_soa else -1
		var n: int = 0
		var ring_base: int = 0
		var ring_hd: int = 0
		var t_arr: Array = []
		var use_ring_s: bool = (si >= 0 and si < store.ship_count)
		if use_ring_s:
			n = store.trail_count[si]
			ring_base = si * cap_ring
			ring_hd = store.trail_head[si]
		else:
			if not tr_dict.has(sid_c):
				continue
			t_arr = tr_dict[sid_c] as Array
			n = t_arr.size()
		if n < 1:
			continue
		var is_alive_s: bool = bool(s.get("alive", false)) and not bool(s.get("withdrawn", false))
		var add_live: bool = is_alive_s and not StealthType.is_dark(s)
		var total: int = n + (1 if add_live else 0)
		if total < 2:
			continue
		var ship_c: Color
		if str(s.get("mutiny_state", "")) != "":
			ship_c = Color(g._ship_color(s))
		elif _contrail_col_cache.has(sid_c):
			ship_c = _contrail_col_cache[sid_c] as Color
		else:
			ship_c = Color(g._ship_color(s))
			_contrail_col_cache[sid_c] = ship_c
		var coast_rgb: Color = ship_c.lerp(Color(0.32, 0.44, 0.62), 0.55)
		var ot_rgb := Color(1.0, 0.72, 0.26)
		var inv_tot: float = 1.0 / float(maxi(1, total - 1))
		var prev_w_pt := Vector2.INF
		var prev_w_m: float = 1.0
		var prev_dark: bool = true
		var prev_s := Vector2.ZERO
		var prev_f: float = 0.0
		var live_stern := Vector2.ZERO
		var live_wm: float = 1.0
		var live_pst: int = 1
		if add_live:
			var tons_s: float = store.ship_tons[si] if use_ring_s else float(g._ship_tons(s))
			var world_hl: float = store.ship_world_hl[si] if use_ring_s else clampf(pow(maxf(1.0, tons_s) / 100000.0, 0.28) * 0.42, 0.28, 1.35)
			var l_pos: Vector2 = store.interp_ship_pos(si, interp_a) if (use_ring_s and interp_a < 0.999) else Vector2(s["pos"])
			var l_face: float = store.interp_ship_facing(si, interp_a) if (use_ring_s and interp_a < 0.999) else float(s["facing"])
			live_stern = l_pos - Vector2.from_angle(l_face) * world_hl
			var is_ot_s: bool = bool(s.get("overthrust", false))
			var is_c_s: bool = bool(s.get("coast", false)) or float(s.get("plan_thrust", 0.0)) <= 0.04
			live_pst = 3 if is_ot_s else (2 if is_c_s else 1)
			live_wm = clampf(pow(maxf(1.0, tons_s) / 100000.0, 0.22), 0.72, 1.85) * (1.45 if is_ot_s else (0.58 if is_c_s else 1.0))
		var i: int = 0
		var first_iter: bool = true
		while i < total:
			var wp := Vector2.INF
			var wm: float = 1.0
			var ps_b: int = 1
			var pt_t: float = -1.0
			if i < n:
				if use_ring_s:
					var r_idx: int = ring_base + ((ring_hd - n + i + cap_ring) % cap_ring)
					wp = store.trail_pos[r_idx]
					wm = store.trail_w[r_idx]
					ps_b = int(store.trail_state[r_idx])
					pt_t = store.trail_t[r_idx]
				else:
					var raw_pt: Variant = t_arr[i]
					if raw_pt is Dictionary:
						var pd: Dictionary = raw_pt as Dictionary
						var pv: Variant = pd.get("pos", Vector2.INF)
						wp = pv as Vector2 if pv is Vector2 else Vector2.INF
						wm = float(pd.get("w", 1.0))
						var pstr: String = str(pd.get("p", "drive"))
						ps_b = 0 if pstr == "dark" else (3 if pstr == "overthrust" else (2 if pstr == "coast" else 1))
						if pd.has("t"):
							pt_t = float(pd["t"])
					elif raw_pt is Vector2:
						wp = raw_pt as Vector2
			else:
				wp = live_stern
				wm = live_wm
				ps_b = live_pst
				pt_t = now_t
			var cur_dark: bool = (ps_b == 0) or (not wp.is_finite())
			var cur_s: Vector2 = mid_screen + (wp - mid_world) * px if not cur_dark else Vector2.ZERO
			var t_frac: float = float(i) * inv_tot
			var age_f: float = clampf(1.0 - (now_t - pt_t) * inv_vis_life, 0.0, 1.0) if pt_t >= 0.0 else (t_frac if is_alive_s else 0.0)
			var cur_f: float = minf(t_frac, age_f)
			if not first_iter and not prev_dark and not cur_dark and (prev_f > 0.005 or cur_f > 0.005):
				if prev_w_pt.distance_squared_to(wp) <= 1600.0 and (view.has_point(prev_s) or view.has_point(cur_s)):
					var dx: float = cur_s.x - prev_s.x
					var dy: float = cur_s.y - prev_s.y
					var len_sq: float = dx * dx + dy * dy
					if len_sq >= min_len_sq:
						var f0_sq: float = prev_f * prev_f
						var f1_sq: float = cur_f * cur_f
						var f0_cb: float = f0_sq * prev_f
						var f1_cb: float = f1_sq * cur_f
						var w0: float = base_w_scale * prev_w_m * f0_cb
						var w1: float = base_w_scale * wm * f1_cb
						if w0 >= 0.08 or w1 >= 0.08:
							if v_cnt + 8 > v_cap:
								v_cap *= 2
								_ct_pts.resize(v_cap)
								_ct_cols.resize(v_cap)
								_ct_idx.resize((v_cap >> 2) * 6)
							var inv_l: float = 1.0 / sqrt(len_sq)
							var nx: float = -dy * inv_l
							var ny: float = dx * inv_l
							var glow_rgb: Color = ot_rgb if ps_b == 3 else (coast_rgb if ps_b == 2 else ship_c)
							var a_mult: float = 0.54 if ps_b == 3 else (0.16 if ps_b == 2 else 0.34)
							var c0 := Color(glow_rgb.r * hdr_boost, glow_rgb.g * hdr_boost, glow_rgb.b * hdr_boost, a_mult * f0_cb)
							var c1 := Color(glow_rgb.r * hdr_boost, glow_rgb.g * hdr_boost, glow_rgb.b * hdr_boost, a_mult * f1_cb)
							_ct_pts[v_cnt] = Vector2(prev_s.x + nx * w0, prev_s.y + ny * w0)
							_ct_pts[v_cnt + 1] = Vector2(cur_s.x + nx * w1, cur_s.y + ny * w1)
							_ct_pts[v_cnt + 2] = Vector2(cur_s.x - nx * w1, cur_s.y - ny * w1)
							_ct_pts[v_cnt + 3] = Vector2(prev_s.x - nx * w0, prev_s.y - ny * w0)
							_ct_cols[v_cnt] = c0
							_ct_cols[v_cnt + 1] = c1
							_ct_cols[v_cnt + 2] = c1
							_ct_cols[v_cnt + 3] = c0
							_ct_idx[i_cnt] = v_cnt
							_ct_idx[i_cnt + 1] = v_cnt + 1
							_ct_idx[i_cnt + 2] = v_cnt + 2
							_ct_idx[i_cnt + 3] = v_cnt
							_ct_idx[i_cnt + 4] = v_cnt + 2
							_ct_idx[i_cnt + 5] = v_cnt + 3
							v_cnt += 4
							i_cnt += 6
							if draw_core_hair and cur_f > 0.05 and w1 >= 1.2:
								var cw: float = clampf(w1 * 0.12, 0.25, 1.1)
								var core_a: float = (0.78 if ps_b == 3 else (0.22 if ps_b == 2 else 0.52)) * f1_cb
								var core_c := Color(minf(3.0, glow_rgb.r * core_hdr + 0.35), minf(3.0, glow_rgb.g * core_hdr + 0.35), minf(3.0, glow_rgb.b * core_hdr + 0.35), core_a)
								var core_c0 := Color(core_c.r, core_c.g, core_c.b, core_a * (prev_f / maxf(0.01, cur_f)))
								_ct_pts[v_cnt] = Vector2(prev_s.x + nx * cw, prev_s.y + ny * cw)
								_ct_pts[v_cnt + 1] = Vector2(cur_s.x + nx * cw, cur_s.y + ny * cw)
								_ct_pts[v_cnt + 2] = Vector2(cur_s.x - nx * cw, cur_s.y - ny * cw)
								_ct_pts[v_cnt + 3] = Vector2(prev_s.x - nx * cw, prev_s.y - ny * cw)
								_ct_cols[v_cnt] = core_c0
								_ct_cols[v_cnt + 1] = core_c
								_ct_cols[v_cnt + 2] = core_c
								_ct_cols[v_cnt + 3] = core_c0
								_ct_idx[i_cnt] = v_cnt
								_ct_idx[i_cnt + 1] = v_cnt + 1
								_ct_idx[i_cnt + 2] = v_cnt + 2
								_ct_idx[i_cnt + 3] = v_cnt
								_ct_idx[i_cnt + 4] = v_cnt + 2
								_ct_idx[i_cnt + 5] = v_cnt + 3
								v_cnt += 4
								i_cnt += 6
			first_iter = false
			prev_w_pt = wp
			prev_w_m = wm
			prev_dark = cur_dark
			prev_s = cur_s
			prev_f = cur_f
			if i == total - 1:
				break
			i = mini(total - 1, i + ct_stride)
	if i_cnt > 0:
		_ct_pts.resize(v_cnt)
		_ct_cols.resize(v_cnt)
		_ct_idx.resize(i_cnt)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _ct_idx, _ct_pts, _ct_cols)
