shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Shader spaziale "baked-look" per Nyx & Sol (100% compatibile Godot 4.3 Desktop Forward+ & Android GLES3).
// 1) Preserva SEMPRE albedo_texture, albedo_color e uv_scale (parquet, tappeti, mattoni, carta da parati, mobili).
// 2) Pavimento 2056 ardesia-indaco scuro (#172133) con EMISSION contenuta (<= 0.085) e riflessi umidi (ROUGHNESS 0.28-0.55).
// 3) Procedural Room AO in world-space + ombre cromatiche morbide anti-nero assoluto.
// 4) Rim-light Fresnel direzionale e void light() 100% valido (SPECULAR_AMOUNT, zero built-in non validi).

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float texture_strength : hint_range(0.0, 1.0) = 1.0;
uniform float has_roughness_tex : hint_range(0.0, 1.0) = 0.0;
uniform float has_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform float normal_strength : hint_range(0.0, 1.5) = 0.42;
uniform float velvet_strength : hint_range(0.0, 1.0) = 0.0;

uniform float roughness_value : hint_range(0.30, 0.98) = 0.88;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.032;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform vec3 room_half_extents = vec3(6.3, 3.4, 5.2);
uniform vec2 wet_zone_center = vec2(-3.2, -1.8);
uniform float wet_zone_radius : hint_range(0.5, 6.0) = 2.8;

uniform float rim_strength : hint_range(0.0, 0.45) = 0.16;
uniform vec4 rim_color_past : source_color = vec4(0.98, 0.76, 0.42, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.58, 0.88, 0.98, 1.0);

// Pavimento 2056 legno-ardesia scuro desaturato (#141d2b in ombra, si apre solo sotto luna e funghi)
uniform vec4 floor_night_tint : source_color = vec4(0.056, 0.078, 0.112, 1.0);

