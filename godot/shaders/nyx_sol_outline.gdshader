shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

// Contorno sottile a china (~1.0-1.5 px) tramite inverted-hull next_pass compatibile gl_compatibility (GLES3/WebGL2).
// Compensa la distanza dalla camera e la scala non uniforme dell'oggetto per linee pulite e uniformi.

global uniform float era_decay;

uniform vec3 outline_color_1956 : source_color = vec3(0.102, 0.082, 0.078); // #1A1514 china calda scura, mai #000000
uniform vec3 outline_color_2056 : source_color = vec3(0.068, 0.078, 0.106); // china ardesia scura 2056, mai #000000
uniform float outline_width_px : hint_range(0.5, 2.5) = 1.30;
uniform float min_world_extrude : hint_range(0.001, 0.012) = 0.0035;
uniform float max_world_extrude : hint_range(0.005, 0.035) = 0.014;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float cam_dist = max(-view_pos.z, 0.5);
	float proj_y = max(abs(PROJECTION_MATRIX[1][1]), 0.1);
	float px_world = (2.0 * cam_dist) / (proj_y * max(VIEWPORT_SIZE.y, 1.0));
	float extrude = clamp(px_world * outline_width_px, min_world_extrude, max_world_extrude);

	vec3 scale_len = vec3(
		max(length(MODEL_MATRIX[0].xyz), 0.001),
		max(length(MODEL_MATRIX[1].xyz), 0.001),
		max(length(MODEL_MATRIX[2].xyz), 0.001)
	);
	float n_len = length(NORMAL);
	vec3 n_dir = n_len > 0.0001 ? (NORMAL / n_len) : vec3(0.0, 1.0, 0.0);
	VERTEX += (n_dir / scale_len) * extrude;
}

void fragment() {
	float decay = clamp(era_decay, 0.0, 1.0);
	ALBEDO = mix(outline_color_1956, outline_color_2056, decay);
}
