shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.48, 0.68, 1.0, 1.0);
uniform float alpha : hint_range(0.0, 0.4) = 0.0;
uniform float wave : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float dist = length(p);
	float breath = smoothstep(1.18, 0.18, dist) * 0.75 + 0.25;
	float ring = smoothstep(0.34, 0.02, abs(dist - (0.24 + wave * 0.62)));
	COLOR = vec4(tint.rgb, clamp(alpha * (breath + ring * 0.38), 0.0, 0.28));
}
