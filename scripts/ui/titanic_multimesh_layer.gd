class_name TitanicMultiMeshLayer
extends Node2D

# Build 140 (Titanic Fleet Fights): GPU MultiMeshInstance2D glow pass with custom
# soft-radial CanvasItem shader. Batches all ship impeller wedge glows into 1 draw call
# and all active missile salvo halos into 1 draw call for 24v24-50v50+ battles.

const INITIAL_WEDGE_CAP := 128
const INITIAL_SALVO_CAP := 512

var wedge_mm_node: MultiMeshInstance2D = null
var salvo_mm_node: MultiMeshInstance2D = null
var _wedge_mm: MultiMesh = null
var _salvo_mm: MultiMesh = null
var _glow_mat: ShaderMaterial = null

var _wedge_count: int = 0
var _salvo_count: int = 0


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

	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)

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
	add_child(wedge_mm_node)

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
	add_child(salvo_mm_node)


func begin_frame() -> void:
	_wedge_count = 0
	_salvo_count = 0


func add_wedge_glow(screen_pos: Vector2, facing: float, half_len: float, color: Color) -> void:
	if _wedge_mm == null:
		return
	if _wedge_count >= _wedge_mm.instance_count:
		_grow_multimesh(_wedge_mm, _wedge_mm.instance_count * 2)
	var rx := maxf(6.0, half_len * 1.45)
	var ry := maxf(4.0, half_len * 0.82)
	var c := cos(facing)
	var s := sin(facing)
	var xform := Transform2D(Vector2(c * rx, s * rx), Vector2(-s * ry, c * ry), screen_pos)
	_wedge_mm.set_instance_transform_2d(_wedge_count, xform)
	_wedge_mm.set_instance_color(_wedge_count, color)
	_wedge_count += 1


func add_salvo_glow(screen_pos: Vector2, radius: float, color: Color) -> void:
	if _salvo_mm == null:
		return
	if _salvo_count >= _salvo_mm.instance_count:
		_grow_multimesh(_salvo_mm, _salvo_mm.instance_count * 2)
	var r := maxf(4.0, radius)
	var xform := Transform2D(Vector2(r, 0.0), Vector2(0.0, r), screen_pos)
	_salvo_mm.set_instance_transform_2d(_salvo_count, xform)
	_salvo_mm.set_instance_color(_salvo_count, color)
	_salvo_count += 1


func commit_frame() -> void:
	if _wedge_mm != null:
		_wedge_mm.visible_instance_count = _wedge_count
	if _salvo_mm != null:
		_salvo_mm.visible_instance_count = _salvo_count


func clear_all() -> void:
	_wedge_count = 0
	_salvo_count = 0
	commit_frame()


func _grow_multimesh(mm: MultiMesh, new_cap: int) -> void:
	var old_cnt := mm.instance_count
	var old_xforms: Array[Transform2D] = []
	var old_cols: Array[Color] = []
	old_xforms.resize(old_cnt)
	old_cols.resize(old_cnt)
	for i in range(old_cnt):
		old_xforms[i] = mm.get_instance_transform_2d(i)
		old_cols[i] = mm.get_instance_color(i)
	mm.instance_count = maxi(new_cap, old_cnt + 64)
	for i in range(old_cnt):
		mm.set_instance_transform_2d(i, old_xforms[i])
		mm.set_instance_color(i, old_cols[i])
