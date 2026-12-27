# Build 354: Real-Time 3D Warship SubViewport Layer.
# Renders sculpted .glb warships in a synced transparent orthographic SubViewport with 4x MSAA,
# dynamic starlight synced to BattlespaceBackdrop, and silky continuous floating-point roll.
class_name Ship3DLayer
extends Node2D

const MAX_POOL_PER_MODEL := 64

var _sub_vp: SubViewport = null
var _display_sprite: Sprite2D = null
var _camera: Camera3D = null
var _world_env: WorldEnvironment = null
var _key_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _rim_light: DirectionalLight3D = null
var _ships_root: Node3D = null

var _proto_cache: Dictionary = {}   # model_path -> Node3D prototype (unparented)
var _pools: Dictionary = {}         # model_path -> Array[Node3D]
var _used_counts: Dictionary = {}   # model_path -> int active this frame
var _frame_total: int = 0
var _last_vp_size := Vector2i.ZERO
var _flash_mat_cache: Dictionary = {}


func _init() -> void:
	name = "Ship3DLayer"
	_setup_viewport()


func _exit_tree() -> void:
	for k in _proto_cache.keys():
		var p: Variant = _proto_cache[k]
		if p is Node and is_instance_valid(p) and (p as Node).get_parent() == null:
			(p as Node).free()
	_proto_cache.clear()
	_pools.clear()
	_used_counts.clear()
	_flash_mat_cache.clear()


