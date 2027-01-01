shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Vera luce volumetrica cinematografica compatibile al 100% con Godot 4.3 WebGL2 (Compatibility).
// Combina Fresnel sui bordi, ombre analitiche dei montanti della finestra, scattering lungo l'asse
// e veli di pulviscolo animati che scorrono lentamente nel fascio di luce.

uniform vec4 beam_color : source_color = vec4(1.0, 0.80, 0.48, 1.0);
uniform float intensity : hint_range(0.0, 3.0) = 0.52;
uniform float edge_softness : hint_range(0.5, 4.0) = 1.65;
uniform float length_falloff : hint_range(0.6, 4.0) = 1.35;
uniform float muntin_strength : hint_range(0.0, 1.0) = 0.62;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.42;
uniform float flow_speed : hint_range(0.0, 1.0) = 0.14;
uniform float is_shell : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = p * 2.04 + vec2(1.7, 9.2);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	// UV.y: 0.0 = bocca della finestra, 1.0 = pavimento/fondo del fascio
	float v = clamp(UV.y, 0.0, 1.0);
	float u = clamp(UV.x, 0.0, 1.0);

	// Attenuazione morbida alla testa (mai bordo duro) e scattering lungo il fascio
	float head_fade = smoothstep(0.0, 0.10, v);
	float tail_fade = pow(max(0.0001, 1.0 - v), length_falloff);
	// Più luminoso vicino al vetro (effetto scattering in avanti / Mie)
	float forward_scatter = 1.0 + 1.15 * exp(-v * 4.2);

	// Bordi laterali morbidi
	float side_dist = abs(u - 0.5) * 2.0;
	float side_fade = pow(max(0.0001, 1.0 - side_dist), 1.45);

	// Fresnel basato sull'angolo di vista: nessun taglio piatto visibile da nessuna angolazione!
	vec3 n = dot(NORMAL, NORMAL) > 0.000001 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	vec3 vw = dot(VIEW, VIEW) > 0.000001 ? normalize(VIEW) : vec3(0.0, 0.0, 1.0);
	float ndotv = max(abs(dot(n, vw)), 0.0001);
	float view_fade = mix(pow(ndotv, edge_softness * 0.65), pow(ndotv, edge_softness), is_shell);
	// Soft rim leggermente più denso nei fogli interni per dare corpo volumetrico
	float shell_boost = mix(1.20, 0.85, is_shell);

	// Raggi creati dai montanti della finestra (inglesina verticale + due traversi orizzontali)
	float ug = (u - 0.5) * 18.0;
	float ul = (u - 0.12) * 15.0;
	float ur = (u - 0.88) * 15.0;
	float ray_gap = exp(-(ug * ug));
	float ray_side_l = exp(-(ul * ul)) * 0.6;
	float ray_side_r = exp(-(ur * ur)) * 0.6;
	// I raggi si ammorbidiscono con la distanza (penombra ottica reale)
	float penumbra = mix(1.0, 0.35, v);
	float muntin_mask = 1.0 - muntin_strength * penumbra * clamp(ray_gap + ray_side_l + ray_side_r, 0.0, 1.0);
	float fine_streaks = 0.78 + 0.22 * sin(u * 18.85 + v * 0.6);

	// Veli volumetrici di aria e pulviscolo animati in scorrimento lento
	vec2 n_uv1 = vec2(u * 2.6 + TIME * flow_speed * 0.12, v * 1.9 - TIME * flow_speed * 0.42);
	vec2 n_uv2 = vec2(u * 4.4 - TIME * flow_speed * 0.08, v * 3.1 + TIME * flow_speed * 0.20);
	float dust_veil = mix(1.0, 0.58 + 0.84 * (fbm(n_uv1) * 0.65 + fbm(n_uv2) * 0.35), noise_strength);

	float alpha = head_fade * tail_fade * side_fade * view_fade * muntin_mask * fine_streaks * dust_veil * shell_boost * intensity;
	alpha = clamp(alpha, 0.0, 0.85);

	// Gradiente cromatico: bianco-oro caldo vicino alla finestra -> tinta piena e profonda nella stanza
	vec3 warm_core = mix(beam_color.rgb, vec3(1.0, 0.96, 0.88), exp(-v * 5.0) * 0.38);
	ALBEDO = warm_core * forward_scatter * alpha;
	ALPHA = alpha;
}
