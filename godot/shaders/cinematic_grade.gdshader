shader_type canvas_item;
render_mode unshaded, blend_mix;

// Overlay 2D leggero e sicuro per Desktop e Android GLES3 (ZERO hint_screen_texture).
// Strato 1: Grana pellicola 35mm indipendente dalla risoluzione, attenuata nelle zone scure/bordi
//           per non impastare mai i dettagli dei mobili (librerie, armadi, caminetto, poltrone).
// Strato 2: Trama carta/tela statica sottilissima.
// Strato 3: Vignetta angolare morbida e calibrata.

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.14) = 0.044;
uniform float paper_strength : hint_range(0.0, 0.08) = 0.024;
uniform float vignette_strength : hint_range(0.0, 0.38) = 0.24;

float hash21(vec2 p) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float hash_grain(vec2 p, float frame_seed) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(12.9898, 78.233)) + frame_seed * 37.719) * 43758.5453);
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.0, 0.94);
	float dist = length(centered) * 2.0;

	// Attenua la grana verso i bordi/angoli in penombra per mantenere puliti i mobili scuri
	float edge_calm = mix(1.0, 0.42, smoothstep(0.52, 1.24, dist));

	// 1) Grana pellicola 35mm animata a 14 fps (ridotta nei granelli scuri per zero effetto impastato)
	float frame_step = mod(floor(TIME * 14.0), 96.0);
	vec2 coarse_cell = floor(UV * vec2(520.0, 260.0));
	vec2 fine_cell = floor(UV * vec2(860.0, 430.0));
	float n1 = hash_grain(coarse_cell, frame_step);
	float n2 = hash_grain(fine_cell + vec2(23.7, 11.3), frame_step + 17.0);
	float g = (n1 * 0.68 + n2 * 0.32) - 0.5;

	vec3 light_grain = mix(vec3(0.94, 0.86, 0.72), vec3(0.72, 0.82, 0.94), timeline);
	vec3 dark_grain = mix(vec3(0.14, 0.08, 0.065), vec3(0.05, 0.075, 0.15), timeline);
	vec3 grain_rgb = g >= 0.0 ? light_grain : dark_grain;
	float polarity_mul = g >= 0.0 ? 0.64 : 0.76;
	float grain_a = abs(g) * 2.0 * grain_strength * polarity_mul * edge_calm;

	// 2) Trama carta/tela statica leggerissima
	vec2 paper_h = floor(UV * vec2(440.0, 95.0));
	vec2 paper_v = floor(UV * vec2(120.0, 320.0));
	vec2 paper_micro = floor(UV * vec2(360.0, 200.0));
	float weave = (hash21(paper_h) * 0.38 + hash21(paper_v) * 0.34 + hash21(paper_micro) * 0.28) - 0.5;
	vec3 paper_light = mix(vec3(0.90, 0.83, 0.72), vec3(0.70, 0.78, 0.90), timeline);
	vec3 paper_dark = mix(vec3(0.18, 0.11, 0.09), vec3(0.07, 0.10, 0.18), timeline);
	vec3 paper_rgb = weave >= 0.0 ? paper_light : paper_dark;
	float paper_a = abs(weave) * 2.0 * paper_strength * mix(1.0, 0.55, smoothstep(0.60, 1.30, dist));

	// Combina grana + trama carta
	float tex_a = clamp(grain_a + paper_a * (1.0 - grain_a), 0.0, 0.11);
	vec3 tex_rgb = tex_a > 0.0005
		? (grain_rgb * grain_a + paper_rgb * paper_a * (1.0 - grain_a)) / tex_a
		: grain_rgb;

	// 3) Vignetta morbida: 0% fino al ~70% dal centro, max 0.22-0.26 solo agli angoli estremi
	float vig_a = smoothstep(0.72, 1.40, dist) * vignette_strength;
	vec3 vig_rgb = mix(vec3(0.075, 0.042, 0.036), vec3(0.028, 0.045, 0.095), timeline);

	float out_a = vig_a + tex_a * (1.0 - vig_a);
	vec3 out_rgb = out_a > 0.0005
		? (vig_rgb * vig_a + tex_rgb * tex_a * (1.0 - vig_a)) / out_a
		: vig_rgb;

	COLOR = vec4(clamp(out_rgb, vec3(0.0), vec3(0.94)), clamp(out_a, 0.0, 0.36));
}
