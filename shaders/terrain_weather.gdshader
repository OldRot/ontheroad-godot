shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.25, 0.28, 0.18, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.34, 0.37, 0.22, 1.0);
uniform float surface_type : hint_range(0.0, 3.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float rain_strength : hint_range(0.0, 1.0) = 0.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float fog_amount : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.05, 1.0) = 0.92;

varying vec3 world_position;
varying vec3 world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 3; i++) {
		value += noise2(p) * amplitude;
		p *= 2.07;
		amplitude *= 0.5;
	}
	return value;
}

float rain_ring(vec2 p, float time) {
	vec2 cell = floor(p * 2.4);
	vec2 local = fract(p * 2.4) - 0.5;
	float seed = hash21(cell);
	float phase = fract(time * 1.15 + seed);
	float radius = phase * 0.34;
	float ring = 1.0 - smoothstep(0.008, 0.032, abs(length(local) - radius));
	return ring * (1.0 - phase) * step(0.64, seed);
}

float fog_mist(vec2 p) {
	vec2 drift = vec2(TIME * 0.025, TIME * 0.012);
	float broad = fbm(p * 0.12 + drift);
	float detail = fbm(p * 0.38 - drift * 1.7);
	return clamp(broad * 0.72 + detail * 0.28, 0.0, 1.0);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = world_position.xz;
	float broad = fbm(uv * 0.32);
	float detail = fbm(uv * 2.4 + broad * 3.0);
	float grit = hash21(floor(uv * 8.0));
	float variation = mix(broad, detail, 0.38);
	vec3 dry = mix(base_color.rgb, secondary_color.rgb, variation * 0.72);
	dry *= 0.88 + grit * 0.18;
	if (surface_type > 0.5 && surface_type < 1.5) {
		float gravel = smoothstep(0.72, 0.9, noise2(uv * 5.5));
		dry = mix(dry, vec3(0.34, 0.33, 0.29), gravel * 0.35);
	}
	float upward = clamp(world_normal.y, 0.0, 1.0);
	float puddle_noise = fbm(uv * 0.55 + 8.3);
	float puddle = smoothstep(0.62, 0.82, puddle_noise) * wetness * upward;
	vec3 wet = dry * mix(0.78, 0.56, wetness);
	wet = mix(wet, vec3(0.055, 0.07, 0.075), puddle * 0.42);
	float rings = rain_ring(uv, TIME) * rain_strength * upward;
	vec3 color = mix(wet, vec3(0.60, 0.67, 0.71), rings * 0.10);
	color = mix(color, vec3(0.82, 0.86, 0.88), snow_amount * upward * (0.55 + detail * 0.3));
	float mist = fog_mist(uv);
	color = mix(color, vec3(0.70, 0.74, 0.75), fog_amount * mist * 0.38);
	ALBEDO = color;
	ROUGHNESS = clamp(mix(roughness_value, 0.34, wetness * upward) - puddle * 0.07, 0.20, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.22, 0.48, wetness * upward);
}
