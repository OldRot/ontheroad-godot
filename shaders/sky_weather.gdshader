shader_type sky;

// Hand-tuned gradient sky: blue zenith, hazy horizon, a warm band at dawn and
// dusk, a real sun disk with halo, and stars at night. The weather system
// drives every colour, so one shader covers all weather and all hours.

uniform vec4 top_color : source_color = vec4(0.16, 0.42, 0.78, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.62, 0.79, 0.93, 1.0);
uniform vec4 ground_color : source_color = vec4(0.14, 0.16, 0.13, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float sun_size : hint_range(0.0002, 0.05) = 0.006;
uniform float sun_glow : hint_range(0.0, 3.0) = 1.0;
uniform float haze : hint_range(0.0, 1.0) = 0.25;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float energy : hint_range(0.0, 2.0) = 1.0;
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.25;
uniform vec4 cloud_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float cloud_shade : hint_range(0.0, 1.0) = 0.18;

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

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

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.55;
	for (int i = 0; i < 4; i++) {
		value += noise2(p) * amplitude;
		p *= 2.11;
		amplitude *= 0.5;
	}
	return value;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float height = direction.y;

	vec3 color = mix(horizon_color.rgb, top_color.rgb, pow(clamp(height, 0.0, 1.0), 0.55));
	float below = clamp(-height * 3.2, 0.0, 1.0);
	color = mix(color, ground_color.rgb, below);

	// Thin bright haze that hugs the horizon line.
	float band = exp(-abs(height) * 7.0) * haze;
	color = mix(color, mix(horizon_color.rgb, vec3(1.0), 0.22), band * 0.6);

	if (LIGHT0_ENABLED) {
		vec3 sun_direction = normalize(LIGHT0_DIRECTION);
		float sun_dot = clamp(dot(direction, sun_direction), 0.0, 1.0);
		float disk = smoothstep(1.0 - sun_size, 1.0, sun_dot);
		float halo = pow(sun_dot, 8.0) * 0.30 + pow(sun_dot, 96.0) * 0.85;
		color += sun_color.rgb * LIGHT0_COLOR.rgb * LIGHT0_ENERGY * (disk * 9.0 + halo * sun_glow);
	}

	// Procedural cloud layer. Drawn into the sky itself, so it never turns into
	// a flat billboard slab when the camera passes near it.
	if (cloud_amount > 0.01 && height > 0.015) {
		vec2 cloud_uv = direction.xz / max(height, 0.06) * 0.30;
		cloud_uv += vec2(TIME * 0.0035, TIME * 0.0018);
		float base = fbm(cloud_uv * 1.35);
		float detail = fbm(cloud_uv * 3.20 + 7.7);
		float density = base * 0.72 + detail * 0.28;
		float coverage = smoothstep(0.72 - cloud_amount * 0.42, 0.98, density);
		float fade = smoothstep(0.015, 0.22, height);
		vec3 shaded_cloud = cloud_color.rgb * (1.0 - cloud_shade * (1.0 - detail));
		color = mix(color, shaded_cloud, coverage * cloud_amount * fade);
	}

	if (stars > 0.01 && height > 0.02) {
		vec3 cell = floor(direction * 220.0);
		float star = step(0.9975, hash31(cell));
		float twinkle = 0.65 + 0.35 * sin(TIME * 2.4 + hash31(cell + 3.1) * 20.0);
		color += vec3(0.85, 0.90, 1.0) * star * twinkle * stars * clamp(height * 3.0, 0.0, 1.0);
	}

	COLOR = color * energy;
}
