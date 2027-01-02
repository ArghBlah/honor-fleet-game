# Build 354 / Build 361 / Build 422 (Phase 2):
# Real-Time 3D Warship SubViewport Layer using 1-surface .glb meshes rendered via
# MultiMeshInstance3D + single unified PBR/AO/emissive/damage shader, shared wedge/plume
# MultiMeshInstance3D VFX batches, zero real-time shadows, <= 1080p SubViewport cap,
# and zero signature-string building during live "exec".
class_name Ship3DLayer
extends Node2D

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const UNIFIED_SHIP_SHADER = preload("res://shaders/ship_3d_unified.gdshader")

const MAX_SHIP_MM_CAP := 128
const INITIAL_WEDGE_MM_CAP := 256
const INITIAL_PLUME_MM_CAP := 256
const MAX_WRECK_POOL_PER_MODEL := 48
const MAX_VP_W := 1920
const MAX_VP_H := 1080

const STRIDE_16 := 16  # TRANSFORM_3D (12) + CustomData (4)
const STRIDE_20 := 20  # TRANSFORM_3D (12) + Color (4) + CustomData (4)


# Inner holder class prevents Godot 4 PackedFloat32Array Copy-on-Write aliasing bugs
class ShipMMBucket:
	var mmi: MultiMeshInstance3D = null
	var mm: MultiMesh = null
	var buf := PackedFloat32Array()
	var count: int = 0

var _sub_vp: SubViewport = null
var _display_sprite: Sprite2D = null
var _camera: Camera3D = null
var _world_env: WorldEnvironment = null
var _key_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _rim_light: DirectionalLight3D = null
var _sky: Sky = null
var _sky_mat: ProceduralSkyMaterial = null
var _last_sky_sig: String = ""
var _last_light_dir: Vector2 = Vector2(999.0, 999.0)
var _last_env_sun: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _last_env_na: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _last_env_nb: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _ships_root: Node3D = null

# model_path -> {mesh, stern_x, hull_aabb, local_xf}
var _mesh_cache: Dictionary = {}
var _pending_threaded_loads: Dictionary = {}

# model_path -> {mmi, mm, buf, count}
var _ship_mms: Dictionary = {}

# Shared 3D VFX MultiMesh batches (2 draw calls total for ALL wedges & plumes!)
var _wedge_mmi: MultiMeshInstance3D = null
var _wedge_mm: MultiMesh = null
var _wedge_buf := PackedFloat32Array()
var _wedge_count: int = 0

var _plume_mmi: MultiMeshInstance3D = null
var _plume_mm: MultiMesh = null
var _plume_buf := PackedFloat32Array()
var _plume_count: int = 0

# Wreck pools (single MeshInstance3D per shattered chunk with 1 ShaderMaterial)
var _wreck_pools: Dictionary = {}
var _wreck_used_counts: Dictionary = {}

var _frame_total: int = 0
var _sim_time: float = 0.0
var _is_paused: bool = false
var _last_vp_size := Vector2i.ZERO
var _cur_sig_parts: PackedStringArray = PackedStringArray()
var _last_committed_sig: String = ""
var _force_vp_update: bool = true

const TRIM_ALBEDO_PATH := "res://assets/ship_models/shared/naval_trim_albedo.png"
const TRIM_NORMAL_PATH := "res://assets/ship_models/shared/naval_trim_normal.png"
const TRIM_ORM_PATH := "res://assets/ship_models/shared/naval_trim_orm.png"

var _unified_ship_mat: ShaderMaterial = null
var _wedge_shader: Shader = null
var _wedge_mat: ShaderMaterial = null
var _plume_shader: Shader = null
var _plume_mat: ShaderMaterial = null
var _wreck_clip_shader: Shader = null
var _wedge_quad: QuadMesh = null
var _plume_quad: QuadMesh = null
var _trim_albedo_tex: Texture2D = null
var _trim_normal_tex: Texture2D = null
var _trim_orm_tex: Texture2D = null
var _trim_loaded: bool = false

# Precomputed local transforms for the 2 wedge quads and 2 crossed plume quads
var _wedge_top_local := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.16, 0.0))
var _wedge_bot_local := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.16, 0.0))
var _plume_h_basis := Basis(Vector3.RIGHT, -PI * 0.5)
var _plume_v_basis := Basis.IDENTITY


func _init() -> void:
	name = "Ship3DLayer"
	_setup_viewport()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_cached_resources()


func _exit_tree() -> void:
	_release_cached_resources()


func _release_cached_resources() -> void:
	for mp_raw in _pending_threaded_loads.keys():
		var mp: String = str(mp_raw)
		var st: int = ResourceLoader.load_threaded_get_status(mp)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(mp)
	_pending_threaded_loads.clear()
	_mesh_cache.clear()
	_ship_mms.clear()
	_wedge_mmi = null
	_wedge_mm = null
	_wedge_buf = PackedFloat32Array()
	_plume_mmi = null
	_plume_mm = null
	_plume_buf = PackedFloat32Array()
	_wreck_pools.clear()
	_wreck_used_counts.clear()
	_unified_ship_mat = null
	_wedge_shader = null
	_wedge_mat = null
	_plume_shader = null
	_plume_mat = null
	_wreck_clip_shader = null
	_wedge_quad = null
	_plume_quad = null
	_trim_albedo_tex = null
	_trim_normal_tex = null
	_trim_orm_tex = null
	_trim_loaded = false
	_sky = null
	_sky_mat = null
	_last_sky_sig = ""


