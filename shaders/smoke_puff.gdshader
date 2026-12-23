shader_type canvas_item;
render_mode unshaded;

// Procedural turbulent billowing smoke & vapor puff shader.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = normalized age (0..1)
//   y = random seed (0..100)
//   z = internal ember illumination (0..1) — fresh blasts glow warm amber inside
//   w = unused

varying vec4 v_custom;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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
	float amp = 0.54;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(9.2, 21.4);
		amp *= 0.47;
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
	float ember = clamp(v_custom.z, 0.0, 1.0);

	float n = fbm3(d * 2.35 + vec2(seed * 1.43, seed * 2.11 + t * 0.35));
	float eroded = r + (n - 0.5) * 0.52;
	float alpha_mask = smoothstep(0.96, 0.22, eroded);
	// Softly dissolve wisps away as age approaches 1
	float dissolve = smoothstep(t * 0.65 - 0.15, t * 0.65 + 0.45, n);
	float envelope = smoothstep(0.0, 0.10, t) * pow(1.0 - t, 1.15);

	// Subtle directional upper-right starlight shading for 2.5D volume
	float light_dot = clamp(dot(normalize(d + vec2(0.0001)), normalize(vec2(0.65, -0.76))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 base_col = COLOR.rgb * mix(0.62, 1.16, light_dot * 0.65 + n * 0.35);

	// Internal orange ember bounce lighting inside fresh impact/explosion clouds
	float inner = exp(-r * r * 4.5) * ember * (0.65 + 0.35 * n);
	vec3 lit_col = base_col + vec3(1.0, 0.48, 0.14) * inner * 1.35;

	float final_a = clamp(alpha_mask * mix(1.0, dissolve, t * 0.65) * envelope * COLOR.a, 0.0, 1.0);
	COLOR = vec4(lit_col, final_a);
}
