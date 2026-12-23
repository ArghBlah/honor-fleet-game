shader_type canvas_item;
render_mode unshaded;

// Build 290: Realistic Honorverse cylindrical/spindle missile, countermissile & probe shader.
// Uses standard alpha blend so the metallic body occludes stars cleanly while the HDR exhaust
// plume (>1.15 RGB) triggers crisp Metal 4 bloom.
// Oriented nose-right (+X), tail-left (-X) in quad space [-1..1].
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = powered (1.0 = blazing drive plume, 0.0 = ballistic coasting)
//   y = anim phase (driven by g.game_time so paused mode stays 100% frozen)
//   z = variant (0.0 = anti-ship missile, 1.0 = countermissile, 2.0 = recon/EW probe)
//   w = HDR boost (1.0..2.2)

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float x = d.x;
	float y = d.y;
	float ay = abs(y);

	float powered = v_custom.x;
	float phase = v_custom.y;
	float variant = v_custom.z;
	float hdr = max(0.5, v_custom.w);

	bool is_cm = (variant > 0.5 && variant < 1.5);
	bool is_probe = (variant >= 1.5);

	float x_tail = is_cm ? -0.18 : (is_probe ? -0.26 : -0.20);
	float x_nose = is_cm ? 0.88 : (is_probe ? 0.76 : 0.92);
	float body_r = is_cm ? 0.14 : (is_probe ? 0.22 : 0.18);
	float ogive_start = is_cm ? 0.34 : (is_probe ? 0.26 : 0.36);

	// 1. Missile fuselage silhouette (ogive nose cone + cylindrical body + swept rear fins)
	float half_w = 0.0;
	if (x >= x_tail && x <= x_nose) {
		if (x >= ogive_start) {
			float u = clamp((x - ogive_start) / max(0.01, x_nose - ogive_start), 0.0, 1.0);
			half_w = body_r * sqrt(max(0.0, 1.0 - u * u * 0.96));
		} else {
			half_w = body_r;
		}
		// Subtle flared tail stabilizer fins / impeller rings
		if (!is_probe && x <= x_tail + 0.24) {
			float fin_t = 1.0 - (x - x_tail) / 0.24;
			half_w = max(half_w, body_r * (1.0 + fin_t * (is_cm ? 0.75 : 0.95)));
		}
		if (is_probe && x >= -0.04 && x <= 0.16) {
			// Stubby sensor vane wings on recon/EW probes
			float vane_t = 1.0 - abs(x - 0.06) / 0.10;
			half_w = max(half_w, body_r * (1.0 + vane_t * 0.95));
		}
	}

	float body_mask = half_w > 0.001 ? smoothstep(half_w + 0.045, half_w - 0.025, ay) : 0.0;
	vec3 final_rgb = vec3(0.0);
	float final_a = 0.0;

	if (body_mask > 0.01) {
		// 2.5D cylindrical specular shading (lit softly from upper edge)
		float norm_y = clamp(y / max(0.04, body_r), -1.0, 1.0);
		float cyl_z = sqrt(max(0.0, 1.0 - norm_y * norm_y));
		float shade = mix(0.36, 1.18, clamp(-norm_y * 0.45 + 0.55, 0.0, 1.0)) * (0.65 + 0.35 * cyl_z);
		float spec = pow(max(0.0, -norm_y * 0.7 + cyl_z * 0.65), 14.0) * 0.42;

		vec3 base_metal = powered > 0.5 ? vec3(0.76, 0.80, 0.85) : vec3(0.46, 0.50, 0.56);
		if (is_cm) {
			base_metal = vec3(0.84, 0.90, 0.92);
		} else if (is_probe) {
			base_metal = vec3(0.56, 0.66, 0.76);
		}
		vec3 hull_col = base_metal * shade + vec3(spec);

		// Faction warhead identification band near the forward section
		float band_a = ogive_start - 0.08;
		float band_b = ogive_start + 0.16;
		if (x >= band_a && x <= band_b) {
			hull_col = mix(hull_col, COLOR.rgb * (0.72 + 0.48 * shade), 0.88);
		}
		// Dark bomb-pumped laser collar / seeker ring
		float collar_a = band_b;
		float collar_b = band_b + 0.09;
		if (x > collar_a && x < collar_b) {
			hull_col *= 0.35;
		}
		// Subtle nose seeker glint
		if (x > x_nose - 0.16 && powered > 0.5) {
			hull_col += vec3(0.65, 0.75, 0.85) * 0.35;
		}
		// Rear impeller nozzle ring darkening
		if (x < x_tail + 0.08) {
			hull_col *= 0.42;
		}

		final_rgb = hull_col;
		final_a = body_mask;
	}

	// 2. Blazing tapered HDR drive plume when powered (tail -X backward to -0.98)
	if (powered > 0.5 && x < x_tail + 0.04 && x > -0.99) {
		float p_len = x_tail - x;
		float p_max = x_tail + 0.99;
		float pt = clamp(p_len / max(0.01, p_max), 0.0, 1.0);
		float flick = 0.86 + 0.14 * sin(phase * 28.0 + pt * 12.0);
		float cone_w = mix(body_r * (is_cm ? 0.95 : 1.15), 0.02, pow(pt, 0.78)) * flick;
		float plume_mask = smoothstep(cone_w + 0.09, 0.0, ay) * pow(1.0 - pt, 1.15);
		float core_mask = smoothstep(cone_w * 0.48 + 0.03, 0.0, ay) * pow(1.0 - pt, 1.65);
		// Mach-diamond shimmer along exhaust axis
		float mach = 0.85 + 0.15 * sin(pt * 22.0 - phase * 18.0);

		vec3 hot_white = vec3(1.0, 0.98, 0.90);
		vec3 plume_tint = is_cm ? vec3(0.45, 1.0, 0.72) : mix(COLOR.rgb, vec3(1.0, 0.68, 0.24), 0.55);
		vec3 plume_rgb = mix(plume_tint, hot_white, clamp(core_mask * 1.15 + (1.0 - pt) * 0.45, 0.0, 1.0));
		plume_rgb *= hdr * mach * (0.85 + core_mask * 0.95);

		float pa = clamp(plume_mask * 0.96, 0.0, 1.0);
		if (pa > 0.01) {
			// Composite plume cleanly behind/around nozzle lip
			final_rgb = final_rgb * final_a + plume_rgb * pa * (1.0 - final_a * 0.45);
			final_a = max(final_a, pa);
		}
	}

	if (final_a <= 0.015) {
		discard;
	}
	COLOR = vec4(final_rgb, clamp(final_a, 0.0, 1.0));
}
