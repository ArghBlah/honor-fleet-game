shader_type canvas_item;
render_mode blend_add, unshaded;

// Procedural HDR blackbody fireball, fusion pinch flash, and secondary impact core burst.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = normalized age (0..1)
//   y = random seed (0..100)
//   z = HDR intensity multiplier (1.0..2.8)
//   w = mode (0 = plasma fireball, 1 = white-blue fusion pinch flash, 2 = tight cook-off / impact burst)

varying vec4 v_custom;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm3(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = p * 2.06 + vec2(17.1, 31.7);
		amp *= 0.48;
	}
	return v;
}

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
		float n = fbm3(d * 3.1 + vec2(seed * 1.7, seed * 2.3 - t * 1.4));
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
		// Mode 0: Multi-stage turbulent blackbody plasma fireball
		// Optimized for Apple Silicon M3 GPU: 3-octave primary fbm + single-octave high-freq detail
		// cuts fragment noise ALU by ~40% during simultaneous detonations with minimal visual delta.
		vec2 swirl_dir = r > 0.001 ? d / r : vec2(1.0, 0.0);
		vec2 n_uv = d * (2.65 - t * 0.45) - swirl_dir * (t * 0.85) + vec2(seed * 2.13, seed * 1.37);
		float n = fbm3(n_uv);
		float n2 = vnoise(n_uv * 2.1 + vec2(seed * 0.7, -t * 1.2));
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
