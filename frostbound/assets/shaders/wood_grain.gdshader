shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.55, 0.34, 0.20, 1.0);
uniform vec4 dark_color : source_color = vec4(0.22, 0.13, 0.08, 1.0);
uniform float grain_frequency : hint_range(8.0, 240.0) = 78.0;
uniform float grain_amount : hint_range(0.0, 0.35) = 0.10;

float hash21(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
	return fract(point.x * point.y);
}

void fragment() {
	float warp = sin(UV.x * 18.0) * 0.08 + sin(UV.x * 7.0) * 0.11;
	float grain = sin((UV.y * grain_frequency + warp + hash21(floor(UV * 22.0)) * 1.4) * 6.28318);
	float pores = hash21(floor(UV * vec2(16.0, 94.0)));
	float bands = smoothstep(-0.72, 0.64, grain) * (0.82 + pores * 0.18);
	float knots = 1.0 - smoothstep(0.04, 0.09, abs(length((UV - vec2(fract(UV.x * 3.3), 0.46)) * vec2(3.0, 1.0)) - 0.12));
	vec3 timber = mix(dark_color.rgb, base_color.rgb, clamp(0.82 + bands * grain_amount - knots * 0.16, 0.0, 1.0));
	ALBEDO = timber;
	ROUGHNESS = 0.78 + pores * 0.14;
	SPECULAR = 0.18;
}