func _setup_viewport() -> void:
	if _sub_vp != null:
		return
	_sub_vp = SubViewport.new()
	_sub_vp.name = "Ship3DSubViewport"
	_sub_vp.transparent_bg = true
	_sub_vp.own_world_3d = true
	_sub_vp.msaa_3d = Viewport.MSAA_4X
	_sub_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_sub_vp.use_hdr_2d = false
	_sub_vp.handle_input_locally = false
	_sub_vp.gui_disable_input = true
	_sub_vp.size = Vector2i(1280, 720)
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sub_vp)

	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.54, 0.68, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	_world_env.environment = env
	_sub_vp.add_child(_world_env)

	_camera = Camera3D.new()
	_camera.name = "Ship3DOrthoCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.near = 1.0
	_camera.far = 2000.0
	_camera.size = 720.0
	_camera.position = Vector3(640.0, -360.0, 500.0)
	_camera.current = true
	_sub_vp.add_child(_camera)

	# 3-point naval starlight rig: warm key synced to backdrop + cool space fill + bevel rim
	_key_light = DirectionalLight3D.new()
	_key_light.name = "KeyStarLight"
	_key_light.light_color = Color(1.0, 0.97, 0.92)
	_key_light.light_energy = 2.6
	_key_light.shadow_enabled = false
	_sub_vp.add_child(_key_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.name = "SpaceFillLight"
	_fill_light.light_color = Color(0.56, 0.76, 0.98)
	_fill_light.light_energy = 0.85
	_fill_light.shadow_enabled = false
	_fill_light.look_at_from_position(Vector3(-0.6, -0.5, 0.6), Vector3.ZERO, Vector3.UP)
	_sub_vp.add_child(_fill_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.name = "BevelRimLight"
	_rim_light.light_color = Color(0.80, 0.92, 1.0)
	_rim_light.light_energy = 0.65
	_rim_light.shadow_enabled = false
	_rim_light.look_at_from_position(Vector3(-0.2, 0.85, 0.35), Vector3.ZERO, Vector3.FORWARD)
	_sub_vp.add_child(_rim_light)

	_ships_root = Node3D.new()
	_ships_root.name = "ShipsRoot"
	_sub_vp.add_child(_ships_root)

	_display_sprite = Sprite2D.new()
	_display_sprite.name = "Ship3DComposite"
	_display_sprite.centered = false
	_display_sprite.position = Vector2.ZERO
	_display_sprite.texture = _sub_vp.get_texture()
	_display_sprite.visible = false
	add_child(_display_sprite)


func _load_prototype(model_path: String) -> Node3D:
	if _proto_cache.has(model_path):
		return _proto_cache[model_path] as Node3D
	var proto: Node3D = null
	# 1. Fast path: Godot-imported PackedScene
	if ResourceLoader.exists(model_path):
		var res: Resource = ResourceLoader.load(model_path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				proto = inst as Node3D
	# 2. Runtime GLTFDocument fallback (works even before editor re-import)
	if proto == null:
		var abs_path: String = ProjectSettings.globalize_path(model_path)
		if FileAccess.file_exists(abs_path):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			var err: int = doc.append_from_file(abs_path, state)
			if err == OK:
				var gen: Node = doc.generate_scene(state)
				if gen is Node3D:
					proto = gen as Node3D
	_proto_cache[model_path] = proto
	return proto


func _acquire_instance(model_path: String) -> Node3D:
	var pool: Array = _pools.get(model_path, []) as Array
	var used: int = int(_used_counts.get(model_path, 0))
	if used < pool.size():
		_used_counts[model_path] = used + 1
		var existing: Node3D = pool[used] as Node3D
		existing.visible = true
		return existing
	if pool.size() >= MAX_POOL_PER_MODEL:
		return null
	var proto: Node3D = _load_prototype(model_path)
	if proto == null:
		return null
	var clone: Node3D = proto.duplicate() as Node3D
	if clone == null:
		return null
	_ships_root.add_child(clone)
	pool.append(clone)
	_pools[model_path] = pool
	_used_counts[model_path] = used + 1
	clone.visible = true
	return clone


func _sync_viewport_size(vp_size: Vector2) -> void:
	var w: int = maxi(1, int(round(vp_size.x)))
	var h: int = maxi(1, int(round(vp_size.y)))
	var target := Vector2i(w, h)
	if target != _last_vp_size:
		_last_vp_size = target
		_sub_vp.size = target
		_camera.size = float(h)
		_camera.position = Vector3(float(w) * 0.5, -float(h) * 0.5, 500.0)


func begin_frame(vp_size: Vector2, light_dir: Vector2) -> void:
	if _sub_vp == null:
		_setup_viewport()
	_sync_viewport_size(vp_size)
	_frame_total = 0
	for k in _used_counts.keys():
		_used_counts[k] = 0
	# Sync directional starlight with 2D BattlespaceBackdrop (2D +Y down -> 3D -Y)
	var ld: Vector2 = light_dir.normalized() if light_dir.length_squared() > 0.0001 else Vector2(0.75, -0.55).normalized()
	var key_from := Vector3(ld.x * 0.85, -ld.y * 0.85, 0.95).normalized()
	_key_light.look_at_from_position(key_from * 10.0, Vector3.ZERO, Vector3.UP)


func add_ship(
	model_path: String,
	screen_pos: Vector2,
	facing: float,
	roll_deg: float,
	draw_length_px: float,
	hull_frac: float = 1.0,
	hit_flash: float = 0.0
) -> bool:
	if model_path == "" or draw_length_px <= 1.0:
		return false
	var node: Node3D = _acquire_instance(model_path)
	if node == null:
		return false
	# 1:1 orthographic screen pixel mapping: (sx, sy) -> (sx, -sy, 0)
	node.position = Vector3(screen_pos.x, -screen_pos.y, 0.0)
	# Standard glTF Y-up (+X bow, +Y dorsal): +90 deg around X maps dorsal +Y to camera +Z at roll=0
	var yaw_b := Basis(Vector3.BACK, -facing)
	var roll_b := Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(roll_deg))
	node.basis = (yaw_b * roll_b).scaled(Vector3.ONE * draw_length_px)
	_apply_damage_overlay(node, hull_frac, hit_flash)
	_frame_total += 1
	return true


func _apply_damage_overlay(root: Node3D, hull_frac: float, hit_flash: float) -> void:
	var overlay: Material = null
	if hit_flash > 0.04:
		var bucket: int = clampi(int(round(hit_flash * 10.0)), 1, 10)
		var fkey: String = "flash_%d" % bucket
		if _flash_mat_cache.has(fkey):
			overlay = _flash_mat_cache[fkey] as Material
		else:
			var fm := StandardMaterial3D.new()
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			var a: float = clampf(float(bucket) * 0.08, 0.08, 0.80)
			fm.albedo_color = Color(1.0, 0.86, 0.62, a)
			_flash_mat_cache[fkey] = fm
			overlay = fm
	elif hull_frac < 0.72:
		var dmg_bucket: int = clampi(int(round((0.72 - hull_frac) * 10.0)), 1, 7)
		var dkey: String = "dmg_%d" % dmg_bucket
		if _flash_mat_cache.has(dkey):
			overlay = _flash_mat_cache[dkey] as Material
		else:
			var dm := StandardMaterial3D.new()
			dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var da: float = clampf(float(dmg_bucket) * 0.065, 0.06, 0.45)
			dm.albedo_color = Color(0.14, 0.07, 0.05, da)
			_flash_mat_cache[dkey] = dm
			overlay = dm
	_set_mesh_overlay_recursive(root, overlay)


func _set_mesh_overlay_recursive(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_overlay = mat
	for ch in n.get_children():
		_set_mesh_overlay_recursive(ch, mat)


func commit_frame() -> void:
	for k in _pools.keys():
		var pool: Array = _pools[k] as Array
		var used: int = int(_used_counts.get(k, 0))
		for i in range(used, pool.size()):
			(pool[i] as Node3D).visible = false
	var has_ships: bool = _frame_total > 0 and visible
	_display_sprite.visible = has_ships
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if has_ships else SubViewport.UPDATE_DISABLED


func clear_all() -> void:
	_frame_total = 0
	for k in _pools.keys():
		var pool: Array = _pools[k] as Array
		for item in pool:
			(item as Node3D).visible = false
		_used_counts[k] = 0
	if _display_sprite != null:
		_display_sprite.visible = false
	if _sub_vp != null:
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func get_viewport_texture() -> ViewportTexture:
	return _sub_vp.get_texture() if _sub_vp != null else null
