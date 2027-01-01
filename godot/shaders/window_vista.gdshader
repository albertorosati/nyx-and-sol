shader_type spatial;
render_mode unshaded, cull_back;

// Paesaggio esterno pittorico stratificato e leggermente sfocato in profondità (zero sagome #000000, GLES3/WebGL2 safe).
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float elapsed : hint_range(0.0, 1000.0) = 0.0;
uniform float brightness : hint_range(0.5, 1.0) = 0.96;
uniform float show_moon : hint_range(0.0, 1.0) = 1.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform float past_night : hint_range(0.0, 1.0) = 0.0;
uniform float extra_stars : hint_range(0.0, 1.0) = 0.0;
uniform float rain_intensity : hint_range(0.0, 1.5) = 1.0;
uniform float rain_calm : hint_range(0.0, 1.0) = 0.0;
uniform float moon_clarity : hint_range(0.5, 1.6) = 1.0;
uniform float room_index : hint_range(1.0, 4.0) = 1.0;
uniform vec4 past_sky_top : source_color = vec4(0.38, 0.48, 0.72, 1.0);
uniform vec4 past_sky_mid : source_color = vec4(0.76, 0.58, 0.48, 1.0);
uniform vec4 past_sky_low : source_color = vec4(0.98, 0.70, 0.43, 1.0);
uniform vec4 fut_sky_top : source_color = vec4(0.015, 0.035, 0.08, 1.0);
uniform vec4 fut_sky_mid : source_color = vec4(0.07, 0.14, 0.26, 1.0);
uniform vec4 fut_sky_low : source_color = vec4(0.20, 0.33, 0.50, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_cloud(vec2 uv, vec2 center, vec2 scale) {
	vec2 p = (uv - center) / scale;
	return smoothstep(1.0, 0.08, dot(p, p));
}

void fragment() {
	vec2 uv = UV;
	float v = clamp(uv.y, 0.0, 1.0);
	float is_r1 = step(room_index, 1.5);
	float is_r2 = step(1.5, room_index) * step(room_index, 2.5);
	float is_r3 = step(2.5, room_index) * step(room_index, 3.5);
	float is_r4 = step(3.5, room_index);

	// 1. Cielo vivo con scattering d'orizzonte non lineare + leggerissima grana anti-banding
	vec3 past_sky = mix(past_sky_top.rgb, past_sky_mid.rgb, smoothstep(0.0, 0.52, v));
	past_sky = mix(past_sky, past_sky_low.rgb, pow(max(smoothstep(0.42, 1.0, v), 0.0001), 1.15));
	vec3 future_sky = mix(fut_sky_top.rgb, fut_sky_mid.rgb, smoothstep(0.0, 0.54, v));
	future_sky = mix(future_sky, fut_sky_low.rgb, pow(max(smoothstep(0.46, 1.0, v), 0.0001), 1.15));
	past_sky = mix(past_sky, future_sky * 0.72 + vec3(0.07, 0.06, 0.09), past_night * 0.90);

	// Nuvole stratificate morbide con bordo illuminato da sole basso (1956) o luna (2056)
	float drift = TIME * 0.010;
	float cloud_a = soft_cloud(uv, vec2(fract(drift + 0.18), 0.30), vec2(0.28, 0.09));
	float cloud_b = soft_cloud(uv, vec2(fract(drift * 0.65 + 0.62), 0.41), vec2(0.35, 0.11));
	float cloud_rim = smoothstep(0.08, 0.45, cloud_a + cloud_b) * (1.0 - smoothstep(0.55, 0.95, cloud_a + cloud_b));
	vec3 past_cloud = vec3(0.92, 0.76, 0.62);
	vec3 future_cloud = vec3(0.18, 0.27, 0.41);
	past_sky = mix(past_sky, past_cloud, (cloud_a * 0.30 + cloud_b * 0.22) * (1.0 - past_night));
	past_sky += vec3(0.96, 0.78, 0.56) * cloud_rim * 0.10 * (1.0 - past_night) * is_r1;
	future_sky = mix(future_sky, future_cloud, (cloud_a * 0.40 + cloud_b * 0.32) * (1.0 - is_r4 * 0.35));
	future_sky += vec3(0.54, 0.68, 0.86) * cloud_rim * 0.09;
	vec3 sky = mix(past_sky, future_sky, timeline);

	// Micro-grana organica anti-banding digitale
	float dither = (hash21(uv * 512.0 + vec2(room_index, 3.1)) - 0.5) * 0.012;
	sky += vec3(dither);

	// Alone solare ora d'oro (R1 1956) e luna con corona atmosferica morbida (2056)
	vec2 sun_d = (uv - vec2(0.28, 0.62)) * vec2(1.0, 1.25);
	float sun_halo = exp(-dot(sun_d, sun_d) * 5.0) * (1.0 - timeline) * (1.0 - past_night) * is_r1;
	sky += vec3(0.98, 0.78, 0.52) * sun_halo * 0.24;

	vec2 moon_d = (uv - vec2(0.68, 0.26)) * vec2(1.0, 1.18);
	float moon_dist = length(moon_d);
	float moon_corona = exp(-moon_dist * moon_dist * 4.8) * show_moon * mix(0.14, 0.28, is_r4);
	float moon_disc = smoothstep(0.105, 0.048, moon_dist) * show_moon * mix(0.32, 0.62, is_r4);
	sky += vec3(0.54, 0.70, 0.90) * moon_corona * timeline;
	sky += vec3(0.86, 0.91, 0.98) * moon_disc * timeline * moon_clarity;
	// Falce di luna calda morbida in Stanza 4 1956
	float moon_1956 = smoothstep(0.085, 0.045, moon_dist) * is_r4 * (1.0 - timeline) * 0.42;
	sky += vec3(0.94, 0.88, 0.72) * moon_1956;

	// Stelle naturali discrete (densità maggiore in Stanza 4 e cieli serali/notturni)
	vec2 star_cell = floor(uv * vec2(26.0, 30.0));
	vec2 star_uv = fract(uv * vec2(26.0, 30.0)) - vec2(0.5);
	float seed = hash21(star_cell + room_index * 11.7);
	float twinkle = 0.78 + 0.22 * sin(elapsed * 1.4 + seed * 32.0);
	float star = smoothstep(0.19, 0.028, length(star_uv)) * step(0.942 - is_r4 * 0.025, seed) * step(uv.y, 0.66) * twinkle;
	float star_amount = mix(past_night * 0.50 + is_r3 * 0.16, 0.68 + is_r4 * 0.22, timeline) + extra_stars * 0.24;
	sky += vec3(0.80, 0.86, 0.96) * star * star_amount;

	// 2. Piano lontano (foschia 78%): colline ondulate e profilo campanile/cupola europea quasi disciolti nel cielo
	float far_hills = 0.67 + sin(uv.x * 6.8) * 0.026 + sin(uv.x * 13.4 + 0.8) * 0.014;
	float steeple = step(abs(uv.x - 0.74), 0.018) * 0.085;
	float far_ridge = far_hills - steeple;
	float far_mask = smoothstep(far_ridge - 0.036, far_ridge + 0.036, uv.y);
	vec3 far_col = mix(vec3(0.46, 0.42, 0.44), vec3(0.14, 0.22, 0.34), timeline);
	vec3 far_haze = mix(sky, far_col, 0.22);
	sky = mix(sky, far_haze, far_mask * 0.82);

	// 3. Piano medio (foschia 44%, bordi sfumati effetto lente macro fuori fuoco): tetti spioventi, comignoli e chiome
	float roof_a = 0.79 - max(0.0, 0.16 - abs(uv.x - 0.18)) * 0.56;
	float roof_b = 0.76 - max(0.0, 0.12 - abs(uv.x - 0.52)) * 0.66;
	float roof_c = 0.81 - max(0.0, 0.18 - abs(uv.x - 0.84)) * 0.48;
	float crown_2056 = (sin(uv.x * 18.0 + 0.6) * 0.024 + sin(uv.x * 31.0) * 0.014) * timeline;
	float ridge = min(roof_a, min(roof_b, roof_c)) - max(0.0, crown_2056);
	float mid_mask = smoothstep(ridge - 0.028, ridge + 0.032, uv.y);
	vec3 mid_col = mix(vec3(0.24, 0.19, 0.19), vec3(0.055, 0.085, 0.138), timeline);
	vec3 mid_haze = mix(sky, mid_col, 0.56);
	sky = mix(sky, mid_haze, mid_mask);

	// Finestrelle domestiche 1956 con alone morbido soffuso (mai rettangoli gialli duri!)
	float w1 = exp(-dot((uv - vec2(0.175, 0.845)) * vec2(1.0, 1.3), (uv - vec2(0.175, 0.845)) * vec2(1.0, 1.3)) * 1200.0);
	float w2 = exp(-dot((uv - vec2(0.515, 0.825)) * vec2(1.0, 1.3), (uv - vec2(0.515, 0.825)) * vec2(1.0, 1.3)) * 1300.0);
	float w3 = exp(-dot((uv - vec2(0.835, 0.865)) * vec2(1.0, 1.3), (uv - vec2(0.835, 0.865)) * vec2(1.0, 1.3)) * 1200.0);
	float windows = (w1 + w2 + w3) * (1.0 - timeline) * (1.0 - past_night * 0.35);
	sky += vec3(0.96, 0.72, 0.38) * clamp(windows, 0.0, 1.0) * 0.52;

	// Fili di fumo ciclici trasparenti dai comignoli 1956
	float smoke_drift_a = sin(elapsed * 0.22) * 0.018;
	float smoke_drift_b = sin(elapsed * 0.17 + 1.4) * 0.015;
	float smoke_a = soft_cloud(uv, vec2(0.14 + smoke_drift_a, 0.64), vec2(0.028, 0.11));
	float smoke_b = soft_cloud(uv, vec2(0.58 + smoke_drift_b, 0.70), vec2(0.022, 0.095));
	float smoke = (smoke_a * 0.52 + smoke_b * 0.40) * (1.0 - timeline);
	sky = mix(sky, vec3(0.64, 0.66, 0.68), smoke * 0.15);

	// Pioggia fine a 2 profondità nel 2056 (mix() compatibile GLES3/WebGL2)
	float rain_cols_a = floor((uv.x + uv.y * 0.22) * 32.0);
	float rain_seed_a = hash21(vec2(rain_cols_a, room_index));
	float rain_y_a = fract(uv.y * 6.5 - TIME * (0.85 + rain_seed_a) + rain_seed_a * 11.0);
	float rain_x_a = abs(fract((uv.x + uv.y * 0.22) * 32.0) - (0.32 + rain_seed_a * 0.32));
	float rain_a = smoothstep(0.055, 0.014, rain_x_a) * smoothstep(0.0, 0.12, rain_y_a) * smoothstep(0.55, 0.14, rain_y_a);

	float rain_cols_b = floor((uv.x + uv.y * 0.16) * 52.0);
	float rain_seed_b = hash21(vec2(rain_cols_b, room_index + 7.3));
	float rain_y_b = fract(uv.y * 9.0 - TIME * (0.55 + rain_seed_b * 0.6) + rain_seed_b * 17.0);
	float rain_x_b = abs(fract((uv.x + uv.y * 0.16) * 52.0) - (0.28 + rain_seed_b * 0.42));
	float rain_b = smoothstep(0.045, 0.012, rain_x_b) * smoothstep(0.0, 0.10, rain_y_b) * smoothstep(0.48, 0.10, rain_y_b) * 0.55;

	float rain_mix = (rain_a + rain_b) * timeline * rain_intensity * mix(0.19, 0.04, rain_calm);
	sky = mix(sky, vec3(0.62, 0.78, 0.92), clamp(rain_mix, 0.0, 0.24));
	sky += vec3(0.26, 0.38, 0.54) * lightning_flash * timeline * mix(0.32, 0.54, is_r2);

	// Sottilissima nota ambrata/sodio lontana (2056, stanze 1, 2 e 4) per contrasto caldo/freddo noir
	float sodium_mask = timeline * (1.0 - is_r3);
	vec2 sodium_d = (uv - vec2(0.16, 0.80)) * vec2(1.0, 2.2);
	float sodium_halo = exp(-dot(sodium_d, sodium_d) * 18.0) * sodium_mask;
	float sodium_pin = smoothstep(0.030, 0.008, length(uv - vec2(0.16, 0.80))) * sodium_mask;
	sky += vec3(0.92, 0.56, 0.24) * (sodium_halo * 0.24 + sodium_pin * 0.32);

	ALBEDO = clamp(sky * brightness, vec3(0.0), vec3(0.96));
}
