shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 shaft_color : source_color = vec4(1.0, 0.74, 0.42, 0.28);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float fade_length : hint_range(0.5, 2.5) = 1.45;
uniform float phase : hint_range(0.0, 6.283185) = 0.0;

void fragment() {
	float vertical = smoothstep(0.0, 0.24, UV.y) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	vertical *= exp(-max(UV.y - 0.05, 0.0) * fade_length);

	float edge_x = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge_fresnel = pow(ndotv, 1.5);

	float slow_flow = UV.y * 3.2 - TIME * 0.08 + phase;
	float veins = 0.78
		+ 0.12 * sin(slow_flow * 3.6 + UV.x * 9.0)
		+ 0.10 * sin(slow_flow * 7.1 - UV.x * 5.0);
	float motes = 0.82 + 0.18 * sin(TIME * 0.15 + UV.x * 19.0 + UV.y * 11.0);
	float alpha = clamp(shaft_color.a * vertical * edge_x * edge_fresnel * veins * motes, 0.0, 0.34);
	vec3 color = clamp(shaft_color.rgb, vec3(0.0), vec3(1.0));

	ALBEDO = color;
	ALPHA = alpha;
}
