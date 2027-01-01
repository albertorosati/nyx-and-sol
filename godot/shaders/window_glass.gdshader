shader_type spatial;
render_mode unshaded;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float brightness : hint_range(0.5, 1.0) = 0.94;
uniform float show_moon : hint_range(0.0, 1.0) = 1.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform float rain_calm : hint_range(0.0, 1.0) = 0.0;
uniform vec4 past_sky_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 fut_sky_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rain_intensity : hint_range(0.0, 1.5) = 1.0;
uniform float moon_clarity : hint_range(0.5, 1.6) = 1.0;
uniform float past_night : hint_range(0.0, 1.0) = 0.0;
uniform float extra_stars : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	vec2 q = mod(p, 128.0);
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_bird(vec2 uv, vec2 pos, float flap) {
	vec2 d = (uv - pos) * vec2(1.0, 1.45);
	float span = 0.036;
	float adx = abs(d.x);
	if (adx > span) {
		return 0.0;
	}
	float wing_y = sin((adx / span) * 2.2) * (0.012 + flap * 0.010);
	float dist = abs(d.y - wing_y);
	return smoothstep(0.0085, 0.0022, dist) * smoothstep(span, span * 0.45, adx);
}

void fragment() {
	vec2 uv = UV;
	float t = mod(TIME * 0.35, 62.8318);
	float wind_t = TIME * 0.7;

	// 1956: crepuscolo illustrato caldo-profondo (meno beige accecante cosi tetti e rami spiccano nitidi)
	vec3 past_top = vec3(0.30, 0.34, 0.44);
	vec3 past_mid = vec3(0.64, 0.50, 0.38);
	vec3 past_bot = vec3(0.76, 0.58, 0.40);
	vec3 sky_past = mix(past_top, past_mid, smoothstep(0.0, 0.54, uv.y));
	sky_past = mix(sky_past, past_bot, smoothstep(0.46, 0.94, uv.y));
	vec2 sun_d = uv - vec2(0.32, 0.42);
	float sun_glow = exp(-dot(sun_d, sun_d) * 6.0) * 0.12;
	sky_past = clamp((sky_past + vec3(0.88, 0.68, 0.44) * sun_glow) * past_sky_tint.rgb, vec3(0.0), vec3(0.88));

	// Stanza 4 (1956): notte intima blu stellata oltre le finestre (invariata per Stanze 1-3)
	if (past_night > 0.005) {
		vec3 pn_top = vec3(0.04, 0.07, 0.18);
		vec3 pn_mid = vec3(0.09, 0.16, 0.33);
		vec3 pn_bot = vec3(0.18, 0.27, 0.46);
		vec3 night_past = mix(pn_top, pn_mid, smoothstep(0.0, 0.55, uv.y));
		night_past = mix(night_past, pn_bot, smoothstep(0.52, 1.0, uv.y));
		vec2 ps_cell = floor(uv * vec2(20.0, 22.0));
		vec2 ps_local = fract(uv * vec2(20.0, 22.0)) - vec2(0.5);
		float ps_seed = hash21(ps_cell + vec2(7.3, 19.1));
		if (ps_seed > 0.90 && uv.y < 0.70) {
			float ptw = 0.65 + 0.35 * sin(t * 2.0 + ps_seed * 36.0);
			float ps = smoothstep(0.20, 0.03, length(ps_local)) * ptw;
			night_past += vec3(0.86, 0.84, 0.74) * ps * 0.64;
		}
		sky_past = mix(sky_past, clamp(night_past, vec3(0.0), vec3(0.94)), past_night);
	}

	// Coppia rara di uccellini lontani in volo ogni ~18s (solo 1956)
	float bird_cyc = mod(TIME + 5.0, 18.0);
	if (bird_cyc < 5.6 && timeline < 0.75) {
		float bu = bird_cyc / 5.6;
		vec2 b1_pos = vec2(mix(-0.08, 1.08, bu), 0.34 - sin(bu * 3.14159) * 0.06);
		vec2 b2_pos = b1_pos + vec2(-0.095, 0.055 + sin(bu * 6.28318) * 0.012);
		float b_mask = max(
			soft_bird(uv, b1_pos, sin(TIME * 8.2)),
			soft_bird(uv, b2_pos, sin(TIME * 8.6 + 1.3))
		);
		sky_past = mix(sky_past, vec3(0.28, 0.21, 0.18), b_mask * 0.52);
	}

	// 2056: notte blu profondo -> blu lunare con alone lunare, stelle rade e nuvole in transito
	vec3 fut_top = vec3(0.045, 0.085, 0.20);
	vec3 fut_mid = vec3(0.12, 0.21, 0.39);
	vec3 fut_bot = vec3(0.26, 0.41, 0.64);
	vec3 sky_fut = mix(fut_top, fut_mid, smoothstep(0.0, 0.55, uv.y));
	sky_fut = mix(sky_fut, fut_bot, smoothstep(0.52, 1.0, uv.y));

	vec2 moon_d = (uv - vec2(0.66, 0.27)) * vec2(1.0, 1.18);
	float moon_dist = length(moon_d);
	float moon_disc = smoothstep(0.115, 0.075, moon_dist) * show_moon;
	float moon_halo = exp(-moon_dist * moon_dist * 6.5) * 0.32 * show_moon;
	sky_fut += vec3(0.68, 0.82, 0.98) * moon_halo + vec3(0.86, 0.92, 0.99) * moon_disc * 0.58;

	// Stelle rade e discrete nel 2056
	vec2 star_cell = floor(uv * vec2(18.0, 22.0));
	vec2 star_local = fract(uv * vec2(18.0, 22.0)) - vec2(0.5);
	float star_seed = hash21(star_cell);
	if (star_seed > 0.92 && uv.y < 0.62) {
		float tw = 0.65 + 0.35 * sin(t * 2.2 + star_seed * 40.0);
		float s = smoothstep(0.20, 0.03, length(star_local)) * tw;
		sky_fut += vec3(0.76, 0.86, 0.98) * s * 0.55;
	}
	// Stanza 4 (2056): minute stelle attorno alla luna piena che richiamano il cielo stellato del 1956
	if (extra_stars > 0.01 && moon_dist > 0.11 && moon_dist < 0.58 && uv.y < 0.72) {
		vec2 ms_cell = floor(uv * vec2(32.0, 36.0));
		vec2 ms_local = fract(uv * vec2(32.0, 36.0)) - vec2(0.5);
		float ms_seed = hash21(ms_cell + vec2(31.7, 11.4));
		if (ms_seed > 0.86) {
			float mtw = 0.55 + 0.45 * sin(t * 2.8 + ms_seed * 52.0);
			float m_fade = smoothstep(0.58, 0.18, moon_dist);
			float ms = smoothstep(0.16, 0.025, length(ms_local)) * mtw * m_fade * extra_stars;
			sky_fut += vec3(0.80, 0.89, 0.99) * ms * 0.48;
		}
	}

	// Nuvole notturne traslucide che velano dolcemente la luna (ciclo ~14s)
	float cloud_x1 = fract(TIME * 0.032 + 0.15) * 1.8 - 0.4;
	float cloud_x2 = fract(TIME * 0.022 + 0.62) * 2.0 - 0.5;
	vec2 cd1 = (uv - vec2(cloud_x1, 0.28 + sin(TIME * 0.12) * 0.02)) * vec2(1.3, 4.2);
	vec2 cd2 = (uv - vec2(cloud_x2, 0.34)) * vec2(1.1, 3.6);
	float cloud_puff = smoothstep(0.68, 0.16, length(cd1)) * 0.44 + smoothstep(0.72, 0.18, length(cd2)) * 0.34;
	float cloud_mask = clamp(cloud_puff, 0.0, 0.52);
	sky_fut = mix(sky_fut, vec3(0.11, 0.16, 0.28), cloud_mask * 0.58);

	// Lampo lontano blu-argento (controllato da script solo in gameplay 2056)
	sky_fut += vec3(0.32, 0.42, 0.56) * lightning_flash * 0.58;
	sky_fut = clamp(sky_fut * fut_sky_tint.rgb, vec3(0.0), vec3(0.96));

	vec3 col = mix(sky_past, sky_fut, timeline);

	// Silhouette nitide di quartiere illustrato: tetti spioventi, comignoli e finestrine calde (1956)
	float ridge_far = 0.70 - 0.08 * smoothstep(0.06, 0.22, uv.x) * smoothstep(0.44, 0.28, uv.x)
		- 0.06 * step(0.48, uv.x) * step(uv.x, 0.76) * (1.0 - abs(uv.x - 0.62) * 4.2);
	float far_mask = smoothstep(ridge_far - 0.008, ridge_far + 0.008, uv.y);
	vec3 far_col = mix(vec3(0.24, 0.20, 0.22), vec3(0.055, 0.085, 0.155), timeline);
	col = mix(col, far_col, far_mask * 0.86);

	// Tetti in primo piano con comignoli netti
	float roof1 = 0.79 - max(0.0, 0.14 - abs(uv.x - 0.20)) * 0.62;
	float roof2 = 0.76 - step(0.38, uv.x) * step(uv.x, 0.66) * (0.04 + max(0.0, 0.11 - abs(uv.x - 0.52)) * 0.58);
	float roof3 = 0.78 - max(0.0, 0.18 - abs(uv.x - 0.84)) * 0.55;
	float chim1 = step(0.11, uv.x) * step(uv.x, 0.145) * step(0.64, uv.y);
	float chim2 = step(0.56, uv.x) * step(uv.x, 0.595) * step(0.61, uv.y);
	float chim3 = step(0.87, uv.x) * step(uv.x, 0.91) * step(0.63, uv.y);
	float near_roof_y = min(roof1, min(roof2, roof3));
	float roof_mask = max(smoothstep(near_roof_y - 0.007, near_roof_y + 0.007, uv.y), max(chim1, max(chim2, chim3)));
	vec3 roof_col = mix(vec3(0.125, 0.095, 0.105), vec3(0.028, 0.042, 0.088), timeline);
	col = mix(col, roof_col, roof_mask * 0.94);

	// Piccole finestre calde accese nei palazzi di fronte solo nel 1956
	if (timeline < 0.85) {
		float w1 = step(0.18, uv.x) * step(uv.x, 0.21) * step(0.83, uv.y) * step(uv.y, 0.88);
		float w2 = step(0.49, uv.x) * step(uv.x, 0.52) * step(0.80, uv.y) * step(uv.y, 0.85);
		float w3 = step(0.81, uv.x) * step(uv.x, 0.84) * step(0.84, uv.y) * step(uv.y, 0.89);
		float w_mask = max(w1, max(w2, w3)) * (1.0 - smoothstep(0.3, 0.85, timeline)) * (1.0 - past_night * 0.25);
		col = mix(col, vec3(0.92, 0.72, 0.42), w_mask * 0.78);
	}

	// Silhouette nitide di rami esterni mossi organicamente dal vento (sin(TIME * 0.7))
	float sway = sin(wind_t + uv.y * 2.6) * 0.022 + sin(wind_t * 1.7 + uv.x * 3.1) * 0.008;
	float b1 = abs((uv.y - 0.17) - (uv.x - 0.06) * 0.34 - sway);
	float b1_sub = abs((uv.y - 0.24) - (uv.x - 0.26) * 0.14 - sway * 1.15);
	float b2 = abs((uv.y - 0.35) + (uv.x - 0.88) * 0.38 + sway * 0.85);
	float b2_sub = abs((uv.y - 0.42) + (uv.x - 0.68) * 0.18 + sway * 0.95);
	float branch_mask = (smoothstep(0.036, 0.008, b1) * smoothstep(0.74, 0.10, uv.x))
		+ (smoothstep(0.024, 0.006, b1_sub) * smoothstep(0.56, 0.24, uv.x) * smoothstep(0.18, 0.28, uv.x))
		+ (smoothstep(0.032, 0.008, b2) * smoothstep(0.24, 0.90, uv.x))
		+ (smoothstep(0.022, 0.006, b2_sub) * smoothstep(0.42, 0.72, uv.x) * smoothstep(0.84, 0.66, uv.x));
	float leaf_clump = smoothstep(0.15, 0.035, length((uv - vec2(0.18 + sway * 0.6, 0.20 + sway * 0.4)) * vec2(1.1, 1.5)))
		+ smoothstep(0.14, 0.035, length((uv - vec2(0.79 - sway * 0.5, 0.31 - sway * 0.3)) * vec2(1.0, 1.4)));
	float foliage_alpha = clamp((branch_mask * 0.68 + leaf_clump * 0.36), 0.0, 0.78);
	vec3 branch_col = mix(vec3(0.11, 0.082, 0.072), vec3(0.022, 0.038, 0.082), timeline);
	col = mix(col, branch_col, foliage_alpha);

	// Sottili striature diagonali di pioggia notturna fuori dalla finestra (SOLO 2056, alpha 0.18-0.26)
	float rain_era = smoothstep(0.25, 0.92, timeline);
	if (rain_era > 0.005) {
		vec2 r_uv1 = vec2(uv.x + uv.y * 0.22, uv.y) * vec2(26.0, 5.5);
		float col1 = floor(r_uv1.x);
		float seed1 = hash21(vec2(col1, 13.7));
		float y1 = fract(r_uv1.y - TIME * (1.25 + seed1 * 0.55) + seed1 * 9.0);
		float lx1 = abs(fract(r_uv1.x) - (0.35 + seed1 * 0.30));
		float drop1 = smoothstep(0.075, 0.015, lx1) * smoothstep(0.0, 0.12, y1) * smoothstep(0.56, 0.14, y1) * step(0.46, seed1);

		vec2 r_uv2 = vec2(uv.x + uv.y * 0.26 + 0.37, uv.y) * vec2(38.0, 7.2);
		float col2 = floor(r_uv2.x);
		float seed2 = hash21(vec2(col2, 41.3));
		float y2 = fract(r_uv2.y - TIME * (1.65 + seed2 * 0.65) + seed2 * 13.0);
		float lx2 = abs(fract(r_uv2.x) - (0.30 + seed2 * 0.40));
		float drop2 = smoothstep(0.065, 0.014, lx2) * smoothstep(0.0, 0.10, y2) * smoothstep(0.48, 0.12, y2) * step(0.52, seed2);

		float rain_mask = clamp(drop1 * 0.85 + drop2 * 0.60, 0.0, 1.0);
		float rain_alpha = rain_mask * mix(0.18, 0.28, seed1) * rain_era * (1.0 - rain_calm * 0.72) * rain_intensity;
		col = mix(col, vec3(0.66, 0.84, 0.98), clamp(rain_alpha, 0.0, 0.42));
	}
	if (rain_calm > 0.005) {
		col = mix(col, vec3(0.30, 0.36, 0.48), rain_calm * 0.24);
	}

	// Sfumatura delicata verso i bordi del telaio (tutti i canali RGB strettamente <= 1.0 su GLES3)
	float edge = 1.0 - 0.16 * pow(max(abs(uv.x - 0.5) * 2.0, 0.0001), 2.2);
	float flash_boost = 1.0 + lightning_flash * 0.35 * timeline;
	vec3 base_col = clamp(col * edge * brightness * flash_boost, vec3(0.0), vec3(0.92));
	float moon_core = smoothstep(0.095, 0.045, moon_dist) * show_moon * timeline * (1.0 - clamp(foliage_alpha * 1.1 + cloud_mask * 0.55, 0.0, 1.0)) * moon_clarity;
	ALBEDO = clamp(base_col + vec3(0.18, 0.22, 0.26) * moon_core, vec3(0.0), vec3(0.96));
}
