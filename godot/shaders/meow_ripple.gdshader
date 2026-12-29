shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 ring_color : source_color = vec4(1.0, 0.76, 0.34, 0.78);
uniform float softness : hint_range(0.02, 0.40) = 0.16;
uniform float alpha : hint_range(0.0, 1.0) = 0.72;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float d = length(p);
	float puff = exp(-d * d * 4.8) * smoothstep(1.0, 0.28, d);
	ALBEDO = ring_color.rgb;
	ALPHA = puff * alpha * ring_color.a;
}
