shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV;
	float diagonal = smoothstep(0.52, 0.48, abs(p.x + p.y - 1.16));
	float sheen = 0.10 * diagonal * (1.0 - timeline);
	float crack = smoothstep(0.012, 0.002, abs(sin(p.x * 8.0 + p.y * 3.0) - p.y * 0.18));
	crack *= timeline * smoothstep(0.15, 0.62, p.x);
	float corners = smoothstep(0.10, 0.48, min(min(p.x, 1.0-p.x), min(p.y, 1.0-p.y)));
	float dust = (1.0 - corners) * timeline * 0.09;
	vec3 col = vec3(0.72, 0.78, 0.86) * (sheen + dust);
	ALBEDO = col;
	ALPHA = clamp(sheen + dust + crack * 0.22, 0.0, 0.20);
}
