shader_type canvas_item;
render_mode unshaded, blend_mix;

// Overlay 2D cinematografico 100% compatibile Desktop + Android GLES3 (ZERO hint_screen_texture).
// 1) Grana pellicola 35mm croccante ad alto micro-contrasto (celle FRAGCOORD / 2.2 a 12 fps):
//    nessun velo grigio uniforme, non solleva la luminosita media delle ombre.
// 2) Trama carta/lino statica finissima (0.035).
// 3) Vignettatura ellittica da film: 55% centrale pulito (alpha 0.0), fino a 0.48-0.56 agli angoli.

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.22) = 0.13;
uniform float paper_strength : hint_range(0.0, 0.08) = 0.035;
uniform float vignette_strength : hint_range(0.0, 0.65) = 0.52;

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

	// 1) Grana 35mm organica ad alto micro-contrasto, indipendente dalla densita schermo (2.2 px) a 12 fps
	float frame_step = mod(floor(TIME * 12.0), 120.0);
	vec2 cell = floor(FRAGCOORD.xy / 2.2);
	float r1 = hash_grain(cell, frame_step);
	float r2 = hash_grain(cell + vec2(31.7, 17.3), frame_step + 29.0);
	// Distribuzione triangolare centrata su 0.0 -> curva di micro-contrasto senza velo grigio piatto
	float raw = (r1 + r2) * 0.5 - 0.5;
	float mag = pow(clamp(abs(raw) * 2.0, 0.0, 1.0), 1.48);

	vec3 light_speck = mix(vec3(0.95, 0.87, 0.72), vec3(0.72, 0.84, 0.97), timeline);
	vec3 dark_speck = mix(vec3(0.045, 0.025, 0.020), vec3(0.015, 0.028, 0.068), timeline);
	bool is_bright = raw >= 0.0;
	vec3 grain_rgb = is_bright ? light_speck : dark_speck;
	// Granelli scuri leggermente piu presenti dei chiari cosi la luminanza media delle ombre non si alza mai
	float grain_a = mag * grain_strength * (is_bright ? 0.74 : 1.08);

	// 2) Trama carta/lino statica finissima
	vec2 linen_cell = floor(FRAGCOORD.xy / 2.0);
	float h_thread = hash21(vec2(linen_cell.x * 0.25, linen_cell.y));
	float v_thread = hash21(vec2(linen_cell.x, linen_cell.y * 0.25) + vec2(19.1, 47.3));
	float weave_raw = (h_thread * 0.5 + v_thread * 0.5) - 0.5;
	float weave_mag = pow(clamp(abs(weave_raw) * 2.0, 0.0, 1.0), 1.35);
	vec3 paper_rgb = weave_raw >= 0.0
		? mix(vec3(0.90, 0.82, 0.68), vec3(0.68, 0.78, 0.92), timeline)
		: mix(vec3(0.06, 0.035, 0.028), vec3(0.02, 0.036, 0.078), timeline);
	float paper_a = weave_mag * paper_strength * (weave_raw >= 0.0 ? 0.68 : 0.96);

	float tex_a = clamp(grain_a + paper_a * (1.0 - grain_a), 0.0, 0.16);
	vec3 tex_rgb = tex_a > 0.0005
		? (grain_rgb * grain_a + paper_rgb * paper_a * (1.0 - grain_a)) / tex_a
		: grain_rgb;

	// 3) Vignettatura ellittica da film: 55% centrale completamente pulito (alpha 0.0) -> 0.48-0.56 agli angoli
	float vig_mask = smoothstep(0.55, 1.36, dist);
	float vig_a = vig_mask * vig_mask * vignette_strength;
	vec3 vig_rgb = mix(vec3(0.038, 0.020, 0.016), vec3(0.012, 0.022, 0.055), timeline);

	float out_a = vig_a + tex_a * (1.0 - vig_a);
	vec3 out_rgb = out_a > 0.0005
		? (vig_rgb * vig_a + tex_rgb * tex_a * (1.0 - vig_a)) / out_a
		: vig_rgb;

	COLOR = vec4(clamp(out_rgb, vec3(0.0), vec3(0.95)), clamp(out_a, 0.0, 0.62));
}
