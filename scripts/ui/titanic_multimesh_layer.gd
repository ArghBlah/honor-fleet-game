class_name TitanicMultiMeshLayer
extends Node2D

# Build 140 / Build 288 / Build 421 (Phase 1):
# Bulk-uploaded GPU MultiMeshInstance2D instanced rendering layers using flat PackedFloat32Array
# staging buffers uploaded ONCE per active layer per frame via RenderingServer.multimesh_set_buffer():
#   - smoke_mm_node: procedural billowing smoke puffs (noise LUT smoke_puff.gdshader)
#   - impeller_mm_node: ship impeller wedge shimmer bands
#   - wedge_mm_node: ship impeller wedge glows
#   - salvo_mm_node: active missile salvo halos
#   - ordnance_mm_node: single-draw-call painted missile/CM/probe/pod atlas (ordnance_atlas.gdshader)
#   - missile_mm_node: procedural cylindrical missile fallback
#   - sidewall_mm_node: curved sidewall & wedge harmonic impact ripples
#   - fireball_mm_node: additive HDR/SDR fireballs & flashes (noise LUT explosion_fireball.gdshader)
#   - shockwave_mm_node: zero-copy additive shockwave rings (replaces BackBufferCopy)

const INITIAL_WEDGE_CAP := 128
const INITIAL_SALVO_CAP := 512
const INITIAL_ORDNANCE_CAP := 1024
const INITIAL_MISSILE_CAP := 1024
const INITIAL_SMOKE_CAP := 512
const INITIAL_FIREBALL_CAP := 192
const INITIAL_SIDEWALL_CAP := 128
const INITIAL_SHOCKWAVE_CAP := 16
const INITIAL_ICON_CAP := 128

const STRIDE_12 := 12  # TRANSFORM_2D (8) + Color (4)
const STRIDE_16 := 16  # TRANSFORM_2D (8) + Color (4) + CustomData (4)

const SMOKE_SHADER = preload("res://shaders/smoke_puff.gdshader")
const FIREBALL_SHADER = preload("res://shaders/explosion_fireball.gdshader")
const IMPELLER_WEDGE_SHADER = preload("res://shaders/impeller_wedge.gdshader")
const SIDEWALL_RIPPLE_SHADER = preload("res://shaders/sidewall_ripple.gdshader")
const MISSILE_BODY_SHADER = preload("res://shaders/missile_body.gdshader")
const ORDNANCE_ATLAS_SHADER = preload("res://shaders/ordnance_atlas.gdshader")
const SHOCKWAVE_RING_SHADER = preload("res://shaders/shockwave_ring.gdshader")
const TACTICAL_ICON_SHADER = preload("res://shaders/tactical_icon.gdshader")
const OrdnanceSpriteLibraryType = preload("res://scripts/ui/ordnance_sprite_library.gd")

var smoke_mm_node: MultiMeshInstance2D = null
var impeller_mm_node: MultiMeshInstance2D = null
var wedge_mm_node: MultiMeshInstance2D = null
var salvo_mm_node: MultiMeshInstance2D = null
var ordnance_mm_node: MultiMeshInstance2D = null
var missile_mm_node: MultiMeshInstance2D = null
var sidewall_mm_node: MultiMeshInstance2D = null
var fireball_mm_node: MultiMeshInstance2D = null
var shockwave_mm_node: MultiMeshInstance2D = null
var icon_mm_node: MultiMeshInstance2D = null

var _smoke_mm: MultiMesh = null
var _impeller_mm: MultiMesh = null
var _wedge_mm: MultiMesh = null
var _salvo_mm: MultiMesh = null
var _ordnance_mm: MultiMesh = null
var _missile_mm: MultiMesh = null
var _sidewall_mm: MultiMesh = null
var _fireball_mm: MultiMesh = null
var _shockwave_mm: MultiMesh = null
var _icon_mm: MultiMesh = null

var _smoke_buf := PackedFloat32Array()
var _impeller_buf := PackedFloat32Array()
var _wedge_buf := PackedFloat32Array()
var _salvo_buf := PackedFloat32Array()
var _ordnance_buf := PackedFloat32Array()
var _missile_buf := PackedFloat32Array()
var _sidewall_buf := PackedFloat32Array()
var _fireball_buf := PackedFloat32Array()
var _shockwave_buf := PackedFloat32Array()
var _icon_buf := PackedFloat32Array()

