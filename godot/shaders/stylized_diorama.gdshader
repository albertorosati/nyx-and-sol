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

// Pavimento 2056 legno-ardesia scuro desaturato (#141d2b in ombra, si apre solo sotto luna e funghi)
uniform vec4 floor_night_tint : source_color = vec4(0.056, 0.078, 0.112, 1.0);

// Ombre cromatiche piene anti-nero assoluto (#2b141c -> #5c3324 nel 1956 | #101d30 -> #233c5c nel 2056)
uniform vec4 shadow_ground_past : source_color = vec4(0.169, 0.078, 0.110, 1.0);
uniform vec4 shadow_sky_past : source_color = vec4(0.361, 0.200, 0.141, 1.0);
uniform vec4 shadow_ground_future : source_color = vec4(0.063, 0.114, 0.188, 1.0);
uniform vec4 shadow_sky_future : source_color = vec4(0.137, 0.235, 0.361, 1.0);
uniform float shadow_floor_energy : hint_range(0.04, 0.24) = 0.09;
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

float calc_room_ao(vec3 wp, vec3 half_ext, float floor_flag, float wall_flag) {
	vec3 he = max(half_ext, vec3(1.5));
	float nx = clamp(abs(wp.x) / he.x, 0.0, 1.15);
	float nz = clamp(abs(wp.z) / he.z, 0.0, 1.15);
	float edge_x = smoothstep(0.62, 1.02, nx);
	float edge_z = smoothstep(0.60, 1.02, nz);
	if (floor_flag > 0.5) {
		float floor_corner = 1.0 - (edge_x * edge_z * 0.34 + max(edge_x, edge_z) * 0.22);
		return clamp(floor_corner, 0.44, 1.0);
	}
	if (wall_flag > 0.5) {
		// Sui muri verticali scurisci solo gli angoli veri (edge_x * edge_z) e lievemente battiscopa/soffitto
		float wall_corner = 1.0 - edge_x * edge_z * 0.34;
		float base_wall_ao = mix(0.82, 1.0, smoothstep(0.0, 0.55, wp.y));
		float ceil_ao = mix(1.0, 0.80, smoothstep(he.y * 0.95, he.y * 1.75, wp.y));
		return clamp(base_wall_ao * ceil_ao * wall_corner, 0.56, 1.0);
	}
	float corner_ao = 1.0 - (edge_x * edge_z * 0.32 + max(edge_x, edge_z) * 0.12);
	float base_obj_ao = mix(0.74, 1.0, smoothstep(0.0, 0.72, wp.y));
	return clamp(base_obj_ao * corner_ao, 0.48, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV * uv_scale);
	vec3 base_albedo = mix(albedo_color.rgb, tex.rgb * albedo_color.rgb, texture_strength);

	// Rilevamento superfici verticali (muri e boiserie) per aprirle in 1956 e 2056 senza intaccare bordi scuri
	float is_wall = (1.0 - is_floor) * smoothstep(0.55, 0.25, abs(world_normal.y));

	// Variazione pittorica delicata in world-space (non cancella mai venature, mattoni o trama tappeto)
	vec2 wp = vec2(world_pos.x + world_pos.z * 0.45, world_pos.y * 0.85 + world_pos.z * 0.72);
	float n1 = vnoise(wp * 1.15);
	float n2 = vnoise(wp * 2.65 + vec2(7.3, 4.1));
	float brush = (n1 * 0.65 + n2 * 0.35 - 0.5) * 2.0;
	vec3 base = base_albedo * (1.0 + brush * painterly_strength);

	float luma = dot(base, vec3(0.299, 0.587, 0.114));

	if (is_floor > 0.5) {
		float tex_luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		// 1956: parquet noce ricco con venatura delle assi e spina di pesce chiaramente leggibile
		float warm_grain = mix(1.0, clamp(0.76 + tex_luma * 0.58, 0.70, 1.26), texture_strength);
		vec3 warm_floor = vec3(base.r * 1.06, base.g * 0.96, base.b * 0.85) * warm_grain;
		// 2056: legno invecchiato scuro desaturato (#141d2b in ombra) con venatura e fughe nitide
		float dark_grain = mix(1.0, clamp(0.46 + tex_luma * 1.38, 0.42, 1.48), texture_strength);
		vec3 cold_floor = floor_night_tint.rgb * dark_grain;
		base = mix(warm_floor, cold_floor, timeline);
	} else {
		// Coesione blu-ardesia 2056 su pareti, mobili e tappeti mantenendo carta da parati e dettagli leggibili
		vec3 wall_cool_tint = mix(vec3(0.64, 0.78, 1.08), vec3(0.68, 0.84, 1.12), is_wall);
		vec3 cool_desat = mix(base, vec3(max(luma, 0.045 * is_wall)) * wall_cool_tint, mix(0.36, 0.28, is_wall));
		float bright_damp = mix(1.0, mix(0.80, 0.90, is_wall), smoothstep(0.38, 0.78, luma));
		base = mix(base, cool_desat * bright_damp, timeline);
	}

	// 1) PROCEDURAL ROOM AO (profondita naturale su angoli e battiscopa, muri aperti)
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor, is_wall);
	base = clamp(base * mix(0.80, 1.04, room_ao), vec3(0.008), vec3(0.88));
	ALBEDO = base;
	METALLIC = 0.0;

	// 2) CONTRASTO MATERICO: parquet cerato 1956 / legno scuro umido 2056 (mai lastra specchiante piatta)
	if (is_floor > 0.5) {
		float grain_long = vnoise(vec2(world_pos.x * 1.85, world_pos.z * 7.2));
		float grain_fine = vnoise(world_pos.xz * 4.4 + vec2(3.7, 9.1));
		float wood_var = clamp(grain_long * 0.65 + grain_fine * 0.35, 0.0, 1.0);
		float rough_past = mix(0.46, 0.72, wood_var);
		float rough_fut = mix(0.44, 0.70, wood_var);
		ROUGHNESS = mix(rough_past, rough_fut, timeline);
		SPECULAR = mix(0.30, 0.26, timeline);
	} else {
		ROUGHNESS = clamp(roughness_value, 0.78, 0.98);
		SPECULAR = 0.08;
	}

	// 3) EQUILIBRIO LUCE AMBIENTE MURI vs PAVIMENTO
	float hemi = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sh_ground = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 sh_sky = mix(shadow_sky_past.rgb, shadow_sky_future.rgb, timeline);
	vec3 hemi_tint = mix(sh_ground, sh_sky, hemi);

	// Gradiente luminoso sui muri: piu aperto verso le finestre/zona alta, piu profondo negli angoli opposti
	float wall_grad = clamp(
		0.76 + 0.22 * smoothstep(room_half_extents.x * 0.85, -room_half_extents.x * 0.75, world_pos.x)
			+ 0.18 * smoothstep(0.15, 2.75, world_pos.y),
		0.72,
		1.14
	);
	// Pareti verticali: caldo leggibile nel 1956, ardesia notturna #1c2a42-#283b58 nel 2056 (mai #000000)
	vec3 wall_gi_past = (base * vec3(0.24, 0.19, 0.15) + vec3(0.022, 0.013, 0.008)) * room_ao * wall_grad;
	vec3 wall_gi_fut = (base * vec3(0.24, 0.30, 0.38) + vec3(0.015, 0.026, 0.052)) * room_ao * wall_grad;
	vec3 gi_vertical_wall = mix(wall_gi_past, wall_gi_fut, timeline);

	// Mobili e prop: volume profondo con ombre cromatiche morbide
	vec3 gi_obj = hemi_tint * (base * 0.88 + vec3(0.016)) * room_ao * mix(1.48, 1.78, timeline);
	vec3 gi_non_floor = mix(gi_obj, gi_vertical_wall, is_wall);

	// Pavimento: bounce ridotto ~50% nel 2056 (mai lastra blu luminosa, si apre solo sotto luna e funghi)
	vec3 floor_bounce_tint = mix(hemi_tint, vec3(0.055, 0.078, 0.115), timeline);
	vec3 gi_floor_raw = floor_bounce_tint * (base * 0.95 + vec3(0.006)) * room_ao * mix(shadow_floor_energy * 4.8, shadow_floor_energy * 2.4, timeline);
	float floor_gi_cap = mix(0.048, 0.022, timeline);
	vec3 gi_floor_clamped = clamp(gi_floor_raw, vec3(0.0), vec3(floor_gi_cap));
	vec3 gi_term = mix(gi_non_floor, gi_floor_clamped, is_floor);

	// 4) RIM-LIGHT PITTORICO DIREZIONALE (oro caldo 1956 | argento-ciano 2056)
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	float dark_boost = mix(1.65, 0.70, smoothstep(0.04, 0.28, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_boost) * (1.0 - is_floor * 0.95) * (1.0 - is_wall * 0.55) * mix(0.68, 1.0, room_ao);

	// Highlight interattivo discreto di prossimita
	vec3 hover_col = mix(vec3(0.98, 0.76, 0.38), vec3(0.54, 0.84, 0.98), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.12 + fresnel * 0.28);

	// Sul pavimento cap severo (0.055 in 1956 / 0.026 in 2056); sui mobili/muri <= 0.48
	vec3 max_em = mix(vec3(0.48), vec3(mix(0.055, 0.026, timeline)), is_floor);
	EMISSION = clamp(gi_term + rim + hover_em, vec3(0.0), max_em);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float is_wall_l = (1.0 - is_floor) * smoothstep(0.55, 0.25, abs(world_normal.y));
	float lit_std = smoothstep(0.18, 0.88, half_lambert);
	// Wrap-around morbido sui muri verticali cosi finestre, lampade e funghi scolpiscono anche le pareti Nord/Ovest
	float lit_wall = smoothstep(0.04, 0.84, half_lambert * 0.72 + 0.24);
	float lit = mix(lit_std, lit_wall, is_wall_l);

	vec3 sh_tint = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * mix(0.45, 0.65, is_wall_l), vec3(1.0), lit);
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor, is_wall_l);
	float ao_direct = mix(0.76, 1.0, room_ao);
	// Sul pavimento 2056 attenuazione leggera della luce diffusa globale per tenere le ombre profonde
	float floor_damp = mix(1.0, mix(1.0, 0.84, timeline), is_floor);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * ao_direct * 0.92 * floor_damp;

	// Riflessi speculari morbidi su legno cerato (1956) e assi umide (2056) usando SPECULAR_AMOUNT (valido in Godot 4.3!)
	if (ndl > 0.0 && SPECULAR_AMOUNT > 0.14) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float gloss = clamp(1.0 - ROUGHNESS, 0.05, 0.85);
		float spec_pow = mix(14.0, 48.0, gloss * gloss);
		float spec = pow(ndh, spec_pow) * (0.10 + gloss * 0.28) * SPECULAR_AMOUNT;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * ao_direct * mix(0.44, 0.30, timeline);
	}
}
