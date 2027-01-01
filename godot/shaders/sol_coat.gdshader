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
uniform vec4 coat_tint : source_color = vec4(1.00, 0.94, 0.86, 1.0);
uniform vec4 rim_color : source_color = vec4(1.00, 0.90, 0.56, 1.0);
uniform vec4 ear_translucency_color : source_color = vec4(0.98, 0.62, 0.42, 1.0);
uniform vec4 eye_glow_color : source_color = vec4(1.00, 0.86, 0.38, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.56;
uniform float rim_power : hint_range(1.5, 5.0) = 2.3;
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
		// Solleva il manto fulvo verso un arancio-miele luminoso e caldo che stacca netto sul tappeto bordeaux
		vec3 lifted = pow(max(base_c, vec3(0.0001)), vec3(0.58));
		coat = mix(base_c, lifted, 0.86);
		coat = mix(coat, coat * (0.96 + fur_col * 0.08), 0.14);
	} else {
		vec3 base_coat = pow(max(src_col * coat_tint.rgb, vec3(0.0001)), vec3(0.62));
		coat = mix(base_coat, fur_col, 0.42);
		float chest_mask = smoothstep(0.06, 0.20, fz) * smoothstep(0.24, 0.08, v_local_pos.y);
		coat = mix(coat, vec3(0.92, 0.82, 0.64), chest_mask * 0.40);
	}
	// Arancio-miele dorato pulito e vibrante (stacco immediato dal bordeaux scuro)
	float coat_luma = dot(coat, vec3(0.299, 0.587, 0.114));
	coat = clamp(mix(vec3(coat_luma), coat, 1.12) * vec3(1.12, 1.03, 0.84), vec3(0.10), vec3(0.96));

	// Rim-light calda dorata dedicata sul contorno esterno (orecchie, testa, profilo dorso e coda, mai macchia piatta sul centro)
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), clamp(rim_power, 2.6, 3.6));
	float rim_step = smoothstep(0.34, 0.52, fresnel);
	vec3 wn = normalize(v_world_normal);
	float top_side_bias = smoothstep(-0.30, 0.55, wn.y) * 0.65 + 0.35;
	float win_bias = smoothstep(-0.40, 0.65, dot(wn, normalize(key_light_dir))) * 0.35 + 0.65;
	vec3 warm_rim = vec3(1.00, 0.88, 0.48) * (rim_step * clamp(rim_strength, 0.48, 0.72) * top_side_bias * win_bias * (1.0 - nose_m * 0.75));

	ALBEDO = mix(coat, eye_glow_color.rgb * 0.90, is_eye * 0.92);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;

	vec3 eye_em = eye_glow_color.rgb * 0.74;
	EMISSION = clamp(mix(warm_rim + coat * 0.08, eye_em, is_eye), vec3(0.0), vec3(0.84));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Cel-shading a 3 bande calde coerente con l'Uber-Shader di Stanza 1
		float lit = (ndl * 0.46 + 0.54) * mix(0.36, 1.0, ATTENUATION);
		float b_mid = smoothstep(0.24, 0.32, lit);
		float b_hi = smoothstep(0.60, 0.68, lit);

		vec3 sh_col = vec3(0.68, 0.46, 0.34);  // Ombra calda ambra-miele (mai scura/grigia)
		vec3 mid_col = vec3(1.08, 0.98, 0.84);
		vec3 hi_col = vec3(1.30, 1.16, 0.92);

		vec3 cel = mix(sh_col, mid_col, b_mid);
		cel = mix(cel, hi_col, b_hi);
		DIFFUSE_LIGHT += ALBEDO * cel * vec3(1.00, 0.95, 0.85);
	} else {
		float p_lit = max(ndl, 0.0) * ATTENUATION;
		float p_cel = smoothstep(0.06, 0.16, p_lit) * 0.45 + smoothstep(0.38, 0.50, p_lit) * 0.55;
		DIFFUSE_LIGHT += ALBEDO * clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0)) * (p_cel * 0.50);
	}

	// Traslucenza morbida rosato-ambra sulle punte delle orecchie
	if (v_ear_mask > 0.01) {
		float back_dot = max(dot(normalize(VIEW), -normalize(LIGHT)), 0.0);
		float ear_trans = pow(max(back_dot, 0.0001), 2.2) * v_ear_mask;
		DIFFUSE_LIGHT += ear_translucency_color.rgb * clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0)) * ATTENUATION * (ear_trans * 0.48);
	}
}
