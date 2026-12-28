shader_type canvas_item;
render_mode unshaded, blend_mix;

// Overlay 2D sicuro per Desktop e Android GLES3: ZERO hint_screen_texture.
// Combina grana cinematografica 35mm animata centrata + vignetta morbida solo agli angoli.

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.075;
uniform float vignette_strength : hint_range(0.0, 0.38) = 0.28;

float hash_grain(vec2 p, float frame_seed) {
	vec2 q = mod(p, 512.0);
	return fract(sin(dot(q, vec2(12.9898, 78.233)) + frame_seed * 37.719) * 43758.5453);
}

void fragment() {
	// 1) Grana pellicola 35mm / carta illustrata (cadenza 14 fps, leggera e centrata)
	float frame_step = mod(floor(TIME * 14.0), 64.0);
	float n1 = hash_grain(floor(FRAGCOORD.xy * 0.85), frame_step);
	float n2 = hash_grain(floor(FRAGCOORD.xy * 1.45) + vec2(19.3, 7.7), frame_step + 13.0);
	float g = (n1 * 0.65 + n2 * 0.35) - 0.5;

	vec3 light_grain = mix(vec3(0.94, 0.86, 0.72), vec3(0.76, 0.85, 0.96), timeline);
	vec3 dark_grain = mix(vec3(0.10, 0.055, 0.045), vec3(0.03, 0.05, 0.11), timeline);

	vec3 grain_rgb = g >= 0.0 ? light_grain : dark_grain;
	float grain_a = abs(g) * 2.0 * grain_strength * (g >= 0.0 ? 0.62 : 0.92);

	// 2) Vignetta morbida: 0% fino al ~65% dal centro, max 0.26-0.30 solo agli angoli estremi
	vec2 centered = (UV - vec2(0.5)) * vec2(1.0, 0.94);
	float dist = length(centered) * 2.0;
	float vig_a = smoothstep(0.68, 1.36, dist) * vignette_strength;
	vec3 vig_rgb = mix(vec3(0.065, 0.035, 0.030), vec3(0.022, 0.036, 0.080), timeline);

	// Composizione alpha-over pulita (vignetta sopra grana)
	float out_a = vig_a + grain_a * (1.0 - vig_a);
	vec3 out_rgb = out_a > 0.0005
		? (vig_rgb * vig_a + grain_rgb * grain_a * (1.0 - vig_a)) / out_a
		: vig_rgb;

	COLOR = vec4(clamp(out_rgb, vec3(0.0), vec3(0.98)), clamp(out_a, 0.0, 0.40));
}
