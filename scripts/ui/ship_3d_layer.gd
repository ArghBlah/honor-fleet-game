# Build 354 / Build 361: Real-Time 3D Warship SubViewport Layer.
# Renders sculpted .glb warships in a synced transparent orthographic SubViewport with 4x MSAA,
# dynamic starlight synced to BattlespaceBackdrop, silky continuous floating-point roll,
# 3D object-space battle damage (scorch, molten breaches, crippled electrical arcing),
# 3D roll-synced impeller wedge shimmer bands, and 3D stern thruster plumes with crippled flicker.
class_name Ship3DLayer
extends Node2D

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const MAX_POOL_PER_MODEL := 128
const MAX_WRECK_POOL_PER_MODEL := 48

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
var _ships_root: Node3D = null

var _proto_cache: Dictionary = {}         # model_path -> Node3D prototype (unparented)
var _pending_threaded_loads: Dictionary = {}  # model_path -> true (drain on exit to avoid leaks)
var _pools: Dictionary = {}               # model_path -> Array[Node3D]
var _used_counts: Dictionary = {}         # model_path -> int active this frame
var _wreck_pools: Dictionary = {}         # model_path -> Array[Node3D] (Build 383: sliced 3D hull chunks)
var _wreck_used_counts: Dictionary = {}   # model_path -> int active wreck chunks this frame
var _frame_total: int = 0
var _sim_time: float = 0.0
var _last_vp_size := Vector2i.ZERO
var _cur_sig_parts: PackedStringArray = PackedStringArray()
var _last_committed_sig: String = ""
var _force_vp_update: bool = true

const TRIM_ALBEDO_PATH := "res://assets/ship_models/shared/naval_trim_albedo.png"
const TRIM_NORMAL_PATH := "res://assets/ship_models/shared/naval_trim_normal.png"
const TRIM_ORM_PATH := "res://assets/ship_models/shared/naval_trim_orm.png"

# Shared procedural 3D VFX & surface trim resources (allocated once, zero per-frame allocations)
var _damage_shader: Shader = null
var _wedge_shader: Shader = null
var _plume_shader: Shader = null
var _wreck_clip_shader: Shader = null
var _wedge_quad: QuadMesh = null
var _plume_quad: QuadMesh = null
var _trim_albedo_tex: Texture2D = null
var _trim_normal_tex: Texture2D = null
var _trim_orm_tex: Texture2D = null
var _trim_loaded: bool = false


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
	for k in _proto_cache.keys():
		var p: Variant = _proto_cache[k]
		if p is Node and is_instance_valid(p) and (p as Node).get_parent() == null:
			(p as Node).free()
	_proto_cache.clear()
	_pools.clear()
	_used_counts.clear()
	_wreck_pools.clear()
	_wreck_used_counts.clear()
	_damage_shader = null
	_wedge_shader = null
	_plume_shader = null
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
	_sub_vp.handle_input_locally = false
	_sub_vp.gui_disable_input = true
	_sub_vp.size = Vector2i(1280, 720)
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sub_vp)

	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	# Procedural Space IBL so metallic armor & titanium catch live nebula/starlight reflections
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
	# Keep internal SubViewport linear so emissives > 1.12 survive into the main HDR bloom pass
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

	# Rebalanced 3-point shadowed starlight rig: raking key + cool space fill + grazing rim
	_key_light = DirectionalLight3D.new()
	_key_light.name = "KeyStarLight"
	_key_light.light_color = Color(1.0, 0.97, 0.91)
	_key_light.light_energy = 1.48
	_key_light.shadow_enabled = true
	_key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key_light.directional_shadow_max_distance = 900.0
	_key_light.shadow_bias = 0.04
	_key_light.shadow_normal_bias = 1.2
	_key_light.shadow_blur = 0.6
	_key_light.shadow_opacity = 0.78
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


func _ensure_shared_vfx_resources() -> void:
	if _damage_shader == null:
		_damage_shader = Shader.new()
		_damage_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

uniform float hull_frac : hint_range(0.0, 1.0) = 1.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float stealth_dim : hint_range(0.0, 1.0) = 0.0;
uniform float sim_time = 0.0;
uniform float dmg_seed = 0.0;

varying vec3 v_obj_pos;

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
	v_obj_pos = VERTEX;
}

