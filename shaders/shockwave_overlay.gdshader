shader_type canvas_item;
render_mode unshaded;

// Screen-space radial gravitational/kinetic shockwave refraction overlay (up to 8 active waves in 1 draw call).
// Placed behind HUD Control nodes with a BackBufferCopy so UI buttons and text are never distorted.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int wave_count = 0;
uniform vec4 waves[8];       // xy = center in SCREEN_UV (0..1), z = radius (UV-Y units), w = strength (0..1)
uniform vec4 wave_colors[8]; // rgb = rim tint, a = ring thickness (UV-Y units)
uniform float aspect = 1.7778;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 total_off = vec2(0.0);
	vec3 rim_add = vec3(0.0);
	float max_disp = 0.0;

	for (int i = 0; i < 8; i++) {
		if (i >= wave_count) {
			break;
		}
		vec4 w = waves[i];
		vec4 wc = wave_colors[i];
		float radius = w.z;
		float strength = w.w;
		float thick = max(0.008, wc.a);
		if (strength <= 0.001 || radius <= 0.0005) {
			continue;
		}
		vec2 delta = uv - w.xy;
		delta.x *= aspect;
		float dist = length(delta);
		float band = abs(dist - radius);
		if (band < thick && dist > 0.0005) {
			float u = 1.0 - band / thick;
			float bell = u * u * (3.0 - 2.0 * u);
			float sign_wave = sin((dist - radius) / thick * 3.14159265);
			vec2 dir_uv = delta / dist;
			dir_uv.x /= aspect;
			float disp = bell * sign_wave * strength * 0.022;
			total_off += dir_uv * disp;
			max_disp = max(max_disp, bell * strength);
			rim_add += wc.rgb * (bell * bell * strength * 0.42);
		}
	}

	if (max_disp <= 0.0001) {
		discard;
	}

	vec2 ca_dir = length(total_off) > 0.00001 ? normalize(total_off) : vec2(1.0, 0.0);
	vec2 uv_r = clamp(uv + total_off + ca_dir * (max_disp * 0.0022), vec2(0.001), vec2(0.999));
	vec2 uv_g = clamp(uv + total_off, vec2(0.001), vec2(0.999));
	vec2 uv_b = clamp(uv + total_off - ca_dir * (max_disp * 0.0022), vec2(0.001), vec2(0.999));

	vec3 refracted = vec3(
		texture(screen_tex, uv_r).r,
		texture(screen_tex, uv_g).g,
		texture(screen_tex, uv_b).b
	);
	COLOR = vec4(refracted + rim_add, clamp(max_disp * 1.15, 0.0, 1.0));
}
