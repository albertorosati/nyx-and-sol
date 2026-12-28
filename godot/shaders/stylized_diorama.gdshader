shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 base_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float roughness_value : hint_range(0.72, 0.98) = 0.86;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.045;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 0.45) = 0.06;
uniform vec4 rim_color_past : source_color = vec4(0.96, 0.74, 0.46, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.64, 0.82, 0.99, 1.0);
uniform vec4 shadow_tint_past : source_color = vec4(0.36, 0.19, 0.18, 1.0);
uniform vec4 shadow_tint_future : source_color = vec4(0.16, 0.25, 0.48, 1.0);
uniform float ambient_floor_past : hint_range(0.0, 0.45) = 0.165;
uniform float ambient_floor_future : hint_range(0.0, 0.45) = 0.215;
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
	vec3 base = tex_col * base_tint.rgb;

	// Variazione pittorica fluida su 2 ottave in world-space (niente blocchi pixelati)
	vec2 wp = vec2(v_world_pos.x + v_world_pos.z * 0.45, v_world_pos.y * 0.85 + v_world_pos.z * 0.72);
	float n1 = vnoise(wp * 1.15);
	float n2 = vnoise(wp * 2.65 + vec2(7.3, 4.1));
	float brush = (n1 * 0.65 + n2 * 0.35 - 0.5) * 2.0;
	base *= (1.0 + brush * painterly_strength);

	// Coesione cromatica nel 2056: sposta verso ardesia/indaco e smorza i bianchi/fogli troppo accesi di notte
	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 cool_desat = mix(base, vec3(luma) * vec3(0.82, 0.90, 1.08), 0.40);
	float bright_damp = mix(1.0, 0.74, smoothstep(0.46, 0.82, luma));
	base = mix(base, cool_desat * bright_damp, timeline);

	// Leggera variazione tonale verticale
	float height_lift = clamp((1.8 - v_world_pos.y) * 0.022, -0.07, 0.05);
	base = clamp(base * (1.0 + height_lift), vec3(0.045), vec3(0.92));

	ALBEDO = base;
	ROUGHNESS = clamp(roughness_value, 0.72, 0.98);
	METALLIC = 0.0;
	SPECULAR = 0.10;

	// Hemisphere fill in world-space (1956 ambra/ocra alto + bordeaux basso | 2056 blu notte/indaco)
	// Da volume ai mobili scuri (librerie, armadi, caminetto, poltrone) eliminando i neri schiacciati
	float hemi_t = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 hemi_past = mix(vec3(0.16, 0.075, 0.068), vec3(0.36, 0.24, 0.14), hemi_t);
	vec3 hemi_fut = mix(vec3(0.065, 0.10, 0.21), vec3(0.18, 0.29, 0.52), hemi_t);
	vec3 hemi_col = mix(hemi_past, hemi_fut, timeline);

	// Rim-light Fresnel discreto + spinta sui mobili scuri per leggibilita silhouette in penombra
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.55);
	float dark_surface_boost = mix(2.35, 1.0, smoothstep(0.04, 0.28, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_surface_boost);

	// Highlight interattivo discreto e coerente con l'epoca quando il gatto e vicino
	vec3 hover_col = mix(vec3(1.0, 0.76, 0.38), vec3(0.56, 0.82, 1.0), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.14 + fresnel * 0.36);

	float dark_lift = mix(1.42, 1.0, smoothstep(0.05, 0.26, luma));
	vec3 sh_floor_past = base * (ambient_floor_past * dark_lift) + hemi_col * (0.11 + base * 0.18);
	vec3 sh_floor_fut = base * (ambient_floor_future * dark_lift) + hemi_col * (0.13 + base * 0.20);
	vec3 floor_lift = mix(sh_floor_past, sh_floor_fut, timeline);

	// Clamp sotto 0.78 cosi solo vere fonti emissive attivano il bloom selettivo
	EMISSION = clamp(floor_lift + rim + hover_em, vec3(0.0), vec3(0.76));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float lit = smoothstep(0.14, 0.84, half_lambert);
	vec3 sh_tint = mix(shadow_tint_past.rgb, shadow_tint_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * 0.44, vec3(1.0), lit);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * 0.84;
}
