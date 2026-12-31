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
uniform vec4 spirit_deep : source_color = vec4(0.135, 0.215, 0.385, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.205, 0.315, 0.525, 1.0);
uniform vec4 rim_color : source_color = vec4(0.76, 0.88, 1.0, 1.0);
uniform vec4 ear_translucency_color : source_color = vec4(0.56, 0.50, 0.78, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.84, 0.96, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 0.85) = 0.40;
uniform float rim_power : hint_range(1.8, 6.0) = 2.6;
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
	float fur_t = clamp((luma - 0.04) * 1.35, 0.0, 1.0);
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
		// Manto blu-notte vellutato (#15223d-#1f3154): conserva punte zampe/petto argento-perla senza sbiancare il dorso
		float accent_mask = smoothstep(0.14, 0.36, luma);
		vec3 deep_midnight = mix(spirit_deep.rgb, spirit_mid.rgb, clamp(fur_h * 1.15, 0.0, 1.0));
		vec3 body_col = mix(src_col * vec3(0.46, 0.54, 0.72), deep_midnight, 0.62);
		vec3 accent_col = clamp(src_col * vec3(0.76, 0.84, 0.96), vec3(0.04, 0.06, 0.11), vec3(0.48));
		vec3 velvet_tint = mix(body_col, accent_col, accent_mask);
		velvet_tint = mix(velvet_tint, velvet_tint * (0.90 + fur_col * 0.22), 0.24);
		coat = clamp(velvet_tint, vec3(0.008, 0.016, 0.044), vec3(0.52));
	} else {
		coat = mix(mix(spirit_deep.rgb, spirit_mid.rgb, fur_t), fur_col * 0.55, 0.32);
		float sock_mask = smoothstep(0.055, 0.012, v_local_pos.y);
		float chest_mask = smoothstep(0.08, 0.20, fz) * smoothstep(0.22, 0.09, v_local_pos.y);
		coat = clamp(mix(coat, vec3(0.28, 0.36, 0.48), clamp(sock_mask * 0.42 + chest_mask * 0.24, 0.0, 0.44)), vec3(0.008, 0.016, 0.044), vec3(0.52));
	}

	// Rim-light lunare confinato ESCLUSIVAMENTE al contorno esterno sottile (zero schiarimento diffuso sul dorso!)
	float ndotv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	vec3 wn = normalize(v_world_normal);
	float win_wrap = smoothstep(-0.30, 0.82, dot(wn, normalize(key_light_dir)));
	float up_grad = clamp(wn.y * 0.42 + 0.58, 0.25, 1.0);
	float dir_rim = clamp(win_wrap * 0.62 + 0.30, 0.28, 1.0) * up_grad;
	float velvet_fuzz = pow(max(1.0 - ndotv, 0.0001), 3.6) * 0.025;
	float pulse = 0.98 + 0.02 * sin(mod(TIME * 1.8, 62.8318));
	coat = clamp(coat + spirit_mid.rgb * (velvet_fuzz * (1.0 - nose_m)), vec3(0.008, 0.016, 0.044), vec3(0.52));

	// Pelo opaco-vellutato (0.90-0.96, specular 0.05), tartufo satinato umido (0.30, specular 0.32)
	float fur_rough = clamp(mix(0.96, 0.90, clamp((fur_h - 0.12) * 3.8, 0.0, 1.0)), 0.90, 0.96);
	float final_rough = mix(fur_rough, 0.30, nose_m);
	float final_spec = mix(0.05, 0.32, nose_m);

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.82, is_eye);
	ROUGHNESS = mix(final_rough, 0.16, is_eye);
	METALLIC = 0.0;
	SPECULAR = mix(final_spec, 0.48, is_eye);

	float night_rim_boost = mix(0.86, 1.0, era_blend);
	vec3 coat_em = coat * 0.26
		+ rim_color.rgb * (fresnel * rim_strength * dir_rim * night_rim_boost * pulse * (1.0 - nose_m * 0.65));
	vec3 eye_em = eye_glow_color.rgb * 0.82;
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
