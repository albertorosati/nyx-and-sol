shader_type spatial;
render_mode unshaded, cull_back;

// Blend fluido tra fondale matte-painting fotografico 1956 e 2056 (zero rettangoli, zero hint_screen_texture).
uniform sampler2D past_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D future_tex : source_color, filter_linear, repeat_disable;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float brightness : hint_range(0.4, 1.0) = 0.96;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform float room_index : hint_range(1.0, 4.0) = 1.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = clamp(UV, vec2(0.002), vec2(0.998));
	vec3 past_c = texture(past_tex, uv).rgb;
	vec3 fut_c = texture(future_tex, uv).rgb;
	vec3 col = mix(past_c, fut_c, timeline);
	col += vec3(0.24, 0.36, 0.52) * lightning_flash * timeline * 0.42;
	float grain = (hash21(uv * 512.0 + vec2(room_index, 1.7)) - 0.5) * 0.010;
	ALBEDO = clamp((col + vec3(grain)) * brightness, vec3(0.0), vec3(0.96));
}
