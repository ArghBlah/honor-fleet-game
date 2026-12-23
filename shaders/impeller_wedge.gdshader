shader_type canvas_item;
render_mode blend_add, unshaded;

// Build 290: Sleek, narrow curved Honorverse impeller gravitational-shimmer ribbons.
// Hugs the outer wedge planes while leaving the hull interior completely clear.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = thrust intensity (0..1, >1.0 when Overthrusting)
//   y = anim phase (driven by g.game_time so paused mode stays 100% still)
//   z = roll stress (0..1 while wedge_roll_left > 0)
//   w = HDR boost (1.0..2.2)

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float thrust = clamp(v_custom.x, 0.0, 1.6);
	float phase = v_custom.y;
	float roll_stress = clamp(v_custom.z, 0.0, 1.0);
	float hdr = max(0.5, v_custom.w);

	if (thrust <= 0.02) {
		discard;
	}

	float ay = abs(d.y);
	if (ay < 0.34) {
		discard;
	}

	// Curved outer wedge sheet geometry tapering gently toward bow and stern
	float x_env = smoothstep(0.94, 0.42, abs(d.x));
	float curve_y = 0.50 + 0.14 * (1.0 - d.x * d.x * 0.72);
	float dist = abs(ay - curve_y);

	// Two razor-crisp concentric gravitational shimmer filaments instead of wide blurry bars
	float inner_arc = exp(-pow(dist / 0.044, 2.0));
	float outer_arc = exp(-pow((ay - (curve_y + 0.115)) / 0.036, 2.0)) * 0.55;
	// Subtle brighter anchor glints aligned over fore/aft impeller hammerheads
	float node_x = max(exp(-pow((d.x - 0.52) / 0.20, 2.0)), exp(-pow((d.x + 0.54) / 0.22, 2.0)));

	float wave_spd = 3.2 + thrust * 2.8 + roll_stress * 4.2;
	float ripple = 0.76 + 0.24 * sin(d.x * 16.0 - phase * wave_spd);
	float energy = x_env * (inner_arc + outer_arc) * (0.62 + node_x * 0.58) * ripple;

	float ot_boost = thrust > 1.02 ? (1.0 + (thrust - 1.0) * 1.1) : 1.0;
	float intensity = energy * clamp(0.28 + thrust * 0.42, 0.0, 1.0) * ot_boost;
	if (intensity <= 0.01) {
		discard;
	}

	vec3 col = COLOR.rgb;
	if (thrust > 1.02 || roll_stress > 0.1) {
		col = mix(col, vec3(1.0, 0.88, 0.54), clamp(max((thrust - 1.0) * 1.4, roll_stress * 0.65), 0.0, 0.82));
	}
	float a = clamp(intensity * COLOR.a, 0.0, 0.78);
	COLOR = vec4(col * hdr * intensity, a);
}
