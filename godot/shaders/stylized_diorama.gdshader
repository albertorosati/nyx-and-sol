shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 base_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float roughness_value : hint_range(0.72, 0.98) = 0.86;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.045;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 0.45) = 0.05;
uniform vec4 rim_color_past : source_color = vec4(0.94, 0.72, 0.44, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.62, 0.80, 0.98, 1.0);
uniform vec4 shadow_tint_past : source_color = vec4(0.32, 0.16, 0.18, 1.0);
uniform vec4 shadow_tint_future : source_color = vec4(0.13, 0.21, 0.42, 1.0);
uniform float ambient_floor_past : hint_range(0.0, 0.45) = 0.125;
uniform float ambient_floor_future : hint_range(0.0, 0.45) = 0.175;

varying vec3 v_world_pos;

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

	// Coesione cromatica pulita nel 2056: sposta leggermente i toni caldi verso ardesia/indaco (mai verde oliva)
	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 cool_desat = mix(base, vec3(luma) * vec3(0.84, 0.92, 1.08), 0.34);
	base = mix(base, cool_desat, timeline);

	// Leggera variazione tonale verticale: soffitto e parte alta dei muri piu intimi
	float height_lift = clamp((1.8 - v_world_pos.y) * 0.026, -0.08, 0.05);
	base = clamp(base * (1.0 + height_lift), vec3(0.03), vec3(0.95));

	ALBEDO = base;
	ROUGHNESS = clamp(roughness_value, 0.72, 0.98);
	METALLIC = 0.0;
	SPECULAR = 0.10;

	// Fresnel rim-light discreto + leggero bevel cromatico sui mobili molto scuri (baule, armadi, banconi)
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.75);
	float dark_surface_boost = mix(2.15, 1.0, smoothstep(0.05, 0.28, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_surface_boost);

	vec3 sh_floor_past = base * ambient_floor_past + shadow_tint_past.rgb * 0.036;
	vec3 sh_floor_fut = base * ambient_floor_future + shadow_tint_future.rgb * 0.068;
	vec3 floor_lift = mix(sh_floor_past, sh_floor_fut, timeline);

	EMISSION = clamp(floor_lift + rim, vec3(0.0), vec3(0.52));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float lit = smoothstep(0.16, 0.82, half_lambert);
	vec3 sh_tint = mix(shadow_tint_past.rgb, shadow_tint_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * 0.38, vec3(1.0), lit);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * 0.82;
}
