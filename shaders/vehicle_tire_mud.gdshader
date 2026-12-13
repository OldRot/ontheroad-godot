shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.03, 0.034, 0.036, 1.0);
uniform vec4 mud_color : source_color = vec4(0.22, 0.12, 0.048, 1.0);
uniform float roughness : hint_range(0.05, 1.0) = 0.92;
uniform float mud_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_position;
varying vec3 world_normal;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y), mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

void vertex() {
	local_position = VERTEX;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float coarse = noise3(local_position * 8.0);
	float fine = noise3(local_position * 28.0 + vec3(4.1, 7.3, 2.6));
	float tread_mask = smoothstep(0.38, 0.66, coarse) * smoothstep(0.26, 0.62, fine);
	float shoulder_mask = smoothstep(0.48, 0.78, noise3(local_position * 13.0 + vec3(8.0, 1.0, 4.0)));
	float radius = length(local_position.yz);
	float outer_mask = smoothstep(0.42, 0.61, radius);
	float lower_shoulders = smoothstep(0.58, 0.94, abs(local_position.x));
	float mask = clamp((tread_mask * 0.88 + shoulder_mask * 0.62 + lower_shoulders * 0.22) * outer_mask * mud_amount, 0.0, 0.96);
	vec3 rubber = base_color.rgb * (0.82 + fine * 0.26);
	rubber *= mix(1.0, 0.62, wetness);
	ALBEDO = mix(rubber, mud_color.rgb * (0.95 + coarse * 0.48), mask);
	ROUGHNESS = clamp(mix(roughness * mix(1.0, 0.72, wetness), 0.98, mask), 0.12, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.32, 0.48, wetness) * (1.0 - mask * 0.75);
}
