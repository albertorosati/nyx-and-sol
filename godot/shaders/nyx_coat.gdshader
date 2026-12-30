shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

// Manto blu-notte vellutato per Nyx (2056), 100% opaco (zero ALPHA/trasparenze che causano artefatti di sorting)
// con Fresnel argento-blu morbidissimo (pow 3.5, strength 0.22) e zero bleeding mipmap sulle cuciture UV.

uniform sampler2D albedo_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D fur_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 spirit_deep : source_color = vec4(0.095, 0.148, 0.265, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.210, 0.310, 0.480, 1.0);
uniform vec4 rim_color : source_color = vec4(0.56, 0.74, 0.94, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.84, 0.96, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 0.6) = 0.22;
uniform float rim_power : hint_range(2.0, 5.0) = 3.5;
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

	// Solo vertici oculari frontali sul rig legacy (su nyx.glb slot 1 gestisce gli occhi dedicati)
	float head_front = smoothstep(0.11, 0.16, fz) * smoothstep(0.16, 0.22, v_local_pos.y);
	float is_eye = has_albedo_tex ? 0.0 : (1.0 - smoothstep(0.015, 0.048, luma)) * head_front;
	float fur_t = clamp((luma - 0.06) * 1.25, 0.0, 1.0);
	vec2 fur_uv = vec2(fz * 2.5 + v_local_pos.x * 1.1, v_local_pos.y * 2.8 + 0.2);
	vec3 fur_col = texture(fur_tex, fur_uv).rgb;
	vec3 coat;
	if (has_albedo_tex) {
		// Micro-velluto organico 100% seamless fuso al 10% sulla texture UV dipinta
		vec3 velvet_tint = mix(src_col, src_col * (0.90 + fur_col * 0.22), 0.28);
		coat = clamp(velvet_tint, vec3(0.048, 0.068, 0.115), vec3(0.84));
	} else {
		coat = mix(mix(spirit_deep.rgb, spirit_mid.rgb, fur_t), fur_col, 0.48);
		float sock_mask = smoothstep(0.055, 0.012, v_local_pos.y);
		float chest_mask = smoothstep(0.08, 0.20, fz) * smoothstep(0.22, 0.09, v_local_pos.y);
		coat = mix(coat, vec3(0.54, 0.65, 0.80), clamp(sock_mask * 0.44 + chest_mask * 0.28, 0.0, 0.48));
	}

	// Fresnel vellutato morbido (niente soglie nette ne linee Tron lungo zampe o schiena)
	float ndotv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	float top_lift = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	float pulse = 0.97 + 0.03 * sin(mod(TIME * 1.8, 62.8318));

	ALBEDO = mix(coat, eye_glow_color.rgb, is_eye);
	ROUGHNESS = mix(0.86, 0.20, is_eye);
	METALLIC = 0.0;
	SPECULAR = mix(0.08, 0.42, is_eye);
	vec3 coat_em = coat * (has_albedo_tex ? (0.16 + top_lift * 0.08) : (0.28 + top_lift * 0.08))
		+ rim_color.rgb * (fresnel * rim_strength * pulse);
	vec3 eye_em = eye_glow_color.rgb * 0.82;
	EMISSION = clamp(mix(coat_em, eye_em, is_eye), vec3(0.0), vec3(0.82));
}
