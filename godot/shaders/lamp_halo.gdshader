shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

// Alone appena sussurrato attorno al paralume o al fuoco (niente macchie lattiginose).

uniform vec4 halo_color : source_color = vec4(1.0, 0.70, 0.34, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.075;
uniform float softness : hint_range(1.5, 6.0) = 3.8;

void fragment() {
	vec3 n_safe = length(NORMAL) > 0.0001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = length(VIEW) > 0.0001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
	float core = pow(max(ndotv, 0.0001), softness);
	float pulse = 0.95 + 0.05 * sin(TIME * 2.0);
	ALBEDO = halo_color.rgb * core * intensity * pulse;
	ALPHA = clamp(core * intensity * pulse, 0.0, 0.30);
}
