shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_opaque;

// Manto stilizzato opaco cel-shaded per Sol (1956):
// - Arancio-miele vibrante e pulito, coerente con l'Uber-Shader di Stanza 1 (zero plastica / zero desaturazione spenta)
// - Cel-shading a 3 bande calde con ombre ambrate-terra di Siena (mai marrone fangoso)
// - Rim-light calda dorata dedicata per staccare nettamente Sol dal tappeto bordeaux
// - Zero bleeding mipmap sulle cuciture UV (RGB <= 1.0, compatibile gl_compatibility / GLES3)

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
uniform vec4 coat_tint : source_color = vec4(0.93, 0.88, 0.80, 1.0);
uniform vec4 rim_color : source_color = vec4(0.96, 0.86, 0.64, 1.0);
uniform vec4 ear_translucency_color : source_color = vec4(0.92, 0.58, 0.38, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.96, 0.82, 0.38, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.24;
uniform float rim_power : hint_range(1.5, 5.0) = 2.8;
uniform float front_sign : hint_range(-1.0, 1.0) = 1.0;

varying vec3 v_local_pos;
varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_ear_mask;
varying float v_nose_mask;

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn_raw = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_world_normal = dot(wn_raw, wn_raw) > 0.000001 ? normalize(wn_raw) : vec3(0.0, 1.0, 0.0);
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

	// Maschere anatomiche live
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

	vec3 coat;
	if (has_albedo_tex) {
		vec3 base_c = src_col * coat_tint.rgb;
		// Manto rosso-fulvo naturale integrato nella gouache calda del 1956 (zero arancio neon)
		vec3 lifted = pow(max(base_c, vec3(0.0001)), vec3(0.72));
		coat = mix(base_c, lifted, 0.62);
		coat = mix(coat, coat * (0.95 + fur_col * 0.10), 0.16);
	} else {
		vec3 base_coat = pow(max(src_col * coat_tint.rgb, vec3(0.0001)), vec3(0.72));
		coat = mix(base_coat, fur_col, 0.42);
		float chest_mask = smoothstep(0.06, 0.20, fz) * smoothstep(0.24, 0.08, v_local_pos.y);
		coat = mix(coat, vec3(0.88, 0.78, 0.62), chest_mask * 0.38);
	}
	// Controllo saturazione editoriale coerente con nyx_sol_surface.gdshader (caldo leggibile, mai fluo)
	float coat_luma = dot(coat, vec3(0.299, 0.587, 0.114));
	coat = clamp(mix(vec3(coat_luma), coat, 0.94) * vec3(1.00, 0.94, 0.86), vec3(0.08), vec3(0.86));

	// Rim-light calda discreta e morbida orientata alla luce della stanza (zero auto-illuminazione piatta)
	vec3 n_safe = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), clamp(rim_power, 2.2, 3.8));
	float rim_grad = smoothstep(0.28, 0.74, fresnel);
	vec3 wn = dot(v_world_normal, v_world_normal) > 0.000001 ? normalize(v_world_normal) : vec3(0.0, 1.0, 0.0);
	float top_side_bias = smoothstep(-0.20, 0.60, wn.y) * 0.70 + 0.30;
	vec3 kl_safe = dot(key_light_dir, key_light_dir) > 0.000001 ? normalize(key_light_dir) : vec3(0.0, 1.0, 0.0);
	float win_bias = smoothstep(-0.35, 0.65, dot(wn, kl_safe)) * 0.55 + 0.45;
	vec3 warm_rim = rim_color.rgb * (rim_grad * clamp(rim_strength, 0.0, 0.42) * top_side_bias * win_bias * (1.0 - nose_m * 0.75));

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.86, is_eye * 0.90);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;

	vec3 eye_em = eye_glow_color.rgb * 0.48;
	EMISSION = clamp(mix(warm_rim, eye_em, is_eye), vec3(0.0), vec3(0.48));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 l_col = clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0));
	if (LIGHT_IS_DIRECTIONAL) {
		// Cel-shading a 3 bande morbide coerente con l'illuminazione calda della stanza
		float lit = (ndl * 0.52 + 0.48) * mix(0.22, 1.0, ATTENUATION);
		float b_mid = smoothstep(0.26, 0.34, lit);
		float b_hi = smoothstep(0.62, 0.70, lit);

		vec3 sh_col = vec3(0.58, 0.45, 0.36);  // Ombra calda ocra-terracotta coerente con shadow_tint_1956
		vec3 mid_col = vec3(0.94, 0.87, 0.76);
		vec3 hi_col = vec3(1.18, 1.06, 0.86);

		vec3 cel = mix(sh_col, mid_col, b_mid);
		cel = mix(cel, hi_col, b_hi);
		vec3 room_key = mix(vec3(1.00, 0.95, 0.85), l_col, 0.42);
		DIFFUSE_LIGHT += ALBEDO * cel * room_key;
	} else {
		float p_lit = max(ndl, 0.0) * ATTENUATION;
		float p_cel = smoothstep(0.06, 0.16, p_lit) * 0.42 + smoothstep(0.36, 0.48, p_lit) * 0.58;
		DIFFUSE_LIGHT += ALBEDO * l_col * (p_cel * 0.58);
	}

	// Traslucenza morbida rosato-ambra sulle punte delle orecchie
	if (v_ear_mask > 0.01) {
		vec3 lv_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
		vec3 ll_safe = dot(LIGHT, LIGHT) > 0.000001 ? normalize(LIGHT) : vec3(0.0, 1.0, 0.0);
		float back_dot = max(dot(lv_safe, -ll_safe), 0.0);
		float ear_trans = pow(max(back_dot, 0.0001), 2.4) * v_ear_mask;
		DIFFUSE_LIGHT += ear_translucency_color.rgb * l_col * ATTENUATION * (ear_trans * 0.34);
	}
}
