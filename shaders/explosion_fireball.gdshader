shader_type canvas_item;
render_mode blend_add, unshaded;

// Procedural HDR blackbody fireball, fusion pinch flash, and secondary impact core burst.
// Build 421 (Phase 1): Replaced 3-octave procedural fbm3() ALU loop with 2-tap tileable noise_tex LUT.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = normalized age (0..1)
//   y = random seed (0..100)
//   z = HDR intensity multiplier (1.0..2.8)
//   w = mode (0 = plasma fireball, 1 = white-blue fusion pinch flash, 2 = tight cook-off / impact burst)

uniform sampler2D noise_tex : repeat_enable, filter_linear;

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d);
	if (r >= 1.0) {
		discard;
	}
	float t = clamp(v_custom.x, 0.0, 1.0);
	float seed = v_custom.y;
	float hdr = max(0.5, v_custom.z);
	float mode = v_custom.w;

	if (mode > 0.5 && mode < 1.5) {
		// Mode 1: Blinding white-blue fusion containment pinch flash with subtle cross-glint
		float fade = pow(1.0 - t, 1.85);
		float core = exp(-r * r * 14.0);
		float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.4) * 0.55;
		float spike_x = exp(-abs(d.y) * 18.0) * pow(clamp(1.0 - abs(d.x), 0.0, 1.0), 2.2) * 0.65;
		float spike_y = exp(-abs(d.x) * 18.0) * pow(clamp(1.0 - abs(d.y), 0.0, 1.0), 2.2) * 0.65;
		float intensity = (core * 1.45 + halo + (spike_x + spike_y) * (1.0 - t * 0.6)) * fade * hdr;
		vec3 col = mix(vec3(0.42, 0.78, 1.0), vec3(1.0, 0.99, 0.95), clamp(core + 0.25, 0.0, 1.0));
		COLOR = vec4(col * intensity * COLOR.rgb, clamp(intensity * COLOR.a, 0.0, 1.0));
	} else if (mode >= 1.5) {
		// Mode 2: Tight incandescent impact core / secondary magazine cook-off
		vec2 n_uv = d * 0.56 + vec2(seed * 0.21, seed * 0.33 - t * 0.24);
		float n = mix(texture(noise_tex, n_uv).r, texture(noise_tex, n_uv * 2.1 + vec2(0.19, 0.43)).b, 0.32);
		float eroded_r = r + (n - 0.5) * 0.34;
		float edge = smoothstep(0.95, 0.22, eroded_r);
		float core = smoothstep(0.55, 0.0, eroded_r);
		float fade = pow(1.0 - t, 1.45);
		vec3 hot = vec3(1.0, 0.96, 0.78);
		vec3 mid = vec3(1.0, 0.56, 0.14);
		vec3 outer = vec3(0.92, 0.22, 0.05);
		vec3 ramp = mix(outer, mid, smoothstep(0.82, 0.32, eroded_r));
		ramp = mix(ramp, hot, core);
		float a = clamp(edge * fade * COLOR.a, 0.0, 1.0);
		COLOR = vec4(ramp * hdr * (0.85 + core * 0.95) * COLOR.rgb, a);
	} else {
		// Mode 0: Multi-stage turbulent blackbody plasma fireball (2-tap noise LUT)
		vec2 swirl_dir = r > 0.001 ? d / r : vec2(1.0, 0.0);
		vec2 n_uv = d * (0.48 - t * 0.08) - swirl_dir * (t * 0.16) + vec2(seed * 0.27, seed * 0.19);
		float n = texture(noise_tex, n_uv).r;
		float n2 = texture(noise_tex, n_uv * 2.1 + vec2(seed * 0.11, -t * 0.22)).g;
		float turb = mix(n, n2, 0.36);
		float shell = r + (turb - 0.5) * (0.48 + t * 0.26);
		float body = smoothstep(0.98 - t * 0.22, 0.26 - t * 0.08, shell);
		float temp = clamp((1.0 - shell) * 1.35 * (1.0 - t * 0.72) + (turb - 0.45) * 0.35, 0.0, 1.0);

		vec3 soot = vec3(0.28, 0.06, 0.02);
		vec3 crimson = vec3(0.95, 0.24, 0.05);
		vec3 amber = vec3(1.0, 0.62, 0.14);
		vec3 white_hot = vec3(1.0, 0.97, 0.86);

		vec3 col = mix(soot, crimson, smoothstep(0.05, 0.32, temp));
		col = mix(col, amber, smoothstep(0.32, 0.65, temp));
		col = mix(col, white_hot, smoothstep(0.65, 0.95, temp));

		float fade = sin(clamp(t, 0.0, 1.0) * 3.14159265) * 0.35 + pow(1.0 - t, 1.25) * 0.85;
		float intensity = hdr * (0.72 + temp * 1.15);
		float a = clamp(body * fade * COLOR.a, 0.0, 1.0);
		COLOR = vec4(col * intensity * COLOR.rgb, a);
	}
}
