shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D coat_tex : source_color, filter_linear_mipmap;
uniform vec4 rim_color : source_color = vec4(0.54, 0.76, 1.0, 1.0);
uniform float rim_power : hint_range(1.2, 5.0) = 2.5;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.78;
uniform float coat_roughness : hint_range(0.3, 1.0) = 0.76;

void fragment() {
	vec3 base_col = texture(coat_tex, UV).rgb;
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	ALBEDO = base_col * 1.18;
	ROUGHNESS = coat_roughness;
	METALLIC = 0.04;
	EMISSION = rim_color.rgb * (0.08 + fresnel * rim_strength);
}
