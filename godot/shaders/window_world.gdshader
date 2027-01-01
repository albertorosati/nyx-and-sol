shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float elapsed : hint_range(0.0, 1000.0) = 0.0;

void fragment() {
	float v = UV.y;
	float u = UV.x;
	vec3 past_low = vec3(0.96, 0.68, 0.36);
	vec3 past_high = vec3(0.68, 0.66, 0.62);
	vec3 future_low = vec3(0.20, 0.32, 0.52);
	vec3 future_high = vec3(0.055, 0.095, 0.18);
	vec3 low = mix(past_low, future_low, timeline);
	vec3 high = mix(past_high, future_high, timeline);
	vec3 sky = mix(low, high, smoothstep(0.05, 0.92, v));

	float sx = (u - 0.72) * 3.2;
	float sy = (v - 0.34) * 4.2;
	float mx = (u - 0.72) * 4.8;
	float my = (v - 0.30) * 5.2;
	float sun = exp(-(sx * sx) - (sy * sy));
	float moon = exp(-(mx * mx) - (my * my));
	sky += mix(vec3(sun * 0.12, sun * 0.08, sun * 0.025), vec3(moon * 0.34, moon * 0.38, moon * 0.42), timeline);

	float branch = sin((u * 18.0) + sin(v * 11.0 + elapsed * 0.16) * 1.8);
	float branch2 = sin((u * 27.0 - v * 7.0) + elapsed * 0.10);
	float branches = smoothstep(0.74, 0.94, branch * branch2);
	vec3 foliage = mix(vec3(0.16, 0.18, 0.11), vec3(0.075, 0.095, 0.12), timeline);
	sky = mix(sky, foliage, branches * smoothstep(0.12, 0.90, v) * mix(0.42, 0.30, timeline));

	float fog = sin(u * 4.0 + elapsed * 0.12) * 0.5 + 0.5;
	sky = mix(sky, vec3(0.30, 0.38, 0.50), timeline * fog * 0.10);
	ALBEDO = sky;
}
