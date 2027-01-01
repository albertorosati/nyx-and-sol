shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front;

// Onda temporale 3D (1956 <-> 2056) che nasce dalle zampe del gatto e attraversa la stanza.
// Renderizzata con cull_front per mostrare sempre l'emisfero interno mentre attraversa la camera.
// Sicura su Forward+ e GLES3/WebGL2: zero hint_screen_texture, RGB <= 0.96.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color_from : source_color = vec4(0.95, 0.68, 0.30, 1.0);
uniform vec4 color_to : source_color = vec4(0.46, 0.64, 0.94, 1.0);
uniform vec3 origin_world = vec3(0.0, 0.35, 0.0);

varying vec3 v_world_pos;
varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Fresnel puro sicuro anche con cull_front (backface) usando abs(dot) e max(..., 0.0001) per GLES3
	vec3 n_safe = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndv = abs(dot(n_safe, v_safe));
	float rim_base = max(1.0 - clamp(ndv, 0.0, 1.0), 0.0001);
	float fresnel_edge = pow(rim_base, 4.0);
	float fresnel_blade = pow(rim_base, 7.0);

	// Anello principale nitido e cangiante concentrato sul bordo (centro quasi trasparente <= 0.04)
	float band_main = smoothstep(0.10, 0.78, fresnel_edge);
	float band_sharp = smoothstep(0.36, 0.94, fresnel_blade);

	// Sottilissima lama equatoriale che sfiora pavimento e mobili senza velare il centro
	float dy = v_world_pos.y - origin_world.y;
	float floor_ring = exp(-dy * dy * 2.2) * fresnel_edge * 0.42;

	// Modulazione leggera di interferenza stop-motion lungo il bordo dell'onda
	float ripple_ang = (abs(v_local_pos.x) + abs(v_local_pos.z) > 0.0001) ? atan(v_local_pos.z, v_local_pos.x) : 0.0;
	float ripple_wave = 0.5 + 0.5 * sin(v_local_pos.y * 14.0 + ripple_ang * 4.0 - progress * 15.0);
	float shimmer = mix(0.84, 1.0, ripple_wave);

	// Fade-in rapidissimo, decadimento dolce verso 1.0
	float env = smoothstep(0.0, 0.07, progress) * pow(max(1.0 - progress, 0.0001), 1.30);

	// Transizione cromatica iridescente oro <-> argento-indaco lungo la lama di luce
	float col_mix = clamp(progress * 0.65 + band_sharp * 0.42, 0.0, 1.0);
	vec3 wave_rgb = mix(color_from.rgb, color_to.rgb, col_mix);
	vec3 core_rgb = mix(color_to.rgb, vec3(0.95, 0.93, 0.89), 0.36);
	vec3 final_rgb = mix(wave_rgb, core_rgb, band_sharp * 0.60) * shimmer;

	float center_alpha = 0.018 * env * intensity;
	float edge_alpha = (band_main * 0.52 + band_sharp * 0.48 + floor_ring) * env * intensity;
	ALBEDO = clamp(final_rgb, vec3(0.0), vec3(0.96));
	ALPHA = clamp(center_alpha + edge_alpha, 0.0, 0.62);
}
