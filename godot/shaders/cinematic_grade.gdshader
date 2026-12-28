shader_type canvas_item;
render_mode unshaded, blend_mix;

// Grana 35mm setosa + trama carta delicata + vignettatura cinema morbida.
// 100% compatibile Desktop Forward+ e Android GLES3 (ZERO hint_screen_texture).
// - Niente puntini bianchi "neve TV": distribuzione morbida gaussiana da due hash @ 12 fps (~2.0 px).
// - Opacita grana delicata (0.045-0.06) + fibra carta statica (0.022).
// - Vignettatura pulita (0.0 fino al 62% dal centro, max 0.32 agli angoli estremi).

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.052;
uniform float paper_strength : hint_range(0.0, 0.06) = 0.022;
uniform float vignette_strength : hint_range(0.0, 0.45) = 0.30;

float hash21(vec2 p) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float hash_grain(vec2 p, float frame_seed) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(12.9898, 78.233)) + frame_seed * 41.317) * 43758.5453);
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.0, 0.96);
	float dist = length(centered) * 2.0;

	// 1) Grana 35mm morbida da media di due hash (curva centrata, zero picchi bianchi violenti)
	float frame_step = mod(floor(TIME * 12.0), 120.0);
	vec2 cell = floor(FRAGCOORD.xy / 2.0);
	float r1 = hash_grain(cell, frame_step);
	float r2 = hash_grain(cell + vec2(37.3, 19.7), frame_step + 23.0);
	float soft_raw = (r1 + r2) * 0.5 - 0.5;
	// Curva morbida smorzata agli estremi: niente sale e pepe bianco sul buio
	float mag = smoothstep(0.04, 0.44, abs(soft_raw)) * 0.82;

	// Toni integrati nella palette dell'epoca (mai bianco #ffffff puro)
	vec3 light_tone = mix(vec3(0.68, 0.56, 0.44), vec3(0.42, 0.56, 0.72), timeline);
	vec3 dark_tone = mix(vec3(0.10, 0.048, 0.058), vec3(0.040, 0.072, 0.125), timeline);
	bool is_pos = soft_raw >= 0.0;
	vec3 grain_rgb = is_pos ? light_tone : dark_tone;
	float grain_a = mag * grain_strength * (is_pos ? 0.72 : 1.05);

	// 2) Morbida fibra carta/lino statica (0.022)
	vec2 paper_cell = floor(FRAGCOORD.xy / 2.0);
	float h_fiber = hash21(vec2(paper_cell.x * 0.25, paper_cell.y));
	float v_fiber = hash21(vec2(paper_cell.x, paper_cell.y * 0.25) + vec2(19.1, 47.3));
	float weave_raw = (h_fiber + v_fiber) * 0.5 - 0.5;
	float weave_mag = smoothstep(0.06, 0.42, abs(weave_raw));
	vec3 paper_rgb = weave_raw >= 0.0
		? mix(vec3(0.66, 0.56, 0.46), vec3(0.40, 0.52, 0.68), timeline)
		: mix(vec3(0.11, 0.055, 0.065), vec3(0.045, 0.080, 0.135), timeline);
	float paper_a = weave_mag * paper_strength * (weave_raw >= 0.0 ? 0.70 : 0.96);

	float tex_a = clamp(grain_a + paper_a * (1.0 - grain_a), 0.0, 0.085);
	vec3 tex_rgb = tex_a > 0.0005
		? (grain_rgb * grain_a + paper_rgb * paper_a * (1.0 - grain_a)) / tex_a
		: grain_rgb;

	// 3) Vignettatura elegante: 0.0 fino al 62% dal centro, max 0.32 agli angoli estremi
	float vig_mask = smoothstep(0.62, 1.38, dist);
	float vig_a = vig_mask * vig_mask * clamp(vignette_strength, 0.0, 0.32);
	vec3 vig_rgb = mix(vec3(0.11, 0.048, 0.064), vec3(0.036, 0.066, 0.125), timeline);

	float out_a = vig_a + tex_a * (1.0 - vig_a);
	vec3 out_rgb = out_a > 0.0005
		? (vig_rgb * vig_a + tex_rgb * tex_a * (1.0 - vig_a)) / out_a
		: vig_rgb;

	COLOR = vec4(clamp(out_rgb, vec3(0.0), vec3(0.85)), clamp(out_a, 0.0, 0.38));
}
