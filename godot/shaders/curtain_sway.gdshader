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

void fragment() {
	vec3 tex = texture(albedo_texture, UV * vec2(2.0, 2.2)).rgb;
	// Sfumatura sottile nelle pieghe verticali per lettura stop-motion vellutata
	float fold = 0.88 + 0.12 * sin(UV.x * 25.1327);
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
