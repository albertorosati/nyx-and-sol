shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float elapsed : hint_range(0.0, 1000.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.075;
uniform float vignette_strength : hint_range(0.0, 0.28) = 0.18;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float grain_time = floor(elapsed * 18.0);
	float noise = hash21(UV * vec2(720.0, 405.0) + vec2(grain_time, grain_time * 0.37)) - 0.5;
	vec2 centered = UV - vec2(0.5);
	centered.x *= 1.08;
	float vignette = smoothstep(0.30, 0.82, length(centered));
	vec3 warm = vec3(0.72, 0.58, 0.38);
	vec3 cool = vec3(0.38, 0.48, 0.62);
	vec3 grain_color = mix(warm, cool, timeline);
	float grain_alpha = grain_strength * (0.72 + 0.28 * (noise + 0.5));
	float vignette_alpha = vignette * vignette_strength;
	vec3 overlay = grain_color;
	COLOR = vec4(overlay, clamp(grain_alpha + vignette_alpha, 0.0, 0.28));
}
