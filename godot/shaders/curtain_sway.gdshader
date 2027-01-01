shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// Shader tessile PBR per tende in lino pesante drappeggiato (Pass 3/4):
// - Pieghe scultoree con micro-AO nelle cavita e trama lino PBR reale (normal + roughness)
// - Embrasse che trattiene il telo a v ~ 0.62 lasciando ondeggiare morbidamente l'orlo nella brezza del 2056
// - Traslucenza calda/lunare sui bordi rivolti alla finestra (BACKLIGHT), zero lucentezza plastica (SPECULAR = 0.04)

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float has_normal_tex : hint_range(0.0, 1.0) = 1.0;
uniform float has_roughness_tex : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint_past : source_color = vec4(0.70, 0.63, 0.52, 1.0);
uniform vec4 tint_future : source_color = vec4(0.18, 0.24, 0.34, 1.0);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float wind_strength : hint_range(0.0, 1.0) = 0.0;
uniform float phase_offset = 0.0;
uniform float side_sign = 1.0;

varying float v_fold_depth;

void vertex() {
	v_fold_depth = VERTEX.z;
	// Il laccio/embrasse a v ~ 0.62 smorza la brezza in vita e lascia muovere l'orlo inferiore e la pancia superiore
	float tie_d = (UV.y - 0.62) / 0.14;
	float tie_pin = exp(-(tie_d * tie_d));
	float hang = smoothstep(0.06, 0.96, UV.y) * (1.0 - tie_pin * 0.72);
	float gust = 0.62 + 0.38 * sin(TIME * 0.52 + phase_offset * 0.7);
	float wave_a = sin(TIME * 1.15 + UV.y * 2.8 + UV.x * 2.1 + phase_offset);
	float wave_b = cos(TIME * 0.78 + UV.y * 1.9 - UV.x * 1.7 + phase_offset * 1.4);
	float sway_z = (wave_a * 0.048 + wave_b * 0.022) * hang * wind_strength * gust;
	float sway_x = (wave_b * 0.024 + 0.014 * sin(TIME * 0.64 + phase_offset)) * hang * wind_strength * gust;
	VERTEX.z += sway_z;
	VERTEX.x += sway_x * side_sign;
}

void fragment() {
	vec2 tiled_uv = UV * vec2(2.6, 4.4);
	vec3 tex = texture(albedo_texture, tiled_uv).rgb;
	vec3 tint = mix(tint_past.rgb, tint_future.rgb, timeline);
	vec3 base = tex * tint;

	// Ombra morbida nelle pieghe incavate + lieve sporco verso l'orlo inferiore nel 2056
	float fold_ao = clamp(0.84 + v_fold_depth * 2.1, 0.68, 1.06);
	float hem_wear = smoothstep(0.68, 1.0, UV.y) * timeline * 0.24;
	base = mix(base, base * vec3(0.62, 0.68, 0.78), hem_wear);

	// Traslucenza morbida lungo il bordo interno esposto alla finestra (caldo 1956 / lunare 2056)
	float inner_edge = side_sign > 0.0 ? (1.0 - smoothstep(0.0, 0.42, UV.x)) : smoothstep(0.58, 1.0, UV.x);
	float v_window_band = smoothstep(0.04, 0.20, UV.y) * (1.0 - smoothstep(0.76, 0.98, UV.y));
	float trans_mask = inner_edge * v_window_band;

	// Velluto/lino morbido sui bordi tangenti
	vec3 n_safe = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	vec3 v_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = max(dot(n_safe, v_safe), 0.0);
	float sheen = pow(max(1.0 - ndotv, 0.0001), 2.8) * 0.08;
	vec3 out_col = clamp(base * fold_ao + tint * sheen, vec3(0.02), vec3(0.76));

	vec3 sampled_n = texture(normal_texture, tiled_uv).rgb;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), sampled_n, clamp(has_normal_tex, 0.0, 1.0));
	NORMAL_MAP_DEPTH = 0.54 * clamp(has_normal_tex, 0.0, 1.0);

	float sampled_r = texture(roughness_texture, tiled_uv).r;
	float map_r = mix(0.94, sampled_r, clamp(has_roughness_tex, 0.0, 1.0));
	ALBEDO = out_col;
	METALLIC = 0.0;
	ROUGHNESS = clamp(mix(max(map_r, 0.88), 0.97, timeline * 0.45), 0.88, 0.98);
	SPECULAR = 0.04;
	vec3 bl_col = mix(vec3(0.58, 0.44, 0.26), vec3(0.24, 0.40, 0.60), timeline);
	BACKLIGHT = bl_col * (0.28 + 0.72 * trans_mask);
	// Sottilissima luce filtrata nel bordo interno (mai effetto neon, max 0.06)
	vec3 edge_glow = mix(vec3(0.052, 0.040, 0.022), vec3(0.022, 0.036, 0.056), timeline);
	EMISSION = edge_glow * trans_mask;
}
