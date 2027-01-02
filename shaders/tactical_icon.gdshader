shader_type canvas_item;
render_mode unshaded;

// Phase 2 (Build 422): Analytical SDF shader rendering ALL 6 Tier-2 Honorverse/NATO
// tactical class icons in a SINGLE MultiMeshInstance2D draw call.
// Quad is oriented with ship facing (+X forward, +Y starboard).
//
// INSTANCE_CUSTOM:
//   x = shape_idx (0=SD/DN/BB, 1=CLAC, 2=BC/CA/CL, 3=DD/FF, 4=LAC, 5=STN)
//   y = hull_frac (0..1)
//   z = quad_half_px (half-size of quad in screen pixels)
//   w = flags (>= 0.5 draws forward heading tick)

varying vec4 v_custom;

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(0.0001, dot(ba, ba)), 0.0, 1.0);
	return length(pa - ba * h);
}

float sd_tri_sign(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a;
	vec2 e1 = c - b;
	vec2 e2 = a - c;
	vec2 v0 = p - a;
	vec2 v1 = p - b;
	vec2 v2 = p - c;
	float d = min(min(sd_seg(p, a, b), sd_seg(p, b, c)), sd_seg(p, c, a));
	float s0 = e0.x * v0.y - e0.y * v0.x;
	float s1 = e1.x * v1.y - e1.y * v1.x;
	float s2 = e2.x * v2.y - e2.y * v2.x;
	float inside = (s0 >= 0.0 && s1 >= 0.0 && s2 >= 0.0) || (s0 <= 0.0 && s1 <= 0.0 && s2 <= 0.0) ? -1.0 : 1.0;
	return d * inside;
}

float sd_quad_sym(vec2 p, float fwd_x, float aft_x, float side_y, float notch_x) {
	// Symmetric arrow/chevron/diamond around +X axis
	vec2 q = vec2(p.x, abs(p.y));
	vec2 v0 = vec2(fwd_x, 0.0);
	vec2 v1 = vec2(aft_x, side_y);
	vec2 v2 = vec2(notch_x, 0.0);
	return sd_tri_sign(q, v0, v1, v2);
}

float sd_diamond(vec2 p, float fwd_x, float aft_x, float side_y) {
	vec2 q = vec2(p.x, abs(p.y));
	vec2 v0 = vec2(fwd_x, 0.0);
	vec2 v1 = vec2(0.0, side_y);
	vec2 v2 = vec2(aft_x, 0.0);
	return sd_tri_sign(q, v0, v1, v2);
}

float sd_octagon(vec2 p, float r) {
	vec2 ap = abs(p);
	float k = 0.9238795; // cos(pi/8)
	float d = max(max(ap.x, ap.y), (ap.x + ap.y) * 0.7071068) - r * k;
	return d;
}

