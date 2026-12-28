shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Nebbia bassa rasoterra 2056: veli orizzontali sottili (y = 0.14..0.32) con rumore
// procedurale lento (TIME * 0.025), sfumatura radiale a 0.0 ai bordi e tinta blu-petrolio tenue.
// 100% compatibile Desktop Forward+ e Android GLES3 (RGB <= 1.0).

uniform vec4 mist_color : source_color = vec4(0.18, 0.34, 0.48, 1.0);
uniform float peak_alpha : hint_range(0.0, 0.16) = 0.10;
uniform vec2 flow_dir = vec2(0.85, 0.35);
uniform float phase_offset = 0.0;

float hash21(vec2 p) {
	vec2 q = mod(p, 128.0);
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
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

void fragment() {
	vec2 centered = UV * 2.0 - vec2(1.0);
	float radial_d = length(centered);
	float radial_fade = smoothstep(0.98, 0.24, radial_d);
	if (radial_fade < 0.004) {
		discard;
	}

	float t = mod(TIME * 0.025, 120.0);
	vec2 dir = normalize(flow_dir + vec2(0.0001));
	vec2 uv1 = UV * vec2(2.8, 2.2) + dir * t + vec2(phase_offset * 3.1, phase_offset * 1.7);
	vec2 uv2 = UV * vec2(5.2, 4.4) - dir.yx * (t * 0.72) + vec2(phase_offset * 5.7, phase_offset * 2.9);

	float n = vnoise(uv1) * 0.65 + vnoise(uv2) * 0.35;
	float wisp = smoothstep(0.24, 0.86, n);

	ALBEDO = clamp(mist_color.rgb * (0.86 + wisp * 0.24), vec3(0.0), vec3(0.75));
	ALPHA = clamp(radial_fade * wisp * peak_alpha, 0.0, 0.14);
}
