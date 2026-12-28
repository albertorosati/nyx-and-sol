shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 shaft_color : source_color = vec4(0.96, 0.80, 0.48, 1.0);
uniform float peak_alpha : hint_range(0.0, 0.38) = 0.27;
uniform float ray_density : hint_range(2.0, 6.0) = 3.5;

void fragment() {
	// Dissolvenza morbida su tutti e 4 i lati puramente via UV (100% visibile su Android GLES3)
	float fade_x = smoothstep(0.0, 0.32, UV.x) * smoothstep(1.0, 0.68, UV.x);
	float fade_top = smoothstep(0.0, 0.11, UV.y);
	float fade_bot = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.32);

	// Striature diagonali delicate tipo infissi finestra + lieve respiro atmosferico
	float t = mod(TIME * 0.12, 62.8318);
	float diag = (UV.x - 0.5) * ray_density + UV.y * 0.42;
	float muntin_rays = 0.74 + 0.26 * sin(diag * 6.283185 + sin(t + UV.y * 2.2) * 0.32);
	float shimmer = 0.90 + 0.10 * sin(UV.x * 10.5 - t * 1.35) * cos(UV.y * 4.5 + t * 0.85);

	// Nucleo leggermente piu luminoso vicino al vetro, strettamente <= 1.0
	float core_lift = mix(0.86, 1.0, clamp(1.0 - UV.y * 0.65, 0.0, 1.0));
	ALBEDO = clamp(shaft_color.rgb * core_lift, vec3(0.0), vec3(0.98));

	float a = fade_x * fade_top * fade_bot * muntin_rays * shimmer * peak_alpha;
	ALPHA = clamp(a, 0.0, 0.36);
}
