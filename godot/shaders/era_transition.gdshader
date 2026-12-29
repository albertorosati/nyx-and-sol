shader_type canvas_item;

// Onda cinematografica Time-Shift (1956 <-> 2056): vignette morbida + onda radiale luminosa
// che trasla ambra calda <-> indaco lunare con opacita massima discreta (~0.35), mai flash bianco.
uniform vec4 tint_from : source_color = vec4(0.95, 0.65, 0.28, 1.0);
uniform vec4 tint_to : source_color = vec4(0.32, 0.52, 0.92, 1.0);
uniform float alpha : hint_range(0.0, 0.45) = 0.0;
uniform float wave : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float dist = length(p);

	// Vignetta ai bordi + anello morbido che si espande dal centro lungo l'onda (0.38s)
	float vignette = smoothstep(0.32, 1.38, dist);
	float radius = mix(0.10, 1.36, wave);
	float ring = smoothstep(0.38, 0.0, abs(dist - radius));

	// Passaggio cromatico progressivo dietro l'onda verso la nuova epoca
	float behind_wave = smoothstep(radius + 0.24, radius - 0.22, dist);
	vec3 col = mix(tint_from.rgb, tint_to.rgb, clamp(behind_wave * 0.78 + wave * 0.35, 0.0, 1.0));
	// Sottile cresta morbida sull'anello senza mai schiarire in bianco
	vec3 crest = mix(col, tint_to.rgb * 1.12, ring * 0.42);

	float mask = clamp(vignette * 0.78 + ring * 0.48 + 0.12, 0.0, 1.0);
	COLOR = vec4(clamp(crest, vec3(0.0), vec3(0.92)), clamp(alpha * mask, 0.0, 0.36));
}
