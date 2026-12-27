shader_type canvas_item;

// Vignettatura cinematografica leggera e morbida per guidare l'occhio dentro il diorama illuminato.

uniform float strength : hint_range(0.0, 0.8) = 0.34;
uniform float softness : hint_range(0.2, 1.2) = 0.62;
uniform vec4 tint : source_color = vec4(0.04, 0.025, 0.03, 1.0);
uniform float grain : hint_range(0.0, 0.05) = 0.012;
uniform vec4 era_tint : source_color = vec4(1.0, 0.82, 0.60, 0.06);
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.12;
	float d = length(uv);
	float vig = smoothstep(0.32, 0.32 + softness, d);
	float noise = fract(sin(dot(UV * vec2(171.0, 113.0), vec2(12.9898,78.233))) * 43758.5453);
	vec3 film = mix(vec3(0.5), vec3(noise), grain);
	vec3 base = texture(screen_texture, SCREEN_UV).rgb;

	float top_band = 1.0 - smoothstep(0.0, 0.18, UV.y);
	float bottom_band = 1.0 - smoothstep(0.0, 0.18, 1.0 - UV.y);
	float edge_blur = max(top_band, bottom_band);
	vec3 blurred = (
		texture(screen_texture, SCREEN_UV + vec2(0.0, 0.0022)).rgb
		+ texture(screen_texture, SCREEN_UV - vec2(0.0, 0.0022)).rgb
		+ texture(screen_texture, SCREEN_UV + vec2(0.0022, 0.0)).rgb
		+ texture(screen_texture, SCREEN_UV - vec2(0.0022, 0.0)).rgb
	) * 0.25;
	base = mix(base, blurred, edge_blur * 0.38);

	vec2 ab_uv = SCREEN_UV - vec2(0.5);
	float ab = smoothstep(0.28, 0.72, length(ab_uv));
	float red = texture(screen_texture, SCREEN_UV + ab_uv * 0.0012).r;
	float blue = texture(screen_texture, SCREEN_UV - ab_uv * 0.0012).b;
	base.r = mix(base.r, red, ab * 0.20);
	base.b = mix(base.b, blue, ab * 0.20);

	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 past_shadow = vec3(0.34, 0.14, 0.24);
	vec3 past_light = vec3(1.0, 0.82, 0.58);
	vec3 future_shadow = vec3(0.08, 0.18, 0.24);
	vec3 future_light = vec3(0.72, 0.82, 0.92);
	vec3 shadow_tone = mix(past_shadow, future_shadow, timeline);
	vec3 light_tone = mix(past_light, future_light, timeline);
	base = mix(base, base * mix(shadow_tone * 1.18, light_tone, lum), 0.10);

	float high = smoothstep(0.52, 1.0, lum);
	vec3 halation = mix(vec3(0.90, 0.22, 0.12), vec3(0.32, 0.62, 0.88), timeline);
	base += halation * high * mix(0.018, 0.012, timeline);
	base += (film - vec3(0.5)) * grain;
	base = mix(base, base * era_tint.rgb, era_tint.a);

	base = mix(base, tint.rgb, vig * strength);
	COLOR = vec4(base, 1.0);
}
