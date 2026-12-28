shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Shader spaziale "baked-look" per Nyx & Sol (100% compatibile Godot 4.3 Desktop Forward+ & Android GLES3).
// 1) Preserva SEMPRE albedo_texture, albedo_color e uv_scale (parquet, tappeti, mattoni, carta da parati, mobili).
// 2) Pavimento 2056 ardesia-indaco scuro (#172133) con EMISSION contenuta (<= 0.085) e riflessi umidi (ROUGHNESS 0.28-0.55).
// 3) Procedural Room AO in world-space + ombre cromatiche morbide anti-nero assoluto.
// 4) Rim-light Fresnel direzionale e void light() 100% valido (SPECULAR_AMOUNT, zero built-in non validi).

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float texture_strength : hint_range(0.0, 1.0) = 1.0;

uniform float roughness_value : hint_range(0.72, 0.98) = 0.88;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.032;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform vec3 room_half_extents = vec3(6.3, 3.4, 5.2);

uniform float rim_strength : hint_range(0.0, 0.45) = 0.16;
uniform vec4 rim_color_past : source_color = vec4(0.98, 0.76, 0.42, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.58, 0.88, 0.98, 1.0);

// Pavimento 2056 ardesia-indaco scuro (#172133 in sRGB, convertito automaticamente in lineare da source_color)
uniform vec4 floor_night_tint : source_color = vec4(0.090, 0.129, 0.200, 1.0);

// Ombre cromatiche piene anti-nero assoluto (#2b141c -> #5c3324 nel 1956 | #101d30 -> #233c5c nel 2056)
uniform vec4 shadow_ground_past : source_color = vec4(0.169, 0.078, 0.110, 1.0);
uniform vec4 shadow_sky_past : source_color = vec4(0.361, 0.200, 0.141, 1.0);
uniform vec4 shadow_ground_future : source_color = vec4(0.063, 0.114, 0.188, 1.0);
uniform vec4 shadow_sky_future : source_color = vec4(0.137, 0.235, 0.361, 1.0);
uniform float shadow_floor_energy : hint_range(0.04, 0.24) = 0.11;
uniform float hover_highlight : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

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

