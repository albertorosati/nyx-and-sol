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
uniform vec4 translucency_tint : source_color = vec4(0.24, 0.44, 0.34, 1.0);
uniform float sway_strength : hint_range(0.0, 0.10) = 0.032;
uniform float wind_gust : hint_range(0.5, 2.2) = 1.0;
uniform float ambient_floor : hint_range(0.0, 0.08) = 0.062;
uniform float roughness_val : hint_range(0.45, 0.96) = 0.78;

varying vec3 v_world_pos;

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
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;

	// Sfumatura organica base-punta (base leggermente piu raccolta, margine aperto)
	float tip_f = clamp(1.0 - UV.y, 0.0, 1.0);
	float grad = mix(0.86, 1.08, tip_f);
	vec3 col = clamp(tex.rgb * tint_color.rgb * grad, vec3(0.012), vec3(0.90));
	ALBEDO = col;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	SPECULAR = 0.14;

	// Translucenza sottile sui bordi fogliari + anti-nero moderato (<= 0.08)
	vec3 n_dir = FRONT_FACING ? NORMAL : -NORMAL;
	float fresnel = pow(1.0 - clamp(dot(normalize(n_dir), normalize(VIEW)), 0.0, 1.0), 2.4);
	vec3 backlit = translucency_tint.rgb * (0.028 + fresnel * 0.068) * (0.45 + 0.55 * tip_f);
	vec3 soft_ambient = max(col, vec3(0.035)) * ambient_floor;
	EMISSION = clamp(soft_ambient + backlit, vec3(0.0), vec3(0.11));
}

void light() {
	vec3 n_l = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 l_d = normalize(LIGHT);
	vec3 v_d = normalize(VIEW);
	float ndl = max(dot(n_l, l_d), 0.0);
	float wrap_back = max(dot(-n_l, l_d), 0.0) * 0.42;
	float trans_cone = pow(max(dot(-v_d, l_d), 0.0), 2.6) * 0.68;
	vec3 lit_rgb = clamp(LIGHT_COLOR * ATTENUATION, vec3(0.0), vec3(1.6));
	vec3 sss = translucency_tint.rgb * (wrap_back + trans_cone) * lit_rgb * 0.62;
	DIFFUSE_LIGHT += (ALBEDO * ndl * lit_rgb) + sss;
}

