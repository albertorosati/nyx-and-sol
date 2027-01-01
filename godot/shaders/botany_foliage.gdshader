shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Shader botanico per fogliame, fronde di felce e muschio in Nyx & Sol.
// 100% compatibile Godot 4.3 Desktop Forward+ e Android/Web GLES3 (gl_compatibility).
// - Alpha scissor nitido (zero trasparenza ordinata costosa)
// - Vento sottile ancorato alla base dello stelo (UV.y = 0 fisso, UV.y = 1 oscilla)
// - Translucenza morbida controluce / Fresnel sui margini fogliari
// - Pavimento ambientale moderato anti-nero assoluto (<= 0.08)

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 translucency_tint : source_color = vec4(0.16, 0.38, 0.28, 1.0);
uniform vec4 bio_vein_tint : source_color = vec4(0.18, 0.72, 0.64, 1.0);
uniform float bio_vein_strength : hint_range(0.0, 1.0) = 0.0;
uniform float sway_strength : hint_range(0.0, 0.10) = 0.032;
uniform float wind_gust : hint_range(0.5, 2.2) = 1.0;
uniform float ambient_floor : hint_range(0.0, 0.08) = 0.048;
uniform float roughness_val : hint_range(0.55, 0.98) = 0.90;

vec3 safe_norm(vec3 v, vec3 fallback) {
	float len2 = dot(v, v);
	return len2 > 0.000001 ? (v / sqrt(len2)) : fallback;
}

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Base della foglia (UV.y ~ 1) ancorata al ramo/vaso, punta (UV.y ~ 0) mobile nella brezza
	float tip = smoothstep(0.06, 1.0, 1.0 - UV.y);
	// Raffica morbida periodica ogni ~7.5s (sincronizzata alle tende delle finestre rotte)
	float gust_cycle = 0.5 + 0.5 * sin(TIME * 0.84 + wpos.x * 0.22 + wpos.z * 0.18 + 0.7);
	float gust_env = (0.58 + 0.62 * pow(max(gust_cycle, 0.0001), 2.2)) * wind_gust;
	float phase = TIME * 1.3 + wpos.x * 2.1 + wpos.z * 1.7 + wpos.y * 0.85;
	float gust = sin(phase) + 0.34 * cos(TIME * 2.05 + wpos.x * 3.2 - wpos.z * 2.4);
	VERTEX.x += gust * sway_strength * gust_env * tip;
	VERTEX.y += sin(TIME * 1.65 + wpos.z * 2.3 + wpos.x * 1.1) * sway_strength * 0.44 * gust_env * tip;
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	ALPHA = clamp(tex.a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;

	// Sfumatura organica base-punta (base raccolta, margine leggibile senza mai sbiancare)
	float tip_f = clamp(1.0 - UV.y, 0.0, 1.0);
	float grad = mix(0.84, 1.04, tip_f);
	vec3 col = clamp(tex.rgb * tint_color.rgb * grad, vec3(0.015), vec3(0.72));
	ALBEDO = col;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	SPECULAR = 0.08;

	// Niente FRONT_FACING (non sicuro su GLES3/WebGL2 Godot 4.3): NORMAL e' gia' orientata verso camera
	vec3 nd_safe = safe_norm(NORMAL, vec3(0.0, 1.0, 0.0));
	vec3 vd_safe = safe_norm(VIEW, vec3(0.0, 0.0, 1.0));
	float fres_base = max(1.0 - clamp(dot(nd_safe, vd_safe), 0.0, 1.0), 0.0001);
	float fresnel = pow(fres_base, 2.6);
	vec3 backlit = translucency_tint.rgb * (0.018 + fresnel * 0.044) * (0.45 + 0.55 * tip_f);
	float vein_luma = max(tex.g - tex.r * 0.72, 0.0);
	float vein_mask = clamp(smoothstep(0.08, 0.28, vein_luma) * (0.35 + 0.65 * tip_f), 0.0, 1.0);
	vec3 bio_em = bio_vein_tint.rgb * (vein_mask * 0.085 + pow(max(tip_f, 0.0001), 2.4) * 0.036) * bio_vein_strength;
	vec3 soft_ambient = max(col, vec3(0.032)) * ambient_floor;
	EMISSION = clamp(soft_ambient + backlit + bio_em, vec3(0.0), vec3(0.14));
}

void light() {
	vec3 n_l = safe_norm(NORMAL, vec3(0.0, 1.0, 0.0));
	vec3 l_d = safe_norm(LIGHT, vec3(0.0, 1.0, 0.0));
	vec3 v_d = safe_norm(VIEW, vec3(0.0, 0.0, 1.0));
	float ndl = max(dot(n_l, l_d), 0.0);
	float wrap_back = max(dot(-n_l, l_d), 0.0) * 0.28;
	float trans_cone = pow(max(dot(-v_d, l_d), 0.0001), 2.8) * 0.34;
	vec3 lit_rgb = clamp(LIGHT_COLOR * clamp(ATTENUATION, 0.0, 1.0), vec3(0.0), vec3(1.15));
	vec3 sss = translucency_tint.rgb * (wrap_back + trans_cone) * lit_rgb * 0.42;
	DIFFUSE_LIGHT += clamp((ALBEDO * (ndl * 0.88 + 0.08) * lit_rgb) + sss, vec3(0.0), vec3(2.0));
}