float calc_room_ao(vec3 wp, vec3 half_ext, float floor_flag) {
	vec3 he = max(half_ext, vec3(1.5));
	float nx = clamp(abs(wp.x) / he.x, 0.0, 1.15);
	float nz = clamp(abs(wp.z) / he.z, 0.0, 1.15);
	float edge_x = smoothstep(0.62, 1.02, nx);
	float edge_z = smoothstep(0.60, 1.02, nz);
	float corner_ao = 1.0 - (edge_x * edge_z * 0.36 + max(edge_x, edge_z) * 0.14);
	if (floor_flag > 0.5) {
		return clamp(corner_ao * (1.0 - max(edge_x, edge_z) * 0.10), 0.44, 1.0);
	}
	float base_wall_ao = mix(0.70, 1.0, smoothstep(0.0, 0.80, wp.y));
	float ceil_ao = mix(1.0, 0.74, smoothstep(he.y * 0.85, he.y * 1.72, wp.y));
	return clamp(base_wall_ao * ceil_ao * corner_ao, 0.46, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV * uv_scale);
	vec3 base_albedo = mix(albedo_color.rgb, tex.rgb * albedo_color.rgb, texture_strength);

	// Variazione pittorica delicata in world-space (non cancella mai venature, mattoni o trama tappeto)
	vec2 wp = vec2(world_pos.x + world_pos.z * 0.45, world_pos.y * 0.85 + world_pos.z * 0.72);
	float n1 = vnoise(wp * 1.15);
	float n2 = vnoise(wp * 2.65 + vec2(7.3, 4.1));
	float brush = (n1 * 0.65 + n2 * 0.35 - 0.5) * 2.0;
	vec3 base = base_albedo * (1.0 + brush * painterly_strength);

	float luma = dot(base, vec3(0.299, 0.587, 0.114));

	if (is_floor > 0.5) {
		// 1956: parquet noce caldo medio-scuro con venatura leggibile e morbida
		vec3 warm_floor = vec3(base.r * 1.02, base.g * 0.94, base.b * 0.86);
		// 2056: pavimento legno blu-ardesia SCURO (#172133) che mantiene leggibile la venatura delle assi
		float tex_luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float grain_mod = mix(1.0, clamp(0.62 + sqrt(max(tex_luma, 0.002)) * 0.76, 0.58, 1.32), texture_strength);
		vec3 cold_floor = floor_night_tint.rgb * grain_mod;
		base = mix(warm_floor, cold_floor, timeline);
	} else {
		// Coesione blu-indaco 2056 su pareti, mobili e tappeti mantenendo la trama e il colore leggibili
		vec3 cool_desat = mix(base, vec3(luma) * vec3(0.62, 0.78, 1.12), 0.38);
		float bright_damp = mix(1.0, 0.78, smoothstep(0.38, 0.78, luma));
		base = mix(base, cool_desat * bright_damp, timeline);
	}

	// 1) PROCEDURAL ROOM AO (profondita naturale su angoli, battiscopa e fascia alta)
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor);
	base = clamp(base * mix(0.78, 1.04, room_ao), vec3(0.008), vec3(0.88));
	ALBEDO = base;
	METALLIC = 0.0;

	// 2) CONTRASTO MATERICO: parquet vivo (cerato 1956 / umido 2056 0.28-0.55) vs pareti/tappeti/stoffe opache
	if (is_floor > 0.5) {
		float grain_long = vnoise(vec2(world_pos.x * 1.85, world_pos.z * 7.2));
		float grain_fine = vnoise(world_pos.xz * 4.4 + vec2(3.7, 9.1));
		float wood_var = clamp(grain_long * 0.65 + grain_fine * 0.35, 0.0, 1.0);
		float rough_past = mix(0.42, 0.68, wood_var);
		float rough_fut = mix(0.28, 0.55, wood_var);
		ROUGHNESS = mix(rough_past, rough_fut, timeline);
		SPECULAR = mix(0.36, 0.50, timeline);
	} else {
		ROUGHNESS = clamp(roughness_value, 0.78, 0.98);
		SPECULAR = 0.08;
	}

	// 3) FLOOR CROMATICO ANTI-NERO DISCRETO (molto basso sul pavimento <= 0.085, morbido su muri/mobili)
	float hemi = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sh_ground = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 sh_sky = mix(shadow_sky_past.rgb, shadow_sky_future.rgb, timeline);
	vec3 hemi_tint = mix(sh_ground, sh_sky, hemi);

	vec3 gi_wall = hemi_tint * (base * 0.85 + vec3(0.018)) * room_ao * mix(1.45, 1.90, timeline);
	// Sul pavimento il floor anti-nero e strettamente discreto (0.06-0.085 max) e legato all'albedo scuro
	vec3 gi_floor_raw = hemi_tint * (base * 1.10 + vec3(0.010)) * room_ao * (shadow_floor_energy * 6.2);
	vec3 gi_floor_clamped = clamp(gi_floor_raw, vec3(0.0), vec3(0.082));
	vec3 gi_term = mix(gi_wall, gi_floor_clamped, is_floor);

	// 4) RIM-LIGHT PITTORICO DIREZIONALE (oro caldo 1956 | argento-ciano 2056)
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	float dark_boost = mix(1.65, 0.70, smoothstep(0.04, 0.28, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_boost) * (1.0 - is_floor * 0.95) * mix(0.68, 1.0, room_ao);

	// Highlight interattivo discreto di prossimita
	vec3 hover_col = mix(vec3(0.98, 0.76, 0.38), vec3(0.54, 0.84, 0.98), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.12 + fresnel * 0.28);

	// Sul pavimento cap severo <= 0.09 (mai lastra luminosa); sui mobili/muri <= 0.48
	vec3 max_em = mix(vec3(0.48), vec3(0.088), is_floor);
	EMISSION = clamp(gi_term + rim + hover_em, vec3(0.0), max_em);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float lit = smoothstep(0.18, 0.88, half_lambert);
	vec3 sh_tint = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * 0.45, vec3(1.0), lit);
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor);
	float ao_direct = mix(0.74, 1.0, room_ao);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * ao_direct * 0.92;

	// Riflessi speculari morbidi su legno cerato (1956) e assi umide (2056) usando SPECULAR_AMOUNT (valido in Godot 4.3!)
	if (ndl > 0.0 && SPECULAR_AMOUNT > 0.14) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float gloss = clamp(1.0 - ROUGHNESS, 0.05, 0.85);
		float spec_pow = mix(12.0, 52.0, gloss * gloss);
		float spec = pow(ndh, spec_pow) * (0.12 + gloss * 0.36) * SPECULAR_AMOUNT;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * ao_direct * 0.50;
	}
}
