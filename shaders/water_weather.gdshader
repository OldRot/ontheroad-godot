shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Pond / standing water. Animated ripples drive the normal, the fresnel term
// lifts the surface colour toward the sky, and rain adds expanding rings.
// The wetness / rain_strength / snow_amount / fog_amount uniforms match the
// ground materials so the weather system can drive water with the same call.

uniform vec4 deep_color : source_color = vec4(0.045, 0.150, 0.190, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.170, 0.360, 0.380, 1.0);
uniform vec4 sky_color : source_color = vec4(0.560, 0.700, 0.800, 1.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float rain_strength : hint_range(0.0, 1.0) = 0.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float fog_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wave_strength : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_position;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float wave(vec2 p) {
	float swell = sin(p.x * 0.85 + TIME * 0.75) * cos(p.y * 1.15 - TIME * 0.60) * 0.55;
	swell += sin(p.x * 1.90 - TIME * 1.15) * cos(p.y * 1.60 + TIME * 0.95) * 0.28;
	swell += noise2(p * 2.6 + TIME * 0.20) * 0.14;
	return swell;
}

float rain_ring(vec2 p, float time) {
	vec2 cell = floor(p * 1.6);
	vec2 local = fract(p * 1.6) - 0.5;
	float seed = hash21(cell);
	float phase = fract(time * 0.9 + seed);
	float radius = phase * 0.42;
	float ring = 1.0 - smoothstep(0.010, 0.045, abs(length(local) - radius));
	return ring * (1.0 - phase) * step(0.60, seed);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_position.xz;
	float step_size = 0.14;
	float h0 = wave(uv);
	float hx = wave(uv + vec2(step_size, 0.0));
	float hz = wave(uv + vec2(0.0, step_size));
	float rings = rain_ring(uv, TIME) * rain_strength;
	float ring_x = rain_ring(uv + vec2(0.03, 0.0), TIME) * rain_strength;
	float ring_z = rain_ring(uv + vec2(0.0, 0.03), TIME) * rain_strength;
	float slope_x = (h0 - hx) / step_size * wave_strength + (ring_x - rings) * 6.0;
	float slope_z = (h0 - hz) / step_size * wave_strength + (ring_z - rings) * 6.0;
	vec3 water_normal = normalize(vec3(slope_x, 1.0, slope_z));
	NORMAL = normalize((VIEW_MATRIX * vec4(water_normal, 0.0)).xyz);

	float facing = clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 2.4);
	float depth_tint = clamp(0.45 + noise2(uv * 0.35) * 0.4, 0.0, 1.0);

	vec3 color = mix(shallow_color.rgb, deep_color.rgb, depth_tint);
	color = mix(color, sky_color.rgb, clamp(fresnel * 0.85, 0.0, 0.9));
	color = mix(color, vec3(0.86, 0.90, 0.94), snow_amount * 0.78);
	ALBEDO = color;
	ROUGHNESS = clamp(mix(0.10, 0.02, fresnel) + snow_amount * 0.6, 0.02, 1.0);
	METALLIC = mix(0.30, 0.60, fresnel) * (1.0 - snow_amount);
	SPECULAR = mix(0.55, 0.85, fresnel);
	EMISSION = sky_color.rgb * fresnel * 0.04 * (1.0 - snow_amount);
}
