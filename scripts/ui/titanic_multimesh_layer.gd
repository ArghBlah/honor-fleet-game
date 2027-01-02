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

const STRIDE_12 := 12  # TRANSFORM_2D (8) + Color (4)
const STRIDE_16 := 16  # TRANSFORM_2D (8) + Color (4) + CustomData (4)

const SMOKE_SHADER = preload("res://shaders/smoke_puff.gdshader")
const FIREBALL_SHADER = preload("res://shaders/explosion_fireball.gdshader")
const IMPELLER_WEDGE_SHADER = preload("res://shaders/impeller_wedge.gdshader")
const SIDEWALL_RIPPLE_SHADER = preload("res://shaders/sidewall_ripple.gdshader")
const MISSILE_BODY_SHADER = preload("res://shaders/missile_body.gdshader")
const ORDNANCE_ATLAS_SHADER = preload("res://shaders/ordnance_atlas.gdshader")
const SHOCKWAVE_RING_SHADER = preload("res://shaders/shockwave_ring.gdshader")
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

var _smoke_mm: MultiMesh = null
var _impeller_mm: MultiMesh = null
var _wedge_mm: MultiMesh = null
var _salvo_mm: MultiMesh = null
var _ordnance_mm: MultiMesh = null
var _missile_mm: MultiMesh = null
var _sidewall_mm: MultiMesh = null
var _fireball_mm: MultiMesh = null
var _shockwave_mm: MultiMesh = null

var _smoke_buf := PackedFloat32Array()
var _impeller_buf := PackedFloat32Array()
var _wedge_buf := PackedFloat32Array()
var _salvo_buf := PackedFloat32Array()
var _ordnance_buf := PackedFloat32Array()
var _missile_buf := PackedFloat32Array()
var _sidewall_buf := PackedFloat32Array()
var _fireball_buf := PackedFloat32Array()
var _shockwave_buf := PackedFloat32Array()

var _glow_mat: ShaderMaterial = null
var _smoke_mat: ShaderMaterial = null
var _impeller_mat: ShaderMaterial = null
var _ordnance_mat: ShaderMaterial = null
var _missile_mat: ShaderMaterial = null
var _sidewall_mat: ShaderMaterial = null
var _fireball_mat: ShaderMaterial = null
var _shockwave_mat: ShaderMaterial = null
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


func _ensure_buf_cap(mm: MultiMesh, buf: PackedFloat32Array, needed_idx: int, stride: int) -> void:
	if needed_idx < mm.instance_count:
		return
	var new_cap: int = maxi(mm.instance_count * 2, needed_idx + 64)
	mm.instance_count = new_cap
	buf.resize(new_cap * stride)


func _write_mm12(
	buf: PackedFloat32Array,
	idx: int,
	xx: float, yx: float, xy: float, yy: float,
	ox: float, oy: float,
	col: Color
) -> void:
	var b: int = idx * STRIDE_12
	buf[b] = xx
	buf[b + 1] = yx
	buf[b + 2] = 0.0
	buf[b + 3] = ox
	buf[b + 4] = xy
	buf[b + 5] = yy
	buf[b + 6] = 0.0
	buf[b + 7] = oy
	buf[b + 8] = col.r
	buf[b + 9] = col.g
	buf[b + 10] = col.b
	buf[b + 11] = col.a


