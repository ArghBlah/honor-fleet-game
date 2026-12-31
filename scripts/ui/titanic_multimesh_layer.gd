class_name TitanicMultiMeshLayer
extends Node2D

# Build 140 (Titanic Fleet Fights) + Build 288 (GPU Smoke & HDR Fireball Passes):
# GPU MultiMeshInstance2D instanced rendering layers:
#   - smoke_mm_node: procedural turbulent smoke/vapor puffs (res://shaders/smoke_puff.gdshader)
#   - wedge_mm_node: ship impeller wedge glows (soft radial additive shader)
#   - salvo_mm_node: active missile salvo halos (soft radial additive shader)
#   - fireball_mm_node: additive HDR explosions, fusion flashes & impact cores (res://shaders/explosion_fireball.gdshader)

const INITIAL_WEDGE_CAP := 128
const INITIAL_SALVO_CAP := 512
const INITIAL_MISSILE_CAP := 1024
const INITIAL_SMOKE_CAP := 512
const INITIAL_FIREBALL_CAP := 192
const INITIAL_SIDEWALL_CAP := 128

const SMOKE_SHADER = preload("res://shaders/smoke_puff.gdshader")
const FIREBALL_SHADER = preload("res://shaders/explosion_fireball.gdshader")
const IMPELLER_WEDGE_SHADER = preload("res://shaders/impeller_wedge.gdshader")
const SIDEWALL_RIPPLE_SHADER = preload("res://shaders/sidewall_ripple.gdshader")
const MISSILE_BODY_SHADER = preload("res://shaders/missile_body.gdshader")

var smoke_mm_node: MultiMeshInstance2D = null
var impeller_mm_node: MultiMeshInstance2D = null
var wedge_mm_node: MultiMeshInstance2D = null
var salvo_mm_node: MultiMeshInstance2D = null
var missile_mm_node: MultiMeshInstance2D = null
var sidewall_mm_node: MultiMeshInstance2D = null
var fireball_mm_node: MultiMeshInstance2D = null

var _smoke_mm: MultiMesh = null
var _impeller_mm: MultiMesh = null
var _wedge_mm: MultiMesh = null
var _salvo_mm: MultiMesh = null
var _missile_mm: MultiMesh = null
var _sidewall_mm: MultiMesh = null
var _fireball_mm: MultiMesh = null

var _glow_mat: ShaderMaterial = null
var _smoke_mat: ShaderMaterial = null
var _impeller_mat: ShaderMaterial = null
var _missile_mat: ShaderMaterial = null
var _sidewall_mat: ShaderMaterial = null
var _fireball_mat: ShaderMaterial = null

var _smoke_count: int = 0
var _impeller_count: int = 0
var _wedge_count: int = 0
var _salvo_count: int = 0
var _missile_count: int = 0
var _sidewall_count: int = 0
var _fireball_count: int = 0


func _init() -> void:
	z_index = 0
	top_level = false
	_setup_resources()


