shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Ethereal translucent silhouette for the alternate-era echo cat
// (Sol-echo in 2056: warm amber-gold; Nyx-echo in 1956: pearl-indigo).
// Safe for both Desktop Forward+ and Android/Web GL Compatibility (GLES3).
uniform vec4 echo_color : source_color = vec4(0.84, 0.68, 0.44, 1.0);
uniform vec4 rim_color : source_color = vec4(0.96, 0.84, 0.58, 1.0);
uniform float center_alpha : hint_range(0.05, 0.45) = 0.16;
uniform float rim_alpha : hint_range(0.25, 0.85) = 0.48;
uniform float pulse_speed : hint_range(0.2, 4.0) = 1.35;
uniform float pulse_amount : hint_range(0.0, 0.25) = 0.08;
uniform float visibility_scale : hint_range(0.0, 1.0) = 0.80;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 3.05);
	float breath = 1.0 + sin(TIME * pulse_speed) * pulse_amount;
	float gentle_shimmer = 0.95 + 0.05 * sin(TIME * 2.1 + VERTEX.y * 5.0);

	// Soft luminous translucent core blending into a delicate Fresnel memory rim (RGB strictly <= 1.0)
	vec3 col = mix(echo_color.rgb * 0.78, rim_color.rgb * 0.94, clamp(fresnel * 1.02, 0.0, 1.0));
	ALBEDO = clamp(col * gentle_shimmer, vec3(0.0), vec3(1.0));

	float alpha = mix(center_alpha, rim_alpha, fresnel) * breath * visibility_scale;
	ALPHA = clamp(alpha, 0.0, 0.50);
}
