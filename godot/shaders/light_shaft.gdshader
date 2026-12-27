shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 shaft_color : source_color = vec4(1.0, 0.74, 0.42, 0.14);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float fade_length : hint_range(0.5, 2.5) = 1.45;

void fragment() {
	float vertical = 1.0 - smoothstep(0.05, 1.0, UV.y);
	vertical *= exp(-UV.y * fade_length);

	float center_x = 1.0 - smoothstep(0.34, 0.50, abs(UV.x - 0.5));
	float edge_soft = pow(center_x, 1.55);

	float vein = 0.92 + 0.08 * sin(UV.x * 18.0 + UV.y * 5.0);
	float alpha = clamp(shaft_color.a * vertical * edge_soft * vein, 0.0, 0.16);
	vec3 color = clamp(shaft_color.rgb, vec3(0.0), vec3(1.0));

	ALBEDO = color;
	ALPHA = alpha;
}
