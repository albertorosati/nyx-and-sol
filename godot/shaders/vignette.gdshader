shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float strength : hint_range(0.0, 0.28) = 0.18;
uniform float softness : hint_range(0.2, 1.2) = 0.62;
uniform vec4 tint : source_color = vec4(0.03, 0.022, 0.025, 1.0);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.08;
	float vig = smoothstep(0.48, 0.50 + softness, length(uv));
	vec3 color = mix(tint.rgb, vec3(0.018, 0.032, 0.055), timeline);
	COLOR = vec4(color, vig * strength);
}