var _glow_mat: ShaderMaterial = null
var _smoke_mat: ShaderMaterial = null
var _impeller_mat: ShaderMaterial = null
var _ordnance_mat: ShaderMaterial = null
var _missile_mat: ShaderMaterial = null
var _sidewall_mat: ShaderMaterial = null
var _fireball_mat: ShaderMaterial = null
var _shockwave_mat: ShaderMaterial = null
var _icon_mat: ShaderMaterial = null
var _noise_tex: ImageTexture = null

var _smoke_count: int = 0
var _impeller_count: int = 0
var _wedge_count: int = 0
var _salvo_count: int = 0
var _ordnance_count: int = 0
var _missile_count: int = 0
var _sidewall_count: int = 0
var _fireball_count: int = 0
var _shockwave_count: int = 0
var _icon_count: int = 0


func _init() -> void:
	z_index = 0
	top_level = false
	_setup_resources()


func _exit_tree() -> void:
	_noise_tex = null
	_glow_mat = null
	_smoke_mat = null
	_impeller_mat = null
	_ordnance_mat = null
	_missile_mat = null
	_sidewall_mat = null
	_fireball_mat = null
	_shockwave_mat = null
	_icon_mat = null


static func _periodic_hash(ix: int, iy: int, period: int, seed_off: int) -> float:
	var px: int = posmod(ix, period)
	var py: int = posmod(iy, period)
	var n: int = (px * 374761393 + py * 668265263 + seed_off * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


static func _tile_vnoise(u: float, v: float, period: int, seed_off: int) -> float:
	var x: float = u * float(period)
	var y: float = v * float(period)
	var x0: int = floori(x)
	var y0: int = floori(y)
	var fx: float = x - float(x0)
	var fy: float = y - float(y0)
	var sx: float = fx * fx * (3.0 - 2.0 * fx)
	var sy: float = fy * fy * (3.0 - 2.0 * fy)
	var a: float = _periodic_hash(x0, y0, period, seed_off)
	var b: float = _periodic_hash(x0 + 1, y0, period, seed_off)
	var c: float = _periodic_hash(x0, y0 + 1, period, seed_off)
	var d: float = _periodic_hash(x0 + 1, y0 + 1, period, seed_off)
	return lerpf(lerpf(a, b, sx), lerpf(c, d, sx), sy)


static func _build_tileable_noise_tex() -> ImageTexture:
	const SZ := 256
	var img: Image = Image.create_empty(SZ, SZ, false, Image.FORMAT_RGBA8)
	var inv_sz: float = 1.0 / float(SZ)
	for py in range(SZ):
		var v: float = float(py) * inv_sz
		for px in range(SZ):
			var u: float = float(px) * inv_sz
			var f1: float = (
				_tile_vnoise(u, v, 4, 1) * 0.52 +
				_tile_vnoise(u, v, 8, 7) * 0.28 +
				_tile_vnoise(u, v, 16, 13) * 0.20
			)
			var f2: float = (
				_tile_vnoise(u, v, 6, 19) * 0.50 +
				_tile_vnoise(u, v, 12, 23) * 0.30 +
				_tile_vnoise(u, v, 24, 29) * 0.20
			)
			var g: float = _tile_vnoise(u, v, 32, 37)
			img.set_pixel(px, py, Color(f1, f2, g, 1.0))
	return ImageTexture.create_from_image(img)


func _make_mm(quad: QuadMesh, cap: int, use_custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = use_custom
	mm.mesh = quad
	mm.instance_count = cap
	mm.visible_instance_count = 0
	return mm


func _setup_resources() -> void:
	_noise_tex = _build_tileable_noise_tex()

	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode blend_add, unshaded;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r2 = dot(d, d);
	float falloff = clamp(1.0 - r2, 0.0, 1.0);
	float soft = falloff * falloff;
	float core = smoothstep(0.65, 0.0, sqrt(r2)) * 0.45;
	float a = clamp((soft * 0.85 + core) * COLOR.a, 0.0, 1.0);
	COLOR = vec4(COLOR.rgb, a);
}
"""
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = shader

	_smoke_mat = ShaderMaterial.new()
	_smoke_mat.shader = SMOKE_SHADER
	_smoke_mat.set_shader_parameter("noise_tex", _noise_tex)

	_impeller_mat = ShaderMaterial.new()
	_impeller_mat.shader = IMPELLER_WEDGE_SHADER

	_ordnance_mat = ShaderMaterial.new()
	_ordnance_mat.shader = ORDNANCE_ATLAS_SHADER
	var atlas_tex: Texture2D = OrdnanceSpriteLibraryType.get_atlas_texture()
	if atlas_tex != null:
		_ordnance_mat.set_shader_parameter("atlas_tex", atlas_tex)

	_missile_mat = ShaderMaterial.new()
	_missile_mat.shader = MISSILE_BODY_SHADER

	_sidewall_mat = ShaderMaterial.new()
	_sidewall_mat.shader = SIDEWALL_RIPPLE_SHADER

	_fireball_mat = ShaderMaterial.new()
	_fireball_mat.shader = FIREBALL_SHADER
	_fireball_mat.set_shader_parameter("noise_tex", _noise_tex)

	_shockwave_mat = ShaderMaterial.new()
	_shockwave_mat.shader = SHOCKWAVE_RING_SHADER

	_icon_mat = ShaderMaterial.new()
	_icon_mat.shader = TACTICAL_ICON_SHADER

	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)

	_smoke_mm = _make_mm(quad, INITIAL_SMOKE_CAP, true)
	_smoke_buf.resize(INITIAL_SMOKE_CAP * STRIDE_16)
	smoke_mm_node = MultiMeshInstance2D.new()
	smoke_mm_node.name = "TitanicSmokeMM"
	smoke_mm_node.multimesh = _smoke_mm
	smoke_mm_node.material = _smoke_mat
	smoke_mm_node.z_index = 0
	add_child(smoke_mm_node)

	_impeller_mm = _make_mm(quad, INITIAL_WEDGE_CAP, true)
	_impeller_buf.resize(INITIAL_WEDGE_CAP * STRIDE_16)
	impeller_mm_node = MultiMeshInstance2D.new()
	impeller_mm_node.name = "TitanicImpellerWedgeMM"
	impeller_mm_node.multimesh = _impeller_mm
	impeller_mm_node.material = _impeller_mat
	impeller_mm_node.z_index = 0
	add_child(impeller_mm_node)

	_wedge_mm = _make_mm(quad, INITIAL_WEDGE_CAP, false)
	_wedge_buf.resize(INITIAL_WEDGE_CAP * STRIDE_12)
	wedge_mm_node = MultiMeshInstance2D.new()
	wedge_mm_node.name = "TitanicWedgeGlowMM"
	wedge_mm_node.multimesh = _wedge_mm
	wedge_mm_node.material = _glow_mat
	wedge_mm_node.z_index = 0
	add_child(wedge_mm_node)

	_salvo_mm = _make_mm(quad, INITIAL_SALVO_CAP, false)
	_salvo_buf.resize(INITIAL_SALVO_CAP * STRIDE_12)
	salvo_mm_node = MultiMeshInstance2D.new()
	salvo_mm_node.name = "TitanicSalvoGlowMM"
	salvo_mm_node.multimesh = _salvo_mm
	salvo_mm_node.material = _glow_mat
	salvo_mm_node.z_index = 0
	add_child(salvo_mm_node)

	_ordnance_mm = _make_mm(quad, INITIAL_ORDNANCE_CAP, true)
	_ordnance_buf.resize(INITIAL_ORDNANCE_CAP * STRIDE_16)
	ordnance_mm_node = MultiMeshInstance2D.new()
	ordnance_mm_node.name = "TitanicOrdnanceAtlasMM"
	ordnance_mm_node.multimesh = _ordnance_mm
	ordnance_mm_node.material = _ordnance_mat
	ordnance_mm_node.z_index = 0
	add_child(ordnance_mm_node)

	_missile_mm = _make_mm(quad, INITIAL_MISSILE_CAP, true)
	_missile_buf.resize(INITIAL_MISSILE_CAP * STRIDE_16)
	missile_mm_node = MultiMeshInstance2D.new()
	missile_mm_node.name = "TitanicMissileBodyMM"
	missile_mm_node.multimesh = _missile_mm
	missile_mm_node.material = _missile_mat
	missile_mm_node.z_index = 0
	add_child(missile_mm_node)

	_sidewall_mm = _make_mm(quad, INITIAL_SIDEWALL_CAP, true)
	_sidewall_buf.resize(INITIAL_SIDEWALL_CAP * STRIDE_16)
	sidewall_mm_node = MultiMeshInstance2D.new()
	sidewall_mm_node.name = "TitanicSidewallRippleMM"
	sidewall_mm_node.multimesh = _sidewall_mm
	sidewall_mm_node.material = _sidewall_mat
	sidewall_mm_node.z_index = 0
	add_child(sidewall_mm_node)

	_fireball_mm = _make_mm(quad, INITIAL_FIREBALL_CAP, true)
	_fireball_buf.resize(INITIAL_FIREBALL_CAP * STRIDE_16)
	fireball_mm_node = MultiMeshInstance2D.new()
	fireball_mm_node.name = "TitanicFireballMM"
	fireball_mm_node.multimesh = _fireball_mm
	fireball_mm_node.material = _fireball_mat
	fireball_mm_node.z_index = 0
	add_child(fireball_mm_node)

	_shockwave_mm = _make_mm(quad, INITIAL_SHOCKWAVE_CAP, true)
	_shockwave_buf.resize(INITIAL_SHOCKWAVE_CAP * STRIDE_16)
	shockwave_mm_node = MultiMeshInstance2D.new()
	shockwave_mm_node.name = "TitanicShockwaveRingMM"
	shockwave_mm_node.multimesh = _shockwave_mm
	shockwave_mm_node.material = _shockwave_mat
	shockwave_mm_node.z_index = 0
	add_child(shockwave_mm_node)

	_icon_mm = _make_mm(quad, INITIAL_ICON_CAP, true)
	_icon_buf.resize(INITIAL_ICON_CAP * STRIDE_16)
	icon_mm_node = MultiMeshInstance2D.new()
	icon_mm_node.name = "TitanicTacticalIconMM"
	icon_mm_node.multimesh = _icon_mm
	icon_mm_node.material = _icon_mat
	icon_mm_node.z_index = 0
	add_child(icon_mm_node)


func has_ordnance_atlas() -> bool:
	return _ordnance_mat != null and OrdnanceSpriteLibraryType.get_atlas_texture() != null


func begin_frame() -> void:
	_smoke_count = 0
	_impeller_count = 0
	_wedge_count = 0
	_salvo_count = 0
	_ordnance_count = 0
	_missile_count = 0
	_sidewall_count = 0
	_fireball_count = 0
	_shockwave_count = 0
	_icon_count = 0


func add_ordnance(
	screen_pos: Vector2,
	dir_angle: float,
	length_px: float,
	width_px: float,
	tint_col: Color,
	kind_idx: int,
	powered: bool,
	anim_phase: float,
	hdr_boost: float = 1.0
) -> void:
	if _ordnance_mm == null or length_px <= 1.0:
		return
	if _ordnance_count >= _ordnance_mm.instance_count:
		var nc: int = maxi(_ordnance_mm.instance_count * 2, _ordnance_count + 64)
		_ordnance_mm.instance_count = nc
		_ordnance_buf.resize(nc * STRIDE_16)
	var is_pod: bool = (kind_idx == OrdnanceSpriteLibraryType.KIND_POD)
	var quad_half_w: float = (length_px * 0.56) if is_pod else (length_px * 0.80)
	var quad_half_h: float = maxf(2.5, (width_px * 0.62) if is_pod else (width_px * 0.72))
	var c: float = cos(dir_angle)
	var s: float = sin(dir_angle)
	var shift_back: float = 0.0 if is_pod else (length_px * 0.28)
	var b: int = _ordnance_count * STRIDE_16
	_ordnance_buf[b] = c * quad_half_w
	_ordnance_buf[b + 1] = -s * quad_half_h
	_ordnance_buf[b + 2] = 0.0
	_ordnance_buf[b + 3] = screen_pos.x - c * shift_back
	_ordnance_buf[b + 4] = s * quad_half_w
	_ordnance_buf[b + 5] = c * quad_half_h
	_ordnance_buf[b + 6] = 0.0
	_ordnance_buf[b + 7] = screen_pos.y - s * shift_back
	_ordnance_buf[b + 8] = tint_col.r
	_ordnance_buf[b + 9] = tint_col.g
	_ordnance_buf[b + 10] = tint_col.b
	_ordnance_buf[b + 11] = tint_col.a
	_ordnance_buf[b + 12] = float(kind_idx)
	_ordnance_buf[b + 13] = 1.0 if powered else 0.0
	_ordnance_buf[b + 14] = anim_phase
	_ordnance_buf[b + 15] = maxf(0.5, hdr_boost)
	_ordnance_count += 1


func add_shockwave_ring(
	screen_pos: Vector2,
	radius_px: float,
	col: Color,
	thickness_norm: float,
	strength: float,
	hdr_boost: float = 1.0
) -> void:
	if _shockwave_mm == null or radius_px <= 4.0:
		return
	if _shockwave_count >= _shockwave_mm.instance_count:
		var nc: int = maxi(_shockwave_mm.instance_count * 2, _shockwave_count + 16)
		_shockwave_mm.instance_count = nc
		_shockwave_buf.resize(nc * STRIDE_16)
	var r: float = maxf(4.0, radius_px)
	var b: int = _shockwave_count * STRIDE_16
	_shockwave_buf[b] = r
	_shockwave_buf[b + 1] = 0.0
	_shockwave_buf[b + 2] = 0.0
	_shockwave_buf[b + 3] = screen_pos.x
	_shockwave_buf[b + 4] = 0.0
	_shockwave_buf[b + 5] = r
	_shockwave_buf[b + 6] = 0.0
	_shockwave_buf[b + 7] = screen_pos.y
	_shockwave_buf[b + 8] = col.r
	_shockwave_buf[b + 9] = col.g
	_shockwave_buf[b + 10] = col.b
	_shockwave_buf[b + 11] = col.a
	_shockwave_buf[b + 12] = clampf(thickness_norm, 0.05, 0.48)
	_shockwave_buf[b + 13] = clampf(strength, 0.0, 1.5)
	_shockwave_buf[b + 14] = maxf(0.5, hdr_boost)
	_shockwave_buf[b + 15] = 0.0
	_shockwave_count += 1


func add_missile_body(
	screen_pos: Vector2,
	dir_angle: float,
	length_px: float,
	width_px: float,
	band_color: Color,
	powered: bool,
	anim_phase: float,
	variant: float = 0.0,
	hdr_boost: float = 1.8
) -> void:
	if _missile_mm == null or length_px <= 1.0:
		return
	if _missile_count >= _missile_mm.instance_count:
		var nc: int = maxi(_missile_mm.instance_count * 2, _missile_count + 64)
		_missile_mm.instance_count = nc
		_missile_buf.resize(nc * STRIDE_16)
	var rx: float = maxf(4.0, length_px * 0.5)
	var ry: float = maxf(2.5, width_px * 0.5)
	var c: float = cos(dir_angle)
	var s: float = sin(dir_angle)
	var b: int = _missile_count * STRIDE_16
	_missile_buf[b] = c * rx
	_missile_buf[b + 1] = -s * ry
	_missile_buf[b + 2] = 0.0
	_missile_buf[b + 3] = screen_pos.x
	_missile_buf[b + 4] = s * rx
	_missile_buf[b + 5] = c * ry
	_missile_buf[b + 6] = 0.0
	_missile_buf[b + 7] = screen_pos.y
	_missile_buf[b + 8] = band_color.r
	_missile_buf[b + 9] = band_color.g
	_missile_buf[b + 10] = band_color.b
	_missile_buf[b + 11] = band_color.a
	_missile_buf[b + 12] = 1.0 if powered else 0.0
	_missile_buf[b + 13] = anim_phase
	_missile_buf[b + 14] = variant
	_missile_buf[b + 15] = maxf(0.5, hdr_boost)
	_missile_count += 1


func add_impeller_wedge(
	screen_pos: Vector2,
	facing: float,
	half_len: float,
	color: Color,
	thrust_intensity: float,
	anim_phase: float,
	roll_stress: float = 0.0,
	hdr_boost: float = 1.65
) -> void:
	if _impeller_mm == null or half_len <= 1.0:
		return
	if _impeller_count >= _impeller_mm.instance_count:
		var nc: int = maxi(_impeller_mm.instance_count * 2, _impeller_count + 64)
		_impeller_mm.instance_count = nc
		_impeller_buf.resize(nc * STRIDE_16)
	var rx: float = maxf(10.0, half_len * 1.50)
	var ry: float = maxf(8.0, half_len * 1.28)
	var c: float = cos(facing)
	var s: float = sin(facing)
	var b: int = _impeller_count * STRIDE_16
	_impeller_buf[b] = c * rx
	_impeller_buf[b + 1] = -s * ry
	_impeller_buf[b + 2] = 0.0
	_impeller_buf[b + 3] = screen_pos.x
	_impeller_buf[b + 4] = s * rx
	_impeller_buf[b + 5] = c * ry
	_impeller_buf[b + 6] = 0.0
	_impeller_buf[b + 7] = screen_pos.y
	_impeller_buf[b + 8] = color.r
	_impeller_buf[b + 9] = color.g
	_impeller_buf[b + 10] = color.b
	_impeller_buf[b + 11] = color.a
	_impeller_buf[b + 12] = thrust_intensity
	_impeller_buf[b + 13] = anim_phase
	_impeller_buf[b + 14] = clampf(roll_stress, 0.0, 1.0)
	_impeller_buf[b + 15] = maxf(0.5, hdr_boost)
	_impeller_count += 1


func add_sidewall_ripple(
	screen_pos: Vector2,
	facing: float,
	half_len: float,
	color: Color,
	age_norm: float,
	strength: float,
	flank_mode: float,
	hdr_boost: float = 1.9
) -> void:
	if _sidewall_mm == null or half_len <= 1.0:
		return
	if _sidewall_count >= _sidewall_mm.instance_count:
		var nc: int = maxi(_sidewall_mm.instance_count * 2, _sidewall_count + 64)
		_sidewall_mm.instance_count = nc
		_sidewall_buf.resize(nc * STRIDE_16)
	var rx: float = maxf(12.0, half_len * 1.58)
	var ry: float = maxf(12.0, half_len * 1.48)
	var c: float = cos(facing)
	var s: float = sin(facing)
	var b: int = _sidewall_count * STRIDE_16
	_sidewall_buf[b] = c * rx
	_sidewall_buf[b + 1] = -s * ry
	_sidewall_buf[b + 2] = 0.0
	_sidewall_buf[b + 3] = screen_pos.x
	_sidewall_buf[b + 4] = s * rx
	_sidewall_buf[b + 5] = c * ry
	_sidewall_buf[b + 6] = 0.0
	_sidewall_buf[b + 7] = screen_pos.y
	_sidewall_buf[b + 8] = color.r
	_sidewall_buf[b + 9] = color.g
	_sidewall_buf[b + 10] = color.b
	_sidewall_buf[b + 11] = color.a
	_sidewall_buf[b + 12] = clampf(age_norm, 0.0, 1.0)
	_sidewall_buf[b + 13] = clampf(strength, 0.1, 1.5)
	_sidewall_buf[b + 14] = flank_mode
	_sidewall_buf[b + 15] = maxf(0.5, hdr_boost)
	_sidewall_count += 1


func add_wedge_glow(screen_pos: Vector2, facing: float, half_len: float, color: Color) -> void:
	if _wedge_mm == null:
		return
	if _wedge_count >= _wedge_mm.instance_count:
		var nc: int = maxi(_wedge_mm.instance_count * 2, _wedge_count + 64)
		_wedge_mm.instance_count = nc
		_wedge_buf.resize(nc * STRIDE_12)
	var rx: float = maxf(6.0, half_len * 1.45)
	var ry: float = maxf(4.0, half_len * 0.82)
	var c: float = cos(facing)
	var s: float = sin(facing)
	var b: int = _wedge_count * STRIDE_12
	_wedge_buf[b] = c * rx
	_wedge_buf[b + 1] = -s * ry
	_wedge_buf[b + 2] = 0.0
	_wedge_buf[b + 3] = screen_pos.x
	_wedge_buf[b + 4] = s * rx
	_wedge_buf[b + 5] = c * ry
	_wedge_buf[b + 6] = 0.0
	_wedge_buf[b + 7] = screen_pos.y
	_wedge_buf[b + 8] = color.r
	_wedge_buf[b + 9] = color.g
	_wedge_buf[b + 10] = color.b
	_wedge_buf[b + 11] = color.a
	_wedge_count += 1


func add_salvo_glow(screen_pos: Vector2, radius: float, color: Color) -> void:
	if _salvo_mm == null:
		return
	if _salvo_count >= _salvo_mm.instance_count:
		var nc: int = maxi(_salvo_mm.instance_count * 2, _salvo_count + 64)
		_salvo_mm.instance_count = nc
		_salvo_buf.resize(nc * STRIDE_12)
	var r: float = maxf(4.0, radius)
	var b: int = _salvo_count * STRIDE_12
	_salvo_buf[b] = r
	_salvo_buf[b + 1] = 0.0
	_salvo_buf[b + 2] = 0.0
	_salvo_buf[b + 3] = screen_pos.x
	_salvo_buf[b + 4] = 0.0
	_salvo_buf[b + 5] = r
	_salvo_buf[b + 6] = 0.0
	_salvo_buf[b + 7] = screen_pos.y
	_salvo_buf[b + 8] = color.r
	_salvo_buf[b + 9] = color.g
	_salvo_buf[b + 10] = color.b
	_salvo_buf[b + 11] = color.a
	_salvo_count += 1


func add_smoke_puff(
	screen_pos: Vector2,
	radius: float,
	rot: float,
	col: Color,
	age_norm: float,
	seed_val: float,
	ember_glow: float = 0.0
) -> void:
	if _smoke_mm == null or radius <= 1.0:
		return
	if _smoke_count >= _smoke_mm.instance_count:
		var nc: int = maxi(_smoke_mm.instance_count * 2, _smoke_count + 64)
		_smoke_mm.instance_count = nc
		_smoke_buf.resize(nc * STRIDE_16)
	var r: float = maxf(2.0, radius)
	var c: float = cos(rot) * r
	var s: float = sin(rot) * r
	var b: int = _smoke_count * STRIDE_16
	_smoke_buf[b] = c
	_smoke_buf[b + 1] = -s
	_smoke_buf[b + 2] = 0.0
	_smoke_buf[b + 3] = screen_pos.x
	_smoke_buf[b + 4] = s
	_smoke_buf[b + 5] = c
	_smoke_buf[b + 6] = 0.0
	_smoke_buf[b + 7] = screen_pos.y
	_smoke_buf[b + 8] = col.r
	_smoke_buf[b + 9] = col.g
	_smoke_buf[b + 10] = col.b
	_smoke_buf[b + 11] = col.a
	_smoke_buf[b + 12] = clampf(age_norm, 0.0, 1.0)
	_smoke_buf[b + 13] = seed_val
	_smoke_buf[b + 14] = clampf(ember_glow, 0.0, 1.0)
	_smoke_buf[b + 15] = 0.0
	_smoke_count += 1


func add_fireball(
	screen_pos: Vector2,
	radius: float,
	rot: float,
	col: Color,
	age_norm: float,
	seed_val: float,
	hdr_boost: float = 1.9,
	mode: float = 0.0
) -> void:
	if _fireball_mm == null or radius <= 1.0:
		return
	if _fireball_count >= _fireball_mm.instance_count:
		var nc: int = maxi(_fireball_mm.instance_count * 2, _fireball_count + 64)
		_fireball_mm.instance_count = nc
		_fireball_buf.resize(nc * STRIDE_16)
	var r: float = maxf(2.0, radius)
	var c: float = cos(rot) * r
	var s: float = sin(rot) * r
	var b: int = _fireball_count * STRIDE_16
	_fireball_buf[b] = c
	_fireball_buf[b + 1] = -s
	_fireball_buf[b + 2] = 0.0
	_fireball_buf[b + 3] = screen_pos.x
	_fireball_buf[b + 4] = s
	_fireball_buf[b + 5] = c
	_fireball_buf[b + 6] = 0.0
	_fireball_buf[b + 7] = screen_pos.y
	_fireball_buf[b + 8] = col.r
	_fireball_buf[b + 9] = col.g
	_fireball_buf[b + 10] = col.b
	_fireball_buf[b + 11] = col.a
	_fireball_buf[b + 12] = clampf(age_norm, 0.0, 1.0)
	_fireball_buf[b + 13] = seed_val
	_fireball_buf[b + 14] = maxf(0.5, hdr_boost)
	_fireball_buf[b + 15] = mode
	_fireball_count += 1


func _flush_mm(mm: MultiMesh, node: MultiMeshInstance2D, buf: PackedFloat32Array, count: int) -> void:
	if mm == null or node == null:
		return
	if count > 0:
		RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)
		mm.visible_instance_count = count
		node.visible = true
	else:
		mm.visible_instance_count = 0
		node.visible = false


func add_tactical_icon(
	screen_pos: Vector2,
	facing: float,
	col: Color,
	shape_idx: int,
	hull_frac: float,
	show_tick: bool = true,
	quad_half_px: float = 28.0
) -> void:
	if _icon_mm == null:
		return
	if _icon_count >= _icon_mm.instance_count:
		var nc: int = maxi(_icon_mm.instance_count * 2, _icon_count + 64)
		_icon_mm.instance_count = nc
		_icon_buf.resize(nc * STRIDE_16)
	var r: float = maxf(8.0, quad_half_px)
	var c: float = cos(facing) * r
	var s: float = sin(facing) * r
	var b: int = _icon_count * STRIDE_16
	_icon_buf[b] = c
	_icon_buf[b + 1] = -s
	_icon_buf[b + 2] = 0.0
	_icon_buf[b + 3] = screen_pos.x
	_icon_buf[b + 4] = s
	_icon_buf[b + 5] = c
	_icon_buf[b + 6] = 0.0
	_icon_buf[b + 7] = screen_pos.y
	_icon_buf[b + 8] = col.r
	_icon_buf[b + 9] = col.g
	_icon_buf[b + 10] = col.b
	_icon_buf[b + 11] = col.a
	_icon_buf[b + 12] = float(shape_idx)
	_icon_buf[b + 13] = clampf(hull_frac, 0.0, 1.0)
	_icon_buf[b + 14] = r
	_icon_buf[b + 15] = 1.0 if show_tick else 0.0
	_icon_count += 1


func commit_frame() -> void:
	_flush_mm(_smoke_mm, smoke_mm_node, _smoke_buf, _smoke_count)
	_flush_mm(_impeller_mm, impeller_mm_node, _impeller_buf, _impeller_count)
	_flush_mm(_wedge_mm, wedge_mm_node, _wedge_buf, _wedge_count)
	_flush_mm(_salvo_mm, salvo_mm_node, _salvo_buf, _salvo_count)
	_flush_mm(_ordnance_mm, ordnance_mm_node, _ordnance_buf, _ordnance_count)
	_flush_mm(_missile_mm, missile_mm_node, _missile_buf, _missile_count)
	_flush_mm(_sidewall_mm, sidewall_mm_node, _sidewall_buf, _sidewall_count)
	_flush_mm(_fireball_mm, fireball_mm_node, _fireball_buf, _fireball_count)
	_flush_mm(_shockwave_mm, shockwave_mm_node, _shockwave_buf, _shockwave_count)
	_flush_mm(_icon_mm, icon_mm_node, _icon_buf, _icon_count)


func clear_all() -> void:
	_smoke_count = 0
	_impeller_count = 0
	_wedge_count = 0
	_salvo_count = 0
	_ordnance_count = 0
	_missile_count = 0
	_sidewall_count = 0
	_fireball_count = 0
	_shockwave_count = 0
	_icon_count = 0
	commit_frame()