func _setup_resources() -> void:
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

	_impeller_mat = ShaderMaterial.new()
	_impeller_mat.shader = IMPELLER_WEDGE_SHADER

	_missile_mat = ShaderMaterial.new()
	_missile_mat.shader = MISSILE_BODY_SHADER

	_sidewall_mat = ShaderMaterial.new()
	_sidewall_mat.shader = SIDEWALL_RIPPLE_SHADER

	_fireball_mat = ShaderMaterial.new()
	_fireball_mat.shader = FIREBALL_SHADER

	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)

	# 1. Smoke/vapor layer (draws behind additive fireballs)
	_smoke_mm = MultiMesh.new()
	_smoke_mm.transform_format = MultiMesh.TRANSFORM_2D
	_smoke_mm.use_colors = true
	_smoke_mm.use_custom_data = true
	_smoke_mm.mesh = quad
	_smoke_mm.instance_count = INITIAL_SMOKE_CAP
	_smoke_mm.visible_instance_count = 0

	smoke_mm_node = MultiMeshInstance2D.new()
	smoke_mm_node.name = "TitanicSmokeMM"
	smoke_mm_node.multimesh = _smoke_mm
	smoke_mm_node.material = _smoke_mat
	smoke_mm_node.z_index = 0
	add_child(smoke_mm_node)

	# 1b. Animated impeller wedge gravitational-shimmer bands (outside hull interior)
	_impeller_mm = MultiMesh.new()
	_impeller_mm.transform_format = MultiMesh.TRANSFORM_2D
	_impeller_mm.use_colors = true
	_impeller_mm.use_custom_data = true
	_impeller_mm.mesh = quad
	_impeller_mm.instance_count = INITIAL_WEDGE_CAP
	_impeller_mm.visible_instance_count = 0

	impeller_mm_node = MultiMeshInstance2D.new()
	impeller_mm_node.name = "TitanicImpellerWedgeMM"
	impeller_mm_node.multimesh = _impeller_mm
	impeller_mm_node.material = _impeller_mat
	impeller_mm_node.z_index = 0
	add_child(impeller_mm_node)

	# 2. Impeller wedge glow pass
	_wedge_mm = MultiMesh.new()
	_wedge_mm.transform_format = MultiMesh.TRANSFORM_2D
	_wedge_mm.use_colors = true
	_wedge_mm.mesh = quad
	_wedge_mm.instance_count = INITIAL_WEDGE_CAP
	_wedge_mm.visible_instance_count = 0

	wedge_mm_node = MultiMeshInstance2D.new()
	wedge_mm_node.name = "TitanicWedgeGlowMM"
	wedge_mm_node.multimesh = _wedge_mm
	wedge_mm_node.material = _glow_mat
	wedge_mm_node.z_index = 0
	add_child(wedge_mm_node)

	# 3. Active missile salvo glow pass
	_salvo_mm = MultiMesh.new()
	_salvo_mm.transform_format = MultiMesh.TRANSFORM_2D
	_salvo_mm.use_colors = true
	_salvo_mm.mesh = quad
	_salvo_mm.instance_count = INITIAL_SALVO_CAP
	_salvo_mm.visible_instance_count = 0

	salvo_mm_node = MultiMeshInstance2D.new()
	salvo_mm_node.name = "TitanicSalvoGlowMM"
	salvo_mm_node.multimesh = _salvo_mm
	salvo_mm_node.material = _glow_mat
	salvo_mm_node.z_index = 0
	add_child(salvo_mm_node)

	# 3a. Realistic cylindrical missile / CM / probe pass (draws above smoke trails)
	_missile_mm = MultiMesh.new()
	_missile_mm.transform_format = MultiMesh.TRANSFORM_2D
	_missile_mm.use_colors = true
	_missile_mm.use_custom_data = true
	_missile_mm.mesh = quad
	_missile_mm.instance_count = INITIAL_MISSILE_CAP
	_missile_mm.visible_instance_count = 0

	missile_mm_node = MultiMeshInstance2D.new()
	missile_mm_node.name = "TitanicMissileBodyMM"
	missile_mm_node.multimesh = _missile_mm
	missile_mm_node.material = _missile_mat
	missile_mm_node.z_index = 0
	add_child(missile_mm_node)

	# 3b. Curved sidewall & wedge harmonic impact ripple pass
	_sidewall_mm = MultiMesh.new()
	_sidewall_mm.transform_format = MultiMesh.TRANSFORM_2D
	_sidewall_mm.use_colors = true
	_sidewall_mm.use_custom_data = true
	_sidewall_mm.mesh = quad
	_sidewall_mm.instance_count = INITIAL_SIDEWALL_CAP
	_sidewall_mm.visible_instance_count = 0

	sidewall_mm_node = MultiMeshInstance2D.new()
	sidewall_mm_node.name = "TitanicSidewallRippleMM"
	sidewall_mm_node.multimesh = _sidewall_mm
	sidewall_mm_node.material = _sidewall_mat
	sidewall_mm_node.z_index = 0
	add_child(sidewall_mm_node)

	# 4. Additive HDR fireball / fusion flash / impact core pass (draws on top of smoke)
	_fireball_mm = MultiMesh.new()
	_fireball_mm.transform_format = MultiMesh.TRANSFORM_2D
	_fireball_mm.use_colors = true
	_fireball_mm.use_custom_data = true
	_fireball_mm.mesh = quad
	_fireball_mm.instance_count = INITIAL_FIREBALL_CAP
	_fireball_mm.visible_instance_count = 0

	fireball_mm_node = MultiMeshInstance2D.new()
	fireball_mm_node.name = "TitanicFireballMM"
	fireball_mm_node.multimesh = _fireball_mm
	fireball_mm_node.material = _fireball_mat
	fireball_mm_node.z_index = 0
	add_child(fireball_mm_node)


