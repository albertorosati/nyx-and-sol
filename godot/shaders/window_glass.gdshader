shader_type spatial;
render_mode unshaded;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float brightness : hint_range(0.5, 1.0) = 0.94;
uniform float show_moon : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	vec2 q = mod(p, 128.0);
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = mod(TIME * 0.35, 62.8318);

	// 1956: crepuscolo caldo ambra/pesca morbido
	vec3 past_top = vec3(0.52, 0.45, 0.44);
	vec3 past_mid = vec3(0.88, 0.68, 0.42);
	vec3 past_bot = vec3(0.96, 0.79, 0.50);
	vec3 sky_past = mix(past_top, past_mid, smoothstep(0.0, 0.52, uv.y));
	sky_past = mix(sky_past, past_bot, smoothstep(0.48, 1.0, uv.y));
	vec2 sun_d = uv - vec2(0.32, 0.38);
	float sun_glow = exp(-dot(sun_d, sun_d) * 5.2) * 0.18;
	sky_past += vec3(0.96, 0.80, 0.50) * sun_glow;

	// 2056: notte blu profondo -> blu lunare con alone lunare e stelle rade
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

	vec3 col = mix(sky_past, sky_fut, timeline);

	// Lievi silhouette di rami esterni che oscillano con il vento
	float sway = sin(t + uv.y * 3.0) * 0.014;
	float b1 = abs((uv.y - 0.16) - (uv.x - 0.08) * 0.34 - sway);
	float b2 = abs((uv.y - 0.34) + (uv.x - 0.86) * 0.40 + sway * 0.8);
	float branch_mask = (smoothstep(0.022, 0.008, b1) * smoothstep(0.70, 0.12, uv.x))
		+ (smoothstep(0.020, 0.007, b2) * smoothstep(0.28, 0.88, uv.x));
	vec3 branch_col = mix(vec3(0.24, 0.17, 0.14), vec3(0.03, 0.055, 0.12), timeline);
	col = mix(col, branch_col, clamp(branch_mask * 0.58, 0.0, 0.58));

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
		float rain_alpha = rain_mask * mix(0.18, 0.26, seed1) * rain_era;
		col = mix(col, vec3(0.66, 0.84, 0.98), rain_alpha);
	}

	// Sfumatura delicata verso i bordi del telaio (tutti i canali RGB strettamente <= 1.0 su GLES3)
	float edge = 1.0 - 0.16 * pow(abs(uv.x - 0.5) * 2.0, 2.2);
	vec3 base_col = clamp(col * edge * brightness, vec3(0.0), vec3(0.86));
	float moon_core = smoothstep(0.095, 0.045, moon_dist) * show_moon * timeline * (1.0 - clamp(branch_mask, 0.0, 1.0));
	ALBEDO = clamp(base_col + vec3(0.18, 0.22, 0.26) * moon_core, vec3(0.0), vec3(0.96));
}
