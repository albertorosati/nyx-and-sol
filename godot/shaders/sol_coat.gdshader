shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;

// Manto caldo fulvo/tigrato per Sol (1956) con rim-light Fresnel dorato-crema per staccarne
// sempre la silhouette dal pavimento e dal tappeto senza mai esplodere in bianco (RGB <= 0.90).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform vec4 coat_tint : source_color = vec4(0.86, 0.80, 0.72, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.86, 0.56, 1.0);
uniform float rim_strength : hint_range(0.0, 1.1) = 0.74;
uniform float rim_power : hint_range(1.5, 5.0) = 2.20;

void fragment() {
	vec3 src_col = has_albedo_tex ? texture(albedo_tex, UV).rgb : COLOR.rgb;
	vec3 coat = clamp(src_col * coat_tint.rgb * 1.12, vec3(0.08), vec3(0.92));

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	float top_lift = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);

	ALBEDO = coat;
	ROUGHNESS = 0.80;
	METALLIC = 0.0;
	SPECULAR = 0.14;

	vec3 warm_fill = coat * (0.20 + top_lift * 0.10);
	vec3 rim_em = rim_color.rgb * (fresnel * rim_strength);
	// Sotto 0.82 cosi non innesca il bloom selettivo ma emerge nitido anche negli angoli bui
	EMISSION = clamp(warm_fill + rim_em, vec3(0.0), vec3(0.82));
}
