shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform vec4 ghost_color : source_color = vec4(0.32, 0.50, 0.82, 1.0);
uniform float rim_power : hint_range(1.0, 5.0) = 2.4;
uniform float base_alpha : hint_range(0.05, 0.5) = 0.20;
uniform float pulse_speed : hint_range(0.5, 6.0) = 2.0;

void fragment() {
	vec3 n_safe = length(NORMAL) > 0.0001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = length(VIEW) > 0.0001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	float pulse = 0.90 + 0.10 * sin(TIME * pulse_speed);
	// Controllato sotto 1.0 così il fantasma resta etereo e non esplode mai in bianco
	ALBEDO = ghost_color.rgb * (0.62 + fresnel * 0.52) * pulse;
	ALPHA = clamp((base_alpha + fresnel * 0.48) * pulse, 0.12, 0.72);
}