void vertex() {
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	int shape_id = int(clamp(floor(v_custom.x + 0.5), 0.0, 5.0));
	float hull_frac = clamp(v_custom.y, 0.0, 1.0);
	float quad_half_px = max(8.0, v_custom.z);
	float show_tick = v_custom.w;

	// Scale local space to match TacticalMapDrawOps._draw_class_symbol() with icon_scale = 1.5
	vec2 q = (UV * 2.0 - vec2(1.0)) * (quad_half_px / 1.5);
	float aa = 0.65;

	vec3 fill_rgb = vec3(0.03, 0.06, 0.10);
	float fill_a = 0.92;
	vec3 rim_rgb = COLOR.rgb;
	vec3 out_rgb = vec3(0.0);
	float out_a = 0.0;

	if (shape_id == 5) {
		// STN: octagon + center pip
		float d = sd_octagon(q, 10.0);
		float fm = smoothstep(aa, -aa, d);
		float rm = smoothstep(aa, -aa, abs(d) - 0.85);
		float pm = smoothstep(aa, -aa, length(q) - 3.0);
		float a_f = fm * fill_a;
		out_rgb = mix(out_rgb, fill_rgb, a_f);
		out_a = max(out_a, a_f);
		float a_r = max(rm, pm) * COLOR.a;
		out_rgb = mix(out_rgb, rim_rgb, a_r);
		out_a = max(out_a, a_r);
	} else if (shape_id == 1) {
		// CLAC: broad diamond + twin flight-deck ticks
		float d = sd_diamond(q, 11.0, -8.36, 7.92);
		float fm = smoothstep(aa, -aa, d);
		float rm = smoothstep(aa, -aa, abs(d) - 0.88);
		float t1 = sd_seg(vec2(q.x, abs(q.y)), vec2(2.75, 4.95), vec2(-3.85, 4.95)) - 0.62;
		float tm = smoothstep(aa, -aa, t1);
		float a_f = fm * fill_a;
		out_rgb = mix(out_rgb, fill_rgb, a_f);
		out_a = max(out_a, a_f);
		float a_r = max(rm, tm) * COLOR.a;
		out_rgb = mix(out_rgb, rim_rgb, a_r);
		out_a = max(out_a, a_r);
	} else if (shape_id == 0) {
		// SD/DN/BB: bold heavy chevron + core pip
		float d = sd_quad_sym(q, 11.5, -6.325, 8.74, -1.84);
		float fm = smoothstep(aa, -aa, d);
		float rm = smoothstep(aa, -aa, abs(d) - 0.92);
		float pm = smoothstep(aa, -aa, length(q - vec2(1.4, 0.0)) - 2.7);
		float a_f = fm * fill_a;
		out_rgb = mix(out_rgb, fill_rgb, a_f);
		out_a = max(out_a, a_f);
		float a_r = max(rm, pm) * COLOR.a;
		out_rgb = mix(out_rgb, rim_rgb, a_r);
		out_a = max(out_a, a_r);
	} else if (shape_id == 4) {
		// LAC: triple nested micro-chevrons
		float md = 100.0;
		for (int li = -1; li <= 1; li++) {
			float fl = float(li);
			vec2 off = vec2(-abs(fl) * 3.0, fl * 4.4);
			vec2 tip = off + vec2(4.65, 0.0);
			vec2 pl = off + vec2(-2.79, -3.224);
			vec2 pr = off + vec2(-2.79, 3.224);
			md = min(md, min(sd_seg(q, pl, tip), sd_seg(q, tip, pr)));
		}
		float lm = smoothstep(aa, -aa, md - 0.72);
		float a_r = lm * COLOR.a;
		out_rgb = rim_rgb;
		out_a = a_r;
	} else if (shape_id == 2) {
		// BC/CA/CL: crisp diamond-chevron
		float d = sd_diamond(q, 9.5, -6.46, 5.7);
		float fm = smoothstep(aa, -aa, d);
		float rm = smoothstep(aa, -aa, abs(d) - 0.80);
		float a_f = fm * fill_a;
		out_rgb = mix(out_rgb, fill_rgb, a_f);
		out_a = max(out_a, a_f);
		float a_r = rm * COLOR.a;
		out_rgb = mix(out_rgb, rim_rgb, a_r);
		out_a = max(out_a, a_r);
	} else {
		// DD/FF: tight dart chevron
		float d = sd_quad_sym(q, 7.6, -4.94, 4.864, -1.824);
		float fm = smoothstep(aa, -aa, d);
		float rm = smoothstep(aa, -aa, abs(d) - 0.72);
		float a_f = fm * fill_a;
		out_rgb = mix(out_rgb, fill_rgb, a_f);
		out_a = max(out_a, a_f);
		float a_r = rm * COLOR.a;
		out_rgb = mix(out_rgb, rim_rgb, a_r);
		out_a = max(out_a, a_r);
	}

	// Forward heading tick
	if (show_tick >= 0.5 && shape_id != 5) {
		float td = sd_seg(q, vec2(12.0, 0.0), vec2(17.5, 0.0)) - 0.65;
		float tm = smoothstep(aa, -aa, td) * 0.62 * COLOR.a;
		out_rgb = mix(out_rgb, rim_rgb, tm);
		out_a = max(out_a, tm);
	}

	// Compact symmetric aft/flank hull integrity arc when damaged (< 99%)
	if (hull_frac < 0.99) {
		float r = length(q);
		float ang = abs(atan(q.y, -q.x)); // 0 at stern, PI at bow
		float max_ang = 2.05 * clamp(hull_frac, 0.06, 1.0);
		float arc_d = abs(r - 13.5) - 0.95;
		if (ang <= max_ang) {
			float am = smoothstep(aa, -aa, arc_d) * 0.92 * COLOR.a;
			vec3 dmg_rgb = hull_frac >= 0.6 ? vec3(0.32, 0.92, 0.56) : (hull_frac >= 0.3 ? vec3(1.0, 0.78, 0.24) : vec3(1.0, 0.30, 0.25));
			out_rgb = mix(out_rgb, dmg_rgb, am);
			out_a = max(out_a, am);
		}
	}

	if (out_a <= 0.01) {
		discard;
	}
	COLOR = vec4(out_rgb, out_a);
}
