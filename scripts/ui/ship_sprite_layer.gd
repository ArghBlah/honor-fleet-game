# Build 289 (Pass #2A): Pooled Sprite2D renderer applying shaders/ship_hull.gdshader
# to painted top-down warship hull sprites with zero per-frame node allocations.
# Supports 48v48+ engagements with directional starlight normals, HDR emissive strips,
# progressive procedural battle damage, and crisp alpha edge-defringing.
class_name ShipSpriteLayer
extends Node2D

const SHIP_HULL_SHADER = preload("res://shaders/ship_hull.gdshader")
const INITIAL_POOL := 32

var _shadows_root: Node2D = null
var _hulls_root: Node2D = null
var _hull_sprites: Array[Sprite2D] = []
var _shadow_sprites: Array[Sprite2D] = []
var _hull_mats: Array[ShaderMaterial] = []
var _used: int = 0

var _light_dir: Vector2 = Vector2(0.75, -0.55).normalized()
var _sim_time: float = 0.0
var _hdr_emissive: float = 1.65


func _init() -> void:
	z_index = 0
	top_level = false
	_shadows_root = Node2D.new()
	_shadows_root.name = "ShipShadowsRoot"
	_shadows_root.z_index = 0
	add_child(_shadows_root)
	_hulls_root = Node2D.new()
	_hulls_root.name = "ShipHullsRoot"
	_hulls_root.z_index = 0
	add_child(_hulls_root)
	_ensure_capacity(INITIAL_POOL)


func _ensure_capacity(needed: int) -> void:
	while _hull_sprites.size() < needed:
		var sh := Sprite2D.new()
		sh.centered = true
		sh.visible = false
		sh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sh.z_index = 0
		_shadows_root.add_child(sh)
		_shadow_sprites.append(sh)

		var mat := ShaderMaterial.new()
		mat.shader = SHIP_HULL_SHADER
		var sp := Sprite2D.new()
		sp.centered = true
		sp.visible = false
		sp.material = mat
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.z_index = 0
		_hulls_root.add_child(sp)
		_hull_sprites.append(sp)
		_hull_mats.append(mat)


func begin_frame(light_dir: Vector2, sim_time: float, bloom_on: bool) -> void:
	_used = 0
	_light_dir = light_dir.normalized() if light_dir.length_squared() > 0.0001 else Vector2(0.75, -0.55).normalized()
	_sim_time = sim_time
	_hdr_emissive = 1.65 if bloom_on else 1.08


func add_ship(
	tex: Texture2D,
	center: Vector2,
	facing: float,
	draw_dims: Vector2,
	tint_col: Color,
	hull_frac: float,
	hit_flash: float,
	dmg_seed: float,
	half_len: float
) -> void:
	if tex == null or draw_dims.x <= 0.5 or draw_dims.y <= 0.5:
		return
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return
	var idx: int = _used
	if idx >= _hull_sprites.size():
		_ensure_capacity(maxi(_hull_sprites.size() * 2, idx + 8))

	var sp_scale := Vector2(draw_dims.x / tw, draw_dims.y / th)
	var shadow_off := Vector2(-clampf(half_len * 0.10, 1.2, 4.5), clampf(half_len * 0.12, 1.5, 5.2))
	var alpha_c: float = clampf(tint_col.a, 0.25, 1.0)

	var sh: Sprite2D = _shadow_sprites[idx]
	sh.texture = tex
	sh.position = center + shadow_off
	sh.rotation = facing
	sh.scale = sp_scale
	sh.modulate = Color(0.0, 0.012, 0.022, 0.44 * alpha_c)
	sh.visible = true

	var sp: Sprite2D = _hull_sprites[idx]
	sp.texture = tex
	sp.position = center
	sp.rotation = facing
	sp.scale = sp_scale
	sp.visible = true

	var mat: ShaderMaterial = _hull_mats[idx]
	mat.set_shader_parameter("light_dir_world", _light_dir)
	mat.set_shader_parameter("ship_facing", facing)
	mat.set_shader_parameter("hull_frac", clampf(hull_frac, 0.0, 1.0))
	mat.set_shader_parameter("hit_flash", clampf(hit_flash, 0.0, 1.0))
	mat.set_shader_parameter("dmg_seed", dmg_seed)
	mat.set_shader_parameter("sim_time", _sim_time)
	mat.set_shader_parameter("hdr_emissive", _hdr_emissive)
	mat.set_shader_parameter("tint_col", Color(tint_col.r, tint_col.g, tint_col.b, alpha_c))

	_used = idx + 1


func commit_frame() -> void:
	for i in range(_used, _hull_sprites.size()):
		if _hull_sprites[i].visible:
			_hull_sprites[i].visible = false
		if _shadow_sprites[i].visible:
			_shadow_sprites[i].visible = false


func clear_all() -> void:
	_used = 0
	commit_frame()
