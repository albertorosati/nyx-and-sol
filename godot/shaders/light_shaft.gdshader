shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Fasci volumetrici ampi e setosi 100% basati su UV (zero spigoli poligonali, zero dot(NORMAL, VIEW)).
// Compatibile Desktop Forward+ e Android GLES3, RGB sempre <= 0.98.

uniform vec4 shaft_color : source_color = vec4(0.96, 0.80, 0.48, 1.0);
uniform float peak_alpha : hint_range(0.0, 0.36) = 0.28;
uniform float ray_density : hint_range(2.0, 6.0) = 3.4;

void fragment() {
	// Sfumatura rigorosa su tutti e 4 i lati puramente via smoothstep UV
	float fade_x = smoothstep(0.0, 0.34, UV.x) * smoothstep(1.0, 0.66, UV.x);
	float fade_top = smoothstep(0.0, 0.13, UV.y);
	float fade_bot = smoothstep(0.92, 0.22, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.35);

	// Striature lente animate a TIME * 0.08 che simulano montanti e aria viva nel fascio
	float t = mod(TIME * 0.08, 62.8318);
	float diag = (UV.x - 0.5) * ray_density + UV.y * 0.36;
	float muntin_rays = 0.72 + 0.28 * sin(diag * 6.283185 + sin(t + UV.y * 2.0) * 0.34);
	float drift_streaks = 0.86 + 0.14 * sin((UV.x * 8.5 - t * 1.4) + cos(UV.y * 3.8 + t * 0.9) * 0.65);

	// Nucleo morbido vicino al vetro senza bruciare i bianchi
	float core_lift = mix(0.86, 1.0, clamp(1.0 - UV.y * 0.62, 0.0, 1.0));
	ALBEDO = clamp(shaft_color.rgb * core_lift, vec3(0.0), vec3(0.98));

	float a = fade_x * fade_top * fade_bot * muntin_rays * drift_streaks * peak_alpha;
	ALPHA = clamp(a, 0.0, 0.34);
}
