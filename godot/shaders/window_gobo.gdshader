shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float elapsed : hint_range(0.0, 1000.0) = 0.0;
uniform float strength : hint_range(0.0, 0.12) = 0.055;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float wave = sin(p.x * 8.0 + elapsed * 0.42) * 0.11;
	float branch = sin((p.x + wave) * 13.0 + p.y * 5.0);
	branch += sin((p.x - wave) * 22.0 - p.y * 8.0 + elapsed * 0.30) * 0.55;
	float leaf = smoothstep(0.18, 0.92, branch);
	float muntin = smoothstep(0.018, 0.0, abs(p.x + 0.02)) + smoothstep(0.018, 0.0, abs(p.x - 0.02));
	float shade = clamp(leaf * 0.72 + muntin * 0.38, 0.0, 1.0);
	vec3 warm = vec3(0.18, 0.11, 0.055);
	vec3 cold = vec3(0.055, 0.12, 0.18);
	vec3 gobo = mix(warm, cold, timeline);
	ALBEDO = gobo;
	ALPHA = shade * strength;
}
