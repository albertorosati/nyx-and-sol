shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 rim_color : source_color = vec4(0.58, 0.80, 1.0, 1.0);
uniform vec4 spirit_deep : source_color = vec4(0.09, 0.13, 0.27, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.20, 0.30, 0.54, 1.0);
uniform vec4 spirit_cream : source_color = vec4(0.52, 0.65, 0.88, 1.0);
uniform vec4 spirit_accent : source_color = vec4(0.44, 0.38, 0.62, 1.0);
uniform float rim_power : hint_range(1.2, 5.0) = 2.5;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.85;
uniform float base_alpha : hint_range(0.4, 1.0) = 0.80;
uniform float coat_roughness : hint_range(0.3, 1.0) = 0.78;

void fragment() {
	vec3 vc = COLOR.rgb;
	float lum = dot(vc, vec3(0.299, 0.587, 0.114));

	// Preserva ogni dettaglio dipinto nei vertex color di cat.glb (striature, pancia, zampe, muso, occhi, naso)
	float is_eye = 1.0 - smoothstep(0.015, 0.055, lum);
	float is_cream = smoothstep(0.55, 0.72, lum);
	float is_pink = smoothstep(0.18, 0.30, vc.b) * smoothstep(0.45, 0.72, vc.r) * (1.0 - is_cream);

	float coat_t = smoothstep(0.12, 0.44, lum);
	vec3 spirit_col = mix(spirit_deep.rgb, spirit_mid.rgb, coat_t);
	spirit_col = mix(spirit_col, spirit_accent.rgb, is_pink * 0.75);
	spirit_col = mix(spirit_col, spirit_cream.rgb, is_cream);
	spirit_col = mix(spirit_col, vec3(0.02, 0.04, 0.08), is_eye);

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float pulse = 0.94 + 0.06 * sin(TIME * 2.1);

	ALBEDO = spirit_col;
	ROUGHNESS = mix(coat_roughness, 0.22, is_eye);
	METALLIC = mix(0.04, 0.18, is_eye);
	EMISSION = rim_color.rgb * (0.07 + fresnel * rim_strength * pulse) * (1.0 - is_eye * 0.65)
		+ vec3(0.42, 0.72, 1.0) * is_eye * (0.14 + 0.18 * fresnel);
	ALPHA = clamp(base_alpha + fresnel * (1.0 - base_alpha) + is_eye * 0.20, 0.76, 0.98);
}
