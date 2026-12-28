shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Shader spaziale "baked-look" per Nyx & Sol (100% sicuro su Desktop Forward+ e Android GLES3).
// 1) Procedural Room AO in world-space: chiude naturalmente angoli, battiscopa e fascia alta.
// 2) Floor cromatico anti-nero assoluto: ombre sempre leggibili (prugna 1956 / blu petrolio 2056).
// 3) Contrasto materico vivo: parquet cerato/umido che cattura riflessi vs pareti e stoffe opache.
// 4) Rim-light Fresnel direzionale per staccare ogni silhouette dallo sfondo.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 base_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float roughness_value : hint_range(0.72, 0.98) = 0.88;
uniform float painterly_strength : hint_range(0.0, 0.12) = 0.042;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform vec3 room_half_extents = vec3(6.3, 3.4, 5.2);

uniform float rim_strength : hint_range(0.0, 0.45) = 0.16;
uniform vec4 rim_color_past : source_color = vec4(0.98, 0.76, 0.42, 1.0);
uniform vec4 rim_color_future : source_color = vec4(0.58, 0.88, 0.98, 1.0);

// Ombre cromatiche piene anti-nero assoluto (#2b141c -> #5c3324 nel 1956 | #101d30 -> #233c5c nel 2056)
uniform vec4 shadow_ground_past : source_color = vec4(0.169, 0.078, 0.110, 1.0);
uniform vec4 shadow_sky_past : source_color = vec4(0.361, 0.200, 0.141, 1.0);
uniform vec4 shadow_ground_future : source_color = vec4(0.063, 0.114, 0.188, 1.0);
uniform vec4 shadow_sky_future : source_color = vec4(0.137, 0.235, 0.361, 1.0);
uniform float shadow_floor_energy : hint_range(0.10, 0.30) = 0.18;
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
	float edge_x = smoothstep(0.60, 1.02, nx);
	float edge_z = smoothstep(0.58, 1.02, nz);
	float corner_ao = 1.0 - (edge_x * edge_z * 0.38 + max(edge_x, edge_z) * 0.16);
	if (floor_flag > 0.5) {
		return clamp(corner_ao * (1.0 - max(edge_x, edge_z) * 0.12), 0.42, 1.0);
	}
	float base_wall_ao = mix(0.66, 1.0, smoothstep(0.0, 0.85, wp.y));
	float ceil_ao = mix(1.0, 0.72, smoothstep(he.y * 0.82, he.y * 1.72, wp.y));
	return clamp(base_wall_ao * ceil_ao * corner_ao, 0.42, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 scaled_uv = UV * uv_scale;
	vec3 tex_col = has_albedo_tex ? texture(albedo_tex, scaled_uv).rgb : vec3(1.0);

	// Sui pavimenti attenua il rumore ad alta frequenza per un parquet pittorico leggibile
	if (is_floor > 0.5) {
		float tex_lum = dot(tex_col, vec3(0.299, 0.587, 0.114));
		tex_col = mix(vec3(0.56, 0.48, 0.40) * (0.74 + tex_lum * 0.52), tex_col, 0.62);
	}

	vec3 base = tex_col * base_tint.rgb;

	// Variazione pittorica morbida su 2 ottave in world-space
	vec2 wp = vec2(world_pos.x + world_pos.z * 0.45, world_pos.y * 0.85 + world_pos.z * 0.72);
	float n1 = vnoise(wp * 1.15);
	float n2 = vnoise(wp * 2.65 + vec2(7.3, 4.1));
	float brush = (n1 * 0.65 + n2 * 0.35 - 0.5) * 2.0;
	base *= (1.0 + brush * painterly_strength);

	float luma = dot(base, vec3(0.299, 0.587, 0.114));

	if (is_floor > 0.5) {
		// 1956: noce/mogano ricco e caldo | 2056: ardesia blu-petrolio fusa con la notte lunare
		vec3 warm_floor = vec3(base.r * 0.96, base.g * 0.88, base.b * 0.82);
		float floor_v = clamp(luma * 1.85, 0.22, 1.0);
		vec3 cold_floor = mix(vec3(0.115, 0.148, 0.218), vec3(0.185, 0.228, 0.312), floor_v);
		base = mix(warm_floor, cold_floor, timeline);
	} else {
		// Coesione cromatica 2056 su muri/mobili/tessuti + smorzamento bianchi puri
		vec3 cool_desat = mix(base, vec3(luma) * vec3(0.78, 0.88, 1.08), 0.48);
		float bright_damp = mix(1.0, 0.76, smoothstep(0.42, 0.78, luma));
		base = mix(base, cool_desat * bright_damp, timeline);
	}

	// 1) PROCEDURAL ROOM AO (finta lightmap cotta negli angoli, battiscopa e fascia alta)
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor);

	// Applica una leggera modulazione tonale da room_ao all'albedo per profondita immediata
	base = clamp(base * mix(0.76, 1.04, room_ao), vec3(0.045), vec3(0.88));
	ALBEDO = base;
	METALLIC = 0.0;

	// 2) CONTRASTO MATERICO: pavimento vivo (cerato 1956 / umido 2056) vs muri e stoffe opache (>= 0.78)
	if (is_floor > 0.5) {
		float grain_long = vnoise(vec2(world_pos.x * 1.85, world_pos.z * 7.2));
		float grain_fine = vnoise(world_pos.xz * 4.4 + vec2(3.7, 9.1));
		float wood_var = clamp(grain_long * 0.65 + grain_fine * 0.35, 0.0, 1.0);
		float rough_past = mix(0.36, 0.66, wood_var);
		float rough_fut = mix(0.24, 0.48, wood_var);
		ROUGHNESS = mix(rough_past, rough_fut, timeline);
		SPECULAR = mix(0.42, 0.56, timeline);
	} else {
		ROUGHNESS = clamp(roughness_value, 0.78, 0.98);
		SPECULAR = 0.08;
	}

	// 3) FLOOR CROMATICO ANTI-NERO ASSOLUTO (emisferica su world_normal.y * room_ao * ALBEDO)
	float hemi = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sh_ground = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 sh_sky = mix(shadow_sky_past.rgb, shadow_sky_future.rgb, timeline);
	vec3 hemi_tint = mix(sh_ground, sh_sky, hemi);

	// Garantisce che legni scuri e parquet non crollino mai a #000000 mantenendo ombre vellutate
	vec3 albedo_carry = mix(vec3(0.26), base * 1.18 + vec3(0.11), 0.70);
	float floor_scale = mix(shadow_floor_energy * 8.2, shadow_floor_energy * 9.8, timeline);
	vec3 gi_floor = hemi_tint * albedo_carry * room_ao * floor_scale;
	// Sul pavimento il floor cromatico resta leggermente piu contenuto per esaltare le pozze di luce
	gi_floor *= mix(1.0, 0.86, is_floor);

	// 4) RIM-LIGHT PITTORICO DIREZIONALE (oro caldo 1956 | argento-ciano 2056)
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	float dark_boost = mix(2.25, 0.78, smoothstep(0.04, 0.28, luma));
	vec3 rim_col = mix(rim_color_past.rgb, rim_color_future.rgb, timeline);
	vec3 rim = rim_col * (fresnel * rim_strength * dark_boost) * (1.0 - is_floor * 0.92) * mix(0.65, 1.0, room_ao);

	// Highlight interattivo discreto di prossimita
	vec3 hover_col = mix(vec3(0.98, 0.76, 0.38), vec3(0.54, 0.84, 0.98), timeline);
	vec3 hover_em = hover_col * hover_highlight * (0.12 + fresnel * 0.30);

	// Strettamente <= 0.62: zero esplosioni HDR su Android GLES3 e niente bloom indebito su Desktop
	EMISSION = clamp(gi_floor + rim + hover_em, vec3(0.0), vec3(0.62));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = ndl * 0.5 + 0.5;
	float lit = smoothstep(0.16, 0.88, half_lambert);
	vec3 sh_tint = mix(shadow_ground_past.rgb, shadow_ground_future.rgb, timeline);
	vec3 shade_col = mix(sh_tint * 0.55, vec3(1.0), lit);
	float room_ao = calc_room_ao(world_pos, room_half_extents, is_floor);
	float ao_direct = mix(0.72, 1.0, room_ao);
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * ao_direct * 0.92;

	// Riflessi speculari morbidi su legno cerato (1956) e assi umide (2056)
	if (ndl > 0.0 && SPECULAR > 0.12) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float gloss = clamp(1.0 - ROUGHNESS, 0.05, 0.85);
		float spec_pow = mix(10.0, 56.0, gloss * gloss);
		float spec = pow(ndh, spec_pow) * (0.16 + gloss * 0.42) * SPECULAR;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * ao_direct * 0.58;
	}
}
