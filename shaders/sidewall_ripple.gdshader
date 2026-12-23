shader_type canvas_item;
render_mode blend_add, unshaded;

// Build 289 (Pass #2A): Curved Fresnel/harmonic sidewall & wedge impact ripple shader.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = normalized age t (0..1)
//   y = hit strength (0.3..1.0)
//   z = flank mode (-1.0 = port, +1.0 = starboard, 0.0 = full wedge flash)
//   w = HDR boost (1.2..2.4)

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float t = clamp(v_custom.x, 0.0, 1.0);
	float strength = clamp(v_custom.y, 0.1, 1.5);
	float mode = v_custom.z;
	float hdr = max(0.5, v_custom.w);

	float fade = pow(1.0 - t, 1.30) * strength;
	if (fade <= 0.005) {
		discard;
	}

	float energy = 0.0;
	if (abs(mode) < 0.25) {
		// Full-wedge elliptical plasma flash
		float r = length(vec2(d.x * 0.85, d.y * 1.15));
		float shell = exp(-pow((r - (0.68 + t * 0.18)) / 0.16, 2.0));
		float shimmer = 0.72 + 0.28 * sin(r * 24.0 - t * 22.0 + atan(d.y, d.x) * 6.0);
		energy = shell * shimmer * 1.15 + smoothstep(0.85, 0.0, r) * 0.22;
	} else {
		// Curved sidewall harmonic sheet standing off the struck port (-1) or starboard (+1) flank
		float s_y = d.y * mode;
		float curve_y = 0.42 + 0.18 * (1.0 - d.x * d.x * 0.65) + t * 0.16;
		float dist_sheet = abs(s_y - curve_y);
		float x_env = smoothstep(0.96, 0.48, abs(d.x));
		float core_sheet = exp(-pow(dist_sheet / (0.095 + t * 0.06), 2.0));
		// Expanding concentric ripple traveling outward from impact midpoint
		float ripple_r = abs(d.x) * 0.85 + dist_sheet * 1.6;
		float ring_pos = t * 1.15;
		float travel_ring = exp(-pow((ripple_r - ring_pos) / 0.11, 2.0));
		// Subtle gravitational hex/harmonic shimmer
		float harm = 0.74 + 0.26 * sin(d.x * 26.0 + t * 18.0) * cos(s_y * 22.0);
		float flash_core = exp(-pow(d.x / 0.22, 2.0)) * exp(-pow((s_y - (0.48 + t * 0.08)) / 0.18, 2.0)) * (1.0 - t * 0.7);
		energy = x_env * (core_sheet * harm * 0.95 + travel_ring * 0.58 + flash_core * 0.85);
	}

	float a = clamp(energy * fade * COLOR.a, 0.0, 1.0);
	if (a <= 0.005) {
		discard;
	}
	vec3 hot_white = vec3(0.94, 0.99, 1.0);
	vec3 out_col = mix(COLOR.rgb, hot_white, clamp(energy * 0.52 * (1.0 - t * 0.6), 0.0, 0.78));
	COLOR = vec4(out_col * hdr * (0.75 + energy * 0.85), a);
}
