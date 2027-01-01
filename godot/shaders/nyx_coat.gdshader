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
uniform vec4 spirit_deep : source_color = vec4(0.045, 0.058, 0.088, 1.0);
uniform vec4 spirit_mid : source_color = vec4(0.095, 0.125, 0.185, 1.0);
uniform vec4 rim_color : source_color = vec4(0.76, 0.90, 1.0, 1.0);
uniform vec4 ear_translucency_color : source_color = vec4(0.62, 0.78, 0.96, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(0.86, 0.98, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.68;
uniform float rim_power : hint_range(1.6, 5.5) = 2.6;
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

	// Manto nero opaco vellutato (#10151E - #1E283A), leggibile e coerente con la palette blu-notte
	vec3 deep_black = vec3(0.042, 0.054, 0.080);
	vec3 slate_black = vec3(0.095, 0.125, 0.175);
	vec3 coat;
	if (has_albedo_tex) {
		float accent_mask = smoothstep(0.22, 0.46, luma);
		vec3 body_col = mix(deep_black, slate_black, clamp(fur_h * 0.85, 0.0, 1.0));
		vec3 accent_col = vec3(0.15, 0.19, 0.25);
		coat = mix(body_col, accent_col, accent_mask * 0.55);
	} else {
		coat = mix(deep_black, slate_black, clamp(fur_h * 0.75, 0.0, 1.0));
	}

	// Rim-light lunare argentata nitida su dorso, testa, orecchie e coda (stacca nettamente Nyx dal tappeto)
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), clamp(rim_power, 2.2, 3.2));
	float rim_step = smoothstep(0.28, 0.48, fresnel);
	vec3 wn = normalize(v_world_normal);
	float back_ear_bias = clamp(smoothstep(-0.25, 0.48, wn.y) * 0.72 + 0.28 + ear_m * 0.45, 0.28, 1.25);
	float win_bias = smoothstep(-0.45, 0.65, dot(wn, normalize(key_light_dir))) * 0.35 + 0.65;
	vec3 moon_rim = rim_color.rgb * (rim_step * clamp(rim_strength, 0.56, 0.84) * back_ear_bias * win_bias * (1.0 - nose_m * 0.75));
	// Sottilissimo filo lunare extra sulle punte delle orecchie
	vec3 ear_edge = rim_color.rgb * (smoothstep(0.18, 0.42, fresnel) * ear_m * 0.38);

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.94, is_eye);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;

	vec3 coat_em = coat * 0.16 + moon_rim + ear_edge;
	vec3 eye_em = eye_glow_color.rgb * 0.94;
	EMISSION = clamp(mix(coat_em, eye_em, is_eye), vec3(0.0), vec3(0.94));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Cel-shading opaco a 3 bande fredde coerente con Stanza 1 (zero nero fangoso)
		float lit = (ndl * 0.48 + 0.52) * mix(0.38, 1.0, ATTENUATION);
		float b_mid = smoothstep(0.26, 0.35, lit);
		float b_hi = smoothstep(0.62, 0.70, lit);

		vec3 sh_col = vec3(0.45, 0.56, 0.74);
		vec3 mid_col = vec3(0.92, 1.02, 1.18);
		vec3 hi_col = vec3(1.25, 1.40, 1.62);

		vec3 cel = mix(sh_col, mid_col, b_mid);
		cel = mix(cel, hi_col, b_hi);
		DIFFUSE_LIGHT += ALBEDO * cel * vec3(0.88, 0.95, 1.04);
	} else {
		float p_lit = max(ndl, 0.0) * ATTENUATION;
		float p_cel = smoothstep(0.06, 0.16, p_lit) * 0.45 + smoothstep(0.36, 0.48, p_lit) * 0.55;
		DIFFUSE_LIGHT += ALBEDO * clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0)) * (p_cel * 0.56);
	}

	if (v_ear_mask > 0.01) {
		float back_dot = max(dot(normalize(VIEW), -normalize(LIGHT)), 0.0);
		float ear_trans = pow(max(back_dot, 0.0001), 2.2) * v_ear_mask;
		DIFFUSE_LIGHT += ear_translucency_color.rgb * clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0)) * ATTENUATION * (ear_trans * 0.52);
	}
}
