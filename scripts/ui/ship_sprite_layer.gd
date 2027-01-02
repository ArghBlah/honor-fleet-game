# Build 289 / Build 303: Pooled Sprite2D renderer using a SINGLE shared ShaderMaterial
# with per-instance uniforms and dirty tracking for Metal 2D batching at 48v48+ scale.
class_name ShipSpriteLayer
extends Node2D

const SHIP_HULL_SHADER = preload("res://shaders/ship_hull.gdshader")
const INITIAL_POOL := 32

var _shadows_root: Node2D = null
var _hulls_root: Node2D = null
var _shared_hull_mat: ShaderMaterial = null
var _hull_sprites: Array[Sprite2D] = []
var _shadow_sprites: Array[Sprite2D] = []
var _slot_facing: PackedFloat32Array = PackedFloat32Array()
var _slot_hull: PackedFloat32Array = PackedFloat32Array()
var _slot_flash: PackedFloat32Array = PackedFloat32Array()
var _slot_seed: PackedFloat32Array = PackedFloat32Array()
var _slot_tint: PackedColorArray = PackedColorArray()
var _slot_tex: Array[Texture2D] = []
var _slot_region_en: PackedByteArray = PackedByteArray()
var _slot_region: Array[Rect2] = []
var _slot_shadow_vis: PackedByteArray = PackedByteArray()
var _used: int = 0

var _light_dir: Vector2 = Vector2(0.75, -0.55).normalized()
var _sim_time: float = 0.0
var _hdr_emissive: float = 1.65
var _last_light_dir: Vector2 = Vector2(999.0, 999.0)
var _last_sim_time: float = -1.0
var _last_hdr_emissive: float = -1.0


func _init() -> void:
	z_index = 0
	top_level = false
	_shared_hull_mat = ShaderMaterial.new()
	_shared_hull_mat.shader = SHIP_HULL_SHADER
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

		var sp := Sprite2D.new()
		sp.centered = true
		sp.visible = false
		sp.material = _shared_hull_mat
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.z_index = 0
		_hulls_root.add_child(sp)
		_hull_sprites.append(sp)
		_slot_facing.append(-999.0)
		_slot_hull.append(-1.0)
		_slot_flash.append(-1.0)
		_slot_seed.append(-999.0)
		_slot_tint.append(Color(-1.0, -1.0, -1.0, -1.0))
		_slot_tex.append(null)
		_slot_region_en.append(0)
		_slot_region.append(Rect2())
		_slot_shadow_vis.append(0)


func begin_frame(light_dir: Vector2, sim_time: float, bloom_on: bool) -> void:
	_used = 0
	_light_dir = light_dir.normalized() if light_dir.length_squared() > 0.0001 else Vector2(0.75, -0.55).normalized()
	_sim_time = sim_time
	_hdr_emissive = 1.65 if bloom_on else 1.08
	if not _light_dir.is_equal_approx(_last_light_dir):
		_last_light_dir = _light_dir
		_shared_hull_mat.set_shader_parameter("light_dir_world", _light_dir)
	if not is_equal_approx(_sim_time, _last_sim_time):
		_last_sim_time = _sim_time
		_shared_hull_mat.set_shader_parameter("sim_time", _sim_time)
	if not is_equal_approx(_hdr_emissive, _last_hdr_emissive):
		_last_hdr_emissive = _hdr_emissive
		_shared_hull_mat.set_shader_parameter("hdr_emissive", _hdr_emissive)


func add_ship(
	tex: Texture2D,
	center: Vector2,
	facing: float,
	draw_dims: Vector2,
	tint_col: Color,
	hull_frac: float,
	hit_flash: float,
	dmg_seed: float,
	half_len: float,
	region_rect: Rect2 = Rect2(),
	draw_shadow: bool = true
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

	var use_region: bool = region_rect.size.x > 0.0 and region_rect.size.y > 0.0
	var reg_byte: int = 1 if use_region else 0
	var src_w: float = region_rect.size.x if use_region else tw
	var src_h: float = region_rect.size.y if use_region else th
	var sp_scale := Vector2(draw_dims.x / src_w, draw_dims.y / src_h)
	var shadow_off := Vector2(-clampf(half_len * 0.10, 1.2, 4.5), clampf(half_len * 0.12, 1.5, 5.2))
	var alpha_c: float = clampf(tint_col.a, 0.25, 1.0)
	var hf_c: float = clampf(hull_frac, 0.0, 1.0)
	var fl_c: float = clampf(hit_flash, 0.0, 1.0)
	var tc_c := Color(tint_col.r, tint_col.g, tint_col.b, alpha_c)

	var tex_changed: bool = (_slot_tex[idx] != tex)
	var reg_en_changed: bool = (_slot_region_en[idx] != reg_byte)
	var reg_changed: bool = use_region and (_slot_region[idx] != region_rect)
	if tex_changed:
		_slot_tex[idx] = tex
	if reg_en_changed:
		_slot_region_en[idx] = reg_byte
	if reg_changed:
		_slot_region[idx] = region_rect

	var sh: Sprite2D = _shadow_sprites[idx]
	if draw_shadow and half_len >= 12.0:
		if tex_changed:
			sh.texture = tex
		if reg_en_changed:
			sh.region_enabled = use_region
		if reg_changed:
			sh.region_rect = region_rect
		sh.position = center + shadow_off
		sh.rotation = facing
		sh.scale = sp_scale
		sh.modulate = Color(0.0, 0.012, 0.022, 0.44 * alpha_c)
		if _slot_shadow_vis[idx] != 1:
			_slot_shadow_vis[idx] = 1
			sh.visible = true
	elif _slot_shadow_vis[idx] != 0:
		_slot_shadow_vis[idx] = 0
		sh.visible = false

	var sp: Sprite2D = _hull_sprites[idx]
	if tex_changed:
		sp.texture = tex
	if reg_en_changed:
		sp.region_enabled = use_region
	if reg_changed:
		sp.region_rect = region_rect
	sp.position = center
	sp.rotation = facing
	sp.scale = sp_scale
	if not sp.visible:
		sp.visible = true

	if absf(_slot_facing[idx] - facing) >= 0.003:
		_slot_facing[idx] = facing
		sp.set_instance_shader_parameter("ship_facing", facing)
	if not is_equal_approx(_slot_hull[idx], hf_c):
		_slot_hull[idx] = hf_c
		sp.set_instance_shader_parameter("hull_frac", hf_c)
	if not is_equal_approx(_slot_flash[idx], fl_c):
		_slot_flash[idx] = fl_c
		sp.set_instance_shader_parameter("hit_flash", fl_c)
	if not is_equal_approx(_slot_seed[idx], dmg_seed):
		_slot_seed[idx] = dmg_seed
		sp.set_instance_shader_parameter("dmg_seed", dmg_seed)
	if not _slot_tint[idx].is_equal_approx(tc_c):
		_slot_tint[idx] = tc_c
		sp.set_instance_shader_parameter("tint_col", tc_c)

	_used = idx + 1


func commit_frame() -> void:
	var has_any: bool = _used > 0
	_hulls_root.visible = has_any
	_shadows_root.visible = has_any
	for i in range(_used, _hull_sprites.size()):
		if _hull_sprites[i].visible:
			_hull_sprites[i].visible = false
		if _slot_shadow_vis[i] != 0:
			_slot_shadow_vis[i] = 0
			_shadow_sprites[i].visible = false


func clear_all() -> void:
	_used = 0
	commit_frame()
