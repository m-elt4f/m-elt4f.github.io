shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.84, 0.93, 0.98, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.51, 0.68, 0.79, 1.0);
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float detail_scale : hint_range(4.0, 160.0) = 56.0;

varying vec3 world_position;
varying vec3 world_normal;

float hash21(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, blend.x), mix(c, d, blend.x), blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float broad = value_noise(world_position.xz * 2.4);
	float grain = value_noise(world_position.xz * detail_scale);
	float slope = clamp(world_normal.y, 0.0, 1.0);
	float variation = (broad - 0.5) * 0.12 + (grain - 0.5) * 0.045;
	vec3 snow = mix(shadow_color.rgb, base_color.rgb, clamp(slope * 0.82 + 0.18 + variation, 0.0, 1.0));
	vec3 packed = mix(snow, shadow_color.rgb * 0.92, wear * 0.48);
	float crystal = step(0.994, hash21(floor(world_position.xz * detail_scale * 0.68)));
	ALBEDO = packed + vec3(crystal * (1.0 - wear) * 0.08);
	ROUGHNESS = mix(0.93, 0.78, wear * 0.55);
	SPECULAR = 0.22 + crystal * 0.18;
}