void fragment() {
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// Subtle cool-dark dimming when running dark / stealth
	if (stealth_dim > 0.01) {
		col = vec3(0.03, 0.06, 0.11);
		alpha = stealth_dim * 0.42;
	}

	// Object-space procedural battle damage: carbon scorch -> molten hull breaches -> crippled electrical arcing
	float dmg = clamp((0.86 - hull_frac) / 0.86, 0.0, 1.0);
	if (dmg > 0.01) {
		vec3 p = v_obj_pos * 10.5 + vec3(dmg_seed * 3.7, dmg_seed * 1.9, dmg_seed * 5.3);
		float n1 = vnoise(p);
		float n2 = vnoise(p * 2.35 + vec3(4.1, 1.7, 2.9));
		float blotch = n1 * 0.65 + n2 * 0.35;

		// Carbonized scorch patches (calibrated for 2-octave value noise distribution)
		float scorch_thresh = mix(0.66, 0.38, dmg);
		float scorch = smoothstep(scorch_thresh, scorch_thresh + 0.11, blotch);
		if (scorch > 0.01) {
			vec3 scorch_col = vec3(0.045, 0.035, 0.032);
			float sa = scorch * (0.36 + 0.56 * dmg);
			col = mix(col, scorch_col, clamp(sa, 0.0, 1.0));
			alpha = max(alpha, sa);
		}

		// Smoldering molten breach cores (hull < 62%)
		float breach_lvl = clamp((0.62 - hull_frac) / 0.62, 0.0, 1.0);
		if (breach_lvl > 0.01) {
			float b_thresh = mix(0.69, 0.54, breach_lvl);
			float breach = smoothstep(b_thresh, b_thresh + 0.08, blotch);
			float pulse = 0.74 + 0.26 * sin(sim_time * 4.5 + n1 * 18.0 + dmg_seed);
			if (breach > 0.01) {
				vec3 ember = mix(vec3(0.95, 0.26, 0.04), vec3(1.0, 0.76, 0.24), breach) * pulse * 1.75;
				float ba = breach * (0.55 + 0.40 * breach_lvl);
				col = mix(col, ember, clamp(ba, 0.0, 1.0));
				alpha = max(alpha, ba);
			}
		}

		// Intermittent cyan-white electrical arcing on critically crippled hulls (hull < 35%)
		float crit_lvl = clamp((0.35 - hull_frac) / 0.35, 0.0, 1.0);
		if (crit_lvl > 0.01) {
			float t_step = floor(sim_time * 9.0 + dmg_seed * 4.0);
			float arc_n = vnoise(v_obj_pos * 19.0 + vec3(t_step * 2.3, t_step * 1.1, dmg_seed));
			float burst_gate = step(0.65, fract(sin(t_step * 12.9898 + dmg_seed) * 43758.5453));
			float spark = smoothstep(0.74, 0.85, arc_n) * burst_gate * crit_lvl;
			if (spark > 0.01) {
				col = mix(col, vec3(0.70, 0.93, 1.0) * 2.1, clamp(spark, 0.0, 1.0));
				alpha = max(alpha, spark * 0.92);
			}
		}
	}

	// Crisp impact hit flash bloom
	if (hit_flash > 0.02) {
		float hf = clamp(hit_flash * 0.82, 0.0, 0.85);
		col = mix(col, vec3(1.0, 0.88, 0.64) * 1.5, hf);
		alpha = max(alpha, hf);
	}

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.95);
}
"""
	if _wedge_shader == null:
		_wedge_shader = Shader.new()
		_wedge_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 wedge_color : source_color = vec4(0.32, 0.82, 1.0, 0.32);
uniform float sim_time = 0.0;
uniform float shimmer_seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float bow_taper = smoothstep(1.0, 0.25, abs(p.x));
	float curve = mix(0.46, 0.72, bow_taper);
	// Dual curved gravitic filaments bracketing the hull flanks
	float fil_d = abs(abs(p.y) - curve);
	float filament = smoothstep(0.16, 0.0, fil_d) * pow(bow_taper, 0.65);
	float inner_core = smoothstep(0.06, 0.0, fil_d) * bow_taper;
	// Delicate translucent gravitational distortion sheet between the filaments
	float sheet = smoothstep(curve + 0.06, curve * 0.25, abs(p.y)) * smoothstep(1.0, 0.20, abs(p.x)) * 0.26;
	float wave = 0.76 + 0.24 * sin(p.x * 11.0 - sim_time * 4.2 + shimmer_seed);
	float a = clamp((filament * 0.92 + sheet) * wave * wedge_color.a, 0.0, 0.72);
	vec3 col = wedge_color.rgb * (1.05 + 0.40 * wave);
	col = mix(col, vec3(0.92, 0.98, 1.0) * 1.45, inner_core * 0.68);
	ALBEDO = col;
	ALPHA = a;
}
"""
	if _plume_shader == null:
		_plume_shader = Shader.new()
		_plume_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 plume_color : source_color = vec4(0.45, 0.88, 1.0, 0.70);
uniform float sim_time = 0.0;
uniform float flicker_amt = 0.0;
uniform float plume_seed = 0.0;

