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
	float ang = (abs(p.x) + abs(p.y) > 0.0001) ? atan(p.y, p.x) : 0.0;
	// Profilo organico irregolare della pozzanghera (mai ovale rigido)
	float edge_r = 0.78 + 0.11 * sin(ang * 3.0 + 0.7) + 0.07 * cos(ang * 5.0 - 0.9) + 0.04 * sin(ang * 2.0 + 1.9);
	float dist = length(p);
	float mask = smoothstep(edge_r + 0.06, edge_r - 0.24, dist);
	if (mask < 0.004) {
		discard;
	}

	// Leggero alone umido scuro sul perimetro esterno + corpo vetroso semi-trasparente al centro
	float core_mask = smoothstep(edge_r - 0.02, edge_r - 0.30, dist);
	vec2 rd_raw = reflect_dir + vec2(0.0001);
	vec2 rdir = dot(rd_raw, rd_raw) > 0.000001 ? normalize(rd_raw) : vec2(0.0, -1.0);
	float win_side = clamp(dot(p, rdir) * 0.55 + 0.38, 0.0, 1.0);
	vec3 n_safe = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float fresnel = pow(max(1.0 - clamp(dot(n_safe, v_safe), 0.0, 1.0), 0.0001), 1.8);

	// 2 centri di gocce lente con cerchi concentrici morbidi animati
	float t1 = fract(TIME * 0.36);
	float d1 = length(p - vec2(-0.18, -0.14));
	float dr1 = (d1 - t1 * 0.62) * 20.0;
	float ring1 = exp(-(dr1 * dr1)) * (1.0 - t1) * smoothstep(0.0, 0.10, t1);

	float t2 = fract(TIME * 0.29 + 0.54);
	float d2 = length(p - vec2(0.22, 0.16));
	float dr2 = (d2 - t2 * 0.56) * 22.0;
	float ring2 = exp(-(dr2 * dr2)) * (1.0 - t2) * smoothstep(0.0, 0.10, t2);

	float ripples = clamp((ring1 + ring2) * 0.78, 0.0, 0.80) * core_mask;

	// Specchio lunare morbido verso la finestra + lievissimo riflesso ciano dei funghi bioluminescenti
	float moon_sheen = smoothstep(0.26, 0.90, win_side) * core_mask * (0.24 + fresnel * 0.42);
	float moon_spot = exp(-dot(p - rdir * 0.30, p - rdir * 0.30) * 6.5) * core_mask * 0.36;
	float mushroom_bounce = smoothstep(0.32, -0.35, dot(p, rdir)) * core_mask * 0.16;
	vec3 col = mix(water_deep * 0.72, water_deep, core_mask);
	col = mix(col, water_reflect, clamp(moon_sheen + moon_spot + ripples * 0.46, 0.0, 0.68));
	col = mix(col, vec3(0.24, 0.62, 0.66), mushroom_bounce);

	float alpha = mask * mix(0.24, peak_alpha, core_mask) + ripples * 0.11 + moon_spot * 0.12;
	ALBEDO = clamp(col, vec3(0.0), vec3(0.86));
	ALPHA = clamp(alpha, 0.0, 0.56);
}
