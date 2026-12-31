shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

// Manto caldo fulvo/tigrato per Sol (1956) 100% opaco, zero bleeding mipmap sulle cuciture UV (RGB <= 0.86),
// con micro-trama pelo direzionale, rim-light caldo modulato dalla finestra, naso satinato e traslucenza orecchie.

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
uniform float era_blend : hint_range(0.0, 1.0) = 0.0;
uniform vec4 coat_tint : source_color = vec4(0.96, 0.92, 0.88, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.80, 0.48, 1.0);
uniform vec4 ear_translucency_color : source_color = vec4(0.96, 0.58, 0.44, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(1.0, 0.84, 0.36, 1.0);
uniform float rim_strength : hint_range(0.0, 0.6) = 0.30;
uniform float rim_power : hint_range(2.0, 5.0) = 3.2;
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

	// Occhi frontali sul rig legacy (su sol.glb slot 1 gestisce gli occhi dedicati)
	float head_front = smoothstep(0.11, 0.16, fz) * smoothstep(0.16, 0.22, v_local_pos.y);
	float is_eye = has_albedo_tex ? 0.0 : (1.0 - smoothstep(0.016, 0.048, luma)) * head_front;

	vec2 fur_uv = vec2(fz * 4.8 + v_local_pos.x * 2.4, v_local_pos.y * 5.2 + 0.25);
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
		vec3 base_c = src_col * coat_tint.rgb;
		vec3 velvet_tint = mix(base_c, base_c * (0.92 + fur_col * 0.16), 0.24);
		coat = clamp(velvet_tint, vec3(0.05), vec3(0.76));
	} else {
		vec3 base_coat = clamp(src_col * coat_tint.rgb * 1.02, vec3(0.08), vec3(0.76));
		coat = mix(base_coat, fur_col, 0.56);
		float chest_mask = smoothstep(0.06, 0.20, fz) * smoothstep(0.24, 0.08, v_local_pos.y);
		coat = mix(coat, vec3(0.74, 0.66, 0.52), chest_mask * 0.30);
	}
	// Riduce del 20% la saturazione arancione verso un miele-cannella naturale opaco (zero effetto fosforescente al camino)
	float coat_luma = dot(coat, vec3(0.299, 0.587, 0.114));
	coat = clamp(mix(coat, vec3(coat_luma), 0.20) * vec3(0.98, 0.96, 0.92), vec3(0.05), vec3(0.74));

	// Rim-light di separazione caldo modulato dalla direzione della finestra (mai contorno piatto da fumetto)
	float ndotv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), rim_power);
	vec3 wn = normalize(v_world_normal);
	float win_wrap = smoothstep(-0.22, 0.82, dot(wn, normalize(key_light_dir)));
	float up_wrap = smoothstep(-0.15, 0.72, wn.y);
	float dir_rim = clamp(win_wrap * 0.78 + up_wrap * 0.26 + 0.12, 0.12, 1.0);
	float velvet_fuzz = pow(max(1.0 - ndotv, 0.0001), 2.5) * 0.14;
	vec3 fuzz_tint = mix(coat, rim_color.rgb, 0.55);
	float top_lift = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	coat = clamp(coat + fuzz_tint * (velvet_fuzz * (1.0 - nose_m)), vec3(0.05), vec3(0.76));

	// Pelo opaco-vellutato (0.90-0.96, specular 0.05), tartufo satinato umido (0.30, specular 0.32)
	float fur_rough = clamp(mix(0.96, 0.90, clamp((fur_h - 0.35) * 2.2, 0.0, 1.0)), 0.90, 0.96);
	float final_rough = mix(fur_rough, 0.30, nose_m);
	float final_spec = mix(0.05, 0.32, nose_m);

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.82, is_eye * 0.92);
	ROUGHNESS = mix(final_rough, 0.16, is_eye);
	METALLIC = 0.0;
	SPECULAR = mix(final_spec, 0.48, is_eye);

	vec3 warm_fill = coat * (has_albedo_tex ? (0.065 + top_lift * 0.035) : (0.12 + top_lift * 0.05));
	vec3 rim_em = rim_color.rgb * (fresnel * rim_strength * dir_rim * (1.0 - nose_m * 0.6));
	vec3 eye_em = eye_glow_color.rgb * 0.68;
	EMISSION = clamp(mix(warm_fill + rim_em, eye_em, is_eye), vec3(0.0), vec3(0.72));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float diff = max(ndl * 0.58 + 0.42, 0.0);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * diff * 0.92;

	// Traslucenza morbida rosato-ambra sulle punte delle orecchie davanti a camino/lampade/finestra
	if (v_ear_mask > 0.01) {
		float back_dot = max(dot(normalize(VIEW), -normalize(LIGHT)), 0.0);
		float wrap_back = max(-ndl * 0.5 + 0.5, 0.0);
		float ear_trans = (pow(max(back_dot, 0.0001), 2.2) * 0.85 + wrap_back * 0.28) * v_ear_mask;
		DIFFUSE_LIGHT += ear_translucency_color.rgb * LIGHT_COLOR * ATTENUATION * (ear_trans * 0.62);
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
