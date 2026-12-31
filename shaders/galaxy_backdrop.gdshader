shader_type canvas_item;
render_mode unshaded, blend_mix;

// Build 402: Soft, widely diffused GPU spiral galaxy & dark dust-lane wash
// for the 4X Strategic Star Map. Peak luminance stays subtle (<= 0.16 linear)
// so star nodes, empire borders, hyper-lanes, and fleet badges own the foreground.

uniform vec2 u_vp_size = vec2(1920.0, 1080.0);
uniform vec2 u_cam_offset = vec2(0.0, 0.0);
uniform float u_zoom = 1.0;
uniform float u_aspect = 1.7778;
uniform float u_anim_t = 0.0;
uniform float u_dive_fade = 1.0;
uniform float u_frontier_mix = 1.0;
uniform vec4 u_bg_col : source_color = vec4(0.020, 0.036, 0.056, 1.0);

varying vec2 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm4(vec2 p) {
	float v = 0.0;
	float a = 0.50;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.05 + vec2(2.1, 5.7);
		a *= 0.50;
	}
	return v;
}

void fragment() {
	vec2 uv = clamp(v_local_pos / max(u_vp_size, vec2(1.0)), vec2(0.0), vec2(1.0));
	float z_par = clamp(u_zoom, 0.55, 1.45);
	vec2 p = vec2((uv.x - 0.5) * u_aspect, (uv.y - 0.5) * 1.18);
	// Gentle parallax against camera pan & slow galactic drift (freezes cleanly when paused)
	p += u_cam_offset * 0.00018 * z_par;

	// Tilt galactic disc slightly for classic Honorverse chart sweep
	float tilt = -0.28;
	mat2 disc_rot = mat2(vec2(cos(tilt), -sin(tilt)), vec2(sin(tilt), cos(tilt)));
	vec2 gp = disc_rot * p * vec2(0.95, 1.55);

	float r = length(gp);
	float ang = atan(gp.y, gp.x);

	// 2-arm logarithmic spiral + gentle organic warp (widened & softened)
	float warp = fbm4(gp * 2.2 + vec2(u_anim_t * 0.0018, -u_anim_t * 0.0011));
	float spiral_phase = ang * 2.0 - log(r + 0.14) * 3.1 + (warp - 0.5) * 1.75;
	float arms = pow(max(0.0, 0.5 + 0.5 * cos(spiral_phase)), 1.35);
	float arm_env = exp(-r * r * 1.25) * smoothstep(0.04, 0.42, r);

	// Broad, softly diffused galactic glow (no bright central spotlight)
	float core = exp(-r * r * 2.1);
	float mid_disc = exp(-r * r * 1.55);

	// Outer nebula & subtle cosmic dust-absorption wisps
	float neb_n = fbm4(gp * 3.1 + vec2(4.3, 1.9) + warp * 0.85);
	float dust_n = fbm4(gp * 4.8 + vec2(9.1, 3.4) - warp * 0.65);
	float dust_lane = smoothstep(0.47, 0.76, dust_n) * (arms * 0.72 + mid_disc * 0.35);
	float diffused_arms = arms * mix(0.45, 1.0, neb_n);

	vec3 void_c = u_bg_col.rgb;
	vec3 arm_teal = mix(vec3(0.045, 0.145, 0.220), vec3(0.055, 0.210, 0.255), u_frontier_mix);
	vec3 arm_indigo = mix(vec3(0.095, 0.088, 0.175), vec3(0.115, 0.105, 0.205), u_frontier_mix);
	vec3 core_warm = vec3(0.085, 0.072, 0.058);

	vec3 col = void_c;
	col += arm_teal * (arm_env * diffused_arms * 0.42 + mid_disc * smoothstep(0.28, 0.85, neb_n) * 0.18);
	col += arm_indigo * smoothstep(0.32, 0.90, neb_n) * exp(-r * r * 0.95) * 0.34;
	col += core_warm * core * (0.60 + 0.40 * neb_n);

	// Soften dust lane carving so dark rifts read as gentle atmosphere
	col *= (1.0 - dust_lane * 0.36);

	// Subtle outer radial vignette & dive fade (capped <= 0.16 linear)
	float vig = 1.0 - smoothstep(0.55, 1.18, length(p));
	col *= mix(0.62, 1.0, vig);
	col = mix(void_c, min(col, vec3(0.16)), clamp(u_dive_fade, 0.0, 1.0));
	COLOR = vec4(col, 1.0);
}
