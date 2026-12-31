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
uniform sampler2D height_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float texture_strength : hint_range(0.0, 1.0) = 1.0;
uniform float has_roughness_tex : hint_range(0.0, 1.0) = 0.0;
uniform float has_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform float has_height_tex : hint_range(0.0, 1.0) = 0.0;
uniform float height_scale : hint_range(0.0, 0.06) = 0.022;
uniform float parallax_enabled : hint_range(0.0, 1.0) = 0.0;
uniform float has_ao_tex : hint_range(0.0, 1.0) = 0.0;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.55;
uniform float dust_2056_strength : hint_range(0.0, 1.0) = 1.0;
uniform float normal_strength : hint_range(0.0, 1.5) = 0.42;
uniform float velvet_strength : hint_range(0.0, 1.0) = 0.0;

uniform float roughness_value : hint_range(0.30, 1.0) = 0.88;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.032;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform float is_rug : hint_range(0.0, 1.0) = 0.0;
uniform vec3 room_half_extents = vec3(6.3, 3.4, 5.2);
uniform vec2 wet_zone_center = vec2(-3.2, -1.8);
uniform float wet_zone_radius : hint_range(0.5, 6.0) = 2.8;

uniform float rim_strength : hint_range(0.0, 0.45) = 0.16;
uniform vec4 rim_color_past : source_color = vec4(0.84, 0.87, 0.92, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.58, 0.84, 0.96, 1.0);

// Pavimento 2056 legno-ardesia scuro desaturato (#141d2b in ombra, si apre solo sotto luna e funghi)
uniform vec4 floor_night_tint : source_color = vec4(0.056, 0.078, 0.112, 1.0);

