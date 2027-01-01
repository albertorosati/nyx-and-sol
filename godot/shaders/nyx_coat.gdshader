shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_opaque;

// Manto nero opaco cel-shaded per Nyx (2056):
// - Nero-carbone / blu notte opaco (zero plastica / zero riflessi lucidi)
// - Cel-shading pulito coerente con l'Uber-Shader di Stanza 1
// - Occhi chiari luminosi + rim-light lunare argentata netta su dorso, testa, orecchie e coda
//   per staccare chiaramente Nyx dal tappeto scuro (RGB <= 1.0, compatibile gl_compatibility / GLES3)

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
uniform vec4 spirit_deep : source_color = vec4(0.106, 0.133, 0.188, 1.0); // #1B2230 antracite bluastro molto scuro (mai nero puro)
uniform vec4 spirit_mid : source_color = vec4(0.173, 0.220, 0.306, 1.0);  // #2C384E mezzotono pelliccia blu-ardesia
uniform vec4 rim_color : source_color = vec4(0.54, 0.72, 0.92, 1.0);     // #8AB8EB celeste lunare morbido
uniform vec4 ear_translucency_color : source_color = vec4(0.50, 0.68, 0.88, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.76, 0.92, 0.98, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.24;
uniform float rim_power : hint_range(1.6, 5.5) = 2.4;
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

	// Solo vertici oculari frontali sul rig legacy (su nyx.glb slot 1 gestisce gli occhi dedicati)
	float head_front = smoothstep(0.11, 0.16, fz) * smoothstep(0.16, 0.22, v_local_pos.y);
	float is_eye = has_albedo_tex ? 0.0 : (1.0 - smoothstep(0.015, 0.048, luma)) * head_front;
	vec2 fur_uv = vec2(fz * 5.0 + v_local_pos.x * 2.4, v_local_pos.y * 5.4 + 0.2);
	vec3 fur_col = texture(fur_tex, fur_uv).rgb;
	float fur_h = dot(fur_col, vec3(0.333, 0.333, 0.334));

	// Maschere anatomiche live
	float ear_m = 0.0;
	float nose_m = 0.0;
	if (has_anatomical_anchors) {
		float dl = length(v_world_pos - ear_l_world);
		float dr = length(v_world_pos - ear_r_world);
		ear_m = max(1.0 - smoothstep(0.025, 0.088, dl), 1.0 - smoothstep(0.025, 0.088, dr));
		float dn = length(v_world_pos - nose_world);
		nose_m = 1.0 - smoothstep(0.010, 0.032, dn);
	} else {
		ear_m = smoothstep(0.34, 0.42, v_local_pos.y) * smoothstep(0.015, 0.045, abs(v_local_pos.x));
	}
	v_ear_mask = ear_m;
	v_nose_mask = nose_m;

	// Manto antracite bluastro molto scuro (#1B2230 -> #2C384E) con volume tridimensionale leggibile, mai nero pieno ne blu elettrico
	vec3 deep_anthracite = mix(spirit_deep.rgb, pow(max(spirit_deep.rgb, vec3(0.0001)), vec3(0.78)), 0.45);
	vec3 mid_anthracite = mix(spirit_mid.rgb, pow(max(spirit_mid.rgb, vec3(0.0001)), vec3(0.78)), 0.45);
	vec3 coat;
	if (has_albedo_tex) {
		float accent_mask = smoothstep(0.22, 0.48, luma);
		vec3 body_col = mix(deep_anthracite, mid_anthracite, clamp(fur_h * 0.85, 0.0, 1.0));
		vec3 accent_col = mid_anthracite * vec3(1.16, 1.20, 1.24);
		coat = mix(body_col, accent_col, accent_mask * 0.42);
	} else {
		coat = mix(deep_anthracite, mid_anthracite, clamp(fur_h * 0.78, 0.0, 1.0));
	}

	// Rim-light celeste lunare morbida e graduale a intensita contenuta (addio bordo bianco netto/duro)
	vec3 n_safe = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), clamp(rim_power, 2.0, 3.4));
	float rim_grad = smoothstep(0.18, 0.78, fresnel);
	vec3 wn = dot(v_world_normal, v_world_normal) > 0.000001 ? normalize(v_world_normal) : vec3(0.0, 1.0, 0.0);
	float back_ear_bias = clamp(smoothstep(-0.20, 0.55, wn.y) * 0.68 + 0.32 + ear_m * 0.25, 0.30, 1.10);
	vec3 kl_safe = dot(key_light_dir, key_light_dir) > 0.000001 ? normalize(key_light_dir) : vec3(0.0, 1.0, 0.0);
	float win_bias = smoothstep(-0.40, 0.65, dot(wn, kl_safe)) * 0.50 + 0.50;
	vec3 moon_rim = rim_color.rgb * (rim_grad * clamp(rim_strength, 0.0, 0.42) * back_ear_bias * win_bias * (1.0 - nose_m * 0.75));
	vec3 ear_edge = rim_color.rgb * (smoothstep(0.24, 0.74, fresnel) * ear_m * 0.10);

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.88, is_eye);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;

	vec3 coat_em = moon_rim + ear_edge;
	vec3 eye_em = eye_glow_color.rgb * 0.46;
	EMISSION = clamp(mix(coat_em, eye_em, is_eye), vec3(0.0), vec3(0.52));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 l_col = clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0));
	if (LIGHT_IS_DIRECTIONAL) {
		// Cel-shading a 3 bande antracite-blu con pavimento minimo anti-#000000
		float lit = (ndl * 0.50 + 0.50) * mix(0.28, 1.0, ATTENUATION);
		float b_mid = smoothstep(0.24, 0.36, lit);
		float b_hi = smoothstep(0.60, 0.72, lit);

		vec3 sh_col = vec3(0.38, 0.44, 0.54);
		vec3 mid_col = vec3(0.66, 0.74, 0.86);
		vec3 hi_col = vec3(0.92, 1.00, 1.12);

		vec3 cel = mix(sh_col, mid_col, b_mid);
		cel = mix(cel, hi_col, b_hi);
		vec3 dir_contrib = ALBEDO * cel * vec3(0.90, 0.94, 1.00);
		// Pavimento minimo antracite bluastro (#1B2230): volume di Nyx sempre leggibile mai nero pieno
		dir_contrib = max(dir_contrib, vec3(0.012, 0.016, 0.025));
		DIFFUSE_LIGHT += dir_contrib;
	} else {
		float p_lit = max(ndl, 0.0) * ATTENUATION;
		float p_cel = smoothstep(0.06, 0.16, p_lit) * 0.44 + smoothstep(0.36, 0.48, p_lit) * 0.56;
		DIFFUSE_LIGHT += ALBEDO * l_col * (p_cel * 0.38);
	}

	if (v_ear_mask > 0.01) {
		vec3 lv_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
		vec3 ll_safe = dot(LIGHT, LIGHT) > 0.000001 ? normalize(LIGHT) : vec3(0.0, 1.0, 0.0);
		float back_dot = max(dot(lv_safe, -ll_safe), 0.0);
		float ear_trans = pow(max(back_dot, 0.0001), 2.4) * v_ear_mask;
		DIFFUSE_LIGHT += ear_translucency_color.rgb * l_col * ATTENUATION * (ear_trans * 0.34);
	}
}
