shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 spirit_deep : source_color = vec4(0.085, 0.135, 0.245, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.195, 0.290, 0.455, 1.0);
uniform vec4 rim_color : source_color = vec4(0.74, 0.90, 1.0, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.76, 0.92, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.1) = 0.88;
uniform float rim_power : hint_range(1.5, 5.0) = 2.15;
uniform float spirit_alpha : hint_range(0.35, 1.0) = 0.98;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 src_col = has_albedo_tex ? texture(albedo_tex, UV).rgb : COLOR.rgb;
	float luma = dot(src_col, vec3(0.299, 0.587, 0.114));

	// Solo vertici oculari frontali (evita qualsiasi punto luminoso su nuca o orecchie)
	float head_front = smoothstep(0.11, 0.16, v_local_pos.z) * smoothstep(0.16, 0.22, v_local_pos.y);
	float is_eye = (1.0 - smoothstep(0.015, 0.045, luma)) * head_front;
	float fur_t = clamp((luma - 0.06) * 1.25, 0.0, 1.0);
	vec3 coat = mix(spirit_deep.rgb, spirit_mid.rgb, fur_t);

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	float pulse = 0.95 + 0.05 * sin(mod(TIME * 2.0, 62.8318));

	ALBEDO = mix(coat, eye_glow_color.rgb, is_eye);
	ROUGHNESS = mix(0.76, 0.28, is_eye);
	METALLIC = 0.0;
	SPECULAR = 0.14;
	vec3 coat_em = coat * 0.34 + rim_color.rgb * (fresnel * rim_strength * pulse);
	vec3 eye_em = eye_glow_color.rgb * 0.78;
	EMISSION = clamp(mix(coat_em, eye_em, is_eye), vec3(0.0), vec3(0.86));
	ALPHA = spirit_alpha;
}
