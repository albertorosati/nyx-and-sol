shader_type canvas_item;
render_mode unshaded, blend_mix;

// Doppia pellicola fotografica (1956 Kodachrome domestico / 2056 Cianotipia notturna)
// + grana 35mm fine + grana carta acquarello tattile (alpha <= 0.028, step 6 fps)
// + halation ambrata morbida (1956) / fredda d'argento (2056) + vignettatura cinema.
// 100% compatibile Desktop Forward+ e Android/Web GLES3 (ZERO hint_screen_texture).

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.030;
uniform float paper_strength : hint_range(0.0, 0.06) = 0.024;
uniform float vignette_strength : hint_range(0.0, 0.45) = 0.24;
uniform float grain_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float halation_strength : hint_range(0.0, 0.08) = 0.011;
uniform float lens_aberration : hint_range(0.0, 0.025) = 0.0;

float hash21(vec2 p) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float hash_grain(vec2 p, float frame_seed) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(12.9898, 78.233)) + frame_seed * 41.317) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.0, 0.96);
	float dist = length(centered) * 2.0;

	// 1) Grana 35mm morbida @ 12 fps (media di due hash, zero neve TV)
	float frame_step = mod(floor(TIME * 12.0), 120.0);
	vec2 cell = floor(FRAGCOORD.xy / 2.0);
	float r1 = hash_grain(cell, frame_step);
	float r2 = hash_grain(cell + vec2(37.3, 19.7), frame_step + 23.0);
	float soft_raw = (r1 + r2) * 0.5 - 0.5;
	float mag = smoothstep(0.03, 0.42, abs(soft_raw)) * 0.88;

	// Palette pellicola naturale: neutro-fresca pulita nel 1956 (zero patina arancione) vs Cianotipia notturna nel 2056
	vec3 light_tone = mix(vec3(0.74, 0.74, 0.72), vec3(0.56, 0.68, 0.82), timeline);
	vec3 dark_tone = mix(vec3(0.075, 0.086, 0.108), vec3(0.032, 0.062, 0.118), timeline);
	bool is_pos = soft_raw >= 0.0;
	vec3 grain_rgb = is_pos ? light_tone : dark_tone;
	float grain_a = mag * grain_strength * grain_enabled * (is_pos ? 0.76 : 1.04);

	// 2) Grana di carta acquarello pressata a freddo (alpha <= 0.028, leggera cadenza stop-motion 6 fps)
	float paper_step = mod(floor(TIME * 6.0), 60.0);
	vec2 paper_shift = vec2(hash21(vec2(paper_step, 3.7)), hash21(vec2(11.3, paper_step))) * 1.35;
	vec2 paper_uv = FRAGCOORD.xy * 0.095 + paper_shift;
	float tooth_coarse = value_noise(paper_uv);
	float tooth_fine = value_noise(paper_uv * 2.6 + vec2(17.3, 9.1));
	vec2 paper_cell = floor(FRAGCOORD.xy / 2.2);
	float h_fiber = hash21(vec2(paper_cell.x * 0.28, paper_cell.y));
	float v_fiber = hash21(vec2(paper_cell.x, paper_cell.y * 0.28) + vec2(19.1, 47.3));
	float paper_raw = (tooth_coarse * 0.44 + tooth_fine * 0.30 + (h_fiber + v_fiber) * 0.13) - 0.5;
	float paper_mag = smoothstep(0.04, 0.36, abs(paper_raw));
	vec3 paper_rgb = paper_raw >= 0.0
		? mix(vec3(0.74, 0.73, 0.70), vec3(0.52, 0.64, 0.78), timeline)
		: mix(vec3(0.082, 0.092, 0.116), vec3(0.034, 0.068, 0.126), timeline);
	float paper_a = clamp(paper_mag * paper_strength * grain_enabled * (paper_raw >= 0.0 ? 0.72 : 0.98), 0.0, 0.028);

	float tex_a = clamp(grain_a + paper_a * (1.0 - grain_a), 0.0, 0.10);
	vec3 tex_rgb = tex_a > 0.0005
		? (grain_rgb * grain_a + paper_rgb * paper_a * (1.0 - grain_a)) / tex_a
		: grain_rgb;

	// 3) Halation discreta: velo perla-neutro nel 1956 (zero lavatura arancione), riflesso argento sottile nel 2056
	float hal_band = smoothstep(0.18, 0.92, dist) * (1.0 - smoothstep(0.95, 1.48, dist));
	float hal_a = hal_band * mix(halation_strength, halation_strength * 0.85, timeline);
	vec3 hal_rgb = mix(vec3(0.84, 0.82, 0.78), vec3(0.50, 0.68, 0.86), timeline);

	// 4) Vignettatura elegante neutro-ardesia nel 1956 / blu di Prussia nel 2056
	float vig_mask = smoothstep(0.62, 1.38, dist);
	float vig_a = vig_mask * vig_mask * clamp(vignette_strength, 0.0, 0.30);
	vec3 vig_rgb = mix(vec3(0.055, 0.062, 0.086), vec3(0.026, 0.054, 0.112), timeline);

	// Composizione ordinata: halation -> vignettatura -> texture carta/grana
	float base_a = hal_a + vig_a * (1.0 - hal_a);
	vec3 base_rgb = base_a > 0.0005
		? (hal_rgb * hal_a + vig_rgb * vig_a * (1.0 - hal_a)) / base_a
		: vig_rgb;

	float out_a = base_a + tex_a * (1.0 - base_a);
	vec3 out_rgb = out_a > 0.0005
		? (base_rgb * base_a + tex_rgb * tex_a * (1.0 - base_a)) / out_a
		: base_rgb;

	// 5) Micro-aberrazione ottica impercettibile SOLO sui bordi estremi (zero hint_screen_texture, centro nitidissimo)
	float lens_edge = smoothstep(0.76, 1.46, dist);
	float ab_a = lens_edge * lens_edge * lens_aberration;
	float side_dir = clamp((UV.x - 0.5) * 2.0, -1.0, 1.0);
	vec3 ab_rgb = mix(vec3(0.46, 0.68, 0.88), vec3(0.88, 0.62, 0.44), side_dir * 0.5 + 0.5);

	float final_a = out_a + ab_a * (1.0 - out_a);
	vec3 final_rgb = final_a > 0.0005
		? (out_rgb * out_a + ab_rgb * ab_a * (1.0 - out_a)) / final_a
		: out_rgb;

	COLOR = vec4(clamp(final_rgb, vec3(0.0), vec3(0.86)), clamp(final_a, 0.0, 0.36));
}
