shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

// Pozzanghera realistica 2056: scura, vetrosa, semi-trasparente (#101b2e),
// bordi organici sfumati con smoothstep, riflesso lunare morbido verso la finestra
// e anelli concentrici animati dove cadono le gocce (100% GLES3-safe, RGB <= 1.0).

uniform vec3 water_deep : source_color = vec3(0.055, 0.098, 0.176);
uniform vec3 water_reflect : source_color = vec3(0.46, 0.66, 0.88);
uniform vec2 reflect_dir = vec2(0.0, -1.0);
uniform float peak_alpha : hint_range(0.25, 0.58) = 0.46;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float ang = atan(p.y, p.x);
	// Profilo organico irregolare della pozzanghera (mai ovale rigido)
	float edge_r = 0.78 + 0.11 * sin(ang * 3.0 + 0.7) + 0.07 * cos(ang * 5.0 - 0.9) + 0.04 * sin(ang * 2.0 + 1.9);
	float dist = length(p);
	float mask = smoothstep(edge_r + 0.06, edge_r - 0.24, dist);
	if (mask < 0.004) {
		discard;
	}

	// Leggero alone umido scuro sul perimetro esterno + corpo vetroso semi-trasparente al centro
	float core_mask = smoothstep(edge_r - 0.02, edge_r - 0.30, dist);
	vec2 rdir = normalize(reflect_dir + vec2(0.0001));
	float win_side = clamp(dot(p, rdir) * 0.55 + 0.38, 0.0, 1.0);
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.8);

	// 2 centri di gocce lente con cerchi concentrici sottili animati
	float t1 = fract(TIME * 0.42);
	float d1 = length(p - vec2(-0.18, -0.14));
	float ring1 = exp(-pow((d1 - t1 * 0.58) * 24.0, 2.0)) * (1.0 - t1) * smoothstep(0.0, 0.08, t1);

	float t2 = fract(TIME * 0.34 + 0.52);
	float d2 = length(p - vec2(0.22, 0.16));
	float ring2 = exp(-pow((d2 - t2 * 0.52) * 26.0, 2.0)) * (1.0 - t2) * smoothstep(0.0, 0.08, t2);

	float ripples = clamp((ring1 + ring2) * 0.72, 0.0, 0.75) * core_mask;

	// Riflesso lunare leggero solo sulla porzione rivolta alla finestra
	float moon_sheen = smoothstep(0.32, 0.92, win_side) * core_mask * (0.20 + fresnel * 0.36);
	vec3 col = mix(water_deep * 0.72, water_deep, core_mask);
	col = mix(col, water_reflect, clamp(moon_sheen + ripples * 0.42, 0.0, 0.62));

	float alpha = mask * mix(0.24, peak_alpha, core_mask) + ripples * 0.10;
	ALBEDO = clamp(col, vec3(0.0), vec3(0.86));
	ALPHA = clamp(alpha, 0.0, 0.54);
}
