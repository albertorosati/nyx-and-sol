shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 base_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float roughness_value : hint_range(0.72, 0.98) = 0.88;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.042;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 0.45) = 0.06;
uniform vec4 rim_color_past : source_color = vec4(0.96, 0.72, 0.42, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.62, 0.82, 0.98, 1.0);
uniform vec4 shadow_tint_past : source_color = vec4(0.28, 0.13, 0.15, 1.0);
uniform vec4 shadow_tint_future : source_color = vec4(0.10, 0.18, 0.38, 1.0);
uniform float ambient_floor_past : hint_range(0.0, 0.35) = 0.055;
uniform float ambient_floor_future : hint_range(0.0, 0.35) = 0.068;
uniform float hover_highlight : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	vec2 q = mod(p, 128.0);
	float h = dot(q, vec2(127.1, 311.7));
	return fract(sin(h) * 43758.5453);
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 scaled_uv = UV * uv_scale;
	vec3 tex_col = has_albedo_tex ? texture(albedo_tex, scaled_uv).rgb : vec3(1.0);

	// Sui pavimenti riduce il rumore ad alta frequenza della texture PBR per un look pittorico riposante
	if (is_floor > 0.5) {
		float tex_lum = dot(tex_col, vec3(0.299, 0.587, 0.114));
		tex_col = mix(vec3(0.55, 0.48, 0.41) * (0.72 + tex_lum * 0.56), tex_col, 0.58);
	}

	vec3 base = tex_col * base_tint.rgb;

	// Variazione pittorica morbida su 2 ottave in world-space
	vec2 wp = vec2(v_world_pos.x + v_world_pos.z * 0.45, v_world_pos.y * 0.85 + v_world_pos.z * 0.72);
	float n1 = vnoise(wp * 1.15);
	float n2 = vnoise(wp * 2.65 + vec2(7.3, 4.1));
	float brush = (n1 * 0.65 + n2 * 0.35 - 0.5) * 2.0;
	base *= (1.0 + brush * painterly_strength);

	float luma = dot(base, vec3(0.299, 0.587, 0.114));

	if (is_floor > 0.5) {
		// 1956: noce/mogano ricco mai arancione fosforescente
		vec3 warm_floor = vec3(base.r * 0.94, base.g * 0.86, base.b * 0.82);
		// 2056: pavimento freddo ardesia/blu-carbone (#1b2232 - #283040) fuso con i muri blu notte
		float floor_v = clamp(luma * 1.85, 0.18, 1.0);
		vec3 cold_floor = mix(vec3(0.106, 0.133, 0.196), vec3(0.165, 0.200, 0.268), floor_v);
		base = mix(warm_floor, cold_floor, timeline);
	} else {
		// Coesione cromatica 2056 su muri/mobili/tessuti + smorzamento carta/bianchi di notte
		vec3 cool_desat = mix(base, vec3(luma) * vec3(0.76, 0.86, 1.06), 0.52);
		float bright_damp = mix(1.0, 0.72, smoothstep(0.42, 0.78, luma));
		base = mix(base, cool_desat * bright_damp, timeline);
	}

	// Leggera variazione tonale verticale per profondita diorama
	float height_lift = clamp((1.6 - v_world_pos.y) * 0.025, -0.09, 0.04);
	base = clamp(base * (1.0 + height_lift), vec3(0.032), vec3(0.88));

	ALBEDO = base;
	ROUGHNESS = clamp(roughness_value, 0.74, 0.98);
	METALLIC = 0.0;
	SPECULAR = is_floor > 0.5 ? 0.04 : 0.09;

	// Penombra chiaroscuro controllata (1956 cacao/prugna scuro | 2056 blu indaco profondo ma leggibile)
	float hemi_t = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 hemi_past = mix(vec3(0.085, 0.038, 0.046), vec3(0.20, 0.115, 0.078), hemi_t);
	vec3 hemi_fut = mix(vec3(0.028, 0.048, 0.115), vec3(0.082, 0.145, 0.305), hemi_t);
	vec3 hemi_col = mix(hemi_past, hemi_fut, timeline);

	// Rim-light Fresnel selettivo sulle silhouette scure (baule, armadio, divano, pianoforte)
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.65);
	float dark_surface_boost = mix(2.65, 0.80, smoothstep(0.03, 0.24, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_surface_boost) * (1.0 - is_floor * 0.85);

	// Highlight interattivo discreto di prossimita
	vec3 hover_col = mix(vec3(0.98, 0.74, 0.36), vec3(0.54, 0.80, 0.98), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.12 + fresnel * 0.32);

	float dark_lift = mix(1.32, 1.0, smoothstep(0.04, 0.22, luma));
	float floor_damp = mix(1.0, 0.55, is_floor);
	vec3 sh_floor_past = base * (ambient_floor_past * dark_lift * floor_damp) + hemi_col * (0.042 + base * 0.068) * floor_damp;
	vec3 sh_floor_fut = base * (ambient_floor_future * dark_lift * floor_damp) + hemi_col * (0.052 + base * 0.085) * floor_damp;
	vec3 floor_lift = mix(sh_floor_past, sh_floor_fut, timeline);

	// Tutti i canali RGB strettamente <= 1.0 (sicurezza Android GLES3)
	EMISSION = clamp(floor_lift + rim + hover_em, vec3(0.0), vec3(0.62));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float lit = smoothstep(0.18, 0.88, half_lambert);
	vec3 sh_tint = mix(shadow_tint_past.rgb, shadow_tint_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * 0.28, vec3(1.0), lit);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * 0.88;
}
