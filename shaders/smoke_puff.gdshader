shader_type canvas_item;
render_mode unshaded;

// Procedural turbulent billowing smoke & vapor puff shader.
// Build 421 (Phase 1): Replaced 3-octave procedural fbm3() ALU loop with 2-tap tileable noise_tex LUT.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = normalized age (0..1)
//   y = random seed (0..100)
//   z = internal ember illumination (0..1) — fresh blasts glow warm amber inside
//   w = unused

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
	float ember = clamp(v_custom.z, 0.0, 1.0);

	vec2 n_uv = d * 0.42 + vec2(seed * 0.173, seed * 0.291 + t * 0.07);
	float n1 = texture(noise_tex, n_uv).r;
	float n2 = texture(noise_tex, n_uv * 1.9 + vec2(0.31, -t * 0.09)).g;
	float n = mix(n1, n2, 0.35);

	float eroded = r + (n - 0.5) * 0.52;
	float alpha_mask = smoothstep(0.96, 0.22, eroded);
	float dissolve = smoothstep(t * 0.65 - 0.15, t * 0.65 + 0.45, n);
	float envelope = smoothstep(0.0, 0.10, t) * pow(1.0 - t, 1.15);

	float light_dot = clamp(dot(normalize(d + vec2(0.0001)), normalize(vec2(0.65, -0.76))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 base_col = COLOR.rgb * mix(0.62, 1.16, light_dot * 0.65 + n * 0.35);

	float inner = exp(-r * r * 4.5) * ember * (0.65 + 0.35 * n);
	vec3 lit_col = base_col + vec3(1.0, 0.48, 0.14) * inner * 1.35;

	float final_a = clamp(alpha_mask * mix(1.0, dissolve, t * 0.65) * envelope * COLOR.a, 0.0, 1.0);
	COLOR = vec4(lit_col, final_a);
}
