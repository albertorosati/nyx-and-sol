shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 ghost_color : source_color = vec4(0.45, 0.72, 1.0, 1.0);
uniform float rim_power : hint_range(1.0, 5.0) = 2.2;
uniform float base_alpha : hint_range(0.05, 0.6) = 0.24;
uniform float pulse_speed : hint_range(0.5, 6.0) = 2.4;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float pulse = 0.88 + 0.12 * sin(TIME * pulse_speed);
	ALBEDO = ghost_color.rgb * (1.25 + fresnel * 1.4) * pulse;
	ALPHA = clamp((base_alpha + fresnel * 0.72) * pulse, 0.0, 0.88);
}
