shader_type spatial;
render_mode unshaded, cull_back;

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
	return smoothstep(0.95, 0.12, dot(p, p));
}

void fragment() {
	vec2 uv = UV;
	float v = clamp(uv.y, 0.0, 1.0);
	vec3 past_sky = mix(past_sky_top.rgb, past_sky_mid.rgb, smoothstep(0.0, 0.54, v));
	past_sky = mix(past_sky, past_sky_low.rgb, smoothstep(0.48, 0.96, v));
	vec3 future_sky = mix(fut_sky_top.rgb, fut_sky_mid.rgb, smoothstep(0.0, 0.54, v));
	future_sky = mix(future_sky, fut_sky_low.rgb, smoothstep(0.50, 0.96, v));
	float night_mix = mix(past_night, 1.0, timeline);
	past_sky = mix(past_sky, future_sky * 0.76 + vec3(0.08, 0.07, 0.10), past_night * 0.92);

	// Nuvole dipinte: leggere e morbide, in movimento molto lento.
	float drift = TIME * 0.012;
	float cloud_a = soft_cloud(uv, vec2(fract(drift + 0.18), 0.32), vec2(0.24, 0.08));
	float cloud_b = soft_cloud(uv, vec2(fract(drift * 0.7 + 0.62), 0.42), vec2(0.31, 0.10));
	vec3 past_cloud = vec3(0.92, 0.76, 0.63);
	vec3 future_cloud = vec3(0.20, 0.29, 0.43);
	past_sky = mix(past_sky, past_cloud, (cloud_a * 0.32 + cloud_b * 0.24) * (1.0 - past_night));
	future_sky = mix(future_sky, future_cloud, (cloud_a * 0.42 + cloud_b * 0.34));
	vec3 sky = mix(past_sky, future_sky, timeline);

	// Piano lontano: colline/campanili dissolti nel 70% di haze.
	float far_ridge = 0.67 + sin(uv.x * 7.2) * 0.025 + sin(uv.x * 13.0 + 0.8) * 0.012;
	float far_mask = smoothstep(far_ridge - 0.018, far_ridge + 0.018, uv.y);
	vec3 far_col = mix(vec3(0.48, 0.42, 0.43), vec3(0.17, 0.25, 0.36), timeline);
	vec3 far_haze = mix(sky, far_col, 0.30);
	sky = mix(sky, far_haze, far_mask * 0.78);

	// Piano medio: tetti anni '50 / quartiere abbandonato in 35% di foschia.
	float roof_a = 0.79 - max(0.0, 0.16 - abs(uv.x - 0.18)) * 0.56;
	float roof_b = 0.76 - max(0.0, 0.12 - abs(uv.x - 0.52)) * 0.66;
	float roof_c = 0.81 - max(0.0, 0.18 - abs(uv.x - 0.84)) * 0.48;
	float ridge = min(roof_a, min(roof_b, roof_c));
	float mid_mask = smoothstep(ridge - 0.012, ridge + 0.018, uv.y);
	vec3 mid_col = mix(vec3(0.20, 0.16, 0.16), vec3(0.045, 0.070, 0.12), timeline);
	vec3 mid_haze = mix(sky, mid_col, 0.65);
	sky = mix(sky, mid_haze, mid_mask);

	// Finestre domestiche: poche e calde solo nel 1956.
	float w1 = step(0.16, uv.x) * step(uv.x, 0.19) * step(0.82, uv.y) * step(uv.y, 0.88);
	float w2 = step(0.50, uv.x) * step(uv.x, 0.53) * step(0.80, uv.y) * step(uv.y, 0.86);
	float w3 = step(0.82, uv.x) * step(uv.x, 0.85) * step(0.84, uv.y) * step(uv.y, 0.90);
	float windows = max(w1, max(w2, w3)) * (1.0 - timeline) * (1.0 - past_night * 0.45);
	sky = mix(sky, vec3(0.96, 0.72, 0.38), windows * 0.68);

	// Fili di fumo trasparente dai comignoli 1956 (movimento ciclico leggero, mai fuori campo).
	float smoke_drift_a = sin(elapsed * 0.22) * 0.018;
	float smoke_drift_b = sin(elapsed * 0.17 + 1.4) * 0.015;
	float smoke_a = soft_cloud(uv, vec2(0.14 + smoke_drift_a, 0.64), vec2(0.025, 0.10));
	float smoke_b = soft_cloud(uv, vec2(0.58 + smoke_drift_b, 0.70), vec2(0.020, 0.085));
	float smoke = (smoke_a * 0.55 + smoke_b * 0.42) * (1.0 - timeline);
	sky = mix(sky, vec3(0.62, 0.65, 0.66), smoke * 0.16);

	// Alone solare ora d'oro (solo R1 1956) e luna/stelle morbide.
	vec2 sun_d = (uv - vec2(0.28, 0.62)) * vec2(1.0, 1.25);
	float sun_halo = exp(-dot(sun_d, sun_d) * 5.2) * (1.0 - timeline) * (1.0 - past_night) * step(room_index, 1.5);
	sky += vec3(0.98, 0.78, 0.52) * sun_halo * 0.24;

	vec2 moon_d = (uv - vec2(0.68, 0.26)) * vec2(1.0, 1.18);
	float moon_dist = length(moon_d);
	float moon_halo = exp(-moon_dist * moon_dist * 6.5) * show_moon;
	float moon_disc = smoothstep(0.09, 0.04, moon_dist) * show_moon;
	sky += vec3(0.50, 0.67, 0.88) * moon_halo * timeline * 0.16;
	sky += vec3(0.84, 0.90, 0.98) * moon_disc * timeline * 0.46 * moon_clarity;
	vec2 star_cell = floor(uv * vec2(22.0, 26.0));
	vec2 star_uv = fract(uv * vec2(22.0, 26.0)) - vec2(0.5);
	float seed = hash21(star_cell + room_index * 11.7);
	float star = smoothstep(0.18, 0.025, length(star_uv)) * step(0.94, seed) * step(uv.y, 0.66);
	float star_amount = mix(past_night * 0.46, 0.70, timeline) + extra_stars * 0.25;
	sky += vec3(0.78, 0.84, 0.96) * star * star_amount;

	// Pioggia e lampi lontani solo 2056 (mix() compatibile GLES3/WebGL2, mai lerp()).
	float rain_cols = floor((uv.x + uv.y * 0.22) * 34.0);
	float rain_seed = hash21(vec2(rain_cols, room_index));
	float rain_y = fract(uv.y * 7.0 - TIME * (0.9 + rain_seed) + rain_seed * 11.0);
	float rain_x = abs(fract((uv.x + uv.y * 0.22) * 34.0) - (0.32 + rain_seed * 0.32));
	float rain = smoothstep(0.05, 0.012, rain_x) * smoothstep(0.0, 0.10, rain_y) * smoothstep(0.52, 0.12, rain_y);
	sky = mix(sky, vec3(0.62, 0.78, 0.92), rain * timeline * rain_intensity * mix(0.20, 0.04, rain_calm));
	sky += vec3(0.26, 0.38, 0.54) * lightning_flash * timeline * 0.46;

	// Sottilissima nota ambrata/sodio lontana (lampione stradale 2056, stanze 1, 2 e 4) per contrasto caldo/freddo noir.
	float is_r3 = step(2.5, room_index) * step(room_index, 3.5);
	float sodium_mask = timeline * (1.0 - is_r3);
	vec2 sodium_d = (uv - vec2(0.16, 0.80)) * vec2(1.0, 2.2);
	float sodium_halo = exp(-dot(sodium_d, sodium_d) * 18.0) * sodium_mask;
	float sodium_pin = smoothstep(0.030, 0.008, length(uv - vec2(0.16, 0.80))) * sodium_mask;
	sky += vec3(0.92, 0.56, 0.24) * (sodium_halo * 0.26 + sodium_pin * 0.34);

	ALBEDO = clamp(sky * brightness, vec3(0.0), vec3(0.96));
}
