shader_type canvas_item;
render_mode unshaded, blend_mix;

// Build 399 (Packet 06): Full-resolution Homeworld-style domain-warped fBM nebula backdrop.
// Driven strictly by u_sim_time (never TIME) so pausing freezes drift dead still in both modes.
// Peak color-field luminance is disciplined (<= 0.42) so warships, missiles, and CIC lines pop.

uniform vec4 u_void_col : source_color = vec4(0.024, 0.055, 0.082, 1.0);
uniform vec4 u_neb_a : source_color = vec4(0.09, 0.22, 0.34, 1.0);
uniform vec4 u_neb_b : source_color = vec4(0.24, 0.16, 0.30, 1.0);
uniform vec4 u_neb_band : source_color = vec4(0.32, 0.28, 0.24, 1.0);
uniform float u_neb_strength = 0.48;
uniform float u_intensity = 1.0;
uniform float u_seed = 1905.0;
uniform float u_sim_time = 0.0;
uniform vec2 u_cam_offset = vec2(0.0, 0.0);
uniform float u_aspect = 1.7778;
uniform vec2 u_vp_size = vec2(1920.0, 1080.0);
uniform float u_band_slope = 0.22;
uniform float u_band_offset = 0.50;

varying vec2 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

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

float fbm4(vec2 p) {
	float v = 0.0;
	float amp = 0.50;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = rot * p * 2.03 + vec2(1.7, 9.2);
		amp *= 0.50;
	}
	return v;
}

void fragment() {
	vec2 uv = clamp(v_local_pos / max(u_vp_size, vec2(1.0)), vec2(0.0), vec2(1.0));
	vec2 p = vec2((uv.x - 0.5) * u_aspect, uv.y - 0.5);
	vec2 seed_shift = vec2(fract(u_seed * 0.0137) * 19.3, fract(u_seed * 0.0291) * 13.7);
	vec2 drift = vec2(u_sim_time * 0.0022, -u_sim_time * 0.0014);
	vec2 q_in = p * 2.05 + seed_shift + u_cam_offset + drift;

	// Domain warp for painterly swept cosmic gas filaments
	vec2 warp = vec2(
		fbm4(q_in + vec2(0.0, 0.0)),
		fbm4(q_in + vec2(5.2, 1.3))
	);
	float field_a = fbm4(q_in + warp * 1.65);
	float field_b = fbm4(q_in * 1.32 - warp * 1.25 + vec2(3.1, 7.4));

	// Diagonal galactic core band + dark dust absorption rift
	float band_y = u_band_offset + (uv.x - 0.5) * u_band_slope;
	float band_d = abs(uv.y - band_y + (warp.x - 0.5) * 0.16);
	float band_mask = exp(-band_d * band_d * 14.0);
	float rift_n = fbm4(q_in * 2.45 + vec2(8.3, 2.7));
	float dust_rift = smoothstep(0.44, 0.72, rift_n) * band_mask;

	// Sculpted color-field blend (boosted to compensate for linear ACES HDR pipeline)
	float cloud_a = smoothstep(0.28, 0.80, field_a);
	float cloud_b = smoothstep(0.32, 0.82, field_b);
	float ridge = pow(clamp(field_a * field_b * 1.75, 0.0, 1.0), 1.35);

	float strength = clamp(u_neb_strength * u_intensity, 0.30, 1.20);
	vec3 col = u_void_col.rgb * 1.15;
	col += u_neb_a.rgb * cloud_a * strength * 1.45;
	col += u_neb_b.rgb * cloud_b * strength * 1.25;
	col += u_neb_band.rgb * band_mask * (0.28 + 0.65 * ridge) * strength * 1.10;

	// Warm luminous filament wisps inside the dense gas core
	vec3 wisp = mix(u_neb_a.rgb, u_neb_b.rgb, clamp(warp.y, 0.0, 1.0)) * 1.65;
	col += wisp * smoothstep(0.50, 0.84, field_a * 0.65 + field_b * 0.35) * strength * 0.58;

	// Dark cosmic dust lanes carve believable Homeworld-style depth
	col *= (1.0 - dust_rift * 0.56);

	// Disciplined peak luminance ceiling (<= 0.42 linear) so silhouettes, vectors & missiles stay razor-sharp
	col = min(col, vec3(0.42));
	COLOR = vec4(col, 1.0);
}
