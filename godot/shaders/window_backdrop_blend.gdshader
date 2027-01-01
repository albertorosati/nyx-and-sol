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
	// Stanza 1 · 1956: finestra luminosa da tardo pomeriggio dorato-crema (2056 e altre stanze invariate)
	float r1_past = (1.0 - timeline) * (1.0 - step(1.5, room_index));
	if (r1_past > 0.001) {
		vec3 lifted_past = pow(max(past_c, vec3(0.0001)), vec3(0.56));
		vec3 sunlit_past = mix(lifted_past, vec3(0.99, 0.88, 0.62), 0.54);
		float sky_grad = smoothstep(1.0, 0.0, uv.y) * 0.14;
		past_c = mix(past_c, clamp(sunlit_past + vec3(0.14, 0.11, 0.04) * sky_grad, vec3(0.0), vec3(0.97)), r1_past);
	}
	vec3 fut_c = texture(future_tex, uv).rgb;
	vec3 col = mix(past_c, fut_c, timeline);
	col += vec3(0.24, 0.36, 0.52) * lightning_flash * timeline * 0.42;
	float grain = (hash21(uv * 512.0 + vec2(room_index, 1.7)) - 0.5) * 0.010;
	ALBEDO = clamp((col + vec3(grain)) * brightness, vec3(0.0), vec3(0.97));
}
