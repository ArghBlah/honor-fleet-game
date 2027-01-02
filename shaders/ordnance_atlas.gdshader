shader_type canvas_item;
render_mode unshaded;

// Build 421 (Phase 1): GPU-instanced Ordnance Atlas shader (missiles, CMs, probes, pods).
// Single MultiMeshInstance2D draw call replaces thousands of immediate-mode draw_set_transform() calls.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = kind_idx (0 = antiship, 1 = cm, 2 = probe, 3 = pod)
//   y = powered (1.0 = blazing thruster plume, 0.0 = coast/unpowered)
//   z = anim_phase (driven by g.game_time so paused mode stays frozen)
//   w = hdr_boost (1.0 in SDR, >1.15 in HDR mode)

uniform sampler2D atlas_tex : source_color, filter_linear_mipmap;

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	float kind_idx = clamp(floor(v_custom.x + 0.5), 0.0, 3.0);
	float powered = v_custom.y;
	float phase = v_custom.z;
	float hdr = max(0.5, v_custom.w);
	bool is_pod = (kind_idx >= 2.5);
	bool is_cm = (kind_idx > 0.5 && kind_idx < 1.5);

	float band_v0 = (kind_idx + (8.0 / 256.0)) * 0.25;
	float band_vh = (240.0 / 256.0) * 0.25;

	float u_min = is_pod ? 0.04 : 0.34;
	float u_max = is_pod ? 0.96 : 0.98;
	float v_min = is_pod ? 0.06 : 0.14;
	float v_max = is_pod ? 0.94 : 0.86;

	vec3 out_rgb = vec3(0.0);
	float out_a = 0.0;

	// Soft drop shadow sample shifted slightly down-aft
	float su_sh = (UV.x - 0.018 - u_min) / (u_max - u_min);
	float sv_sh = (UV.y - 0.060 - v_min) / (v_max - v_min);
	if (su_sh >= 0.0 && su_sh <= 1.0 && sv_sh >= 0.0 && sv_sh <= 1.0) {
		float sha = texture(atlas_tex, vec2(su_sh, band_v0 + sv_sh * band_vh)).a * 0.36 * COLOR.a;
		out_a = max(out_a, sha);
	}

	// Thruster plume behind missile tail (UV.x in [0.0..0.38])
	if (!is_pod && powered > 0.5 && UV.x < 0.38) {
		float pt = clamp((0.36 - UV.x) / 0.36, 0.0, 1.0);
		float ay = abs(UV.y * 2.0 - 1.0);
		float flick = 0.85 + 0.15 * sin(phase * 14.0);
		float width_lim = mix(is_cm ? 0.34 : 0.42, 0.03, pow(pt, 0.75)) * flick;
		float outer_m = smoothstep(width_lim, 0.0, ay) * pow(1.0 - pt, 1.10);
		float core_m = smoothstep(width_lim * 0.48, 0.0, ay) * pow(1.0 - pt, 1.65);
		vec3 tint_p = mix(COLOR.rgb, vec3(1.0, 0.68, 0.28), 0.55);
		vec3 p_col = mix(tint_p, vec3(1.0, 0.96, 0.82), core_m * 0.9) * hdr;
		float pa = clamp((outer_m * 0.45 + core_m * 0.72) * COLOR.a, 0.0, 1.0);
		out_rgb = mix(out_rgb, p_col, pa);
		out_a = max(out_a, pa);
	}

	// Main painted ordnance sprite sample
	float su = (UV.x - u_min) / (u_max - u_min);
	float sv = (UV.y - v_min) / (v_max - v_min);
	if (su >= 0.0 && su <= 1.0 && sv >= 0.0 && sv <= 1.0) {
		vec4 sp = texture(atlas_tex, vec2(su, band_v0 + sv * band_vh));
		if (sp.a > 0.01) {
			float tint_mix = is_pod ? 0.42 : 0.22;
			vec3 base_tint = is_pod ? mix(vec3(0.95), COLOR.rgb * 1.08, tint_mix) : mix(vec3(1.04), COLOR.rgb * 1.04, tint_mix);
			vec3 sp_rgb = sp.rgb * base_tint;
			float sa = clamp(sp.a * COLOR.a, 0.0, 1.0);
			out_rgb = mix(out_rgb, sp_rgb, sa);
			out_a = max(out_a, sa);
		}
	}

	if (out_a <= 0.012) {
		discard;
	}
	COLOR = vec4(out_rgb, out_a);
}
