shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

// Shader vetro ottico realistico per Nyx & Sol (Godot 4.3 · Forward+ & GLES3/WebGL2).
// - Riflesso Fresnel Schlick autentico (trasparente frontale, lucido/riflettente di taglio)
// - Micro-aloni di polvere/ditate nella roughness (0.04–0.22)
// - Condensa statica e rivoli lenti di pioggia sulle finestre nel 2056 (rain_mode = 1.0)
// - Zero hint_screen_texture: 100% sicuro su Desktop, Android e WebGL2.

uniform vec4 tint_color : source_color = vec4(0.76, 0.84, 0.90, 1.0);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float rain_mode : hint_range(0.0, 1.0) = 0.0;
uniform float base_alpha : hint_range(0.01, 0.60) = 0.06;
uniform float edge_alpha : hint_range(0.10, 0.85) = 0.42;
uniform float roughness_min : hint_range(0.02, 0.25) = 0.04;
uniform float roughness_max : hint_range(0.08, 0.55) = 0.22;
uniform float ior_fresnel : hint_range(1.5, 6.0) = 4.2;
uniform float dust_strength : hint_range(0.0, 1.0) = 0.52;
uniform float uv_scale_val : hint_range(0.5, 8.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	v += vnoise(p) * 0.62;
	v += vnoise(p * 2.13 + vec2(11.7, 5.3)) * 0.38;
	return v;
}

void fragment() {
	vec2 uv_s = UV * uv_scale_val;
	vec3 n_dir = FRONT_FACING ? NORMAL : -NORMAL;
	float ndv = clamp(dot(normalize(n_dir), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndv, 0.0001), ior_fresnel);
	float schlick = clamp(0.04 + 0.96 * fresnel, 0.0, 1.0);

	// Micro-aloni organici di polvere/ditate (piu evidenti ai bordi e nel 2056)
	float edge_uv = max(
		smoothstep(0.32, 0.50, abs(UV.x - 0.5)),
		smoothstep(0.32, 0.50, abs(UV.y - 0.5))
	);
	float dust_n = fbm2(uv_s * 5.2 + vec2(2.1, 7.4));
	float smudge = smoothstep(0.42, 0.84, fbm2(uv_s * 2.9 + vec2(9.3, 1.7)));
	float grime = clamp((dust_n * 0.55 + smudge * 0.45) * (0.45 + 0.55 * edge_uv) * dust_strength, 0.0, 1.0);
	float era_grime = mix(grime * 0.72, clamp(grime * 1.18 + 0.14 * edge_uv, 0.0, 1.0), timeline);

	// Condensa statica e rivoli lenti di pioggia sulle finestre nel 2056
	float rain_active = rain_mode * smoothstep(0.18, 0.92, timeline);
	float condensation = 0.0;
	float streak_spec = 0.0;
	if (rain_active > 0.001) {
		float mist_n = fbm2(uv_s * 4.4 + vec2(0.0, 3.2));
		condensation = smoothstep(0.36, 0.82, mist_n) * (0.42 + 0.58 * edge_uv) * rain_active;

		// Rivoli verticali lenti con lieve serpeggiamento
		float col_x = UV.x * 16.0;
		float col_id = floor(col_x);
		float col_f = fract(col_x) - 0.5;
		float col_seed = hash21(vec2(col_id, 19.7));
		float active_col = step(0.44, col_seed);
		float wobble = sin(UV.y * 18.0 + col_seed * 17.0) * 0.11;
		float speed = 0.045 + col_seed * 0.032;
		float head = fract(UV.y + TIME * speed + col_seed * 5.0);
		float drop_d = length(vec2((col_f - wobble) * 1.35, (head - 0.5) * 4.2));
		float drop_mask = (1.0 - smoothstep(0.12, 0.28, drop_d)) * active_col;
		float tail_w = exp(-abs(col_f - wobble) * 14.0);
		float tail_mask = tail_w * smoothstep(0.0, 0.48, head) * (1.0 - smoothstep(0.48, 0.62, head)) * active_col * 0.62;
		float streak = clamp(drop_mask + tail_mask, 0.0, 1.0) * rain_active;
		streak_spec = streak;
		condensation = max(0.0, condensation * (1.0 - streak * 0.65));
	}

	vec3 dust_col = mix(vec3(0.70, 0.68, 0.64), vec3(0.48, 0.58, 0.70), timeline);
	vec3 glass_col = mix(tint_color.rgb, dust_col, clamp(era_grime * 0.42 + condensation * 0.34, 0.0, 0.65));
	glass_col = mix(glass_col, vec3(0.74, 0.85, 0.96), clamp(streak_spec * 0.45, 0.0, 0.50));
	ALBEDO = clamp(glass_col, vec3(0.05), vec3(0.95));

	float r_val = mix(roughness_min, roughness_max, clamp(era_grime + condensation * 0.58, 0.0, 1.0));
	// I rivoli d'acqua bagnata risultano lucidi in contrasto con la condensa satinata
	r_val = mix(r_val, 0.03, clamp(streak_spec * 0.88, 0.0, 1.0));
	ROUGHNESS = clamp(r_val, 0.025, 0.48);
	METALLIC = 0.06;
	SPECULAR = mix(0.62, 0.92, clamp(schlick * 0.7 + streak_spec * 0.5, 0.0, 1.0));

	// Micro-glint ambientale sui bordi Fresnel e goccioline
	vec3 rim_col = mix(vec3(0.90, 0.86, 0.78), vec3(0.62, 0.78, 0.96), timeline);
	EMISSION = clamp(rim_col * (fresnel * 0.08 + streak_spec * 0.06), vec3(0.0), vec3(0.16));

	float out_a = mix(base_alpha, edge_alpha, schlick);
	out_a += era_grime * 0.075 + condensation * 0.095 + streak_spec * 0.14;
	ALPHA = clamp(out_a, 0.02, 0.68);
}
