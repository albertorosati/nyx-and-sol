shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;

// Proiezione leggera animata di ombre e luce liquida della pioggia sui vetri (2056, GLES3/WebGL2 safe).
uniform vec4 caustic_color : source_color = vec4(0.42, 0.62, 0.86, 1.0);
uniform float peak_alpha : hint_range(0.0, 0.14) = 0.11;
uniform float speed : hint_range(0.1, 2.0) = 0.55;
uniform float density : hint_range(2.0, 12.0) = 5.5;

void fragment() {
	vec2 uv = UV;
	float edge_x = smoothstep(0.0, 0.26, uv.x) * smoothstep(1.0, 0.74, uv.x);
	float edge_y = smoothstep(0.0, 0.26, uv.y) * smoothstep(1.0, 0.74, uv.y);
	float mask = edge_x * edge_y;

	float t = TIME * speed;
	float w1 = sin(uv.x * density * 3.14159 + sin(uv.y * 4.2 - t * 1.4) * 1.35 + t * 0.65);
	float w2 = sin(uv.x * (density * 1.75) * 3.14159 - cos(uv.y * 5.8 - t * 1.9) * 1.15 - t * 0.45);
	float streak = smoothstep(0.32, 0.96, 0.5 + 0.5 * (w1 * 0.62 + w2 * 0.38));

	float drop_band = 0.5 + 0.5 * sin(uv.y * 14.0 - t * 2.6 + uv.x * 6.0);
	float caustic = streak * mix(0.55, 1.0, drop_band);

	ALBEDO = caustic_color.rgb;
	ALPHA = clamp(caustic * mask * peak_alpha, 0.0, 0.14);
}
