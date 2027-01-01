shader_type spatial;
render_mode blend_mix, depth_test_disabled, depth_draw_never, cull_back, unshaded;

// Silhouette anti-occlusione morbida (solo contorno Fresnel, alpha <= 0.42).
// Progettata come Material.next_pass per il gatto attivo dietro arredi alti.
// Compatibile forward_plus (Vulkan) e gl_compatibility (GLES3 / WebGL2).

uniform vec3 rim_color : source_color = vec3(0.96, 0.78, 0.42);
uniform float alpha_scale : hint_range(0.0, 0.42) = 0.0;
uniform float rim_power : hint_range(1.2, 4.5) = 2.35;

void fragment() {
	if (alpha_scale <= 0.002) {
		discard;
	}
	vec3 n_safe = length(NORMAL) > 0.0001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = length(VIEW) > 0.0001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndv, 0.0001), rim_power);
	float edge = clamp(0.06 + fresnel * 0.94, 0.0, 1.0);
	ALBEDO = clamp(rim_color, vec3(0.0), vec3(1.0));
	ALPHA = clamp(edge * alpha_scale, 0.0, 0.42);
}
