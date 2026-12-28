shader_type canvas_item;
render_mode unshaded;

// Build 289 (Pass #2A): Dynamic starlight + auto-defringed + HDR emissive + progressive battle damage
// shader for painted top-down Honorverse warship hull sprites.

uniform vec2 light_dir_world = vec2(0.75, -0.55);
instance uniform float ship_facing = 0.0;
instance uniform float hull_frac = 1.0;
instance uniform float hit_flash = 0.0;
instance uniform float dmg_seed = 0.0;
uniform float sim_time = 0.0;
uniform float hdr_emissive = 1.65;
instance uniform vec4 tint_col = vec4(1.0, 1.0, 1.0, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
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

float fbm2(vec2 p) {
	float v = 0.58 * vnoise(p);
	v += 0.42 * vnoise(p * 2.13 + vec2(11.3, 7.1));
	return v;
}

float lum_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Anything <= 0.08 evaluates to 0.0 in smoothstep(0.08, 0.72, tex.a) below; discard early to skip 4 Sobel taps.
	if (tex.a <= 0.08) {
		discard;
	}

	vec2 px = TEXTURE_PIXEL_SIZE * 1.35;
	vec4 t_l = texture(TEXTURE, UV + vec2(-px.x, 0.0));
	vec4 t_r = texture(TEXTURE, UV + vec2(px.x, 0.0));
	vec4 t_u = texture(TEXTURE, UV + vec2(0.0, -px.y));
	vec4 t_d = texture(TEXTURE, UV + vec2(0.0, px.y));

	// 1. Alpha edge-defringing: suppresses bright pale cutout halos along semi-transparent edges
	float min_nb_a = min(min(t_l.a, t_r.a), min(t_u.a, t_d.a));
	vec3 albedo = tex.rgb;
	float edge_mask = clamp(1.0 - min_nb_a, 0.0, 1.0);
	float bright = max(albedo.r, max(albedo.g, albedo.b));
	if (edge_mask > 0.15 && tex.a < 0.90 && bright > 0.58) {
		float sat_edge = bright - min(albedo.r, min(albedo.g, albedo.b));
		if (sat_edge < 0.22) {
			albedo *= mix(1.0, 0.45, edge_mask * smoothstep(0.58, 0.95, bright));
		}
	}
	float final_a = smoothstep(0.08, 0.72, tex.a);
	if (final_a < 0.02) {
		discard;
	}
	// 1b. Zero-cost interior unsharp-mask clarity pass using the 4 neighbor taps already fetched
	vec3 avg_nb = (t_l.rgb + t_r.rgb + t_u.rgb + t_d.rgb) * 0.25;
	float interior_mask = clamp(1.0 - edge_mask * 1.4, 0.0, 1.0);
	albedo = clamp(albedo + (albedo - avg_nb) * (0.28 * interior_mask), vec3(0.0), vec3(1.0));

	// 2. 4-tap Sobel surface normal from plate luminance height
	float h_l = lum_of(t_l.rgb) * t_l.a;
	float h_r = lum_of(t_r.rgb) * t_r.a;
	float h_u = lum_of(t_u.rgb) * t_u.a;
	float h_d = lum_of(t_d.rgb) * t_d.a;
	float gx = (h_l - h_r) * 2.4;
	float gy = (h_u - h_d) * 2.4;
	vec3 nrm = normalize(vec3(gx, gy, 1.0));

	// Rotate world starlight vector into sprite-local coordinates (-ship_facing)
	float cs = cos(-ship_facing);
	float sn = sin(-ship_facing);
	vec2 l_norm = length(light_dir_world) > 0.001 ? normalize(light_dir_world) : normalize(vec2(0.75, -0.55));
	vec2 l_loc = vec2(l_norm.x * cs - l_norm.y * sn, l_norm.x * sn + l_norm.y * cs);
	vec3 l3 = normalize(vec3(l_loc.x, l_loc.y, 0.62));
	vec3 view_dir = vec3(0.0, 0.0, 1.0);
	vec3 half_v = normalize(l3 + view_dir);

	float ndl = clamp(dot(nrm, l3) * 0.5 + 0.5, 0.0, 1.0);
	// Warm starlight key + cool deep-space fill for richer metallic 3D separation
	vec3 diff_rgb = mix(vec3(0.60, 0.72, 0.88), vec3(1.25, 1.20, 1.12), ndl);
	float spec = pow(max(dot(nrm, half_v), 0.0), 22.0) * 0.34;
	// Subtle rim catchlight facing the system star
	float rim = edge_mask * clamp(dot(vec2(gx, gy), l_loc) * 0.5 + 0.5, 0.0, 1.0) * 0.16;

	// 3. HDR Emissive isolation (vivid cyan/blue/amber/gold impeller bands & nav lights)
	float max_c = max(albedo.r, max(albedo.g, albedo.b));
	float min_c = min(albedo.r, min(albedo.g, albedo.b));
	float sat = max_c - min_c;
	float lum = lum_of(albedo);
	float em_mask = smoothstep(0.36, 0.62, lum) * smoothstep(0.24, 0.44, sat);
	float pwr_alive = smoothstep(0.06, 0.22, hull_frac);
	float pwr_flick = hull_frac < 0.35 ? (0.62 + 0.38 * sin(sim_time * 19.0 + dmg_seed * 3.1)) : (0.94 + 0.06 * sin(sim_time * 4.5 + dmg_seed));
	vec3 emissive_add = albedo * (em_mask * pwr_alive * pwr_flick * (hdr_emissive - 1.0));

	// 4. Progressive procedural battle damage (scorch blotches + glowing molten fracture cracks)
	vec3 dmg_rgb = albedo * diff_rgb + vec3(spec) * vec3(1.0, 0.96, 0.90) + vec3(rim) * vec3(0.76, 0.90, 1.0);
	if (hull_frac < 0.78) {
		float dmg_amt = clamp((0.78 - hull_frac) / 0.78, 0.0, 1.0);
		float n_scorch = fbm2(UV * 6.5 + vec2(dmg_seed * 1.31, dmg_seed * 0.77));
		float scorch_mask = smoothstep(0.68 - dmg_amt * 0.38, 0.88 - dmg_amt * 0.28, n_scorch);
		dmg_rgb = mix(dmg_rgb, dmg_rgb * vec3(0.26, 0.22, 0.21), scorch_mask * 0.82);

		// Narrow incandescent structural breach cracks when heavily damaged
		if (dmg_amt > 0.28) {
			float n_crack = abs(fbm2(UV * 11.0 + vec2(dmg_seed * 2.7, dmg_seed * 1.9)) - 0.5);
			float crack_mask = smoothstep(0.055 * dmg_amt, 0.0, n_crack) * scorch_mask;
			float crack_pulse = 0.78 + 0.22 * sin(sim_time * 8.5 + dmg_seed * 2.0);
			dmg_rgb += vec3(2.15, 0.78, 0.16) * (crack_mask * dmg_amt * crack_pulse);
		}
		// Build 326 (Pass D): Subtle venting sparks & electrical arc flicker on crippled hulls (<60%)
		if (hull_frac < 0.60) {
			float crip_amt = clamp((0.60 - hull_frac) / 0.60, 0.0, 1.0);
			float tick_s = floor(sim_time * 8.5 + dmg_seed);
			float spark_n = hash21(floor(UV * 20.0) + vec2(tick_s * 1.7, tick_s * 3.1));
			float spark_on = step(0.965 - 0.025 * crip_amt, spark_n) * scorch_mask;
			vec3 spark_col = hash21(vec2(tick_s, spark_n)) > 0.45 ? vec3(0.75, 1.75, 2.20) : vec3(2.10, 1.32, 0.42);
			dmg_rgb += spark_col * (spark_on * crip_amt);
		}
	}

	// 5. Gentle faction lighting tint + crisp incandescent impact hit flash
	vec3 tinted = (dmg_rgb + emissive_add) * mix(vec3(1.0), tint_col.rgb, 0.20);
	if (hit_flash > 0.01) {
		float hf = clamp(hit_flash, 0.0, 1.0);
		tinted += vec3(1.35, 1.05, 0.72) * (hf * (0.55 + edge_mask * 0.75));
	}

	COLOR = vec4(tinted, final_a * tint_col.a);
}
