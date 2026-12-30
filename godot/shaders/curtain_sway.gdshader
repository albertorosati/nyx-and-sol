shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled, depth_draw_opaque;

// Tenda in stoffa morbida con pieghe verticali sinuose e brezza lenta nel 2056 (vetri rotti).
// Ancorata in alto al bastone (UV.y = 0.0 fisso, UV.y = 1.0 si gonfia dolcemente).
// 100% compatibile Godot 4.3 forward_plus e Android/WebGL2 gl_compatibility.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_past : source_color = vec4(0.68, 0.58, 0.46, 1.0);
uniform vec4 tint_future : source_color = vec4(0.16, 0.21, 0.28, 1.0);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.0;
uniform float phase_offset = 0.0;
uniform float side_sign = 1.0;

void vertex() {
	// Ancoraggio rigido sul bastone in alto (UV.y <= 0.05 completamente fermo)
	float pin = smoothstep(0.05, 0.95, UV.y);
	// Raffica morbida periodica ogni ~7.5 secondi (sincronizzata col vento botanico 2056)
	float gust_cycle = 0.5 + 0.5 * sin(TIME * 0.84 + phase_offset * 0.65);
	float gust = 0.42 + 0.58 * pow(max(gust_cycle, 0.0001), 2.1);
	float wave_z = sin(TIME * 1.42 + UV.y * 3.4 + phase_offset)
		+ 0.35 * cos(TIME * 2.10 - UV.y * 2.2 + phase_offset * 1.3);
	float billow = wind_strength * gust * pin;
	// Gonfiore verso l'interno stanza (+Z locale) e ondeggiamento laterale uniforme
	// (indipendente da UV.x cosi' larghezza e altezza non si comprimono mai)
	VERTEX.z += (0.42 + 0.58 * wave_z) * billow;
	VERTEX.x += sin(TIME * 1.12 + UV.y * 2.6 + phase_offset) * billow * 0.28;
}

varying float v_fold_thin;

void fragment() {
	vec3 tex = texture(albedo_texture, UV * vec2(2.0, 2.2)).rgb;
	// Sfumatura sottile nelle pieghe verticali per lettura stop-motion vellutata
	float fold_wave = 0.5 + 0.5 * sin(UV.x * 25.1327);
	float fold = 0.88 + 0.12 * sin(UV.x * 25.1327);
	v_fold_thin = mix(0.55, 1.0, fold_wave);
	vec3 col_past = tex * tint_past.rgb * fold;
	vec3 col_fut = tex * tint_future.rgb * (0.86 + 0.14 * fold);
	ALBEDO = clamp(mix(col_past, col_fut, timeline), vec3(0.03), vec3(0.88));
	ROUGHNESS = mix(0.92, 0.96, timeline);
	METALLIC = 0.0;
	SPECULAR = 0.08;
	// Leggero controluce sulle pieghe in direzione finestra
	vec3 n_dir = FRONT_FACING ? NORMAL : -NORMAL;
	float fres = pow(1.0 - clamp(dot(normalize(n_dir), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 rim_p = vec3(0.92, 0.72, 0.44) * (fres * 0.075 * (1.0 - timeline));
	vec3 rim_f = vec3(0.36, 0.54, 0.78) * (fres * 0.11 * timeline);
	EMISSION = clamp(rim_p + rim_f, vec3(0.0), vec3(0.14));
}

void light() {
	vec3 n_l = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 l_d = normalize(LIGHT);
	vec3 v_d = normalize(VIEW);
	float ndl = max(dot(n_l, l_d), 0.0);
	// Trasmissione calda 1956 / lunare 2056 attraverso le pieghe sottili del tessuto
	float back_face = max(dot(-n_l, l_d), 0.0);
	float through = pow(max(dot(-v_d, l_d), 0.0), 2.4) * 0.75 + back_face * 0.45;
	vec3 trans_tint = mix(vec3(0.96, 0.80, 0.52), vec3(0.56, 0.74, 0.96), timeline);
	vec3 lit_rgb = clamp(LIGHT_COLOR * ATTENUATION, vec3(0.0), vec3(1.6));
	DIFFUSE_LIGHT += (ALBEDO * ndl * lit_rgb) + (ALBEDO * 0.35 + trans_tint * 0.65) * lit_rgb * through * v_fold_thin * 0.58;
}

