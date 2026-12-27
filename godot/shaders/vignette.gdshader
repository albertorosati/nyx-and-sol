shader_type canvas_item;

// Vignettatura cinematografica leggera e morbida per guidare l'occhio dentro il diorama illuminato.

uniform float strength : hint_range(0.0, 0.8) = 0.34;
uniform float softness : hint_range(0.2, 1.2) = 0.62;
uniform vec4 tint : source_color = vec4(0.04, 0.025, 0.03, 1.0);

void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.12;
	float d = length(uv);
	float vig = smoothstep(0.32, 0.32 + softness, d);
	COLOR = vec4(tint.rgb, vig * strength);
}
