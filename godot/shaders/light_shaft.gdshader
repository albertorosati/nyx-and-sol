shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Fasci volumetrici ampi e setosi 100% basati su UV (zero spigoli poligonali, zero dot(NORMAL, VIEW)).
// Compatibile Desktop Forward+ e Android GLES3, RGB sempre <= 0.98.

uniform vec4 shaft_color : source_color = vec4(0.96, 0.80, 0.48, 1.0);
uniform float peak_alpha : hint_range(0.0, 0.24) = 0.13;
uniform float ray_density : hint_range(2.0, 6.0) = 3.2;

void fragment() {
	// Sfumatura ultra-morbida su tutti e 4 i lati puramente via smoothstep UV (zero bordi netti)
	float fade_x = smoothstep(0.0, 0.42, UV.x) * smoothstep(1.0, 0.58, UV.x);
	fade_x *= fade_x;
	float fade_top = smoothstep(0.0, 0.18, UV.y);
	float fade_bot = smoothstep(0.96, 0.18, UV.y) * pow(clamp(1.0 - UV.y, 0.0001, 1.0), 1.45);

	// Striature lente animate a TIME * 0.08 che simulano montanti e aria viva nel fascio
	float t = mod(TIME * 0.08, 62.8318);
	float diag = (UV.x - 0.5) * ray_density + UV.y * 0.34;
	float muntin_rays = 0.88 + 0.12 * sin(diag * 6.283185 + sin(t + UV.y * 2.0) * 0.32);
	float drift_streaks = 0.92 + 0.08 * sin((UV.x * 7.2 - t * 1.2) + cos(UV.y * 3.6 + t * 0.8) * 0.55);

	// Nucleo morbido vicino al vetro senza bruciare i bianchi
	float core_lift = mix(0.84, 1.0, clamp(1.0 - UV.y * 0.65, 0.0, 1.0));
	ALBEDO = clamp(shaft_color.rgb * core_lift, vec3(0.0), vec3(0.96));

	float a = fade_x * fade_top * fade_bot * muntin_rays * drift_streaks * peak_alpha;
	ALPHA = clamp(a, 0.0, 0.18);
}
