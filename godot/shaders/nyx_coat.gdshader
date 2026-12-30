shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D fur_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 spirit_deep : source_color = vec4(0.092, 0.145, 0.260, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.210, 0.310, 0.480, 1.0);
uniform vec4 rim_color : source_color = vec4(0.74, 0.92, 1.0, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.84, 0.96, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.1) = 0.84;
uniform float rim_power : hint_range(1.5, 5.0) = 2.35;
uniform float spirit_alpha : hint_range(0.35, 1.0) = 0.98;
uniform float front_sign : hint_range(-1.0, 1.0) = 1.0;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec2 safe_uv = clamp(UV, vec2(0.002), vec2(0.998));
	vec3 src_col = has_albedo_tex ? texture(albedo_tex, safe_uv).rgb : COLOR.rgb;
	float luma = dot(src_col, vec3(0.299, 0.587, 0.114));
	float fz = v_local_pos.z * front_sign;

	// Solo vertici oculari frontali (compatibile sia +Z legacy che -Z GLB)
	float head_front = smoothstep(0.11, 0.16, fz) * smoothstep(0.16, 0.22, v_local_pos.y);
	float is_eye = has_albedo_tex ? 0.0 : (1.0 - smoothstep(0.015, 0.048, luma)) * head_front;
	float fur_t = clamp((luma - 0.06) * 1.25, 0.0, 1.0);
	vec2 fur_uv = vec2(fz * 2.5 + v_local_pos.x * 1.1, v_local_pos.y * 2.8 + 0.2);
	vec3 fur_col = texture(fur_tex, fur_uv).rgb;
	vec3 coat;
	if (has_albedo_tex) {
		coat = clamp(src_col, vec3(0.045), vec3(0.86));
	} else {
		coat = mix(mix(spirit_deep.rgb, spirit_mid.rgb, fur_t), fur_col, 0.48);
		float sock_mask = smoothstep(0.055, 0.012, v_local_pos.y);
		float chest_mask = smoothstep(0.08, 0.20, fz) * smoothstep(0.22, 0.09, v_local_pos.y);
		coat = mix(coat, vec3(0.56, 0.66, 0.80), clamp(sock_mask * 0.46 + chest_mask * 0.30, 0.0, 0.50));
	}

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	float soft_rim = smoothstep(0.32, 0.96, fresnel);
	float top_lift = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	float pulse = 0.96 + 0.04 * sin(mod(TIME * 2.0, 62.8318));

	ALBEDO = mix(coat, eye_glow_color.rgb, is_eye);
	ROUGHNESS = mix(0.80, 0.22, is_eye);
	METALLIC = 0.0;
	SPECULAR = mix(0.12, 0.42, is_eye);
	vec3 coat_em = coat * (has_albedo_tex ? (0.14 + top_lift * 0.06) : (0.34 + top_lift * 0.08)) + rim_color.rgb * (soft_rim * rim_strength * pulse);
	vec3 eye_em = eye_glow_color.rgb * 0.86;
	EMISSION = clamp(mix(coat_em, eye_em, is_eye), vec3(0.0), vec3(0.86));
	ALPHA = spirit_alpha;
}
