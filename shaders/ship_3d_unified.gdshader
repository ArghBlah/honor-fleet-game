shader_type spatial;
render_mode cull_back;

// Phase 2 (Build 422): Unified 1-surface PBR + Baked BVHTree AO + Emissive + Battle Damage
// shader for all 53 MultiMeshInstance3D warships, stations, and escape pods.
//
// Vertex layout (baked into every .glb):
//   COLOR_0.rgb = linear base albedo (armor) OR linear emission color (lights/windows/impellers)
//   COLOR_0.a   = BVHTree crevice AO (0.54..1.0) on armor; 1.0 on emissive
//   UV          = box-projected naval trim sheet UV ((0,0) on escape pod skips trim)
//   UV2         = (metallic, roughness) on armor; (-emit_strength, 0.0) on emissive
//
// INSTANCE_CUSTOM:
//   x = hull_frac (0..1)
//   y = hit_flash (0..1)
//   z = stealth_dim (0..1)
//   w = dmg_seed

uniform sampler2D trim_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D trim_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D trim_orm_tex : filter_linear_mipmap, repeat_enable;
uniform float sim_time = 0.0;
uniform float hdr_emit_scale = 1.0;
uniform float reduce_flashes = 0.0;

varying vec3 v_obj_pos;
varying vec4 v_custom;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

void vertex() {
	v_obj_pos = VERTEX;
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	float hull_frac = clamp(v_custom.x, 0.0, 1.0);
	float hit_flash = clamp(v_custom.y, 0.0, 1.0);
	float stealth_dim = clamp(v_custom.z, 0.0, 1.0);
	float dmg_seed = v_custom.w;

	if (UV2.x < -0.01) {
		// Emissive path: impellers, bridge viewports, warm deck windows, nav lights, pod beacon
		float e_str = -UV2.x;
		float pwr_mult = 1.0 - stealth_dim * 0.72;
		if (hull_frac < 0.35) {
			float flk = 0.62 + 0.38 * sin(sim_time * 17.0 + dmg_seed * 4.3);
			pwr_mult *= flk;
		}
		ALBEDO = vec3(0.02);
		METALLIC = 0.0;
		ROUGHNESS = 0.45;
		vec3 emit = COLOR.rgb * e_str * hdr_emit_scale * pwr_mult;
		if (hit_flash > 0.02) {
			float eff_hf = reduce_flashes > 0.5 ? min(hit_flash, 0.25) : hit_flash;
			emit = mix(emit, vec3(1.0, 0.88, 0.64) * 1.5, clamp(eff_hf * 0.82, 0.0, 0.85));
		}
		EMISSION = emit;
	} else {
		// Armored hull path: linear vertex base albedo + crevice AO + shared trim sheet
		float has_trim = step(0.00001, dot(UV, UV));
		vec3 trim_alb = has_trim > 0.5 ? texture(trim_albedo_tex, UV).rgb : vec3(1.0);
		vec3 trim_orm = has_trim > 0.5 ? texture(trim_orm_tex, UV).rgb : vec3(1.0, 1.0, 1.0);
		float ao_v = clamp(COLOR.a, 0.45, 1.0);
		vec3 alb = COLOR.rgb * mix(vec3(1.0), trim_alb, 0.85 * has_trim) * ao_v;
		float met = clamp(UV2.x, 0.0, 1.0);
		float rgh = clamp(UV2.y * mix(1.0, 1.18 * trim_orm.g, 0.70 * has_trim), 0.24, 0.88);
		vec3 emit = vec3(0.0);

		if (has_trim > 0.5) {
			NORMAL_MAP = texture(trim_normal_tex, UV).rgb;
			NORMAL_MAP_DEPTH = 0.52;
			AO = mix(1.0, trim_orm.r, 0.45);
			AO_LIGHT_AFFECT = 0.45;
		}

		if (stealth_dim > 0.01) {
			alb = mix(alb, vec3(0.03, 0.06, 0.11), stealth_dim * 0.42);
		}

		// Inline single-pass procedural battle damage (scorch -> molten breaches -> crippled arcs)
		float dmg = clamp((0.86 - hull_frac) / 0.86, 0.0, 1.0);
		if (dmg > 0.01) {
			vec3 p = v_obj_pos * 10.5 + vec3(dmg_seed * 3.7, dmg_seed * 1.9, dmg_seed * 5.3);
			float n1 = vnoise(p);
			float n2 = vnoise(p * 2.35 + vec3(4.1, 1.7, 2.9));
			float blotch = n1 * 0.65 + n2 * 0.35;

			float scorch_thresh = mix(0.66, 0.38, dmg);
			float scorch = smoothstep(scorch_thresh, scorch_thresh + 0.11, blotch);
			if (scorch > 0.01) {
				float sa = clamp(scorch * (0.36 + 0.56 * dmg), 0.0, 1.0);
				alb = mix(alb, vec3(0.045, 0.035, 0.032), sa);
				rgh = mix(rgh, 0.90, sa * 0.65);
			}

			float breach_lvl = clamp((0.62 - hull_frac) / 0.62, 0.0, 1.0);
			if (breach_lvl > 0.01) {
				float b_thresh = mix(0.69, 0.54, breach_lvl);
				float breach = smoothstep(b_thresh, b_thresh + 0.08, blotch);
				float pulse = 0.74 + 0.26 * sin(sim_time * 4.5 + n1 * 18.0 + dmg_seed);
				if (breach > 0.01) {
					vec3 ember = mix(vec3(0.95, 0.26, 0.04), vec3(1.0, 0.76, 0.24), breach) * pulse * 1.75;
					float ba = clamp(breach * (0.55 + 0.40 * breach_lvl), 0.0, 1.0);
					emit += ember * ba * hdr_emit_scale;
				}
			}

			float crit_lvl = clamp((0.35 - hull_frac) / 0.35, 0.0, 1.0);
			if (crit_lvl > 0.01) {
				float t_step = floor(sim_time * 9.0 + dmg_seed * 4.0);
				float arc_n = vnoise(v_obj_pos * 19.0 + vec3(t_step * 2.3, t_step * 1.1, dmg_seed));
				float burst_gate = step(0.65, fract(sin(t_step * 12.9898 + dmg_seed) * 43758.5453));
				float spark = smoothstep(0.74, 0.85, arc_n) * burst_gate * crit_lvl;
				if (spark > 0.01) {
					emit += vec3(0.70, 0.93, 1.0) * 2.1 * clamp(spark, 0.0, 1.0) * hdr_emit_scale;
				}
			}
		}

		if (hit_flash > 0.02) {
			float eff_hf = reduce_flashes > 0.5 ? min(hit_flash, 0.25) : hit_flash;
			float hf = clamp(eff_hf * 0.82, 0.0, 0.85);
			alb = mix(alb, vec3(1.0, 0.88, 0.64), hf * 0.55);
			emit += vec3(1.0, 0.88, 0.64) * (hf * 1.25 * hdr_emit_scale);
		}

		ALBEDO = alb;
		METALLIC = met;
		ROUGHNESS = rgh;
		EMISSION = emit;
	}
}
