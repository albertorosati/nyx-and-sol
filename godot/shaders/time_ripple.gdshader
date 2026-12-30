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
	// Fresnel sicuro anche con cull_front (backface) usando abs(dot)
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel_outer = pow(1.0 - clamp(ndv, 0.0, 1.0), 2.2);
	float fresnel_core = pow(1.0 - clamp(ndv, 0.0, 1.0), 5.0);

	// Doppia banda cromatica radiale: fronte principale + eco secondario piu sottile
	float band_a = smoothstep(0.06, 0.55, fresnel_outer);
	float band_b = smoothstep(0.28, 0.88, fresnel_core);

	// Sottile increspatura equatoriale che sfiora pavimento e mobili
	float dy = v_world_pos.y - origin_world.y;
	float floor_ring = exp(-dy * dy * 1.15) * (0.45 + 0.55 * fresnel_outer);

	// Modulazione leggera di interferenza stop-motion lungo la sfera
	float ripple_wave = 0.5 + 0.5 * sin(v_local_pos.y * 12.0 + atan(v_local_pos.z, v_local_pos.x) * 4.0 - progress * 14.0);
	float shimmer = mix(0.86, 1.0, ripple_wave);

	// Fade-in rapidissimo, decadimento dolce verso 1.0
	float env = smoothstep(0.0, 0.08, progress) * pow(1.0 - progress, 1.35);

	// Transizione cromatica calda (oro) <-> indaco-argento tra le due bande
	float col_mix = clamp(progress * 0.72 + band_b * 0.38, 0.0, 1.0);
	vec3 wave_rgb = mix(color_from.rgb, color_to.rgb, col_mix);
	vec3 core_rgb = mix(color_to.rgb, vec3(0.92, 0.90, 0.86), 0.30);
	vec3 final_rgb = mix(wave_rgb, core_rgb, band_b * 0.52) * shimmer;

	float alpha_mask = (band_a * 0.42 + band_b * 0.52 + floor_ring * 0.28) * env * intensity;
	ALBEDO = clamp(final_rgb, vec3(0.0), vec3(0.96));
	ALPHA = clamp(alpha_mask, 0.0, 0.68);
}
