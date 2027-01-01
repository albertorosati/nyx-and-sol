shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Uber-Shader stilizzato definitivo per Nyx & Sol (compatibile gl_compatibility / GLES3 & forward_plus):
// - Superfici 100% opache (zero riflessi plastici o specular lucidi)
// - Albedo preservato con filtro morbido anti-rumore fotografico nel 1956 (era_decay = 0.0)
// - Cel-shading a 3 bande nette ma anti-aliased in light()
// - Ombre colorate calde ocra/seppia-prugna nel 1956 (zero angoli neri) e ardesia-indaco nel 2056
// - Retini Ben-Day ordinati a 45° visibili ESCLUSIVAMENTE nella banda d'ombra piu scura
// - Transizione globale era_decay (0.0 -> 1.0) con desaturazione, viraggio blu-ardesia/antracite e
//   maschera procedurale pulita di polvere/muschio SOLO su superfici rivolte verso l'alto (v_world_normal.y)
// - Parametro opzionale per rim-light controllato pronto per Sol / Nyx

global uniform float era_decay;

uniform vec4 albedo_color : source_color = vec4(0.84, 0.78, 0.68, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float texture_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 uv_scale = vec2(1.0, 1.0);

uniform sampler2D ao_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float has_ao_tex : hint_range(0.0, 1.0) = 0.0;
uniform float ao_strength : hint_range(0.0, 0.5) = 0.16;

// Tinte ombre in spazio lineare (calde ocra-seppia/noce nel 1956, ardesia-indaco nel 2056 — mai grigio piatto ne nero)
uniform vec3 shadow_tint_1956 = vec3(0.57, 0.47, 0.39);
uniform vec3 shadow_tint_2056 = vec3(0.29, 0.39, 0.53);
uniform vec3 shadow_floor_2056 : source_color = vec3(0.098, 0.148, 0.220); // #192638 blu di Prussia / ardesia scuro anti-#000000
uniform vec3 ink_color : source_color = vec3(0.102, 0.082, 0.078); // #1A1514

uniform float halftone_strength : hint_range(0.0, 0.85) = 0.34;
uniform float halftone_spacing : hint_range(3.5, 10.0) = 5.5;

uniform float dust_moss_strength : hint_range(0.0, 1.0) = 0.78;
uniform float arch_edge_strength : hint_range(0.0, 1.0) = 0.0;
uniform float dado_height : hint_range(0.0, 3.0) = 1.24;

uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform float is_wall : hint_range(0.0, 1.0) = 0.0;
uniform float is_rug : hint_range(0.0, 1.0) = 0.0;
uniform vec3 room_half_extents = vec3(6.3, 3.4, 5.2);

uniform float hover_highlight : hint_range(0.0, 1.0) = 0.0;

// Rim-light controllato opzionale (0.0 sui mobili/stanze, > 0.0 sui gatti Sol / Nyx)
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_color : source_color = vec3(0.98, 0.84, 0.56);
uniform float rim_power : hint_range(1.2, 6.0) = 3.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 safe_norm(vec3 v, vec3 fallback) {
	float len2 = dot(v, v);
	return len2 > 0.000001 ? (v / sqrt(len2)) : fallback;
}

float fbm2(vec2 p) {
	float n = vnoise(p) * 0.65;
	n += vnoise(p * 2.13 + vec2(5.7, 3.1)) * 0.35;
	return n;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_world_normal = safe_norm(raw_wn, vec3(0.0, 1.0, 0.0));
}

void fragment() {
	float decay = clamp(era_decay, 0.0, 1.0);
	float past_w = 1.0 - decay;
	vec2 uv = UV * uv_scale;

	// 1) Preservazione dell'albedo originale con lieve filtro morbido anti-rumore fotografico nel 1956
	//    (preserva integralmente doghe parquet, fughe mattoni, righe carta da parati e geometrie tappeto)
	vec3 tex_sharp = texture(albedo_texture, uv).rgb;
	vec3 tex_rgb = tex_sharp;
	if (texture_strength > 0.001 && past_w > 0.01) {
		float r = mix(0.0018, 0.0009, is_rug);
		vec3 s1 = texture(albedo_texture, uv + vec2(r, r)).rgb;
		vec3 s2 = texture(albedo_texture, uv + vec2(-r, r)).rgb;
		vec3 s3 = texture(albedo_texture, uv + vec2(r, -r)).rgb;
		vec3 s4 = texture(albedo_texture, uv + vec2(-r, -r)).rgb;
		vec3 tex_clean = (tex_sharp * 2.0 + s1 + s2 + s3 + s4) * 0.1666667;
		tex_rgb = mix(tex_sharp, tex_clean, past_w * 0.88);
	}
	vec3 raw_base = mix(albedo_color.rgb, tex_rgb * albedo_color.rgb, texture_strength);

	// Calibrazione opaca da illustrazione indie:
	// - 1956 (era_decay = 0.0): palette raffinata e pittorica (invariata)
	// - 2056 (era_decay = 1.0): solleva i mezzitoni scuri cosi porte, boiserie, tappeto e mattoni restano leggibili (zero nero morto)
	float gamma_exp = mix(0.62, 0.56, decay);
	float lift_mix = mix(0.80, 0.84, decay);
	vec3 lifted = pow(max(raw_base, vec3(0.0001)), vec3(gamma_exp));
	vec3 base = mix(raw_base, lifted, lift_mix);

	if (past_w > 0.001) {
		// Controllo saturazione da gouache editoriale: preserva calore pieno senza eccessi neon
		float b_luma = dot(base, vec3(0.299, 0.587, 0.114));
		vec3 painterly_base = mix(vec3(b_luma), base, 0.92);
		// Bilanciamento caldo tardo pomeriggio (salvia-pergamena calda, noce-miele, bordeaux vino)
		vec3 warm_grade = painterly_base * vec3(1.06, 1.02, 0.87);
		base = mix(base, warm_grade, past_w);
	}

	// 2) Global era_decay (0.0 -> 1.0): atmosfera blu di Prussia & ardesia scura sempre leggibile
	if (decay > 0.001) {
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		float desat_k = mix(0.38, 0.22, is_rug);
		vec3 desat = mix(base, vec3(luma), decay * desat_k);
		vec3 slate_shift = mix(vec3(1.0), mix(vec3(0.68, 0.78, 0.88), vec3(0.76, 0.74, 0.84), is_rug), decay);
		vec3 aged = desat * slate_shift;
		// Floor blu-ardesia anti-nero morto: preserva dettaglio su porte in noce, baule e tappeto bordeaux
		vec3 dark_floor = mix(vec3(0.095, 0.125, 0.168), vec3(0.105, 0.088, 0.128), is_rug);
		aged = max(aged, dark_floor * decay);

		float up_face = smoothstep(0.60, 0.88, v_world_normal.y);
		float rug_damp = 1.0 - is_rug * 0.88;
		float dust_n = smoothstep(0.40, 0.72, fbm2(v_world_pos.xz * 0.92 + vec2(2.4, 7.1)));
		float moss_n = smoothstep(0.62, 0.84, fbm2(v_world_pos.xz * 1.45 + vec2(9.1, 1.8))) * (1.0 - is_rug);

		float dust_w = up_face * dust_n * decay * dust_moss_strength * rug_damp * 0.22;
		float moss_w = up_face * moss_n * decay * dust_moss_strength * 0.20;

		vec3 dust_col = vec3(0.28, 0.33, 0.38);
		vec3 moss_col = vec3(0.16, 0.24, 0.17);

		aged = mix(aged, dust_col, dust_w);
		aged = mix(aged, moss_col, moss_w);
		base = aged;
	}

	// 3) Occlusione texture discreta (attenuata nel 1956 per zero granulosita fotografica)
	if (has_ao_tex > 0.5) {
		float tex_ao = texture(ao_texture, uv).r;
		base *= mix(1.0, tex_ao, ao_strength * mix(0.45, 1.0, decay));
	}

	// 4) Spigoli architettonici puliti a china (#1A1514) su muro-muro, muro-pavimento e fascia boiserie
	if (arch_edge_strength > 0.01) {
		vec3 seam_ink = mix(ink_color, vec3(0.068, 0.078, 0.106), decay);
		float seam = 0.0;
		float hw = max(room_half_extents.x, 1.0);
		float hd = max(room_half_extents.z, 1.0);

		if (is_wall > 0.5) {
			float near_x = 1.0 - smoothstep(0.008, 0.032, abs(abs(v_world_pos.x) - hw));
			float near_z = 1.0 - smoothstep(0.008, 0.032, abs(abs(v_world_pos.z) - hd));
			float corner_seam = near_x * near_z;
			float floor_seam = 1.0 - smoothstep(0.006, 0.026, abs(v_world_pos.y));
			float dado_seam = 1.0 - smoothstep(0.005, 0.020, abs(v_world_pos.y - dado_height));
			seam = max(max(corner_seam, floor_seam), dado_seam * 0.85);
		} else if (is_floor > 0.5) {
			float dx = abs(hw - abs(v_world_pos.x));
			float perim_x = (1.0 - smoothstep(0.008, 0.030, dx)) * step(v_world_pos.z, hd + 0.05);
			float perim_n = 1.0 - smoothstep(0.008, 0.030, abs(v_world_pos.z + hd));
			seam = max(perim_x, perim_n) * 0.78;
		}
		base = mix(base, seam_ink, clamp(seam * arch_edge_strength, 0.0, 0.86));
	}

	// Superficie 100% opaca flat/cel-shaded (evita scritture condizionali a NORMAL_MAP che su WebGL2/ANGLE
	// con mesh procedurali prive di tangenti possono generare normali NaN solo a era_decay > 0.02).
	ALBEDO = clamp(base, vec3(0.036), vec3(0.95));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;

	vec3 hover_col = mix(vec3(0.94, 0.84, 0.56), vec3(0.56, 0.82, 0.98), decay);
	EMISSION = clamp(hover_col * (hover_highlight * 0.22), vec3(0.0), vec3(1.0));
}

void light() {
	float decay = clamp(era_decay, 0.0, 1.0);
	vec3 n_safe = safe_norm(NORMAL, vec3(0.0, 1.0, 0.0));
	vec3 l_safe = safe_norm(LIGHT, vec3(0.0, 1.0, 0.0));
	float ndl = clamp(dot(n_safe, l_safe), -1.0, 1.0);
	float atten_safe = clamp(ATTENUATION, 0.0, 1.0);

	// Retino Ben-Day ordinato a 45° in screen-space (punti discreti, puliti e leggibili)
	vec2 h_uv = FRAGCOORD.xy / max(halftone_spacing, 3.0);
	vec2 h_rot = vec2(
		h_uv.x * 0.70710678 - h_uv.y * 0.70710678,
		h_uv.x * 0.70710678 + h_uv.y * 0.70710678
	);
	float h_dist = length(fract(h_rot) - vec2(0.5));
	float ben_day_dot = 1.0 - smoothstep(0.17, 0.23, h_dist);

	vec3 sh_tint = mix(shadow_tint_1956, shadow_tint_2056, decay);
	vec3 dot_ink = mix(vec3(0.22, 0.15, 0.12), vec3(0.10, 0.14, 0.22), decay);

	if (LIGHT_IS_DIRECTIONAL) {
		// Cel-shading a 3 bande nette con chiaroscuro da illustrazione indie:
		// - Banda 0: ombra profonda calda ocra/seppia-noce + retino Ben-Day discreto ESCLUSIVAMENTE qui!
		// - Banda 1: mezzotono caldo e luminoso (zero retini)
		// - Banda 2: taglio diretto del sole tardo pomeriggio (crema-oro nitido, zero retini)
		float wrap_ndl = mix(ndl * 0.56 + 0.44, ndl * 0.42 + 0.58, decay);
		float atten_floor = mix(0.15, 0.22, decay);
		float lit = wrap_ndl * mix(atten_floor, 1.0, atten_safe);

		float b_mid = smoothstep(mix(0.28, 0.20, decay), mix(0.34, 0.26, decay), lit);
		float b_hi = smoothstep(mix(0.65, 0.62, decay), mix(0.71, 0.69, decay), lit);
		float deep_shadow_only = 1.0 - b_mid;

		vec3 sh_base = mix(sh_tint * 1.04, sh_tint * 1.06, decay);
		vec3 sh_dotted = mix(sh_base, mix(sh_base * 0.58, dot_ink, 0.34), ben_day_dot * halftone_strength * deep_shadow_only);

		vec3 mid_col = mix(vec3(0.95, 0.87, 0.74), vec3(0.80, 0.88, 0.98), decay);
		vec3 hi_col = mix(vec3(1.34, 1.20, 0.92), vec3(1.16, 1.28, 1.44), decay);

		vec3 cel_col = mix(sh_dotted, mid_col, b_mid);
		cel_col = mix(cel_col, hi_col, b_hi);

		vec3 key_tint = mix(vec3(1.00, 0.95, 0.84), vec3(0.86, 0.93, 1.02), decay);
		vec3 dir_contrib = clamp(ALBEDO * cel_col * key_tint, vec3(0.0), vec3(3.0));
		if (decay > 0.001) {
			// Pavimento minimo d'ombra 2056 blu di Prussia / ardesia scuro (#152030-#1B2A3E):
			// nessuna superficie crolla nel #000000 e i contorni a china restano leggibili ovunque.
			// A era_decay = 0.0 (1956) non altera alcun pixel.
			vec3 min_floor = shadow_floor_2056 * (1.28 * decay);
			dir_contrib = max(dir_contrib, min_floor);
		}
		DIFFUSE_LIGHT += dir_contrib;
	} else {
		// Sorgenti protagoniste localizzate (taglio diagonale finestra + fuoco ambra camino / funghi ciano + porta 2056)
		float p_lit = max(ndl, 0.0) * atten_safe;
		float p_mid = smoothstep(0.05, 0.13, p_lit);
		float p_hi = smoothstep(0.32, 0.44, p_lit);
		float p_cel = p_mid * 0.42 + p_hi * 0.58;
		vec3 p_col = clamp(LIGHT_COLOR, vec3(0.0), vec3(1.0));
		DIFFUSE_LIGHT += clamp(ALBEDO * p_col * (p_cel * mix(1.02, 0.92, decay)), vec3(0.0), vec3(2.0));
	}

	// Rim-light controllato opzionale (disattivato su mobili/muri, pronto per gatti Sol & Nyx)
	if (rim_strength > 0.001 && LIGHT_IS_DIRECTIONAL) {
		vec3 v_safe = safe_norm(VIEW, vec3(0.0, 0.0, 1.0));
		float ndv = clamp(dot(n_safe, v_safe), 0.0, 1.0);
		float fresnel = pow(max(1.0 - ndv, 0.0001), max(rim_power, 0.1));
		float rim_band = smoothstep(0.34, 0.56, fresnel) * smoothstep(-0.20, 0.30, ndl * 0.5 + 0.5);
		DIFFUSE_LIGHT += clamp(rim_color * (rim_band * rim_strength), vec3(0.0), vec3(1.5));
	}
}
