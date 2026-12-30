shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

// Manto caldo fulvo/tigrato per Sol (1956) con rim-light Fresnel dorato-crema e occhi caldi leggibili
// su ogni pavimento senza mai esplodere in bianco (RGB <= 0.90).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D fur_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 coat_tint : source_color = vec4(0.86, 0.80, 0.72, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.84, 0.50, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(1.0, 0.84, 0.36, 1.0);
uniform float rim_strength : hint_range(0.0, 1.1) = 0.74;
uniform float rim_power : hint_range(1.5, 5.0) = 2.30;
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

	// Occhi frontali leggibili e luminosi con caldo riflesso ambra (compatibile sia +Z legacy che -Z GLB)
	float head_front = smoothstep(0.11, 0.16, fz) * smoothstep(0.16, 0.22, v_local_pos.y);
	float is_eye = has_albedo_tex ? 0.0 : (1.0 - smoothstep(0.016, 0.048, luma)) * head_front;

	vec2 fur_uv = vec2(fz * 2.4 + v_local_pos.x * 1.1, v_local_pos.y * 2.6 + 0.25);
	vec3 fur_col = texture(fur_tex, fur_uv).rgb;
	// Con texture UV dedicata preserva esattamente le tigrature organiche, musetto e calzini (zero bande procedurali)
	vec3 coat;
	if (has_albedo_tex) {
		coat = clamp(src_col * coat_tint.rgb, vec3(0.05), vec3(0.86));
	} else {
		vec3 base_coat = clamp(src_col * coat_tint.rgb * 1.08, vec3(0.08), vec3(0.90));
		coat = mix(base_coat, fur_col, 0.56);
		float chest_mask = smoothstep(0.06, 0.20, fz) * smoothstep(0.24, 0.08, v_local_pos.y);
		coat = mix(coat, vec3(0.88, 0.78, 0.62), chest_mask * 0.32);
	}

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	float soft_rim = smoothstep(0.32, 0.96, fresnel);
	float top_lift = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);

	ALBEDO = mix(coat, eye_glow_color.rgb, is_eye * 0.92);
	ROUGHNESS = mix(0.82, 0.22, is_eye);
	METALLIC = 0.0;
	SPECULAR = mix(0.12, 0.42, is_eye);

	vec3 warm_fill = coat * (has_albedo_tex ? (0.08 + top_lift * 0.05) : (0.20 + top_lift * 0.10));
	vec3 rim_em = rim_color.rgb * (soft_rim * rim_strength);
	vec3 eye_em = eye_glow_color.rgb * 0.74;
	// Sotto 0.84 cosi non innesca il bloom selettivo ma emerge nitido anche negli angoli bui
	EMISSION = clamp(mix(warm_fill + rim_em, eye_em, is_eye), vec3(0.0), vec3(0.84));
}