void fragment() {
	// UV.x = 1.0 flush at stern engine bells, 0.0 at aft plume tip
	float along = clamp(UV.x, 0.0, 1.0);
	float cross_d = abs(UV.y * 2.0 - 1.0);
	float width_lim = mix(0.14, 0.88, pow(along, 0.60));
	float core = smoothstep(width_lim, 0.0, cross_d);
	float tail = pow(along, 1.20) * smoothstep(1.0, 0.975, along);
	float wave = 0.90 + 0.10 * sin(along * 18.0 + sim_time * 16.0 + plume_seed);
	float flick = 1.0;
	if (flicker_amt > 0.01) {
		float h = fract(sin(floor(sim_time * 14.0 + plume_seed * 7.0) * 78.233 + plume_seed) * 43758.5453);
		flick = mix(1.0, 0.22 + 0.78 * step(0.32, h), flicker_amt);
	}
	float a = core * tail * wave * flick * plume_color.a;
	vec3 hot_core = mix(plume_color.rgb, vec3(1.0, 0.98, 0.92), core * along * 0.72);
	ALBEDO = hot_core * (1.35 + 0.65 * along);
	ALPHA = clamp(a, 0.0, 0.94);
}
"""
	if _wreck_clip_shader == null:
		_wreck_clip_shader = Shader.new()
		_wreck_clip_shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform mat4 mesh_to_root = mat4(1.0);
uniform vec4 base_albedo : source_color = vec4(0.62, 0.66, 0.72, 1.0);
uniform bool use_albedo_tex = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float base_metallic = 0.55;
uniform float base_roughness = 0.48;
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
	v_model_pos = (mesh_to_root * vec4(VERTEX, 1.0)).xyz;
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

	vec3 alb = base_albedo.rgb;
	if (use_albedo_tex) {
		alb *= texture(albedo_tex, UV).rgb;
	}

	float sc_n = vnoise(v_model_pos * 11.5 + vec3(dmg_seed * 2.1, 1.3, dmg_seed * 4.3));
	float scorch = smoothstep(0.44, 0.68, sc_n);
	vec3 emit = vec3(0.0);

	if (FRONT_FACING) {
		alb *= mix(0.84, 0.38, cool_t);
		alb = mix(alb, vec3(0.045, 0.036, 0.034), scorch * (0.48 + 0.34 * cool_t));
		METALLIC = base_metallic * (1.0 - 0.55 * scorch);
		ROUGHNESS = clamp(base_roughness + 0.22 * cool_t + 0.26 * scorch, 0.15, 0.96);
	} else {
		// Charred, smoldering interior hull bulkheads exposed along the fracture
		alb = vec3(0.065, 0.052, 0.048);
		METALLIC = 0.15;
		ROUGHNESS = 0.92;
		emit += vec3(0.90, 0.26, 0.04) * seam_heat * (0.24 + 0.48 * n_jag);
	}

	// Incandescent molten-orange fracture seam rim along torn armor edges
	float rim_w = 0.036;
	float rim = 1.0 - smoothstep(0.0, rim_w, edge_dist);
	float inner_hot = 1.0 - smoothstep(0.0, rim_w * 0.38, edge_dist);
	float pulse = 0.78 + 0.22 * sin(sim_time * 5.2 + n_jag * 14.0 + dmg_seed);
	vec3 molten = mix(vec3(0.96, 0.24, 0.03), vec3(1.0, 0.85, 0.40), inner_hot) * (1.85 + 1.55 * inner_hot) * pulse;
	emit += molten * rim * clamp(seam_heat + sec_flash * 0.90, 0.0, 1.65);

	// Secondary magazine cook-off flash lighting up the broken chunk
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


func prewarm_models(model_paths: Array) -> void:
	for p_raw in model_paths:
		var mp: String = str(p_raw)
		if mp == "" or _proto_cache.has(mp) or _pending_threaded_loads.has(mp):
			continue
		if ResourceLoader.exists(mp):
			var err: int = ResourceLoader.load_threaded_request(mp)
			if err == OK:
				_pending_threaded_loads[mp] = true


func _load_prototype(model_path: String) -> Node3D:
	if _proto_cache.has(model_path):
		return _proto_cache[model_path] as Node3D
	var proto: Node3D = null
	# 1. Fast path: Godot-imported PackedScene (prefer pre-warmed threaded load if ready)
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
				elif gen != null:
					gen.free()
	if proto != null:
		var is_station: bool = (model_path.find("/stations/") >= 0)
		var is_escape_pod: bool = (model_path.find("escape_pod.glb") >= 0)
		if not is_escape_pod:
			_apply_shared_naval_trim(proto, is_station)
		elif is_station:
			_calibrate_station_materials(proto)
		if is_station:
			_calibrate_station_materials(proto)
	_proto_cache[model_path] = proto
	_force_vp_update = true
	return proto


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


func _apply_shared_naval_trim(node: Node, _is_station: bool) -> void:
	_ensure_shared_trim_textures()
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var scount: int = mi.mesh.get_surface_count()
			for si in range(scount):
				var mat: Material = mi.get_active_material(si)
				if mat is BaseMaterial3D:
					var bm: BaseMaterial3D = mat as BaseMaterial3D
					if bm.emission_enabled:
						continue
					var dup: BaseMaterial3D = bm.duplicate() as BaseMaterial3D
					# Activate baked BVHTree crevice Ambient Occlusion stored in COLOR_0 ("Col")
					dup.vertex_color_use_as_albedo = true
					if _trim_albedo_tex != null:
						dup.albedo_texture = _trim_albedo_tex
					if _trim_normal_tex != null:
						dup.normal_enabled = true
						dup.normal_texture = _trim_normal_tex
						dup.normal_scale = 0.52
					if _trim_orm_tex != null:
						dup.roughness_texture = _trim_orm_tex
						dup.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
						dup.roughness = clampf(bm.roughness * 1.18, 0.30, 0.76)
						dup.ao_enabled = true
						dup.ao_texture = _trim_orm_tex
						dup.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
						dup.ao_light_affect = 0.45
					mi.set_surface_override_material(si, dup)
	for ch in node.get_children():
		_apply_shared_naval_trim(ch, _is_station)


func _calibrate_station_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var scount: int = mi.mesh.get_surface_count()
			for si in range(scount):
				var mat: Material = mi.get_active_material(si)
				if mat is BaseMaterial3D:
					var bm: BaseMaterial3D = mat as BaseMaterial3D
					if not bm.emission_enabled and bm.albedo_color.get_luminance() > 0.74:
						var dup: BaseMaterial3D = bm.duplicate() as BaseMaterial3D
						dup.albedo_color = Color(
							bm.albedo_color.r * 0.68,
							bm.albedo_color.g * 0.70,
							bm.albedo_color.b * 0.74,
							bm.albedo_color.a
						)
						dup.metallic = maxf(bm.metallic, 0.45)
						dup.roughness = maxf(bm.roughness, 0.44)
						mi.set_surface_override_material(si, dup)
	for ch in node.get_children():
		_calibrate_station_materials(ch)


func _attach_vfx_children(clone: Node3D) -> void:
	_ensure_shared_vfx_resources()
	# Collect hull meshes once so damage overlays never touch the additive VFX quads
	var hull_meshes: Array[MeshInstance3D] = []
	_collect_hull_meshes_recursive(clone, hull_meshes)
	clone.set_meta("hull_meshes", hull_meshes)

	var vfx_holder := Node3D.new()
	vfx_holder.name = "_Ship3DVfx"
	clone.add_child(vfx_holder)

	var wedge_mat := ShaderMaterial.new()
	wedge_mat.shader = _wedge_shader

	var w_top := MeshInstance3D.new()
	w_top.name = "WedgeTop"
	w_top.mesh = _wedge_quad
	w_top.material_override = wedge_mat
	w_top.position = Vector3(0.0, 0.16, 0.0)
	w_top.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	w_top.visible = false
	vfx_holder.add_child(w_top)

	var w_bot := MeshInstance3D.new()
	w_bot.name = "WedgeBot"
	w_bot.mesh = _wedge_quad
	w_bot.material_override = wedge_mat
	w_bot.position = Vector3(0.0, -0.16, 0.0)
	w_bot.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	w_bot.visible = false
	vfx_holder.add_child(w_bot)

	var plume_mat := ShaderMaterial.new()
	plume_mat.shader = _plume_shader

	# Build 362: Anchor SternPlume directly to the model's exact local-space aft engine bound
	# so UV.x = 1.0 stays flush against the engine nozzles at every zoom level, thrust, and roll.
	var stern_x: float = _compute_hull_min_x(clone, hull_meshes)
	var half_plume_x: float = _plume_quad.size.x * 0.5

	# Crossed stern plume quads so the thruster glow reads cleanly at every longitudinal roll angle
	var plume_root := Node3D.new()
	plume_root.name = "SternPlume"
	plume_root.position = Vector3(stern_x, 0.0, 0.0)
	plume_root.visible = false
	vfx_holder.add_child(plume_root)

	var p_h := MeshInstance3D.new()
	p_h.mesh = _plume_quad
	p_h.material_override = plume_mat
	p_h.position = Vector3(-half_plume_x, 0.0, 0.0)
	p_h.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	plume_root.add_child(p_h)

	var p_v := MeshInstance3D.new()
	p_v.mesh = _plume_quad
	p_v.material_override = plume_mat
	p_v.position = Vector3(-half_plume_x, 0.0, 0.0)
	plume_root.add_child(p_v)

	clone.set_meta("vfx_wedge_top", w_top)
	clone.set_meta("vfx_wedge_bot", w_bot)
	clone.set_meta("vfx_wedge_mat", wedge_mat)
	clone.set_meta("vfx_plume_root", plume_root)
	clone.set_meta("vfx_plume_mat", plume_mat)
	clone.set_meta("vfx_stern_x", stern_x)


func _collect_hull_meshes_recursive(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n as MeshInstance3D)
	for ch in n.get_children():
		_collect_hull_meshes_recursive(ch, out)


func _compute_hull_min_x(root: Node3D, hull_meshes: Array[MeshInstance3D]) -> float:
	var min_x: float = INF
	for m in hull_meshes:
		if m == null or m.mesh == null:
			continue
		var aabb: AABB = m.mesh.get_aabb()
		# Walk local transform chain up to root (works even before entering SceneTree)
		var xf := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != root:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		for ci in range(8):
			var pt: Vector3 = xf * aabb.get_endpoint(ci)
			if pt.x < min_x:
				min_x = pt.x
	if is_inf(min_x) or min_x > -0.1:
		return -0.50
	return min_x


func _compute_hull_aabb(root: Node3D, hull_meshes: Array[MeshInstance3D]) -> AABB:
	var has_pt: bool = false
	var min_p := Vector3(INF, INF, INF)
	var max_p := Vector3(-INF, -INF, -INF)
	for m in hull_meshes:
		if m == null or m.mesh == null:
			continue
		var aabb: AABB = m.mesh.get_aabb()
		var xf := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != root:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		for ci in range(8):
			var pt: Vector3 = xf * aabb.get_endpoint(ci)
			min_p = Vector3(minf(min_p.x, pt.x), minf(min_p.y, pt.y), minf(min_p.z, pt.z))
			max_p = Vector3(maxf(max_p.x, pt.x), maxf(max_p.y, pt.y), maxf(max_p.z, pt.z))
			has_pt = true
	if not has_pt:
		return AABB(Vector3(-0.50, -0.12, -0.16), Vector3(1.00, 0.24, 0.32))
	var sz: Vector3 = max_p - min_p
	sz = Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.04), maxf(sz.z, 0.06))
	return AABB(min_p, sz)


func _prepare_wreck_clone(clone: Node3D) -> void:
	_ensure_shared_vfx_resources()
	var hull_meshes: Array[MeshInstance3D] = []
	_collect_hull_meshes_recursive(clone, hull_meshes)
	var hull_aabb: AABB = _compute_hull_aabb(clone, hull_meshes)
	var wreck_mats: Array[ShaderMaterial] = []
	for m in hull_meshes:
		if m == null or m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != clone:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var surf_n: int = m.mesh.get_surface_count()
		for si in range(surf_n):
			var smat := ShaderMaterial.new()
			smat.shader = _wreck_clip_shader
			smat.set_shader_parameter("mesh_to_root", xf)
			var orig: Material = m.get_active_material(si)
			if orig is BaseMaterial3D:
				var bm: BaseMaterial3D = orig as BaseMaterial3D
				smat.set_shader_parameter("base_albedo", bm.albedo_color)
				smat.set_shader_parameter("base_metallic", bm.metallic)
				smat.set_shader_parameter("base_roughness", bm.roughness)
				if bm.albedo_texture != null:
					smat.set_shader_parameter("use_albedo_tex", true)
					smat.set_shader_parameter("albedo_tex", bm.albedo_texture)
				else:
					smat.set_shader_parameter("use_albedo_tex", false)
			m.set_surface_override_material(si, smat)
			wreck_mats.append(smat)
	clone.set_meta("hull_aabb", hull_aabb)
	clone.set_meta("wreck_mats", wreck_mats)


func _acquire_instance(model_path: String, attach_vfx: bool = true) -> Node3D:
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
	if attach_vfx:
		_attach_vfx_children(clone)
	_ships_root.add_child(clone)
	pool.append(clone)
	_pools[model_path] = pool
	_used_counts[model_path] = used + 1
	clone.visible = true
	return clone


func _acquire_wreck_instance(model_path: String) -> Node3D:
	var pool: Array = _wreck_pools.get(model_path, []) as Array
	var used: int = int(_wreck_used_counts.get(model_path, 0))
	if used < pool.size():
		_wreck_used_counts[model_path] = used + 1
		var existing: Node3D = pool[used] as Node3D
		existing.visible = true
		return existing
	if pool.size() >= MAX_WRECK_POOL_PER_MODEL:
		return null
	var proto: Node3D = _load_prototype(model_path)
	if proto == null:
		return null
	var clone: Node3D = proto.duplicate() as Node3D
	if clone == null:
		return null
	_prepare_wreck_clone(clone)
	_ships_root.add_child(clone)
	pool.append(clone)
	_wreck_pools[model_path] = pool
	_wreck_used_counts[model_path] = used + 1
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
		_force_vp_update = true


func begin_frame(vp_size: Vector2, light_dir: Vector2, sim_time: float = 0.0, env_colors: Dictionary = {}) -> void:
	if _sub_vp == null:
		_setup_viewport()
	_sync_viewport_size(vp_size)
	_frame_total = 0
	_sim_time = sim_time
	_cur_sig_parts.clear()
	for k in _used_counts.keys():
		_used_counts[k] = 0
	for wk in _wreck_used_counts.keys():
		_wreck_used_counts[wk] = 0
	# Sync directional starlight & Space IBL sky colors with BattlespaceBackdrop (2D +Y down -> 3D -Y)
	var sun_col: Color = env_colors.get("sun_color", Color(1.0, 0.96, 0.90)) as Color
	var neb_a: Color = env_colors.get("neb_col_a", Color(0.14, 0.24, 0.38)) as Color
	var neb_b: Color = env_colors.get("neb_col_b", Color(0.24, 0.32, 0.44)) as Color
	var ld: Vector2 = light_dir.normalized() if light_dir.length_squared() > 0.0001 else Vector2(0.75, -0.55).normalized()
	var key_from := Vector3(ld.x * 1.15, -ld.y * 1.15, 0.56).normalized()
	_key_light.look_at_from_position(key_from * 10.0, Vector3.ZERO, Vector3.UP)
	_key_light.light_color = sun_col.lerp(Color(1.0, 0.98, 0.94), 0.45)
	var fill_from := Vector3(-ld.x * 0.90, ld.y * 0.90, 0.30).normalized()
	_fill_light.look_at_from_position(fill_from * 10.0, Vector3.ZERO, Vector3.UP)
	_fill_light.light_color = neb_a.lightened(0.38)
	var rim_from := Vector3(-ld.x * 0.85, ld.y * 0.85, 0.16).normalized()
	_rim_light.look_at_from_position(rim_from * 10.0, Vector3.ZERO, Vector3.UP)
	_rim_light.light_color = neb_b.lerp(Color(0.84, 0.94, 1.0), 0.55)
	if _sky_mat != null:
		var sky_sig: String = "%s|%s|%s" % [sun_col.to_html(false), neb_a.to_html(false), neb_b.to_html(false)]
		if sky_sig != _last_sky_sig:
			_last_sky_sig = sky_sig
			_sky_mat.sky_top_color = neb_a.darkened(0.45)
			_sky_mat.sky_horizon_color = neb_b.lerp(sun_col, 0.25).darkened(0.20)
			_sky_mat.ground_bottom_color = neb_a.darkened(0.78)
			_sky_mat.ground_horizon_color = neb_b.darkened(0.55)
			_force_vp_update = true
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
	var node: Node3D = _acquire_instance(model_path)
	if node == null:
		return false
	# 1:1 orthographic screen pixel mapping: (sx, sy) -> (sx, -sy, 0)
	node.position = Vector3(screen_pos.x, -screen_pos.y, 0.0)
	# Standard glTF Y-up (+X bow, +Y dorsal): +90 deg around X maps dorsal +Y to camera +Z at roll=0
	var yaw_b := Basis(Vector3.BACK, -facing)
	var roll_b := Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(roll_deg))
	node.basis = (yaw_b * roll_b).scaled(Vector3.ONE * draw_length_px)
	_apply_tactical_vfx(node, hull_frac, hit_flash, vfx)
	_cur_sig_parts.append("S:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [
		model_path.hash(),
		roundi(screen_pos.x * 4.0),
		roundi(screen_pos.y * 4.0),
		roundi(facing * 100.0),
		roundi(roll_deg * 20.0),
		roundi(draw_length_px * 4.0),
		roundi(hull_frac * 50.0),
		roundi(hit_flash * 40.0),
		roundi(float(vfx.get("wedge_frac", 0.0)) * 20.0),
		roundi(float(vfx.get("thrust_frac", 0.0)) * 20.0),
		(1 if bool(vfx.get("is_hostile", false)) else 0) | (2 if bool(vfx.get("coasting", false)) else 0) | (4 if bool(vfx.get("overthrust", false)) else 0) | (8 if bool(vfx.get("impeller_damaged", false)) else 0) | (16 if bool(vfx.get("is_dark", false)) else 0) | (32 if bool(vfx.get("is_station", false)) else 0),
		roundi(float(vfx.get("dmg_seed", 0.0)) * 10.0),
	])
	_frame_total += 1
	return true


# Build 376: Render tiny tumbling 3D escape pods in the shared orthographic SubViewport.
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
	var node: Node3D = _acquire_instance(model_path, false)
	if node == null:
		return false
	node.position = Vector3(screen_pos.x, -screen_pos.y, 6.0)
	var yaw_b := Basis(Vector3.BACK, -yaw)
	var pitch_b := Basis(Vector3.UP, deg_to_rad(pitch_deg))
	var roll_b := Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(roll_deg))
	node.basis = (yaw_b * pitch_b * roll_b).scaled(Vector3.ONE * draw_length_px)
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


# Build 383: Render a true 3D shattered hull section clipped by jagged molten fracture planes
# and tumbling around its own 3D center of mass in the shared orthographic SubViewport.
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
	var node: Node3D = _acquire_wreck_instance(model_path)
	if node == null:
		return false
	var aabb: AABB = node.get_meta("hull_aabb", AABB(Vector3(-0.5, -0.12, -0.16), Vector3(1.0, 0.24, 0.32))) as AABB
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
	# Pivot cleanly around the chunk's own 3D center of mass without mutating the pooled mesh
	node.position = Vector3(screen_pos.x, -screen_pos.y, z_depth) - (scaled_b * c_obj)
	node.basis = scaled_b
	var jag_amp: float = clampf(aabb.size.x * 0.036, 0.018, 0.048)
	var wreck_mats: Array = node.get_meta("wreck_mats", []) as Array
	for m_v in wreck_mats:
		var smat: ShaderMaterial = m_v as ShaderMaterial
		smat.set_shader_parameter("slice_min", s_min)
		smat.set_shader_parameter("slice_max", s_max)
		smat.set_shader_parameter("cut_mask", cut_mask)
		smat.set_shader_parameter("jag_amp", jag_amp)
		smat.set_shader_parameter("seam_heat", clampf(seam_heat, 0.0, 1.0))
		smat.set_shader_parameter("cool_t", clampf(cool_t, 0.0, 1.0))
		smat.set_shader_parameter("sec_flash", clampf(sec_flash, 0.0, 1.0))
		smat.set_shader_parameter("dmg_seed", dmg_seed)
		smat.set_shader_parameter("sim_time", _sim_time)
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


func _apply_tactical_vfx(root: Node3D, hull_frac: float, hit_flash: float, vfx: Dictionary) -> void:
	var dmg_seed: float = float(vfx.get("dmg_seed", 0.0))
	var wedge_frac: float = float(vfx.get("wedge_frac", 0.0))
	var thrust_frac: float = float(vfx.get("thrust_frac", 0.0))
	var is_hostile: bool = bool(vfx.get("is_hostile", false))
	var coasting: bool = bool(vfx.get("coasting", false))
	var overthrust: bool = bool(vfx.get("overthrust", false))
	var impeller_damaged: bool = bool(vfx.get("impeller_damaged", false))
	var is_station: bool = bool(vfx.get("is_station", false))
	var stealth_dim: float = 1.0 if (not is_station and bool(vfx.get("is_dark", false))) else 0.0

	# 1. Procedural 3D Hull Damage / Hit-Flash / Stealth Shader Overlay
	var need_overlay: bool = (hull_frac < 0.86) or (hit_flash > 0.02) or (stealth_dim > 0.01)
	var hull_meshes: Array = root.get_meta("hull_meshes", []) as Array
	if need_overlay:
		var dmat: ShaderMaterial = (root.get_meta("vfx_dmg_mat") as ShaderMaterial) if root.has_meta("vfx_dmg_mat") else null
		if dmat == null:
			_ensure_shared_vfx_resources()
			dmat = ShaderMaterial.new()
			dmat.shader = _damage_shader
			root.set_meta("vfx_dmg_mat", dmat)
		dmat.set_shader_parameter("hull_frac", clampf(hull_frac, 0.0, 1.0))
		var eff_hf: float = minf(hit_flash, 0.25) if GameSettingsType.reduce_flashes() else hit_flash
		dmat.set_shader_parameter("hit_flash", clampf(eff_hf, 0.0, 1.0))
		dmat.set_shader_parameter("stealth_dim", stealth_dim)
		dmat.set_shader_parameter("sim_time", _sim_time)
		dmat.set_shader_parameter("dmg_seed", dmg_seed)
		for m_item in hull_meshes:
			(m_item as MeshInstance3D).material_overlay = dmat
	else:
		for m_item in hull_meshes:
			(m_item as MeshInstance3D).material_overlay = null

	# 2. 3D Impeller Wedge Shimmer Bands (roll with the hull in 3D space!)
	var w_top: MeshInstance3D = root.get_meta("vfx_wedge_top", null) as MeshInstance3D
	var w_bot: MeshInstance3D = root.get_meta("vfx_wedge_bot", null) as MeshInstance3D
	var w_mat: ShaderMaterial = root.get_meta("vfx_wedge_mat", null) as ShaderMaterial
	if w_top != null and w_bot != null and w_mat != null:
		var show_wedge: bool = (not is_station) and (wedge_frac > 0.04) and (stealth_dim <= 0.01)
		w_top.visible = show_wedge
		w_bot.visible = show_wedge
		if show_wedge:
			var base_a: float = clampf(0.16 + wedge_frac * 0.20, 0.14, 0.42)
			if coasting:
				base_a *= 0.78
			elif overthrust:
				base_a = minf(0.48, base_a * 1.18)
			var w_col: Color = Color(1.0, 0.42, 0.24, base_a) if is_hostile else Color(0.32, 0.84, 1.0, base_a)
			if overthrust:
				w_col = w_col.lerp(Color(1.0, 0.78, 0.42, base_a), 0.35)
			w_mat.set_shader_parameter("wedge_color", w_col)
			w_mat.set_shader_parameter("sim_time", _sim_time)
			w_mat.set_shader_parameter("shimmer_seed", dmg_seed)

	# 3. 3D Stern Thruster Plume (scales with thrust, surges golden-white on overthrust, flickers when crippled)
	var plume_root: Node3D = root.get_meta("vfx_plume_root", null) as Node3D
	var plume_mat: ShaderMaterial = root.get_meta("vfx_plume_mat", null) as ShaderMaterial
	if plume_root != null and plume_mat != null:
		var eff_thrust: float = maxf(thrust_frac, 1.0) if overthrust else thrust_frac
		var show_plume: bool = (not is_station) and (not coasting) and (stealth_dim <= 0.01) and (eff_thrust > 0.04)
		plume_root.visible = show_plume
		if show_plume:
			var len_scale: float = clampf(0.45 + eff_thrust * 0.85 + (0.42 if overthrust else 0.0), 0.40, 1.95)
			var wid_scale: float = clampf(0.75 + eff_thrust * 0.35 + (0.22 if overthrust else 0.0), 0.70, 1.45)
			plume_root.scale = Vector3(len_scale, wid_scale, wid_scale)
			var p_alpha: float = clampf(0.42 + eff_thrust * 0.44, 0.38, 0.90)
			var p_col: Color = Color(1.0, 0.56, 0.28, p_alpha) if is_hostile else Color(0.42, 0.88, 1.0, p_alpha)
			if overthrust:
				p_col = Color(1.0, 0.80, 0.36, minf(0.96, p_alpha * 1.18))
			var flick: float = 0.0
			if impeller_damaged or hull_frac < 0.35:
				flick = clampf(0.45 + (0.35 - minf(hull_frac, 0.35)) * 1.5, 0.45, 1.0)
			plume_mat.set_shader_parameter("plume_color", p_col)
			plume_mat.set_shader_parameter("sim_time", _sim_time)
			plume_mat.set_shader_parameter("flicker_amt", flick)
			plume_mat.set_shader_parameter("plume_seed", dmg_seed)


func commit_frame() -> void:
	for k in _pools.keys():
		var pool: Array = _pools[k] as Array
		var used: int = int(_used_counts.get(k, 0))
		for i in range(used, pool.size()):
			(pool[i] as Node3D).visible = false
	for wk in _wreck_pools.keys():
		var wpool: Array = _wreck_pools[wk] as Array
		var wused: int = int(_wreck_used_counts.get(wk, 0))
		for wi in range(wused, wpool.size()):
			(wpool[wi] as Node3D).visible = false
	var has_ships: bool = _frame_total > 0 and visible
	_display_sprite.visible = has_ships
	if has_ships:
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
	_cur_sig_parts.clear()
	_last_committed_sig = ""
	_force_vp_update = true
	for k in _pools.keys():
		var pool: Array = _pools[k] as Array
		for item in pool:
			(item as Node3D).visible = false
		_used_counts[k] = 0
	for wk in _wreck_pools.keys():
		var wpool: Array = _wreck_pools[wk] as Array
		for witem in wpool:
			(witem as Node3D).visible = false
		_wreck_used_counts[wk] = 0
	if _display_sprite != null:
		_display_sprite.visible = false
	if _sub_vp != null:
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func trim_unused_pools(warm_floor: int = 4) -> void:
	clear_all()
	var floor_n: int = maxi(0, warm_floor)
	for k in _pools.keys():
		var pool: Array = _pools[k] as Array
		while pool.size() > floor_n:
			var n: Variant = pool.pop_back()
			if n is Node and is_instance_valid(n):
				var nd: Node = n as Node
				if nd.get_parent() != null:
					nd.get_parent().remove_child(nd)
				nd.free()
		_used_counts[k] = 0
	if floor_n == 0:
		_pools.clear()
		_used_counts.clear()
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