func begin_frame() -> void:
	_smoke_count = 0
	_impeller_count = 0
	_wedge_count = 0
	_salvo_count = 0
	_missile_count = 0
	_sidewall_count = 0
	_fireball_count = 0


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
		_grow_multimesh(_missile_mm, _missile_mm.instance_count * 2)
	var rx: float = maxf(4.0, length_px * 0.5)
	var ry: float = maxf(2.5, width_px * 0.5)
	var c: float = cos(dir_angle)
	var s: float = sin(dir_angle)
	var xform := Transform2D(Vector2(c * rx, s * rx), Vector2(-s * ry, c * ry), screen_pos)
	_missile_mm.set_instance_transform_2d(_missile_count, xform)
	_missile_mm.set_instance_color(_missile_count, band_color)
	_missile_mm.set_instance_custom_data(_missile_count, Color(1.0 if powered else 0.0, anim_phase, variant, maxf(0.5, hdr_boost)))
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
		_grow_multimesh(_impeller_mm, _impeller_mm.instance_count * 2)
	var rx: float = maxf(10.0, half_len * 1.50)
	var ry: float = maxf(8.0, half_len * 1.28)
	var c: float = cos(facing)
	var s: float = sin(facing)
	var xform := Transform2D(Vector2(c * rx, s * rx), Vector2(-s * ry, c * ry), screen_pos)
	_impeller_mm.set_instance_transform_2d(_impeller_count, xform)
	_impeller_mm.set_instance_color(_impeller_count, color)
	_impeller_mm.set_instance_custom_data(_impeller_count, Color(thrust_intensity, anim_phase, clampf(roll_stress, 0.0, 1.0), maxf(0.5, hdr_boost)))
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
		_grow_multimesh(_sidewall_mm, _sidewall_mm.instance_count * 2)
	var rx: float = maxf(12.0, half_len * 1.58)
	var ry: float = maxf(12.0, half_len * 1.48)
	var c: float = cos(facing)
	var s: float = sin(facing)
	var xform := Transform2D(Vector2(c * rx, s * rx), Vector2(-s * ry, c * ry), screen_pos)
	_sidewall_mm.set_instance_transform_2d(_sidewall_count, xform)
	_sidewall_mm.set_instance_color(_sidewall_count, color)
	_sidewall_mm.set_instance_custom_data(_sidewall_count, Color(clampf(age_norm, 0.0, 1.0), clampf(strength, 0.1, 1.5), flank_mode, maxf(0.5, hdr_boost)))
	_sidewall_count += 1


func add_wedge_glow(screen_pos: Vector2, facing: float, half_len: float, color: Color) -> void:
	if _wedge_mm == null:
		return
	if _wedge_count >= _wedge_mm.instance_count:
		_grow_multimesh(_wedge_mm, _wedge_mm.instance_count * 2)
	var rx: float = maxf(6.0, half_len * 1.45)
	var ry: float = maxf(4.0, half_len * 0.82)
	var c: float = cos(facing)
	var s: float = sin(facing)
	var xform := Transform2D(Vector2(c * rx, s * rx), Vector2(-s * ry, c * ry), screen_pos)
	_wedge_mm.set_instance_transform_2d(_wedge_count, xform)
	_wedge_mm.set_instance_color(_wedge_count, color)
	_wedge_count += 1


