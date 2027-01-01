shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// Fiamma stilizzata cel-shaded a 3 bande nette per il camino di Stanza 1 (1956):
// nucleo crema-giallo luminoso -> corpo oro-ambra -> bordo arancio-corallo + sottile contorno caldo #1A1514.
// Compatibile gl_compatibility (GLES3/WebGL2) e forward_plus, RGB <= 1.0.

uniform vec3 core_color : source_color = vec3(1.00, 0.95, 0.66);
uniform vec3 mid_color : source_color = vec3(0.99, 0.64, 0.18);
uniform vec3 outer_color : source_color = vec3(0.86, 0.30, 0.10);
uniform vec3 ink_rim_color : source_color = vec3(0.16, 0.09, 0.08);
uniform float flame_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float sway_speed : hint_range(1.0, 10.0) = 4.6;
uniform float phase_offset : hint_range(0.0, 12.0) = 0.0;

varying float v_height_t;

void vertex() {
	// UV.y = 0 in punta, 1 alla base nei CylinderMesh di Godot; normalizziamo 0=base -> 1=punta
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	v_height_t = h;
	float t = TIME * sway_speed + phase_offset;
	float sway_x = sin(t + h * 3.8) * 0.018 * h * h;
	float sway_z = cos(t * 0.85 + h * 3.1) * 0.012 * h * h;
	float pinch = mix(1.0, 0.86 + 0.14 * sin(t * 1.4 + h * 2.5), h);
	VERTEX.x = VERTEX.x * pinch + sway_x;
	VERTEX.z = VERTEX.z * pinch + sway_z;
}

void fragment() {
	if (flame_alpha < 0.02) {
		discard;
	}
	vec3 n_safe = length(NORMAL) > 0.0001 ? normalize(NORMAL) : vec3(0.0, 1.0, 0.0);
	vec3 v_safe = length(VIEW) > 0.0001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndv = clamp(abs(dot(n_safe, v_safe)), 0.0, 1.0);
	float h = v_height_t;

	// Bande cel-shaded nette e luminose: grande nucleo crema-giallo alla base -> corpo oro-ambra -> punta arancio caldo
	float core_mask = smoothstep(0.26, 0.36, ndv) * (1.0 - smoothstep(0.46, 0.66, h));
	float mid_mask = smoothstep(0.12, 0.22, ndv) * (1.0 - smoothstep(0.76, 0.92, h));
	float ink_rim = (1.0 - smoothstep(0.03, 0.09, ndv)) * smoothstep(0.25, 0.70, h);

	vec3 col = mix(outer_color, mid_color, mid_mask);
	col = mix(col, core_color, core_mask);
	col = mix(col, ink_rim_color, ink_rim * 0.42);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ALPHA = clamp(flame_alpha, 0.0, 1.0);
}
