shader_type canvas_item;
render_mode blend_add, unshaded;

// Build 421 (Phase 1): Zero-copy additive Fresnel/chromatic blast shockwave ring.
// Replaces the expensive mid-frame BackBufferCopy full-viewport resolve on Apple Silicon.
// Driven by MultiMeshInstance2D INSTANCE_CUSTOM:
//   x = normalized ring thickness (0.04..0.45)
//   y = strength (0..1)
//   z = hdr_boost (1.0 in SDR, >1.2 in HDR)
//   w = unused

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
	float thick = clamp(v_custom.x, 0.05, 0.48);
	float strength = clamp(v_custom.y, 0.0, 1.5);
	float hdr = max(0.5, v_custom.z);
	float ring_r = 1.0 - thick * 0.55;
	float band = abs(r - ring_r);
	if (band >= thick) {
		discard;
	}
	float u = 1.0 - band / thick;
	float bell = u * u * (3.0 - 2.0 * u);
	float edge_sharp = pow(bell, 2.2);
	float ca = (r - ring_r) / thick;
	vec3 chroma = vec3(
		smoothstep(-0.85, 0.15, ca) * 1.15,
		1.0 - abs(ca) * 0.55,
		smoothstep(0.85, -0.15, ca) * 1.15
	);
	vec3 rgb = mix(COLOR.rgb, chroma * COLOR.rgb, 0.45) * (bell * 0.48 + edge_sharp * 0.72) * strength * hdr;
	float alpha = clamp(bell * strength * COLOR.a * 0.75, 0.0, 1.0);
	if (alpha <= 0.008) {
		discard;
	}
	COLOR = vec4(rgb, alpha);
}
