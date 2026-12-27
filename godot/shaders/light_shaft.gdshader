shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 shaft_color : source_color = vec4(1.0, 0.74, 0.42, 0.14);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float fade_length : hint_range(0.5, 2.5) = 1.45;

void fragment() {
	float vertical = smoothstep(0.0, 0.24, UV.y) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	vertical *= exp(-max(UV.y - 0.05, 0.0) * fade_length);

	float edge_x = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge_fresnel = pow(ndotv, 1.5);

	float vein = 0.94 + 0.06 * sin(UV.x * 14.0 + UV.y * 4.0);
	float alpha = clamp(shaft_color.a * vertical * edge_x * edge_fresnel * vein, 0.0, 0.16);
	vec3 color = clamp(shaft_color.rgb, vec3(0.0), vec3(1.0));

	ALBEDO = color;
	ALPHA = alpha;
}
