shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

uniform vec4 base_tint : source_color = vec4(0.72, 0.64, 0.51, 1.0);
uniform vec4 past_shadow : source_color = vec4(0.32, 0.16, 0.18, 1.0);
uniform vec4 future_shadow : source_color = vec4(0.055, 0.10, 0.16, 1.0);
uniform vec4 past_rim : source_color = vec4(1.0, 0.68, 0.34, 1.0);
uniform vec4 future_rim : source_color = vec4(0.54, 0.74, 1.0, 1.0);
uniform vec4 edge_tint : source_color = vec4(0.20, 0.105, 0.075, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float timeline : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.88;
uniform float paint_strength : hint_range(0.0, 0.24) = 0.105;
uniform float rim_strength : hint_range(0.0, 0.20) = 0.065;

varying vec3 world_position;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 sampled = texture(albedo_texture, UV);
	vec3 base = base_tint.rgb * mix(vec3(1.0), sampled.rgb, step(0.001, sampled.a));

	vec2 noise_uv = world_position.xz * 0.28 + world_position.y * 0.12;
	float broad = hash21(floor(noise_uv * 4.0));
	float fine = hash21(floor(noise_uv * 18.0));
	float paint = (broad * 0.65 + fine * 0.35 - 0.5) * paint_strength;
	base *= 1.0 + paint;

	vec3 shadow_tint = mix(past_shadow.rgb, future_shadow.rgb, timeline);
	float tonal = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(shadow_tint * (0.72 + tonal * 0.38), base, 0.58 + tonal * 0.34);

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.2);
	vec3 rim = mix(past_rim.rgb, future_rim.rgb, timeline);
	base = mix(base, rim, fresnel * rim_strength);

	float edge = pow(1.0 - ndotv, 5.0);
	base = mix(base, edge_tint.rgb, edge * 0.11);

	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(roughness_value, 0.65, 0.98);
	METALLIC = 0.0;
	SPECULAR = 0.04;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), -1.0, 1.0);
	float half_lambert = ndl * 0.5 + 0.5;
	float soft_ramp = smoothstep(0.05, 0.72, half_lambert);
	vec3 shadow = mix(past_shadow.rgb, future_shadow.rgb, timeline);
	vec3 lit = mix(shadow, ALBEDO, 0.46 + soft_ramp * 0.54);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR * (0.62 + soft_ramp * 0.38);
	SPECULAR_LIGHT = vec3(0.0);
}
