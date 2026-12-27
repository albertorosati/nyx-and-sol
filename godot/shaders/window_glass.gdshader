shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float elapsed : hint_range(0.0, 1000.0) = 0.0;
uniform float alpha : hint_range(0.0, 0.5) = 0.20;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec3 past_low = vec3(0.88, 0.58, 0.30);
	vec3 past_high = vec3(1.0, 0.76, 0.52);
	vec3 future_low = vec3(0.16, 0.28, 0.46);
	vec3 future_high = vec3(0.07, 0.11, 0.24);
	vec3 low = mix(past_low, future_low, timeline);
	vec3 high = mix(past_high, future_high, timeline);
	vec3 sky = mix(low, high, smoothstep(0.08, 0.92, uv.y));

	float branch = sin(uv.x * 24.0 + uv.y * 5.0 + elapsed * 0.08);
	branch += sin(uv.x * 37.0 - uv.y * 9.0 - elapsed * 0.05) * 0.45;
	float silhouettes = smoothstep(0.62, 0.92, branch);
	vec3 branch_color = mix(vec3(0.16, 0.12, 0.09), vec3(0.055, 0.09, 0.14), timeline);
	sky = mix(sky, branch_color, silhouettes * mix(0.18, 0.10, timeline));

	if (timeline > 0.5) {
		float star_a = smoothstep(0.985, 1.0, hash21(vec2(floor(uv.x * 90.0), floor(uv.y * 118.0))));
		float star_b = smoothstep(0.988, 1.0, hash21(vec2(floor(uv.x * 127.0) + 14.0, floor(uv.y * 93.0))));
		sky += vec3(0.34, 0.48, 0.78) * (star_a + star_b) * 0.28;
	}

	ALBEDO = clamp(sky, vec3(0.0), vec3(1.0));
	ALPHA = alpha;
}