// Ombre cromatiche piene anti-nero assoluto (#2b141c -> #5c3324 nel 1956 | #142238 -> #2a456b nel 2056)
uniform vec4 shadow_ground_past : source_color = vec4(0.169, 0.078, 0.110, 1.0);
uniform vec4 shadow_sky_past : source_color = vec4(0.361, 0.200, 0.141, 1.0);
uniform vec4 shadow_ground_future : source_color = vec4(0.078, 0.133, 0.220, 1.0);
uniform vec4 shadow_sky_future : source_color = vec4(0.165, 0.271, 0.420, 1.0);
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
		float floor_corner = 1.0 - (edge_x * edge_z * 0.30 + max(edge_x, edge_z) * 0.18);
		return clamp(floor_corner, 0.50, 1.0);
	}
	if (wall_flag > 0.5) {
		// Sui muri verticali scurisci solo gli angoli veri e lievemente battiscopa/soffitto senza mai schiacciare al nero
		float wall_corner = 1.0 - edge_x * edge_z * 0.22;
		float base_wall_ao = mix(0.88, 1.0, smoothstep(0.0, 0.55, wp.y));
		float ceil_ao = mix(1.0, 0.88, smoothstep(he.y * 0.98, he.y * 1.80, wp.y));
		return clamp(base_wall_ao * ceil_ao * wall_corner, 0.72, 1.0);
	}
	float corner_ao = 1.0 - (edge_x * edge_z * 0.28 + max(edge_x, edge_z) * 0.10);
	float base_obj_ao = mix(0.78, 1.0, smoothstep(0.0, 0.72, wp.y));
	return clamp(base_obj_ao * corner_ao, 0.54, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 tiled_uv = UV * uv_scale;
	vec4 tex = texture(albedo_texture, tiled_uv);
	vec3 base_albedo = mix(albedo_color.rgb, tex.rgb * albedo_color.rgb, texture_strength);

	if (has_normal_tex > 0.5) {
		NORMAL_MAP = texture(normal_texture, tiled_uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}

	// Rilevamento superfici verticali (abs(world_normal.y) < 0.45) senza toccare pavimenti ne bordi taglio diorama
	float is_wall = (1.0 - is_floor) * smoothstep(0.47, 0.22, abs(world_normal.y));

	// Variazione pittorica delicata in world-space (non cancella mai venature, mattoni o carta da parati)
	vec2 wp = vec2(world_pos.x + world_pos.z * 0.45, world_pos.y * 0.85 + world_pos.z * 0.72);
	float n1 = vnoise(wp * 1.15);
	float n2 = vnoise(wp * 2.65 + vec2(7.3, 4.1));
	float brush = (n1 * 0.65 + n2 * 0.35 - 0.5) * 2.0;
	vec3 base = base_albedo * (1.0 + brush * painterly_strength);

	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	float tex_luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	// Maschera salva-taglio: i bordi diorama #0b0c10 (luma < 0.008) restano nero profondo
	float wall_surface_mask = smoothstep(0.007, 0.024, luma);

	if (is_floor > 0.5) {
		// 1956: parquet a tavole larghe noce ricco o scacchiera vintage con giunti nitidi
		float warm_grain = mix(1.0, clamp(0.76 + tex_luma * 0.58, 0.70, 1.26), texture_strength);
		vec3 warm_floor = vec3(base.r * 1.06, base.g * 0.96, base.b * 0.85) * warm_grain;
		// 2056: legno/piastrelle invecchiate scure con contrasto leggibile
		float dark_grain = mix(1.0, clamp(0.42 + tex_luma * 2.10, 0.40, 1.72), texture_strength);
		vec3 cold_floor = floor_night_tint.rgb * dark_grain;
		base = mix(warm_floor, cold_floor, timeline);
	} else {
		// Coesione blu-ardesia 2056 su pareti, mobili e tappeti mantenendo carta da parati, crepe e boiserie leggibili
		vec3 wall_cool_tint = mix(vec3(0.64, 0.78, 1.08), vec3(0.74, 0.90, 1.18), is_wall);
		vec3 cool_desat = mix(base, vec3(max(luma, 0.075 * is_wall * wall_surface_mask)) * wall_cool_tint, mix(0.36, 0.30, is_wall));
		float bright_damp = mix(1.0, mix(0.80, 0.94, is_wall), smoothstep(0.38, 0.78, luma));
		base = mix(base, cool_desat * bright_damp, timeline);
	}

	// 1) PROCEDURAL ROOM AO (profondita naturale su angoli e battiscopa, pareti verticali sempre leggibili)
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor, is_wall);
	base = clamp(base * mix(0.84, 1.04, room_ao), vec3(0.008), vec3(0.90));

	// Micro-sheen velluto su divani, poltrone, pouf e custodie (luce radente soffice)
	float ndotv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	if (velvet_strength > 0.01) {
		float v_sheen = pow(max(1.0 - ndotv, 0.0001), 2.2);
		vec3 v_tint = mix(vec3(1.12, 0.96, 0.88), vec3(0.82, 0.94, 1.14), timeline);
		base = clamp(base + base * v_tint * (v_sheen * velvet_strength * 0.34), vec3(0.008), vec3(0.92));
	}

	ALBEDO = base;
	METALLIC = 0.0;

	// 2) CONTRASTO MATERICO PBR: 1956 cerato satinato (0.35-0.58) vs 2056 umido radente (0.12) e polvere asciutta (0.88)
	if (is_floor > 0.5) {
		float plank_row = floor(world_pos.z * 1.15);
		float plank_col = floor(world_pos.x * 0.42 + mod(plank_row, 2.0) * 0.5);
		float plank_id_var = hash21(vec2(plank_col + 13.0, plank_row + 7.0));
		float grain_long = vnoise(vec2(world_pos.x * 1.65, world_pos.z * 6.4));
		float seam_mask = 1.0 - smoothstep(0.07, 0.20, tex_luma);
		float board_var = clamp(plank_id_var * 0.48 + grain_long * 0.32 + (1.0 - tex_luma) * 0.20, 0.0, 1.0);
		float map_r = texture(roughness_texture, tiled_uv).r;
		float sat_r = mix(mix(0.36, 0.58, board_var), clamp(map_r, 0.32, 0.88), has_roughness_tex);
		float rough_past = clamp(sat_r + seam_mask * 0.24, 0.35, 0.92);

		// Nel 2056 chiazze umide vicino finestre rotte/pozzanghere (roughness ~0.12) contro zone asciutte impolverate (0.86)
		float w_dist = length(world_pos.xz - wet_zone_center) / max(wet_zone_radius, 0.5);
		float puddle_n = vnoise(world_pos.xz * 0.85 + vec2(3.1, 5.7));
		float wet_mask = clamp(smoothstep(1.18, 0.28, w_dist + (puddle_n - 0.5) * 0.46) * (1.0 - seam_mask * 0.72), 0.0, 1.0);
		float dry_dust_r = clamp(mix(0.80, 0.90, board_var * 0.5 + map_r * 0.5), 0.76, 0.92);
		float wet_r = clamp(0.12 + seam_mask * 0.36 + (1.0 - wet_mask) * 0.14, 0.12, 0.52);
		float rough_fut = mix(dry_dust_r, wet_r, wet_mask);

		ROUGHNESS = mix(rough_past, rough_fut, timeline);
		float spec_past = 0.42 * (1.0 - seam_mask * 0.65);
		float spec_fut = mix(0.18, 0.68, wet_mask) * (1.0 - seam_mask * 0.55);
		SPECULAR = mix(spec_past, spec_fut, timeline);
	} else {
		float base_r = velvet_strength > 0.01 ? 0.92 : clamp(roughness_value, 0.42, 0.98);
		if (has_roughness_tex > 0.5) {
			float mr = texture(roughness_texture, tiled_uv).r;
			base_r = clamp(mix(base_r, mr, 0.75), 0.32, 0.98);
		}
		ROUGHNESS = base_r;
		SPECULAR = velvet_strength > 0.01 ? 0.08 : clamp(0.24 - base_r * 0.16, 0.06, 0.22);
	}

	// 3) EQUILIBRIO LUCE AMBIENTE MURI vs PAVIMENTO (muri leggibili in 1956 e 2056, pavimento invariato)
	float hemi = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sh_ground = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 sh_sky = mix(shadow_sky_past.rgb, shadow_sky_future.rgb, timeline);
	vec3 hemi_tint = mix(sh_ground, sh_sky, hemi);

	// Gradiente architettonico sui muri: leggermente piu aperto verso le finestre, piu raccolto verso angoli/soffitto
	float wall_height_grad = smoothstep(0.10, 2.80, world_pos.y);
	float wall_win_grad = smoothstep(room_half_extents.x * 0.90, -room_half_extents.x * 0.75, world_pos.x);
	float wall_grad = clamp(0.86 + 0.14 * wall_win_grad + 0.14 * wall_height_grad, 0.82, 1.14);

	// Pareti verticali 1956: pavimento cromatico pulito (carta da parati leggibile e calda, piu scura dei focal point)
	vec3 wall_base_safe = max(base, vec3(0.08)) * wall_surface_mask;
	vec3 wall_gi_past = (wall_base_safe * vec3(0.26, 0.21, 0.16) + vec3(0.014, 0.008, 0.004) * wall_surface_mask) * room_ao * wall_grad;
	// Pareti verticali 2056: blu-mezzanotte notturno #1f304d leggibile (mai buco nero) + lieve alone finestra
	vec3 wall_gi_fut_base = (wall_base_safe * vec3(0.28, 0.37, 0.52) + vec3(0.016, 0.028, 0.054) * wall_surface_mask) * room_ao * wall_grad;
	vec3 wall_win_graze = vec3(0.007, 0.016, 0.032) * wall_win_grad * smoothstep(0.6, 3.2, world_pos.y) * wall_surface_mask;
	vec3 wall_moss_bounce = vec3(0.003, 0.010, 0.011) * (1.0 - smoothstep(0.0, 1.65, world_pos.y)) * wall_surface_mask;
	vec3 wall_gi_fut = wall_gi_fut_base + wall_win_graze + wall_moss_bounce;
	vec3 gi_vertical_wall = mix(wall_gi_past, wall_gi_fut, timeline);

	// Mobili e prop: volume profondo con ombre cromatiche morbide (senza sbiancare i prop 2056 in grigio chiaro)
	vec3 gi_obj = hemi_tint * (base * 0.88 + vec3(0.014)) * room_ao * mix(1.46, 1.32, timeline);
	vec3 gi_non_floor = mix(gi_obj, gi_vertical_wall, is_wall);

	// Pavimento: invariato rispetto al bilanciamento approvato (mai lastra blu luminosa nel 2056)
	vec3 floor_bounce_tint = mix(hemi_tint, vec3(0.058, 0.084, 0.128), timeline);
	vec3 gi_floor_raw = floor_bounce_tint * (base * 0.95 + vec3(0.006)) * room_ao * mix(shadow_floor_energy * 4.8, shadow_floor_energy * 2.5, timeline);
	float floor_gi_cap = mix(0.048, 0.024, timeline);
	vec3 gi_floor_clamped = clamp(gi_floor_raw, vec3(0.0), vec3(floor_gi_cap));
	vec3 gi_term = mix(gi_non_floor, gi_floor_clamped, is_floor);

	// 4) RIM-LIGHT PITTORICO DIREZIONALE (oro caldo 1956 | argento-ardesia controllato 2056)
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.8);
	float dark_boost = mix(1.26, 0.62, smoothstep(0.04, 0.28, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb * 0.82, timeline);
	float era_rim_scale = mix(1.0, 0.68, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_boost * era_rim_scale) * (1.0 - is_floor * 0.95) * (1.0 - is_wall * 0.65) * mix(0.70, 1.0, room_ao);

	// Highlight interattivo discreto di prossimita
	vec3 hover_col = mix(vec3(0.98, 0.76, 0.38), vec3(0.54, 0.84, 0.98), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.12 + fresnel * 0.28);

	// Sul pavimento cap severo (0.055 in 1956 / 0.028 in 2056); sui mobili/muri <= 0.48
	vec3 max_em = mix(vec3(0.48), vec3(mix(0.055, 0.028, timeline)), is_floor);
	EMISSION = clamp(gi_term + rim + hover_em, vec3(0.0), max_em);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float is_wall_l = (1.0 - is_floor) * smoothstep(0.47, 0.22, abs(world_normal.y));
	float lit_std = smoothstep(0.18, 0.88, half_lambert);
	// Wrap-around morbido sui muri verticali cosi camino, stufa, lampade, finestre e funghi scolpiscono le pareti Nord/Ovest
	float lit_wall = smoothstep(0.0, 0.78, half_lambert * 0.64 + 0.34);
	float lit = mix(lit_std, lit_wall, is_wall_l);

	vec3 sh_tint = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * mix(0.48, 0.80, is_wall_l), vec3(1.0), lit);
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor, is_wall_l);
	float ao_direct = mix(0.80, 1.0, room_ao);
	// Sul pavimento 2056 attenuazione leggera della luce diffusa globale per tenere le ombre profonde
	float floor_damp = mix(1.0, mix(1.0, 0.86, timeline), is_floor);
	float wall_light_boost = mix(1.0, 1.24, is_wall_l);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * ao_direct * 0.92 * floor_damp * wall_light_boost;

	// Riflessi speculari PBR su tavole cerate (1956) e chiazze umide radenti (2056) usando SPECULAR_AMOUNT (Godot 4.3)
	if (ndl > 0.0 && SPECULAR_AMOUNT > 0.12) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float gloss = clamp(1.0 - ROUGHNESS, 0.05, 0.90);
		float spec_pow = mix(14.0, 96.0, gloss * gloss);
		float spec = pow(ndh, spec_pow) * (0.12 + gloss * 0.42) * SPECULAR_AMOUNT;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * ao_direct * mix(0.56, 0.48, timeline);
	}
}
