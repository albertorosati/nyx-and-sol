shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Ethereal translucent silhouette for the alternate-era echo cat
// (Sol-echo in 2056: warm amber-gold; Nyx-echo in 1956: pearl-indigo).
// Safe for both Desktop Forward+ and Android/Web GL Compatibility (GLES3).
uniform vec4 echo_color : source_color = vec4(0.56, 0.40, 0.22, 1.0);
uniform vec4 rim_color : source_color = vec4(0.98, 0.78, 0.44, 1.0);
uniform float center_alpha : hint_range(0.05, 0.45) = 0.12;
uniform float rim_alpha : hint_range(0.25, 0.85) = 0.44;
uniform float pulse_speed : hint_range(0.2, 4.0) = 1.35;
uniform float pulse_amount : hint_range(0.0, 0.25) = 0.08;
uniform float visibility_scale : hint_range(0.0, 1.0) = 0.74;

void fragment() {
	vec3 n_safe = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.35);
	float rim_w = smoothstep(0.14, 0.96, fresnel);
	float breath = 1.0 + sin(TIME * pulse_speed) * pulse_amount;
	float up_grad = clamp(NORMAL.y * 0.40 + 0.60, 0.32, 1.0);
	float top_glow = 0.88 + 0.14 * clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);

	// Silhouette eterea ricca e morbida (indaco-argento per Nyx-eco, oro-ambra per Sol-eco, RGB <= 1.0)
	vec3 core_col = echo_color.rgb * 0.84 * top_glow;
	vec3 edge_col = rim_color.rgb * 0.78 * up_grad;
	vec3 col = mix(core_col, edge_col, rim_w * 0.72);
	ALBEDO = clamp(col, vec3(0.0), vec3(0.86));

	float alpha = mix(center_alpha * 1.15, rim_alpha * 0.74 * up_grad, rim_w) * breath * visibility_scale;
	ALPHA = clamp(alpha, 0.0, 0.42);
}
