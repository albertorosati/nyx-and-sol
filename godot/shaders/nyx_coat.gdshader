shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

// Manto blu-notte vellutato per Nyx (2056), 100% opaco, zero bleeding mipmap sulle cuciture UV,
// con rim-light argento-luna morbido modulato dalla finestra per leggibilita cinematografica anche su tappeti scuri.

uniform sampler2D albedo_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D fur_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform bool has_detail_normal = false;
uniform bool has_anatomical_anchors = false;
uniform vec3 ear_l_world = vec3(0.0, 0.5, 0.0);
uniform vec3 ear_r_world = vec3(0.0, 0.5, 0.0);
uniform vec3 nose_world = vec3(0.0, 0.35, 0.2);
uniform vec3 key_light_dir = vec3(-0.56, 0.56, -0.61);
uniform float era_blend : hint_range(0.0, 1.0) = 1.0;
uniform vec4 spirit_deep : source_color = vec4(0.095, 0.148, 0.265, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.210, 0.310, 0.480, 1.0);
uniform vec4 rim_color : source_color = vec4(0.84, 0.91, 1.0, 1.0);
uniform vec4 ear_translucency_color : source_color = vec4(0.66, 0.58, 0.84, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.84, 0.96, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 0.85) = 0.56;
uniform float rim_power : hint_range(1.8, 5.0) = 2.45;
uniform float front_sign : hint_range(-1.0, 1.0) = 1.0;

varying vec3 v_local_pos;
varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_ear_mask;
varying float v_nose_mask;

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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
	vec2 fur_uv = vec2(fz * 5.0 + v_local_pos.x * 2.4, v_local_pos.y * 5.4 + 0.2);
	vec3 fur_col = texture(fur_tex, fur_uv).rgb;
	float fur_h = dot(fur_col, vec3(0.333, 0.333, 0.334));

	// Maschere anatomiche live (funzionano in curl_rest, walk, run e look-at testa)
	float ear_m = 0.0;
	float nose_m = 0.0;
	if (has_anatomical_anchors) {
		float dl = length(v_world_pos - ear_l_world);
		float dr = length(v_world_pos - ear_r_world);
		ear_m = max(1.0 - smoothstep(0.025, 0.082, dl), 1.0 - smoothstep(0.025, 0.082, dr));
		float dn = length(v_world_pos - nose_world);
		nose_m = 1.0 - smoothstep(0.010, 0.032, dn);
	} else {
		ear_m = smoothstep(0.36, 0.42, v_local_pos.y) * smoothstep(0.018, 0.045, abs(v_local_pos.x));
	}
	v_ear_mask = ear_m;
	v_nose_mask = nose_m;

	if (has_detail_normal && is_eye < 0.5) {
		NORMAL_MAP = texture(detail_normal_tex, fur_uv * 2.6).rgb;
		NORMAL_MAP_DEPTH = mix(0.34, 0.08, nose_m);
	}

	vec3 coat;
	if (has_albedo_tex) {
		// Micro-velluto organico 100% seamless fuso sulla texture UV dipinta
		vec3 velvet_tint = mix(src_col, src_col * (0.90 + fur_col * 0.22), 0.28);
		coat = clamp(velvet_tint, vec3(0.056, 0.078, 0.130), vec3(0.76));
	} else {
		coat = mix(mix(spirit_deep.rgb, spirit_mid.rgb, fur_t), fur_col, 0.48);
		float sock_mask = smoothstep(0.055, 0.012, v_local_pos.y);
		float chest_mask = smoothstep(0.08, 0.20, fz) * smoothstep(0.22, 0.09, v_local_pos.y);
		coat = clamp(mix(coat, vec3(0.50, 0.60, 0.74), clamp(sock_mask * 0.44 + chest_mask * 0.28, 0.0, 0.48)), vec3(0.056, 0.078, 0.130), vec3(0.76));
	}

	// Rim-light perla-argento modulato dalla direzione finestra/luna (stacca sempre Nyx dai tappeti scuri 2056)
	float ndotv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	vec3 wn = normalize(v_world_normal);
	float win_wrap = smoothstep(-0.24, 0.80, dot(wn, normalize(key_light_dir)));
	float up_wrap = smoothstep(-0.18, 0.74, wn.y);
	float dir_rim = clamp(win_wrap * 0.74 + up_wrap * 0.34 + 0.18, 0.18, 1.0);
	float velvet_fuzz = pow(max(1.0 - ndotv, 0.0001), 2.4) * 0.15;
	vec3 fuzz_tint = mix(coat, rim_color.rgb, 0.62);
	float top_lift = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	float pulse = 0.97 + 0.03 * sin(mod(TIME * 1.8, 62.8318));
	coat = clamp(coat + fuzz_tint * (velvet_fuzz * (1.0 - nose_m)), vec3(0.056, 0.078, 0.130), vec3(0.76));

	// Pelo opaco-vellutato (0.90-0.96, specular 0.05), tartufo satinato umido (0.30, specular 0.32)
	float fur_rough = clamp(mix(0.96, 0.90, clamp((fur_h - 0.12) * 3.8, 0.0, 1.0)), 0.90, 0.96);
	float final_rough = mix(fur_rough, 0.30, nose_m);
	float final_spec = mix(0.05, 0.32, nose_m);

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.82, is_eye);
	ROUGHNESS = mix(final_rough, 0.16, is_eye);
	METALLIC = 0.0;
	SPECULAR = mix(final_spec, 0.48, is_eye);

	float night_rim_boost = mix(0.85, 1.32, era_blend);
	float dorsal_moon = smoothstep(0.18, 0.88, wn.y) * era_blend * 0.105 * (1.0 - nose_m);
	vec3 coat_em = coat * (has_albedo_tex ? (0.165 + top_lift * 0.08) : (0.22 + top_lift * 0.08))
		+ rim_color.rgb * ((fresnel * rim_strength * dir_rim * night_rim_boost + dorsal_moon) * pulse * (1.0 - nose_m * 0.6));
	vec3 eye_em = eye_glow_color.rgb * 0.78;
	EMISSION = clamp(mix(coat_em, eye_em, is_eye), vec3(0.0), vec3(0.82));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float diff = max(ndl * 0.58 + 0.42, 0.0);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * diff * 0.92;

	// Traslucenza morbida malva-fredda sulle punte delle orecchie davanti a finestra/luna/lampada
	if (v_ear_mask > 0.01) {
		float back_dot = max(dot(normalize(VIEW), -normalize(LIGHT)), 0.0);
		float wrap_back = max(-ndl * 0.5 + 0.5, 0.0);
		float ear_trans = (pow(max(back_dot, 0.0001), 2.2) * 0.85 + wrap_back * 0.28) * v_ear_mask;
		DIFFUSE_LIGHT += ear_translucency_color.rgb * LIGHT_COLOR * ATTENUATION * (ear_trans * 0.58);
	}

	// Zero riflesso speculare plastica sul pelo: catchlight satinato solo sul tartufo
	if (ndl > 0.0 && v_nose_mask > 0.02) {
		vec3 hv = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, hv), 0.0);
		float gloss = clamp(1.0 - ROUGHNESS, 0.08, 0.85);
		float spec_pow = mix(14.0, 64.0, gloss * gloss);
		float spec = pow(max(ndh, 0.0001), spec_pow) * (0.06 + gloss * 0.28) * SPECULAR_AMOUNT;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * v_nose_mask;
	}
}