// Ombre cromatiche neutro-fredde nel 1956 (zero lavatura arancione) | blu-ardesia notturno nel 2056
uniform vec4 shadow_ground_past : source_color = vec4(0.118, 0.136, 0.178, 1.0);
uniform vec4 shadow_sky_past : source_color = vec4(0.240, 0.272, 0.340, 1.0);
uniform vec4 shadow_ground_future : source_color = vec4(0.115, 0.168, 0.248, 1.0);
uniform vec4 shadow_sky_future : source_color = vec4(0.215, 0.315, 0.460, 1.0);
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
		// Gradiente verticale e occlusione sugli spigoli (piu scuro ~20% vicino soffitto, dietro boiserie e nell'angolo muri)
		float wall_corner = 1.0 - edge_x * edge_z * 0.28;
		float base_wall_ao = mix(0.78, 1.0, smoothstep(0.0, 1.45, wp.y));
		float ceil_ao = mix(1.0, 0.78, smoothstep(he.y * 0.88, he.y * 1.65, wp.y));
		return clamp(base_wall_ao * ceil_ao * wall_corner, 0.62, 1.0);
	}
	float corner_ao = 1.0 - (edge_x * edge_z * 0.30 + max(edge_x, edge_z) * 0.12);
	float base_obj_ao = mix(0.74, 1.0, smoothstep(0.0, 0.78, wp.y));
	return clamp(base_obj_ao * corner_ao, 0.52, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 tiled_uv = UV * uv_scale;
	// Parallax offset leggero a singolo campionamento (attivo solo su PC forward_plus quando height_texture presente)
	if (parallax_enabled > 0.5 && has_height_tex > 0.5) {
		float h_val = texture(height_texture, tiled_uv).r - 0.5;
		vec3 v_dir = normalize(VIEW);
		float vz = max(abs(dot(v_dir, NORMAL)), 0.35);
		vec2 v_ts = vec2(dot(v_dir, TANGENT), dot(v_dir, BINORMAL)) / vz;
		tiled_uv += v_ts * (h_val * clamp(height_scale, 0.0, 0.032));
	}
	vec4 tex = texture(albedo_texture, tiled_uv);
	vec3 base_albedo = mix(albedo_color.rgb, tex.rgb * albedo_color.rgb, texture_strength);

	vec2 detail_uv = is_rug > 0.5 ? tiled_uv * vec2(6.0, 5.0) : tiled_uv;
	if (has_normal_tex > 0.5) {
		NORMAL_MAP = texture(normal_texture, detail_uv).rgb;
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
	// Maschera salva-taglio: preserva solo neri assoluti di bordo (< 0.0018 lineare) senza tagliare legni scuri/librerie 2056
	float wall_surface_mask = smoothstep(0.0016, 0.0055, luma);

	if (is_floor > 0.5) {
		// 1956: preserva la gamma fotografica reale del parquet/piastrelle CC0 senza amplificazioni artificiali
		float warm_grain = mix(1.0, clamp(0.92 + tex_luma * 0.14, 0.88, 1.04), texture_strength);
		vec3 warm_floor = vec3(base.r * 1.00, base.g * 1.00, base.b * 1.01) * warm_grain;
		// 2056: legno/piastrelle invecchiate scure mantenendo una leggera impronta cromatica locale (mai #000000)
		float dark_grain = mix(1.0, clamp(0.62 + tex_luma * 1.65, 0.58, 1.55), texture_strength);
		vec3 cold_floor = mix(floor_night_tint.rgb * 1.22, base * 0.42, 0.30) * dark_grain;
		base = mix(warm_floor, cold_floor, timeline);
	} else if (is_rug > 0.5) {
		// Tappeti 1956 <-> 2056: nel 1956 identici; nel 2056 trama persiana/geometrica leggibilissima in indaco-ardesia/prugna spento (luma 0.16-0.28, zero buchi neri)
		float rug_edge_u = min(UV.x, 1.0 - UV.x);
		float rug_edge_v = min(UV.y, 1.0 - UV.y);
		float rug_border = 1.0 - smoothstep(0.02, 0.16, min(rug_edge_u, rug_edge_v));
		float rug_dirt_n = vnoise(world_pos.xz * 2.8 + vec2(4.2, 8.7));
		float rug_edge_wear = rug_border * smoothstep(0.28, 0.85, rug_dirt_n) * timeline * 0.18;
		vec3 rug_src = mix(albedo_color.rgb, tex.rgb, texture_strength);
		vec3 rug_lifted = pow(max(rug_src, vec3(0.010)), vec3(0.60));
		float rluma = dot(rug_lifted, vec3(0.299, 0.587, 0.114));
		vec3 rug_indigo_plum = mix(vec3(rluma) * vec3(0.28, 0.34, 0.46), rug_lifted * vec3(0.32, 0.30, 0.44), 0.58);
		vec3 rug_fut = clamp(rug_indigo_plum + vec3(0.032, 0.042, 0.066), vec3(0.042, 0.054, 0.082), vec3(0.195, 0.210, 0.275));
		rug_fut = mix(rug_fut, rug_fut * vec3(0.82, 0.87, 0.94), rug_edge_wear);
		base = mix(base, rug_fut, timeline);
	} else {
		// Coesione tonale notturna 2056: neri sollevati a blu-notte (#162236) e luci diffuse compresse (stop bianchi/grigi sparati)
		vec3 wall_cool_tint = mix(vec3(0.76, 0.85, 1.02), vec3(0.80, 0.90, 1.08), is_wall);
		vec3 cool_desat = mix(base, vec3(luma) * wall_cool_tint, mix(0.24, 0.20, is_wall));
		// Solleva dolcemente pareti/boiserie/mobili scuri sopra il nero puro mantenendo la palette notturna
		vec3 dark_floor = mix(vec3(0.024, 0.033, 0.052), vec3(0.030, 0.042, 0.065), is_wall) * wall_surface_mask;
		vec3 lifted_dark = max(cool_desat, dark_floor);
		// Comprime superfici chiare (carte, libri, ripiani) nel 2056 così nessun diffuso esplode in grigio-bianco
		float hi_t = smoothstep(0.085, 0.32, luma);
		float bright_damp = mix(1.0, mix(0.56, 0.72, is_wall), hi_t);
		vec3 fut_cap = mix(vec3(0.145, 0.168, 0.215), vec3(0.168, 0.195, 0.245), is_wall);
		vec3 fut_compressed = min(lifted_dark * bright_damp, fut_cap);
		base = mix(base, fut_compressed, timeline);
	}

	// 1) PROCEDURAL ROOM AO + AO texture + scurimento AO verticale alla base di gambe/mobili/battiscopa (12-18%)
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor, is_wall);
	float tex_ao = has_ao_tex > 0.5 ? mix(1.0, texture(ao_texture, tiled_uv).r, ao_strength) : 1.0;
	float base_ground_ao = 1.0;
	if (is_floor < 0.5 && is_rug < 0.5 && wall_surface_mask > 0.05) {
		float h_t = smoothstep(0.0, 0.28, max(world_pos.y, 0.0));
		base_ground_ao = mix(mix(0.84, 0.88, is_wall), 1.0, h_t);
	}
	base = clamp(base * mix(0.78, 1.03, room_ao) * tex_ao * base_ground_ao, vec3(0.008), vec3(0.90));

	// 1b) INVECCHIAMENTO FISICO 2056: polvere direzionale (world_normal.y), umidita & velatura di muschio presso finestre/pozzanghere
	float dust_layer = 0.0;
	float damp_layer = 0.0;
	float moss_layer = 0.0;
	if (timeline > 0.01 && is_floor < 0.5 && is_rug < 0.5 && dust_2056_strength > 0.01 && wall_surface_mask > 0.05) {
		float top_mask = smoothstep(0.55, 0.88, world_normal.y);
		float dn1 = vnoise(world_pos.xz * 2.1 + vec2(3.7, 9.2));
		float dn2 = vnoise(world_pos.xz * 6.3 + vec2(-4.1, 2.8));
		float dust_noise = clamp(dn1 * 0.62 + dn2 * 0.38, 0.0, 1.0);
		dust_layer = top_mask * smoothstep(0.28, 0.90, dust_noise) * 0.34 * timeline * dust_2056_strength;

		float w_dist_obj = length(world_pos.xz - wet_zone_center) / max(wet_zone_radius * 1.15, 0.8);
		float near_wet = 1.0 - smoothstep(0.25, 1.15, w_dist_obj);
		float low_base = 1.0 - smoothstep(0.0, 0.44, world_pos.y);
		float sill_band = smoothstep(0.55, 1.10, world_pos.y) * (1.0 - smoothstep(1.30, 2.40, world_pos.y));
		float mn = vnoise(world_pos.xz * 3.4 + vec2(world_pos.y * 2.2, 5.1));
		damp_layer = clamp(near_wet * (low_base * 0.85 + sill_band * 0.55) * smoothstep(0.32, 0.78, mn) * timeline, 0.0, 0.72);
		moss_layer = clamp(near_wet * (top_mask * 0.62 + low_base * 0.58) * smoothstep(0.48, 0.84, mn) * timeline * dust_2056_strength, 0.0, 0.52);

		// Polvere fredda opaca in spazio LINEARE reale (~0.17-0.20 sRGB, mai grigio-bianco gesso su custodie/tavolini/modanature)
		vec3 dust_col = vec3(0.024, 0.032, 0.046);
		base = mix(base, dust_col, dust_layer);
		// Umidita scura vicino alle finestre/pozzanghere
		base = mix(base, base * vec3(0.58, 0.64, 0.72), damp_layer * 0.65);
		// Velatura di muschio spento (lineare profondo)
		base = mix(base, vec3(0.014, 0.028, 0.022), moss_layer);

		// Angoli alti e fasce sotto finestra leggermente umidi sui muri nel 2056
		if (is_wall > 0.5) {
			float upper_damp = smoothstep(2.45, 3.85, world_pos.y) * smoothstep(0.55, 0.96, abs(world_pos.x) / max(room_half_extents.x, 2.0));
			float w_stain = vnoise(vec2(world_pos.x * 1.4 + world_pos.z * 1.4, world_pos.y * 0.95));
			float wall_stain = clamp((upper_damp * 0.55 + near_wet * sill_band * 0.40) * smoothstep(0.36, 0.82, w_stain) * timeline, 0.0, 0.40);
			base = mix(base, base * vec3(0.76, 0.82, 0.92), wall_stain);
		}
	}

	// Micro-sheen velluto su divani, poltrone, pouf e custodie (attenuato nel 2056 per non schiarire velluti scuri)
	float ndotv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	if (velvet_strength > 0.01) {
		float v_sheen = pow(max(1.0 - ndotv, 0.0001), 2.6);
		vec3 v_tint = mix(vec3(0.94, 0.96, 1.02), vec3(0.84, 0.90, 1.06), timeline);
		base = clamp(base + base * v_tint * (v_sheen * velvet_strength * mix(0.22, 0.09, timeline)), vec3(0.008), vec3(0.76));
	}
	base = mix(base, min(base, vec3(0.76)), wall_surface_mask);

	ALBEDO = base;
	METALLIC = 0.0;

	// 2) CONTRASTO MATERICO PBR MATTE: roughness guidata dalle mappe fotografiche reali (zero riflessi a specchio sul legno)
	if (is_floor > 0.5) {
		float plank_row = floor(world_pos.z * 2.15);
		float plank_col = floor(world_pos.x * 0.65 + mod(plank_row, 2.0) * 0.5);
		float plank_id_var = hash21(vec2(plank_col + 13.0, plank_row + 7.0));
		float grain_long = vnoise(vec2(world_pos.x * 1.4, world_pos.z * 4.5));
		float seam_mask = 1.0 - smoothstep(0.08, 0.22, tex_luma);
		float board_var = clamp(plank_id_var * 0.58 + grain_long * 0.24 + (1.0 - tex_luma) * 0.18, 0.0, 1.0);
		float map_r = texture(roughness_texture, tiled_uv).r;
		float sat_r = mix(mix(0.72, 0.86, board_var), clamp(roughness_value * map_r, 0.68, 0.95), has_roughness_tex);
		float rough_past = clamp(sat_r + seam_mask * 0.08, 0.68, 0.96);

		// Nel 2056 parquet opaco/polveroso (0.85+); lucido (0.18) SOLO nelle piccole chiazze umide attorno alle pozzanghere reali
		float w_dist = length(world_pos.xz - wet_zone_center) / max(wet_zone_radius * 0.62, 0.5);
		float puddle_n = vnoise(world_pos.xz * 1.05 + vec2(3.1, 5.7));
		float wet_mask = clamp(smoothstep(0.88, 0.24, w_dist + (puddle_n - 0.5) * 0.36) * (1.0 - seam_mask * 0.75), 0.0, 1.0);
		float dry_dust_r = clamp(mix(0.85, 0.94, board_var * 0.4 + map_r * 0.6), 0.85, 0.95);
		float wet_r = clamp(0.18 + seam_mask * 0.32 + (1.0 - wet_mask) * 0.16, 0.18, 0.54);
		float rough_fut = mix(dry_dust_r, wet_r, wet_mask);

		ROUGHNESS = mix(rough_past, rough_fut, timeline);
		float spec_past = 0.12 * (1.0 - seam_mask * 0.65);
		float spec_fut = mix(0.10, 0.50, wet_mask) * (1.0 - seam_mask * 0.58);
		SPECULAR = mix(spec_past, spec_fut, timeline);
	} else if (is_rug > 0.5) {
		float rug_r = has_roughness_tex > 0.5 ? clamp(texture(roughness_texture, detail_uv).r, 0.90, 0.99) : 0.96;
		ROUGHNESS = mix(rug_r, 0.96, timeline * 0.55);
		SPECULAR = 0.02;
	} else {
		float base_r = velvet_strength > 0.01 ? 0.94 : clamp(roughness_value, 0.66, 1.0);
		if (has_roughness_tex > 0.5) {
			float mr = texture(roughness_texture, detail_uv).r;
			base_r = clamp(roughness_value * mr, 0.66, 0.98);
			if (velvet_strength > 0.01) {
				base_r = max(base_r, 0.90);
			}
		}
		// Polvere opaca (roughness 0.96) sulle superfici orizzontali 2056; umidita localizzata vicino a finestre/pozzanghere
		base_r = mix(base_r, 0.96, clamp(dust_layer * 1.15, 0.0, 1.0));
		base_r = mix(base_r, 0.93, moss_layer * 0.85);
		base_r = mix(base_r, 0.22, damp_layer * 0.82);
		ROUGHNESS = base_r;
		bool is_matte_fabric = (velvet_strength > 0.01 || roughness_value >= 0.92);
		float base_spec = is_matte_fabric ? 0.04 : clamp(0.24 - base_r * 0.18, 0.04, 0.20);
		base_spec = mix(base_spec, 0.04, clamp(dust_layer * 1.1, 0.0, 1.0));
		base_spec = mix(base_spec, 0.42, damp_layer * 0.78);
		SPECULAR = base_spec;
	}

	// 3) CHIAROSCURO REALE: emissione ambientale calibrata in spazio lineare (1956 intatto, 2056 coeso blu-notte senza bianchi sparati ne #000000)
	float hemi = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sh_ground = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 sh_sky = mix(shadow_sky_past.rgb, shadow_sky_future.rgb, timeline);
	vec3 hemi_tint = mix(sh_ground, sh_sky, hemi);

	// Gradiente architettonico sui muri: finestra piu leggibile, lato opposto e soffitto piu raccolti
	float wall_height_grad = smoothstep(0.15, 3.10, world_pos.y);
	float wall_win_grad = smoothstep(room_half_extents.x * 0.85, -room_half_extents.x * 0.72, world_pos.x);
	float wall_grad = clamp(0.76 + 0.16 * wall_win_grad + 0.10 * wall_height_grad, 0.72, 1.04);

	// Pareti verticali 1956: intatte
	vec3 wall_base_safe = max(base, vec3(0.06)) * wall_surface_mask;
	vec3 wall_gi_past = (wall_base_safe * vec3(0.075, 0.082, 0.098) + vec3(0.002, 0.003, 0.005) * wall_surface_mask) * room_ao * wall_grad;
	// Pareti verticali & pannelli 2056: rimbalzo notturno lineare controllato (leggibili 0.16-0.26, mai grigio-bianco né #000000)
	vec3 wall_base_safe_fut = clamp(base, vec3(0.028, 0.038, 0.058), vec3(0.135, 0.155, 0.195)) * wall_surface_mask;
	vec3 wall_gi_fut_base = (wall_base_safe_fut * vec3(0.52, 0.62, 0.78) + vec3(0.020, 0.029, 0.046) * wall_surface_mask) * room_ao * wall_grad;
	vec3 wall_win_graze = vec3(0.014, 0.024, 0.042) * wall_win_grad * smoothstep(0.45, 3.1, world_pos.y) * wall_surface_mask;
	vec3 wall_moss_bounce = vec3(0.006, 0.011, 0.016) * (1.0 - smoothstep(0.0, 1.65, world_pos.y)) * wall_surface_mask;
	vec3 wall_gi_fut = wall_gi_fut_base + wall_win_graze + wall_moss_bounce;
	vec3 gi_vertical_wall = mix(wall_gi_past, wall_gi_fut, timeline);

	// Mobili e prop: 1956 intatto; nel 2056 neri sollevati (#162236-#24344c) per librerie/mobili senza schiarire i piani
	vec3 obj_base_safe = mix(base, clamp(base, vec3(0.026, 0.036, 0.054), vec3(0.125, 0.145, 0.185)), timeline);
	vec3 gi_obj_past = hemi_tint * (base * 0.56 + vec3(0.006)) * room_ao * 0.68;
	vec3 gi_obj_fut = (obj_base_safe * vec3(0.32, 0.40, 0.56) + vec3(0.018, 0.026, 0.042)) * room_ao * 0.90;
	vec3 gi_obj = mix(gi_obj_past, gi_obj_fut, timeline);

	// Tappeti: 1956 intatto; nel 2056 rimbalzo lunare coerente che mantiene nitida la trama persiana senza mai annerire
	vec3 gi_rug_past = clamp(hemi_tint * (base * 0.44 + vec3(0.002)) * room_ao * shadow_floor_energy * 1.45, vec3(0.0), vec3(0.018));
	vec3 gi_rug_fut = clamp(base * vec3(0.54, 0.64, 0.84) * room_ao + vec3(0.018, 0.025, 0.042) * room_ao, vec3(0.0), vec3(0.098));
	vec3 gi_rug = mix(gi_rug_past, gi_rug_fut, timeline);
	vec3 gi_non_floor = mix(mix(gi_obj, gi_vertical_wall, is_wall), gi_rug, is_rug);

	// Pavimento: emissione bassissima cosi le ombre diagonali taglino nettamente parquet e tappeti
	vec3 floor_bounce_tint = mix(hemi_tint, vec3(0.095, 0.135, 0.205), timeline);
	vec3 gi_floor_raw = floor_bounce_tint * (base * 0.68 + vec3(0.009)) * room_ao * mix(shadow_floor_energy * 2.2, shadow_floor_energy * 2.4, timeline);
	float floor_gi_cap = mix(0.022, 0.042, timeline);
	vec3 gi_floor_clamped = clamp(gi_floor_raw, vec3(0.0), vec3(floor_gi_cap));
	vec3 gi_term = mix(gi_non_floor, gi_floor_clamped, is_floor);

	// 4) RIM-LIGHT PITTORICO + PATINA RADENTE MORBIDA SUGLI SPIGOLI DEI MOBILI (solo legno/pelle eroici, mai lucido/bianco)
	float is_flat_up = smoothstep(0.68, 0.96, abs(world_normal.y));
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 3.2);
	float edge_fresnel = pow(max(1.0 - ndotv, 0.0001), 3.8);
	float edge_patina_n = vnoise(world_pos.xz * 4.8 + vec2(world_pos.y * 3.6, 2.1));
	float dark_boost = mix(1.18, 0.82, smoothstep(0.06, 0.34, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb * 0.68, timeline);
	float era_rim_scale = mix(0.88, 0.56, timeline);
	float obj_edge_mask = (1.0 - is_floor * 0.98) * (1.0 - is_rug) * (1.0 - is_flat_up * 0.88) * (1.0 - is_wall * 0.78);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_boost * era_rim_scale) * obj_edge_mask * mix(0.65, 1.0, room_ao);
	vec3 wood_edge_tint = mix(base * vec3(1.18, 1.08, 0.94) + vec3(0.020, 0.016, 0.010), base * vec3(0.92, 1.02, 1.18) + vec3(0.008, 0.012, 0.020), timeline);
	vec3 edge_graze = wood_edge_tint * (edge_fresnel * mix(0.11, 0.08, timeline) * (0.72 + 0.28 * edge_patina_n)) * obj_edge_mask * wall_surface_mask * base_ground_ao;
	rim += edge_graze;

	// Highlight interattivo discreto di prossimita
	vec3 hover_col = mix(vec3(0.92, 0.84, 0.58), vec3(0.54, 0.84, 0.98), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.12 + fresnel * 0.28);

	// Cap controllato su pavimento (0.026 / 0.044), tappeti (0.018 / 0.102) e mobili/muri (<= 0.34 1956, <= 0.185 2056)
	vec3 non_floor_cap = mix(vec3(mix(0.34, 0.185, timeline)), vec3(mix(0.018, 0.102, timeline)), is_rug);
	vec3 max_em = mix(non_floor_cap, vec3(mix(0.026, 0.044, timeline)), is_floor);
	EMISSION = clamp(gi_term + rim, vec3(0.0), max_em) + hover_em;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float is_wall_l = (1.0 - is_floor) * (1.0 - is_rug) * smoothstep(0.47, 0.22, abs(world_normal.y));
	float lit_std = smoothstep(0.24, 0.84, half_lambert);
	// Wrap moderato sui muri: la parete finestra resta in penombra mentre la parete opposta riceve la luce chiave
	float lit_wall = smoothstep(0.14, 0.82, half_lambert * 0.78 + 0.16);
	float lit = mix(lit_std, lit_wall, is_wall_l);

	vec3 sh_tint = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * mix(0.26, 0.38, is_wall_l), vec3(1.0), lit);
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor, is_wall_l);
	float ao_direct = mix(0.74, 1.0, room_ao);
	float floor_damp = mix(1.0, mix(1.0, 0.86, timeline), max(is_floor, is_rug * 0.65));
	float wall_light_boost = mix(1.0, 1.06, is_wall_l);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * ao_direct * 0.96 * floor_damp * wall_light_boost;

	// Speculare morbido cerato (zero plastica su parquet 1956 e tappeti)
	if (ndl > 0.0 && SPECULAR_AMOUNT > 0.08) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float gloss = clamp(1.0 - ROUGHNESS, 0.04, 0.88);
		float spec_pow = mix(10.0, 68.0, gloss * gloss);
		float floor_spec_damp = mix(1.0, mix(0.14, 0.58, timeline), max(is_floor, is_rug));
		float spec = pow(max(ndh, 0.0001), spec_pow) * (0.05 + gloss * 0.24) * SPECULAR_AMOUNT * floor_spec_damp * (1.0 - is_rug * 0.96);
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * ao_direct * mix(0.32, 0.40, timeline);
	}
}