func _write_mm16(
	buf: PackedFloat32Array,
	idx: int,
	xx: float, yx: float, xy: float, yy: float,
	ox: float, oy: float,
	col: Color,
	cx: float, cy: float, cz: float, cw: float
) -> void:
	var b: int = idx * STRIDE_16
	buf[b] = xx
	buf[b + 1] = yx
	buf[b + 2] = 0.0
	buf[b + 3] = ox
	buf[b + 4] = xy
	buf[b + 5] = yy
	buf[b + 6] = 0.0
	buf[b + 7] = oy
	buf[b + 8] = col.r
	buf[b + 9] = col.g
	buf[b + 10] = col.b
	buf[b + 11] = col.a
	buf[b + 12] = cx
	buf[b + 13] = cy
	buf[b + 14] = cz
	buf[b + 15] = cw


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
	_ensure_buf_cap(_ordnance_mm, _ordnance_buf, _ordnance_count, STRIDE_16)
	# Expand quad aft when powered so the thruster plume fits in [0..0.38] without shrinking the sprite
	var is_pod: bool = (kind_idx == OrdnanceSpriteLibraryType.KIND_POD)
	var quad_half_w: float = (length_px * 0.56) if is_pod else (length_px * 0.80)
	var quad_half_h: float = maxf(2.5, (width_px * 0.62) if is_pod else (width_px * 0.72))
	var c: float = cos(dir_angle)
	var s: float = sin(dir_angle)
	var shift_back: float = 0.0 if is_pod else (length_px * 0.28)
	var ox: float = screen_pos.x - c * shift_back
	var oy: float = screen_pos.y - s * shift_back
	_write_mm16(
		_ordnance_buf, _ordnance_count,
		c * quad_half_w, -s * quad_half_h,
		s * quad_half_w, c * quad_half_h,
		ox, oy,
		tint_col,
		float(kind_idx), 1.0 if powered else 0.0, anim_phase, maxf(0.5, hdr_boost)
	)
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
	_ensure_buf_cap(_shockwave_mm, _shockwave_buf, _shockwave_count, STRIDE_16)
	var r: float = maxf(4.0, radius_px)
	_write_mm16(
		_shockwave_buf, _shockwave_count,
		r, 0.0, 0.0, r,
		screen_pos.x, screen_pos.y,
		col,
		clampf(thickness_norm, 0.05, 0.48), clampf(strength, 0.0, 1.5), maxf(0.5, hdr_boost), 0.0
	)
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
	_ensure_buf_cap(_missile_mm, _missile_buf, _missile_count, STRIDE_16)
	var rx: float = maxf(4.0, length_px * 0.5)
	var ry: float = maxf(2.5, width_px * 0.5)
	var c: float = cos(dir_angle)
	var s: float = sin(dir_angle)
	_write_mm16(
		_missile_buf, _missile_count,
		c * rx, -s * ry, s * rx, c * ry,
		screen_pos.x, screen_pos.y,
		band_color,
		1.0 if powered else 0.0, anim_phase, variant, maxf(0.5, hdr_boost)
	)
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
	_ensure_buf_cap(_impeller_mm, _impeller_buf, _impeller_count, STRIDE_16)
	var rx: float = maxf(10.0, half_len * 1.50)
	var ry: float = maxf(8.0, half_len * 1.28)
	var c: float = cos(facing)
	var s: float = sin(facing)
	_write_mm16(
		_impeller_buf, _impeller_count,
		c * rx, -s * ry, s * rx, c * ry,
		screen_pos.x, screen_pos.y,
		color,
		thrust_intensity, anim_phase, clampf(roll_stress, 0.0, 1.0), maxf(0.5, hdr_boost)
	)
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
	_ensure_buf_cap(_sidewall_mm, _sidewall_buf, _sidewall_count, STRIDE_16)
	var rx: float = maxf(12.0, half_len * 1.58)
	var ry: float = maxf(12.0, half_len * 1.48)
	var c: float = cos(facing)
	var s: float = sin(facing)
	_write_mm16(
		_sidewall_buf, _sidewall_count,
		c * rx, -s * ry, s * rx, c * ry,
		screen_pos.x, screen_pos.y,
		color,
		clampf(age_norm, 0.0, 1.0), clampf(strength, 0.1, 1.5), flank_mode, maxf(0.5, hdr_boost)
	)
	_sidewall_count += 1


func add_wedge_glow(screen_pos: Vector2, facing: float, half_len: float, color: Color) -> void:
	if _wedge_mm == null:
		return
	_ensure_buf_cap(_wedge_mm, _wedge_buf, _wedge_count, STRIDE_12)
	var rx: float = maxf(6.0, half_len * 1.45)
	var ry: float = maxf(4.0, half_len * 0.82)
	var c: float = cos(facing)
	var s: float = sin(facing)
	_write_mm12(
		_wedge_buf, _wedge_count,
		c * rx, -s * ry, s * rx, c * ry,
		screen_pos.x, screen_pos.y,
		color
	)
	_wedge_count += 1


func add_salvo_glow(screen_pos: Vector2, radius: float, color: Color) -> void:
	if _salvo_mm == null:
		return
	_ensure_buf_cap(_salvo_mm, _salvo_buf, _salvo_count, STRIDE_12)
	var r: float = maxf(4.0, radius)
	_write_mm12(_salvo_buf, _salvo_count, r, 0.0, 0.0, r, screen_pos.x, screen_pos.y, color)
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
	_ensure_buf_cap(_smoke_mm, _smoke_buf, _smoke_count, STRIDE_16)
	var r: float = maxf(2.0, radius)
	var c: float = cos(rot) * r
	var s: float = sin(rot) * r
	_write_mm16(
		_smoke_buf, _smoke_count,
		c, -s, s, c,
		screen_pos.x, screen_pos.y,
		col,
		clampf(age_norm, 0.0, 1.0), seed_val, clampf(ember_glow, 0.0, 1.0), 0.0
	)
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
	_ensure_buf_cap(_fireball_mm, _fireball_buf, _fireball_count, STRIDE_16)
	var r: float = maxf(2.0, radius)
	var c: float = cos(rot) * r
	var s: float = sin(rot) * r
	_write_mm16(
		_fireball_buf, _fireball_count,
		c, -s, s, c,
		screen_pos.x, screen_pos.y,
		col,
		clampf(age_norm, 0.0, 1.0), seed_val, maxf(0.5, hdr_boost), mode
	)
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
	commit_frame()
