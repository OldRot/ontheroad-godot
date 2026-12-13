shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.08, 0.09, 0.10, 1.0);
uniform vec4 dirt_color : source_color = vec4(0.19, 0.115, 0.055, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.7;
uniform float roughness : hint_range(0.05, 1.0) = 0.5;
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.34;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float rain_strength : hint_range(0.0, 1.0) = 0.0;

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
	float n100 = hash31(i + vec3(1, 0, 0));
	float n010 = hash31(i + vec3(0, 1, 0));
	float n110 = hash31(i + vec3(1, 1, 0));
	float n001 = hash31(i + vec3(0, 0, 1));
	float n101 = hash31(i + vec3(1, 0, 1));
	float n011 = hash31(i + vec3(0, 1, 1));
	float n111 = hash31(i + vec3(1, 1, 1));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y), mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

void vertex() {
	local_position = VERTEX;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float coarse = noise3(local_position * vec3(1.8, 3.4, 1.8));
	float grime = noise3(local_position * 9.0 + vec3(4.2, 8.1, 2.7));
	float height_mask = smoothstep(1.35, 0.28, local_position.y);
	float upward_mask = smoothstep(0.1, 0.75, world_normal.y);
	float edge_mask = 1.0 - smoothstep(0.15, 0.65, abs(world_normal.z));
	float mask = height_mask * (0.55 + coarse * 0.45) * dirt_amount;
	mask = clamp(mask * (0.42 + upward_mask * 0.38) + edge_mask * coarse * 0.04, 0.0, 0.58);
	vec3 scratched = base_color.rgb * (1.12 + grime * 0.22);
	vec3 wet_color = scratched * mix(1.0, 0.58, wetness);
	float droplet_noise = noise3(local_position * 26.0 + vec3(2.7, 8.9, 4.1));
	float droplets = smoothstep(0.67, 0.84, droplet_noise) * rain_strength * upward_mask;
	wet_color = mix(wet_color, wet_color * 0.72, droplets);
	ALBEDO = mix(wet_color, dirt_color.rgb, mask * 0.82);
	METALLIC = metallic * (1.0 - mask * 0.55) * (1.0 - wetness * 0.28);
	ROUGHNESS = clamp(roughness + mask * 0.28 + (grime - 0.5) * 0.08 - wetness * 0.22 - droplets * 0.08, 0.10, 1.0);
	SPECULAR = mix(0.42, 0.68, wetness * (0.45 + upward_mask * 0.55));
	float fresnel = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 3.0);
	ALBEDO = mix(ALBEDO, vec3(0.55, 0.62, 0.72), fresnel * 0.16 * (1.0 - mask));
	float sparkle = step(0.997, hash31(floor(local_position * 220.0))) * fresnel;
	ALBEDO += sparkle * 0.30;
}
