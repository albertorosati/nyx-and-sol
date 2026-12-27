shader_type canvas_item;

// Vignettatura cinematografica leggera e morbida per guidare l'occhio dentro il diorama illuminato.

uniform float strength : hint_range(0.0, 0.8) = 0.34;
uniform float softness : hint_range(0.2, 1.2) = 0.62;
uniform vec4 tint : source_color = vec4(0.04, 0.025, 0.03, 1.0);
uniform float grain : hint_range(0.0, 0.05) = 0.012;
uniform vec4 era_tint : source_color = vec4(1.0, 0.82, 0.60, 0.06);

void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.12;
	float d = length(uv);
	float vig = smoothstep(0.32, 0.32 + softness, d);
	float noise = fract(sin(dot(UV * vec2(171.0, 113.0), vec2(12.9898,78.233))) * 43758.5453);
	vec3 film = mix(vec3(0.5), vec3(noise), grain);
	COLOR = vec4(tint.rgb * (1.0 - grain) + film * grain + era_tint.rgb * era_tint.a, vig * strength + grain * 0.35);
}
