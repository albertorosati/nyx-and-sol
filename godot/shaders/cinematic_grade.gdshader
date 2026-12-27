shader_type canvas_item;

uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float elapsed : hint_range(0.0, 1000.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.06) = 0.038;
uniform float vignette_strength : hint_range(0.0, 0.30) = 0.11;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec3 base = texture(screen_texture, SCREEN_UV).rgb;
	float lum = dot(base, vec3(0.299, 0.587, 0.114));

	float grain_time = floor(elapsed * 18.0);
	float noise = hash21(UV * vec2(720.0, 405.0) + vec2(grain_time, grain_time * 0.37)) - 0.5;
	base += noise * grain_strength;

	vec2 centered = UV - vec2(0.5);
	centered.x *= 1.08;
	float vignette = smoothstep(0.30, 0.82, length(centered));
	base *= 1.0 - vignette * vignette_strength;

	vec3 warm_shadow = vec3(0.38, 0.17, 0.20);
	vec3 cold_shadow = vec3(0.08, 0.14, 0.24);
	vec3 shadow_lift = mix(warm_shadow, cold_shadow, timeline);
	float shadow = 1.0 - smoothstep(0.18, 0.58, lum);
	base = mix(base, base * (0.94 + shadow_lift * 0.06), shadow * 0.12);

	base = clamp(base, vec3(0.0), vec3(1.0));
	COLOR = vec4(base, 1.0);
}