func _setup_viewport() -> void:
	if _sub_vp != null:
		return
	_sub_vp = SubViewport.new()
	_sub_vp.name = "Ship3DSubViewport"
	_sub_vp.transparent_bg = true
	_sub_vp.own_world_3d = true
	_sub_vp.msaa_3d = _msaa_enum_for_samples(GameSettingsType.msaa_3d())
	_sub_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_sub_vp.use_hdr_2d = false
	_sub_vp.mesh_lod_threshold = 0.0
	_sub_vp.handle_input_locally = false
	_sub_vp.gui_disable_input = true
	_sub_vp.size = Vector2i(1280, 720)
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sub_vp)

	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.06, 0.11, 0.20)
	_sky_mat.sky_horizon_color = Color(0.18, 0.28, 0.42)
	_sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.055)
	_sky_mat.ground_horizon_color = Color(0.07, 0.11, 0.18)
	_sky_mat.sun_angle_max = 18.0
	_sky_mat.sun_curve = 0.25
	_sky = Sky.new()
	_sky.sky_material = _sky_mat
	env.sky = _sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.36
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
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

	# 3-point starlight rig (shadows disabled in Phase 2 to eliminate duplicate 3D pass)
	_key_light = DirectionalLight3D.new()
	_key_light.name = "KeyStarLight"
	_key_light.light_color = Color(1.0, 0.97, 0.91)
	_key_light.light_energy = 1.48
	_key_light.shadow_enabled = false
	_sub_vp.add_child(_key_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.name = "SpaceFillLight"
	_fill_light.light_color = Color(0.42, 0.64, 0.92)
	_fill_light.light_energy = 0.28
	_fill_light.shadow_enabled = false
	_fill_light.look_at_from_position(Vector3(-0.7, -0.45, 0.32), Vector3.ZERO, Vector3.UP)
	_sub_vp.add_child(_fill_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.name = "BevelRimLight"
	_rim_light.light_color = Color(0.76, 0.90, 1.0)
	_rim_light.light_energy = 0.42
	_rim_light.shadow_enabled = false
	_rim_light.look_at_from_position(Vector3(-0.65, 0.55, 0.16), Vector3.ZERO, Vector3.UP)
	_sub_vp.add_child(_rim_light)

	_ships_root = Node3D.new()
	_ships_root.name = "ShipsRoot"
	_sub_vp.add_child(_ships_root)

	_ensure_shared_vfx_resources()
	_setup_shared_vfx_mms()

	_display_sprite = Sprite2D.new()
	_display_sprite.name = "Ship3DComposite"
	_display_sprite.centered = false
	_display_sprite.position = Vector2.ZERO
	_display_sprite.texture = _sub_vp.get_texture()
	_display_sprite.visible = false
	add_child(_display_sprite)


static func _msaa_enum_for_samples(samples: int) -> int:
	if samples <= 0:
		return Viewport.MSAA_DISABLED
	if samples <= 2:
		return Viewport.MSAA_2X
	return Viewport.MSAA_4X


func set_msaa_level(samples: int) -> void:
	if _sub_vp != null:
		_sub_vp.msaa_3d = _msaa_enum_for_samples(samples)
		_force_vp_update = true


func set_hdr_passthrough(on: bool) -> void:
	if _sub_vp != null:
		_sub_vp.use_hdr_2d = on
		_force_vp_update = true


func _ensure_shared_trim_textures() -> void:
	if _trim_loaded:
		return
	_trim_loaded = true
	if ResourceLoader.exists(TRIM_ALBEDO_PATH):
		_trim_albedo_tex = ResourceLoader.load(TRIM_ALBEDO_PATH) as Texture2D
	if ResourceLoader.exists(TRIM_NORMAL_PATH):
		_trim_normal_tex = ResourceLoader.load(TRIM_NORMAL_PATH) as Texture2D
	if ResourceLoader.exists(TRIM_ORM_PATH):
		_trim_orm_tex = ResourceLoader.load(TRIM_ORM_PATH) as Texture2D


func _ensure_shared_vfx_resources() -> void:
	_ensure_shared_trim_textures()
	if _unified_ship_mat == null:
		_unified_ship_mat = ShaderMaterial.new()
		_unified_ship_mat.shader = UNIFIED_SHIP_SHADER
		if _trim_albedo_tex != null:
			_unified_ship_mat.set_shader_parameter("trim_albedo_tex", _trim_albedo_tex)
		if _trim_normal_tex != null:
			_unified_ship_mat.set_shader_parameter("trim_normal_tex", _trim_normal_tex)
		if _trim_orm_tex != null:
			_unified_ship_mat.set_shader_parameter("trim_orm_tex", _trim_orm_tex)

	if _wedge_shader == null:
		_wedge_shader = Shader.new()
		_wedge_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float sim_time = 0.0;
varying float v_seed;

void vertex() {
	v_seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float bow_taper = smoothstep(1.0, 0.25, abs(p.x));
	float curve = mix(0.46, 0.72, bow_taper);
	float fil_d = abs(abs(p.y) - curve);
	float filament = smoothstep(0.16, 0.0, fil_d) * pow(bow_taper, 0.65);
	float inner_core = smoothstep(0.06, 0.0, fil_d) * bow_taper;
	float sheet = smoothstep(curve + 0.06, curve * 0.25, abs(p.y)) * smoothstep(1.0, 0.20, abs(p.x)) * 0.26;
	float wave = 0.76 + 0.24 * sin(p.x * 11.0 - sim_time * 4.2 + v_seed);
	float a = clamp((filament * 0.92 + sheet) * wave * COLOR.a, 0.0, 0.72);
	vec3 col = COLOR.rgb * (1.05 + 0.40 * wave);
	col = mix(col, vec3(0.92, 0.98, 1.0) * 1.45, inner_core * 0.68);
	ALBEDO = col;
	ALPHA = a;
}
"""
	if _wedge_mat == null:
		_wedge_mat = ShaderMaterial.new()
		_wedge_mat.shader = _wedge_shader

	if _plume_shader == null:
		_plume_shader = Shader.new()
		_plume_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float sim_time = 0.0;
varying vec2 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM.xy;
}

void fragment() {
	float along = clamp(UV.x, 0.0, 1.0);
	float cross_d = abs(UV.y * 2.0 - 1.0);
	float width_lim = mix(0.14, 0.88, pow(along, 0.60));
	float core = smoothstep(width_lim, 0.0, cross_d);
	float tail = pow(along, 1.20) * smoothstep(1.0, 0.975, along);
	float flick_amt = v_custom.x;
	float p_seed = v_custom.y;
	float wave = 0.90 + 0.10 * sin(along * 18.0 + sim_time * 16.0 + p_seed);
	float flick = 1.0;
	if (flick_amt > 0.01) {
		float h = fract(sin(floor(sim_time * 14.0 + p_seed * 7.0) * 78.233 + p_seed) * 43758.5453);
		flick = mix(1.0, 0.22 + 0.78 * step(0.32, h), flick_amt);
	}
	float a = core * tail * wave * flick * COLOR.a;
	vec3 hot_core = mix(COLOR.rgb, vec3(1.0, 0.98, 0.92), core * along * 0.72);
	ALBEDO = hot_core * (1.35 + 0.65 * along);
	ALPHA = clamp(a, 0.0, 0.94);
}
"""
	if _plume_mat == null:
		_plume_mat = ShaderMaterial.new()
		_plume_mat.shader = _plume_shader

	if _wreck_clip_shader == null:
		_wreck_clip_shader = Shader.new()
		_wreck_clip_shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform vec2 slice_min = vec2(-1.0, -1.0);
uniform vec2 slice_max = vec2(1.0, 1.0);
uniform vec4 cut_mask = vec4(0.0);
uniform float jag_amp = 0.030;
uniform float seam_heat = 1.0;
uniform float cool_t = 0.0;
uniform float sec_flash = 0.0;
uniform float dmg_seed = 0.0;
uniform float sim_time = 0.0;

varying vec3 v_model_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

void vertex() {
	v_model_pos = VERTEX;
}

void fragment() {
	float n_jag = vnoise(v_model_pos * 15.0 + vec3(dmg_seed * 1.7, dmg_seed * 3.1, dmg_seed * 2.3));
	float n_fine = vnoise(v_model_pos * 34.0 + vec3(2.9, dmg_seed * 1.3, 5.1));
	float jag = ((n_jag * 0.68 + n_fine * 0.32) - 0.5) * 2.0 * jag_amp;

	float d_x0 = v_model_pos.x - (slice_min.x + jag);
	float d_x1 = (slice_max.x + jag) - v_model_pos.x;
	float d_z0 = v_model_pos.z - (slice_min.y + jag * 0.65);
	float d_z1 = (slice_max.y + jag * 0.65) - v_model_pos.z;

	if ((cut_mask.x > 0.5 && d_x0 < 0.0) ||
		(cut_mask.y > 0.5 && d_x1 < 0.0) ||
		(cut_mask.z > 0.5 && d_z0 < 0.0) ||
		(cut_mask.w > 0.5 && d_z1 < 0.0)) {
		discard;
	}

	float edge_dist = 10.0;
	if (cut_mask.x > 0.5) { edge_dist = min(edge_dist, d_x0); }
	if (cut_mask.y > 0.5) { edge_dist = min(edge_dist, d_x1); }
	if (cut_mask.z > 0.5) { edge_dist = min(edge_dist, d_z0); }
	if (cut_mask.w > 0.5) { edge_dist = min(edge_dist, d_z1); }

	bool is_emit = (UV2.x < -0.01);
	vec3 alb = is_emit ? vec3(0.05) : (COLOR.rgb * clamp(COLOR.a, 0.45, 1.0));
	float base_met = is_emit ? 0.1 : clamp(UV2.x, 0.0, 1.0);
	float base_rgh = is_emit ? 0.45 : clamp(UV2.y, 0.15, 0.96);

	float sc_n = vnoise(v_model_pos * 11.5 + vec3(dmg_seed * 2.1, 1.3, dmg_seed * 4.3));
	float scorch = smoothstep(0.44, 0.68, sc_n);
	vec3 emit = is_emit ? (COLOR.rgb * (-UV2.x) * (1.0 - cool_t) * 0.55) : vec3(0.0);

	if (FRONT_FACING) {
		alb *= mix(0.84, 0.38, cool_t);
		alb = mix(alb, vec3(0.045, 0.036, 0.034), scorch * (0.48 + 0.34 * cool_t));
		METALLIC = base_met * (1.0 - 0.55 * scorch);
		ROUGHNESS = clamp(base_rgh + 0.22 * cool_t + 0.26 * scorch, 0.15, 0.96);
	} else {
		alb = vec3(0.065, 0.052, 0.048);
		METALLIC = 0.15;
		ROUGHNESS = 0.92;
		emit += vec3(0.90, 0.26, 0.04) * seam_heat * (0.24 + 0.48 * n_jag);
	}

	float rim_w = 0.036;
	float rim = 1.0 - smoothstep(0.0, rim_w, edge_dist);
	float inner_hot = 1.0 - smoothstep(0.0, rim_w * 0.38, edge_dist);
	float pulse = 0.78 + 0.22 * sin(sim_time * 5.2 + n_jag * 14.0 + dmg_seed);
	vec3 molten = mix(vec3(0.96, 0.24, 0.03), vec3(1.0, 0.85, 0.40), inner_hot) * (1.85 + 1.55 * inner_hot) * pulse;
	emit += molten * rim * clamp(seam_heat + sec_flash * 0.90, 0.0, 1.65);

	if (sec_flash > 0.02) {
		emit += vec3(1.0, 0.68, 0.24) * sec_flash * (0.45 + 0.65 * scorch);
	}

	ALBEDO = alb;
	EMISSION = emit;
}
"""
	if _wedge_quad == null:
		_wedge_quad = QuadMesh.new()
		_wedge_quad.size = Vector2(0.96, 0.32)
	if _plume_quad == null:
		_plume_quad = QuadMesh.new()
		_plume_quad.size = Vector2(0.36, 0.14)


func _setup_shared_vfx_mms() -> void:
	var wide_aabb := AABB(Vector3(-12000.0, -12000.0, -1000.0), Vector3(24000.0, 24000.0, 2000.0))

	_wedge_mm = MultiMesh.new()
	_wedge_mm.transform_format = MultiMesh.TRANSFORM_3D
	_wedge_mm.use_colors = true
	_wedge_mm.use_custom_data = true
	_wedge_mm.mesh = _wedge_quad
	_wedge_mm.instance_count = INITIAL_WEDGE_MM_CAP
	_wedge_mm.visible_instance_count = 0
	_wedge_buf.resize(INITIAL_WEDGE_MM_CAP * STRIDE_20)
	_wedge_mmi = MultiMeshInstance3D.new()
	_wedge_mmi.name = "WedgesMM3D"
	_wedge_mmi.multimesh = _wedge_mm
	_wedge_mmi.material_override = _wedge_mat
	_wedge_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wedge_mmi.custom_aabb = wide_aabb
	_wedge_mmi.visible = false
	_ships_root.add_child(_wedge_mmi)

	_plume_mm = MultiMesh.new()
	_plume_mm.transform_format = MultiMesh.TRANSFORM_3D
	_plume_mm.use_colors = true
	_plume_mm.use_custom_data = true
	_plume_mm.mesh = _plume_quad
	_plume_mm.instance_count = INITIAL_PLUME_MM_CAP
	_plume_mm.visible_instance_count = 0
	_plume_buf.resize(INITIAL_PLUME_MM_CAP * STRIDE_20)
	_plume_mmi = MultiMeshInstance3D.new()
	_plume_mmi.name = "PlumesMM3D"
	_plume_mmi.multimesh = _plume_mm
	_plume_mmi.material_override = _plume_mat
	_plume_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plume_mmi.custom_aabb = wide_aabb
	_plume_mmi.visible = false
	_ships_root.add_child(_plume_mmi)


func prewarm_models(model_paths: Array) -> void:
	for p_raw in model_paths:
		var mp: String = str(p_raw)
		if mp == "" or _mesh_cache.has(mp) or _pending_threaded_loads.has(mp):
			continue
		if ResourceLoader.exists(mp):
			var err: int = ResourceLoader.load_threaded_request(mp)
			if err == OK:
				_pending_threaded_loads[mp] = true


func _find_first_mesh_instance(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n as MeshInstance3D
	for ch in n.get_children():
		var found: MeshInstance3D = _find_first_mesh_instance(ch)
		if found != null:
			return found
	return null


func _load_mesh_entry(model_path: String) -> Dictionary:
	if _mesh_cache.has(model_path):
		return _mesh_cache[model_path] as Dictionary
	var proto: Node3D = null
	if ResourceLoader.exists(model_path):
		var res: Resource = null
		if _pending_threaded_loads.has(model_path):
			var tstatus: int = ResourceLoader.load_threaded_get_status(model_path)
			if tstatus == ResourceLoader.THREAD_LOAD_LOADED or tstatus == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				res = ResourceLoader.load_threaded_get(model_path)
			_pending_threaded_loads.erase(model_path)
		if res == null:
			res = ResourceLoader.load(model_path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				proto = inst as Node3D
			elif inst != null:
				inst.free()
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
				elif gen != null:
					gen.free()
	var entry: Dictionary = {}
	if proto != null:
		var mi: MeshInstance3D = _find_first_mesh_instance(proto)
		if mi != null and mi.mesh != null:
			var xf := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != proto:
				if cur is Node3D:
					xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			var raw_aabb: AABB = mi.mesh.get_aabb()
			var min_p := Vector3(INF, INF, INF)
			var max_p := Vector3(-INF, -INF, -INF)
			for ci in range(8):
				var pt: Vector3 = xf * raw_aabb.get_endpoint(ci)
				min_p = Vector3(minf(min_p.x, pt.x), minf(min_p.y, pt.y), minf(min_p.z, pt.z))
				max_p = Vector3(maxf(max_p.x, pt.x), maxf(max_p.y, pt.y), maxf(max_p.z, pt.z))
			var sz: Vector3 = Vector3(maxf(max_p.x - min_p.x, 0.08), maxf(max_p.y - min_p.y, 0.04), maxf(max_p.z - min_p.z, 0.06))
			var stern_x: float = min_p.x if (not is_inf(min_p.x) and min_p.x <= -0.1) else -0.50
			entry = {
				"mesh": mi.mesh,
				"local_xf": xf,
				"hull_aabb": AABB(min_p, sz),
				"stern_x": stern_x,
			}
		proto.free()
	_mesh_cache[model_path] = entry
	_force_vp_update = true
	return entry


func _get_or_create_ship_mm(model_path: String, mesh_res: Mesh) -> ShipMMBucket:
	if _ship_mms.has(model_path):
		return _ship_mms[model_path] as ShipMMBucket
	var b := ShipMMBucket.new()
	b.mm = MultiMesh.new()
	b.mm.transform_format = MultiMesh.TRANSFORM_3D
	b.mm.use_colors = false
	b.mm.use_custom_data = true
	b.mm.mesh = mesh_res
	b.mm.instance_count = MAX_SHIP_MM_CAP
	b.mm.visible_instance_count = 0
	b.buf.resize(MAX_SHIP_MM_CAP * STRIDE_16)
	b.mmi = MultiMeshInstance3D.new()
	b.mmi.name = "ShipMM_%d" % (model_path.hash() & 0x7FFFFFFF)
	b.mmi.multimesh = b.mm
	b.mmi.material_override = _unified_ship_mat
	b.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.mmi.custom_aabb = AABB(Vector3(-12000.0, -12000.0, -1000.0), Vector3(24000.0, 24000.0, 2000.0))
	b.mmi.visible = false
	_ships_root.add_child(b.mmi)
	_ship_mms[model_path] = b
	return b


func _acquire_wreck_instance(model_path: String) -> MeshInstance3D:
	var pool: Array = _wreck_pools.get(model_path, []) as Array
	var used: int = int(_wreck_used_counts.get(model_path, 0))
	if used < pool.size():
		_wreck_used_counts[model_path] = used + 1
		var existing: MeshInstance3D = pool[used] as MeshInstance3D
		existing.visible = true
		return existing
	if pool.size() >= MAX_WRECK_POOL_PER_MODEL:
		return null
	var entry: Dictionary = _load_mesh_entry(model_path)
	if entry.is_empty():
		return null
	_ensure_shared_vfx_resources()
	var mi := MeshInstance3D.new()
	mi.mesh = entry["mesh"] as Mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smat := ShaderMaterial.new()
	smat.shader = _wreck_clip_shader
	mi.material_override = smat
	mi.set_meta("hull_aabb", entry["hull_aabb"])
	mi.set_meta("wreck_mat", smat)
	_ships_root.add_child(mi)
	pool.append(mi)
	_wreck_pools[model_path] = pool
	_wreck_used_counts[model_path] = used + 1
	mi.visible = true
	return mi


func _sync_viewport_size(vp_size: Vector2) -> void:
	var w: int = maxi(1, int(round(vp_size.x)))
	var h: int = maxi(1, int(round(vp_size.y)))
	var target := Vector2i(w, h)
	if target != _last_vp_size:
		_last_vp_size = target
		var scale_f: float = 1.0
		if w > MAX_VP_W or h > MAX_VP_H:
			scale_f = minf(float(MAX_VP_W) / float(w), float(MAX_VP_H) / float(h))
		var vp_w: int = maxi(1, int(round(float(w) * scale_f)))
		var vp_h: int = maxi(1, int(round(float(h) * scale_f)))
		_sub_vp.size = Vector2i(vp_w, vp_h)
		_camera.size = float(h)
		_camera.position = Vector3(float(w) * 0.5, -float(h) * 0.5, 500.0)
		if _display_sprite != null:
			_display_sprite.scale = Vector2(float(w) / float(vp_w), float(h) / float(vp_h))
		_force_vp_update = true


func begin_frame(vp_size: Vector2, light_dir: Vector2, sim_time: float = 0.0, env_colors: Dictionary = {}, is_paused: bool = false) -> void:
	if _sub_vp == null:
		_setup_viewport()
	_sync_viewport_size(vp_size)
	_frame_total = 0
	_sim_time = sim_time
	_is_paused = is_paused
	_wedge_count = 0
	_plume_count = 0
	if _is_paused:
		_cur_sig_parts.clear()
	for k in _ship_mms.keys():
		(_ship_mms[k] as ShipMMBucket).count = 0
	for wk in _wreck_used_counts.keys():
		_wreck_used_counts[wk] = 0

	var sun_col: Color = env_colors.get("sun_color", Color(1.0, 0.96, 0.90)) as Color
	var neb_a: Color = env_colors.get("neb_col_a", Color(0.14, 0.24, 0.38)) as Color
	var neb_b: Color = env_colors.get("neb_col_b", Color(0.24, 0.32, 0.44)) as Color
	var ld: Vector2 = light_dir.normalized() if light_dir.length_squared() > 0.0001 else Vector2(0.75, -0.55).normalized()
	var env_changed: bool = (not sun_col.is_equal_approx(_last_env_sun)) or (not neb_a.is_equal_approx(_last_env_na)) or (not neb_b.is_equal_approx(_last_env_nb))
	if not ld.is_equal_approx(_last_light_dir) or env_changed:
		_last_light_dir = ld
		var key_from := Vector3(ld.x * 1.15, -ld.y * 1.15, 0.56).normalized()
		_key_light.look_at_from_position(key_from * 10.0, Vector3.ZERO, Vector3.UP)
		_key_light.light_color = sun_col.lerp(Color(1.0, 0.98, 0.94), 0.45)
		var fill_from := Vector3(-ld.x * 0.90, ld.y * 0.90, 0.30).normalized()
		_fill_light.look_at_from_position(fill_from * 10.0, Vector3.ZERO, Vector3.UP)
		_fill_light.light_color = neb_a.lightened(0.38)
		var rim_from := Vector3(-ld.x * 0.85, ld.y * 0.85, 0.16).normalized()
		_rim_light.look_at_from_position(rim_from * 10.0, Vector3.ZERO, Vector3.UP)
		_rim_light.light_color = neb_b.lerp(Color(0.84, 0.94, 1.0), 0.55)
	if env_changed:
		_last_env_sun = sun_col
		_last_env_na = neb_a
		_last_env_nb = neb_b
		if _sky_mat != null:
			var sky_sig: String = "%s|%s|%s" % [sun_col.to_html(false), neb_a.to_html(false), neb_b.to_html(false)]
			if sky_sig != _last_sky_sig:
				_last_sky_sig = sky_sig
				_sky_mat.sky_top_color = neb_a.darkened(0.45)
				_sky_mat.sky_horizon_color = neb_b.lerp(sun_col, 0.25).darkened(0.20)
				_sky_mat.ground_bottom_color = neb_a.darkened(0.78)
				_sky_mat.ground_horizon_color = neb_b.darkened(0.55)
				_force_vp_update = true

	if _unified_ship_mat != null:
		_unified_ship_mat.set_shader_parameter("sim_time", _sim_time)
		_unified_ship_mat.set_shader_parameter("hdr_emit_scale", 1.35 if _sub_vp.use_hdr_2d else 1.0)
		_unified_ship_mat.set_shader_parameter("reduce_flashes", 1.0 if GameSettingsType.reduce_flashes() else 0.0)
	if _wedge_mat != null:
		_wedge_mat.set_shader_parameter("sim_time", _sim_time)
	if _plume_mat != null:
		_plume_mat.set_shader_parameter("sim_time", _sim_time)

	if _is_paused:
		_cur_sig_parts.append("%dx%d|%.2f,%.2f|%.3f|%s" % [_last_vp_size.x, _last_vp_size.y, ld.x, ld.y, _sim_time, _last_sky_sig])


func add_ship(
	model_path: String,
	screen_pos: Vector2,
	facing: float,
	roll_deg: float,
	draw_length_px: float,
	hull_frac: float = 1.0,
	hit_flash: float = 0.0,
	vfx: Dictionary = {}
) -> bool:
	if model_path == "" or draw_length_px <= 1.0:
		return false
	var entry: Dictionary = _load_mesh_entry(model_path)
	if entry.is_empty():
		return false
	var bucket: ShipMMBucket = _get_or_create_ship_mm(model_path, entry["mesh"] as Mesh)
	var cnt: int = bucket.count
	if cnt >= bucket.mm.instance_count:
		var new_cap: int = maxi(bucket.mm.instance_count * 2, cnt + 32)
		bucket.mm.instance_count = new_cap
		bucket.buf.resize(new_cap * STRIDE_16)

	var yaw_b := Basis(Vector3.BACK, -facing)
	var roll_b := Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(roll_deg))
	var scaled_b: Basis = (yaw_b * roll_b).scaled(Vector3.ONE * draw_length_px)
	var ship_xf := Transform3D(scaled_b, Vector3(screen_pos.x, -screen_pos.y, 0.0))
	var local_xf: Transform3D = entry["local_xf"] as Transform3D
	var final_xf: Transform3D = ship_xf * local_xf

	var dmg_seed: float = float(vfx.get("dmg_seed", 0.0))
	var wedge_frac: float = float(vfx.get("wedge_frac", 0.0))
	var thrust_frac: float = float(vfx.get("thrust_frac", 0.0))
	var is_hostile: bool = bool(vfx.get("is_hostile", false))
	var coasting: bool = bool(vfx.get("coasting", false))
	var overthrust: bool = bool(vfx.get("overthrust", false))
	var impeller_damaged: bool = bool(vfx.get("impeller_damaged", false))
	var is_station: bool = bool(vfx.get("is_station", false))
	var stealth_dim: float = 1.0 if (not is_station and bool(vfx.get("is_dark", false))) else 0.0

	var sb: int = cnt * STRIDE_16
	var sbas: Basis = final_xf.basis
	var sorg: Vector3 = final_xf.origin
	bucket.buf[sb] = sbas.x.x
	bucket.buf[sb + 1] = sbas.y.x
	bucket.buf[sb + 2] = sbas.z.x
	bucket.buf[sb + 3] = sorg.x
	bucket.buf[sb + 4] = sbas.x.y
	bucket.buf[sb + 5] = sbas.y.y
	bucket.buf[sb + 6] = sbas.z.y
	bucket.buf[sb + 7] = sorg.y
	bucket.buf[sb + 8] = sbas.x.z
	bucket.buf[sb + 9] = sbas.y.z
	bucket.buf[sb + 10] = sbas.z.z
	bucket.buf[sb + 11] = sorg.z
	bucket.buf[sb + 12] = clampf(hull_frac, 0.0, 1.0)
	bucket.buf[sb + 13] = clampf(hit_flash, 0.0, 1.0)
	bucket.buf[sb + 14] = stealth_dim
	bucket.buf[sb + 15] = dmg_seed
	bucket.count = cnt + 1

	# 1. Shared 3D impeller wedge shimmer quads (2 quads per ship -> 1 draw call total)
	if (not is_station) and (wedge_frac > 0.04) and (stealth_dim <= 0.01) and _wedge_mm != null:
		var base_a: float = clampf(0.16 + wedge_frac * 0.20, 0.14, 0.42)
		if coasting:
			base_a *= 0.78
		elif overthrust:
			base_a = minf(0.48, base_a * 1.18)
		var w_col: Color = Color(1.0, 0.42, 0.24, base_a) if is_hostile else Color(0.32, 0.84, 1.0, base_a)
		if overthrust:
			w_col = w_col.lerp(Color(1.0, 0.78, 0.42, base_a), 0.35)
		if _wedge_count + 1 >= _wedge_mm.instance_count:
			var wn_cap: int = maxi(_wedge_mm.instance_count * 2, _wedge_count + 64)
			_wedge_mm.instance_count = wn_cap
			_wedge_buf.resize(wn_cap * STRIDE_20)
		var wt_xf: Transform3D = ship_xf * _wedge_top_local
		var wb_w: int = _wedge_count * STRIDE_20
		var wt_b: Basis = wt_xf.basis
		var wt_o: Vector3 = wt_xf.origin
		_wedge_buf[wb_w] = wt_b.x.x
		_wedge_buf[wb_w + 1] = wt_b.y.x
		_wedge_buf[wb_w + 2] = wt_b.z.x
		_wedge_buf[wb_w + 3] = wt_o.x
		_wedge_buf[wb_w + 4] = wt_b.x.y
		_wedge_buf[wb_w + 5] = wt_b.y.y
		_wedge_buf[wb_w + 6] = wt_b.z.y
		_wedge_buf[wb_w + 7] = wt_o.y
		_wedge_buf[wb_w + 8] = wt_b.x.z
		_wedge_buf[wb_w + 9] = wt_b.y.z
		_wedge_buf[wb_w + 10] = wt_b.z.z
		_wedge_buf[wb_w + 11] = wt_o.z
		_wedge_buf[wb_w + 12] = w_col.r
		_wedge_buf[wb_w + 13] = w_col.g
		_wedge_buf[wb_w + 14] = w_col.b
		_wedge_buf[wb_w + 15] = w_col.a
		_wedge_buf[wb_w + 16] = dmg_seed
		_wedge_buf[wb_w + 17] = 0.0
		_wedge_buf[wb_w + 18] = 0.0
		_wedge_buf[wb_w + 19] = 0.0
		var wx_xf: Transform3D = ship_xf * _wedge_bot_local
		var wb2: int = (_wedge_count + 1) * STRIDE_20
		var wx_b: Basis = wx_xf.basis
		var wx_o: Vector3 = wx_xf.origin
		_wedge_buf[wb2] = wx_b.x.x
		_wedge_buf[wb2 + 1] = wx_b.y.x
		_wedge_buf[wb2 + 2] = wx_b.z.x
		_wedge_buf[wb2 + 3] = wx_o.x
		_wedge_buf[wb2 + 4] = wx_b.x.y
		_wedge_buf[wb2 + 5] = wx_b.y.y
		_wedge_buf[wb2 + 6] = wx_b.z.y
		_wedge_buf[wb2 + 7] = wx_o.y
		_wedge_buf[wb2 + 8] = wx_b.x.z
		_wedge_buf[wb2 + 9] = wx_b.y.z
		_wedge_buf[wb2 + 10] = wx_b.z.z
		_wedge_buf[wb2 + 11] = wx_o.z
		_wedge_buf[wb2 + 12] = w_col.r
		_wedge_buf[wb2 + 13] = w_col.g
		_wedge_buf[wb2 + 14] = w_col.b
		_wedge_buf[wb2 + 15] = w_col.a
		_wedge_buf[wb2 + 16] = dmg_seed
		_wedge_buf[wb2 + 17] = 0.0
		_wedge_buf[wb2 + 18] = 0.0
		_wedge_buf[wb2 + 19] = 0.0
		_wedge_count += 2

	# 2. Shared 3D stern thruster plumes (2 crossed quads per ship -> 1 draw call total)
	var eff_thrust: float = maxf(thrust_frac, 1.0) if overthrust else thrust_frac
	if (not is_station) and (not coasting) and (stealth_dim <= 0.01) and (eff_thrust > 0.04) and _plume_mm != null:
		var stern_x: float = float(entry["stern_x"])
		var len_scale: float = clampf(0.45 + eff_thrust * 0.85 + (0.42 if overthrust else 0.0), 0.40, 1.95)
		var wid_scale: float = clampf(0.75 + eff_thrust * 0.35 + (0.22 if overthrust else 0.0), 0.70, 1.45)
		var p_alpha: float = clampf(0.42 + eff_thrust * 0.44, 0.38, 0.90)
		var p_col: Color = Color(1.0, 0.56, 0.28, p_alpha) if is_hostile else Color(0.42, 0.88, 1.0, p_alpha)
		if overthrust:
			p_col = Color(1.0, 0.80, 0.36, minf(0.96, p_alpha * 1.18))
		var flick: float = clampf(0.45 + (0.35 - minf(hull_frac, 0.35)) * 1.5, 0.45, 1.0) if (impeller_damaged or hull_frac < 0.35) else 0.0
		var half_px: float = _plume_quad.size.x * 0.5
		var p_root_local := Transform3D(Basis.IDENTITY.scaled(Vector3(len_scale, wid_scale, wid_scale)), Vector3(stern_x, 0.0, 0.0))
		var p_base_xf: Transform3D = ship_xf * p_root_local
		var p_h_xf: Transform3D = p_base_xf * Transform3D(_plume_h_basis, Vector3(-half_px, 0.0, 0.0))
		var p_v_xf: Transform3D = p_base_xf * Transform3D(_plume_v_basis, Vector3(-half_px, 0.0, 0.0))
		if _plume_count + 1 >= _plume_mm.instance_count:
			var pn_cap: int = maxi(_plume_mm.instance_count * 2, _plume_count + 64)
			_plume_mm.instance_count = pn_cap
			_plume_buf.resize(pn_cap * STRIDE_20)
		var pb1: int = _plume_count * STRIDE_20
		var ph_b: Basis = p_h_xf.basis
		var ph_o: Vector3 = p_h_xf.origin
		_plume_buf[pb1] = ph_b.x.x
		_plume_buf[pb1 + 1] = ph_b.y.x
		_plume_buf[pb1 + 2] = ph_b.z.x
		_plume_buf[pb1 + 3] = ph_o.x
		_plume_buf[pb1 + 4] = ph_b.x.y
		_plume_buf[pb1 + 5] = ph_b.y.y
		_plume_buf[pb1 + 6] = ph_b.z.y
		_plume_buf[pb1 + 7] = ph_o.y
		_plume_buf[pb1 + 8] = ph_b.x.z
		_plume_buf[pb1 + 9] = ph_b.y.z
		_plume_buf[pb1 + 10] = ph_b.z.z
		_plume_buf[pb1 + 11] = ph_o.z
		_plume_buf[pb1 + 12] = p_col.r
		_plume_buf[pb1 + 13] = p_col.g
		_plume_buf[pb1 + 14] = p_col.b
		_plume_buf[pb1 + 15] = p_col.a
		_plume_buf[pb1 + 16] = flick
		_plume_buf[pb1 + 17] = dmg_seed
		_plume_buf[pb1 + 18] = 0.0
		_plume_buf[pb1 + 19] = 0.0
		var pb2: int = (_plume_count + 1) * STRIDE_20
		var pv_b: Basis = p_v_xf.basis
		var pv_o: Vector3 = p_v_xf.origin
		_plume_buf[pb2] = pv_b.x.x
		_plume_buf[pb2 + 1] = pv_b.y.x
		_plume_buf[pb2 + 2] = pv_b.z.x
		_plume_buf[pb2 + 3] = pv_o.x
		_plume_buf[pb2 + 4] = pv_b.x.y
		_plume_buf[pb2 + 5] = pv_b.y.y
		_plume_buf[pb2 + 6] = pv_b.z.y
		_plume_buf[pb2 + 7] = pv_o.y
		_plume_buf[pb2 + 8] = pv_b.x.z
		_plume_buf[pb2 + 9] = pv_b.y.z
		_plume_buf[pb2 + 10] = pv_b.z.z
		_plume_buf[pb2 + 11] = pv_o.z
		_plume_buf[pb2 + 12] = p_col.r
		_plume_buf[pb2 + 13] = p_col.g
		_plume_buf[pb2 + 14] = p_col.b
		_plume_buf[pb2 + 15] = p_col.a
		_plume_buf[pb2 + 16] = flick
		_plume_buf[pb2 + 17] = dmg_seed
		_plume_buf[pb2 + 18] = 0.0
		_plume_buf[pb2 + 19] = 0.0
		_plume_count += 2

	if _is_paused:
		_cur_sig_parts.append("S:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [
			model_path.hash(),
			roundi(screen_pos.x * 4.0),
			roundi(screen_pos.y * 4.0),
			roundi(facing * 100.0),
			roundi(roll_deg * 20.0),
			roundi(draw_length_px * 4.0),
			roundi(hull_frac * 50.0),
			roundi(hit_flash * 40.0),
			roundi(wedge_frac * 20.0),
			roundi(thrust_frac * 20.0),
			(1 if is_hostile else 0) | (2 if coasting else 0) | (4 if overthrust else 0) | (8 if impeller_damaged else 0) | (16 if stealth_dim > 0.5 else 0) | (32 if is_station else 0),
			roundi(dmg_seed * 10.0),
		])
	_frame_total += 1
	return true


func add_escape_pod(
	model_path: String,
	screen_pos: Vector2,
	yaw: float,
	roll_deg: float,
	pitch_deg: float,
	draw_length_px: float
) -> bool:
	if model_path == "" or draw_length_px <= 1.0:
		return false
	var entry: Dictionary = _load_mesh_entry(model_path)
	if entry.is_empty():
		return false
	var bucket: ShipMMBucket = _get_or_create_ship_mm(model_path, entry["mesh"] as Mesh)
	var cnt: int = bucket.count
	if cnt >= bucket.mm.instance_count:
		var new_cap: int = maxi(bucket.mm.instance_count * 2, cnt + 32)
		bucket.mm.instance_count = new_cap
		bucket.buf.resize(new_cap * STRIDE_16)
	var yaw_b := Basis(Vector3.BACK, -yaw)
	var pitch_b := Basis(Vector3.UP, deg_to_rad(pitch_deg))
	var roll_b := Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(roll_deg))
	var pod_xf := Transform3D((yaw_b * pitch_b * roll_b).scaled(Vector3.ONE * draw_length_px), Vector3(screen_pos.x, -screen_pos.y, 6.0))
	var final_pod: Transform3D = pod_xf * (entry["local_xf"] as Transform3D)
	var pb: int = cnt * STRIDE_16
	var pbas: Basis = final_pod.basis
	var porg: Vector3 = final_pod.origin
	bucket.buf[pb] = pbas.x.x
	bucket.buf[pb + 1] = pbas.y.x
	bucket.buf[pb + 2] = pbas.z.x
	bucket.buf[pb + 3] = porg.x
	bucket.buf[pb + 4] = pbas.x.y
	bucket.buf[pb + 5] = pbas.y.y
	bucket.buf[pb + 6] = pbas.z.y
	bucket.buf[pb + 7] = porg.y
	bucket.buf[pb + 8] = pbas.x.z
	bucket.buf[pb + 9] = pbas.y.z
	bucket.buf[pb + 10] = pbas.z.z
	bucket.buf[pb + 11] = porg.z
	bucket.buf[pb + 12] = 1.0
	bucket.buf[pb + 13] = 0.0
	bucket.buf[pb + 14] = 0.0
	bucket.buf[pb + 15] = 0.0
	bucket.count = cnt + 1
	if _is_paused:
		_cur_sig_parts.append("P:%d:%d:%d:%d:%d:%d:%d" % [
			model_path.hash(),
			roundi(screen_pos.x * 4.0),
			roundi(screen_pos.y * 4.0),
			roundi(yaw * 100.0),
			roundi(roll_deg * 10.0),
			roundi(pitch_deg * 10.0),
			roundi(draw_length_px * 4.0),
		])
	_frame_total += 1
	return true


func add_wreck_chunk(
	model_path: String,
	screen_pos: Vector2,
	facing: float,
	roll_deg: float,
	pitch_deg: float,
	draw_length_px: float,
	slice_bounds: Vector4,
	cut_mask: Vector4,
	seam_heat: float,
	cool_t: float,
	sec_flash: float,
	dmg_seed: float,
	z_depth: float = 0.0
) -> bool:
	if model_path == "" or draw_length_px <= 1.0:
		return false
	var mi: MeshInstance3D = _acquire_wreck_instance(model_path)
	if mi == null:
		return false
	var aabb: AABB = mi.get_meta("hull_aabb", AABB(Vector3(-0.5, -0.12, -0.16), Vector3(1.0, 0.24, 0.32))) as AABB
	var x0: float = lerpf(aabb.position.x, aabb.end.x, clampf((slice_bounds.x + 1.0) * 0.5, 0.0, 1.0))
	var x1: float = lerpf(aabb.position.x, aabb.end.x, clampf((slice_bounds.y + 1.0) * 0.5, 0.0, 1.0))
	var z0: float = lerpf(aabb.position.z, aabb.end.z, clampf((slice_bounds.z + 1.0) * 0.5, 0.0, 1.0))
	var z1: float = lerpf(aabb.position.z, aabb.end.z, clampf((slice_bounds.w + 1.0) * 0.5, 0.0, 1.0))
	var s_min := Vector2(minf(x0, x1), minf(z0, z1))
	var s_max := Vector2(maxf(x0, x1), maxf(z0, z1))
	var c_obj := Vector3((s_min.x + s_max.x) * 0.5, aabb.position.y + aabb.size.y * 0.5, (s_min.y + s_max.y) * 0.5)
	var yaw_b := Basis(Vector3.BACK, -facing)
	var pitch_b := Basis(Vector3.UP, deg_to_rad(pitch_deg))
	var roll_b := Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(roll_deg))
	var scaled_b: Basis = (yaw_b * pitch_b * roll_b).scaled(Vector3.ONE * draw_length_px)
	mi.position = Vector3(screen_pos.x, -screen_pos.y, z_depth) - (scaled_b * c_obj)
	mi.basis = scaled_b
	var jag_amp: float = clampf(aabb.size.x * 0.036, 0.018, 0.048)
	var smat: ShaderMaterial = mi.get_meta("wreck_mat", null) as ShaderMaterial
	if smat != null:
		smat.set_shader_parameter("slice_min", s_min)
		smat.set_shader_parameter("slice_max", s_max)
		smat.set_shader_parameter("cut_mask", cut_mask)
		smat.set_shader_parameter("jag_amp", jag_amp)
		smat.set_shader_parameter("seam_heat", clampf(seam_heat, 0.0, 1.0))
		smat.set_shader_parameter("cool_t", clampf(cool_t, 0.0, 1.0))
		smat.set_shader_parameter("sec_flash", clampf(sec_flash, 0.0, 1.0))
		smat.set_shader_parameter("dmg_seed", dmg_seed)
		smat.set_shader_parameter("sim_time", _sim_time)
	if _is_paused:
		_cur_sig_parts.append("W:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [
			model_path.hash(),
			roundi(screen_pos.x * 4.0),
			roundi(screen_pos.y * 4.0),
			roundi(facing * 100.0),
			roundi(roll_deg * 10.0),
			roundi(pitch_deg * 10.0),
			roundi(draw_length_px * 4.0),
			roundi(seam_heat * 20.0),
			roundi(sec_flash * 20.0),
		])
	_frame_total += 1
	return true


func commit_frame() -> void:
	for k in _ship_mms.keys():
		var bucket: ShipMMBucket = _ship_mms[k] as ShipMMBucket
		if bucket.count > 0:
			RenderingServer.multimesh_set_buffer(bucket.mm.get_rid(), bucket.buf)
			bucket.mm.visible_instance_count = bucket.count
			bucket.mmi.visible = true
		else:
			bucket.mm.visible_instance_count = 0
			bucket.mmi.visible = false

	if _wedge_mm != null and _wedge_mmi != null:
		if _wedge_count > 0:
			RenderingServer.multimesh_set_buffer(_wedge_mm.get_rid(), _wedge_buf)
			_wedge_mm.visible_instance_count = _wedge_count
			_wedge_mmi.visible = true
		else:
			_wedge_mm.visible_instance_count = 0
			_wedge_mmi.visible = false

	if _plume_mm != null and _plume_mmi != null:
		if _plume_count > 0:
			RenderingServer.multimesh_set_buffer(_plume_mm.get_rid(), _plume_buf)
			_plume_mm.visible_instance_count = _plume_count
			_plume_mmi.visible = true
		else:
			_plume_mm.visible_instance_count = 0
			_plume_mmi.visible = false

	for wk in _wreck_pools.keys():
		var wpool: Array = _wreck_pools[wk] as Array
		var wused: int = int(_wreck_used_counts.get(wk, 0))
		for wi in range(wused, wpool.size()):
			(wpool[wi] as MeshInstance3D).visible = false

	var has_ships: bool = _frame_total > 0 and visible
	_display_sprite.visible = has_ships
	if has_ships:
		if not _is_paused:
			_last_committed_sig = ""
			_force_vp_update = false
			_sub_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			var cur_sig: String = ";".join(_cur_sig_parts)
			if _force_vp_update or cur_sig != _last_committed_sig:
				_last_committed_sig = cur_sig
				_force_vp_update = false
				_sub_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			else:
				_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_last_committed_sig = ""
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func clear_all() -> void:
	_frame_total = 0
	_wedge_count = 0
	_plume_count = 0
	_cur_sig_parts.clear()
	_last_committed_sig = ""
	_force_vp_update = true
	for k in _ship_mms.keys():
		var bucket: ShipMMBucket = _ship_mms[k] as ShipMMBucket
		bucket.count = 0
		bucket.mm.visible_instance_count = 0
		bucket.mmi.visible = false
	if _wedge_mm != null:
		_wedge_mm.visible_instance_count = 0
	if _wedge_mmi != null:
		_wedge_mmi.visible = false
	if _plume_mm != null:
		_plume_mm.visible_instance_count = 0
	if _plume_mmi != null:
		_plume_mmi.visible = false
	for wk in _wreck_pools.keys():
		var wpool: Array = _wreck_pools[wk] as Array
		for witem in wpool:
			(witem as MeshInstance3D).visible = false
		_wreck_used_counts[wk] = 0
	if _display_sprite != null:
		_display_sprite.visible = false
	if _sub_vp != null:
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func trim_unused_pools(warm_floor: int = 4) -> void:
	clear_all()
	for k in _ship_mms.keys():
		var bucket: ShipMMBucket = _ship_mms[k] as ShipMMBucket
		if is_instance_valid(bucket.mmi):
			if bucket.mmi.get_parent() != null:
				bucket.mmi.get_parent().remove_child(bucket.mmi)
			bucket.mmi.free()
	_ship_mms.clear()
	if warm_floor <= 0:
		_mesh_cache.clear()
	for wk in _wreck_pools.keys():
		var wpool: Array = _wreck_pools[wk] as Array
		while not wpool.is_empty():
			var wn: Variant = wpool.pop_back()
			if wn is Node and is_instance_valid(wn):
				var wnd: Node = wn as Node
				if wnd.get_parent() != null:
					wnd.get_parent().remove_child(wnd)
				wnd.free()
	_wreck_pools.clear()
	_wreck_used_counts.clear()


func get_viewport_texture() -> ViewportTexture:
	return _sub_vp.get_texture() if _sub_vp != null else null