func add_salvo_glow(screen_pos: Vector2, radius: float, color: Color) -> void:
	if _salvo_mm == null:
		return
	if _salvo_count >= _salvo_mm.instance_count:
		_grow_multimesh(_salvo_mm, _salvo_mm.instance_count * 2)
	var r: float = maxf(4.0, radius)
	var xform := Transform2D(Vector2(r, 0.0), Vector2(0.0, r), screen_pos)
	_salvo_mm.set_instance_transform_2d(_salvo_count, xform)
	_salvo_mm.set_instance_color(_salvo_count, color)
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
		_grow_multimesh(_smoke_mm, _smoke_mm.instance_count * 2)
	var r: float = maxf(2.0, radius)
	var c: float = cos(rot) * r
	var s: float = sin(rot) * r
	var xform := Transform2D(Vector2(c, s), Vector2(-s, c), screen_pos)
	_smoke_mm.set_instance_transform_2d(_smoke_count, xform)
	_smoke_mm.set_instance_color(_smoke_count, col)
	_smoke_mm.set_instance_custom_data(_smoke_count, Color(clampf(age_norm, 0.0, 1.0), seed_val, clampf(ember_glow, 0.0, 1.0), 0.0))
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
		_grow_multimesh(_fireball_mm, _fireball_mm.instance_count * 2)
	var r: float = maxf(2.0, radius)
	var c: float = cos(rot) * r
	var s: float = sin(rot) * r
	var xform := Transform2D(Vector2(c, s), Vector2(-s, c), screen_pos)
	_fireball_mm.set_instance_transform_2d(_fireball_count, xform)
	_fireball_mm.set_instance_color(_fireball_count, col)
	_fireball_mm.set_instance_custom_data(_fireball_count, Color(clampf(age_norm, 0.0, 1.0), seed_val, maxf(0.5, hdr_boost), mode))
	_fireball_count += 1


func commit_frame() -> void:
	if _smoke_mm != null:
		_smoke_mm.visible_instance_count = _smoke_count
	if smoke_mm_node != null:
		smoke_mm_node.visible = _smoke_count > 0
	if _impeller_mm != null:
		_impeller_mm.visible_instance_count = _impeller_count
	if impeller_mm_node != null:
		impeller_mm_node.visible = _impeller_count > 0
	if _wedge_mm != null:
		_wedge_mm.visible_instance_count = _wedge_count
	if wedge_mm_node != null:
		wedge_mm_node.visible = _wedge_count > 0
	if _salvo_mm != null:
		_salvo_mm.visible_instance_count = _salvo_count
	if salvo_mm_node != null:
		salvo_mm_node.visible = _salvo_count > 0
	if _missile_mm != null:
		_missile_mm.visible_instance_count = _missile_count
	if missile_mm_node != null:
		missile_mm_node.visible = _missile_count > 0
	if _sidewall_mm != null:
		_sidewall_mm.visible_instance_count = _sidewall_count
	if sidewall_mm_node != null:
		sidewall_mm_node.visible = _sidewall_count > 0
	if _fireball_mm != null:
		_fireball_mm.visible_instance_count = _fireball_count
	if fireball_mm_node != null:
		fireball_mm_node.visible = _fireball_count > 0


func clear_all() -> void:
	_smoke_count = 0
	_impeller_count = 0
	_wedge_count = 0
	_salvo_count = 0
	_missile_count = 0
	_sidewall_count = 0
	_fireball_count = 0
	commit_frame()


func _grow_multimesh(mm: MultiMesh, new_cap: int) -> void:
	var old_cnt: int = mm.instance_count
	var has_custom: bool = mm.use_custom_data
	var old_xforms: Array[Transform2D] = []
	var old_cols: Array[Color] = []
	var old_customs: Array[Color] = []
	old_xforms.resize(old_cnt)
	old_cols.resize(old_cnt)
	if has_custom:
		old_customs.resize(old_cnt)
	for i in range(old_cnt):
		old_xforms[i] = mm.get_instance_transform_2d(i)
		old_cols[i] = mm.get_instance_color(i)
		if has_custom:
			old_customs[i] = mm.get_instance_custom_data(i)
	mm.instance_count = maxi(new_cap, old_cnt + 64)
	for i in range(old_cnt):
		mm.set_instance_transform_2d(i, old_xforms[i])
		mm.set_instance_color(i, old_cols[i])
		if has_custom:
			mm.set_instance_custom_data(i, old_customs[i])
