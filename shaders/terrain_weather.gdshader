shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Procedural ground material for grass, packed road, mud and rock.
// All colour and roughness work happens here; the weather system drives the
// wetness / rain / snow / fog uniforms every frame.

uniform vec4 base_color : source_color = vec4(0.25, 0.28, 0.18, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.34, 0.37, 0.22, 1.0);
uniform float surface_type : hint_range(0.0, 3.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float rain_strength : hint_range(0.0, 1.0) = 0.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float fog_amount : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.05, 1.0) = 0.92;
uniform float bump_strength : hint_range(0.0, 3.0) = 1.0;
uniform float detail_scale : hint_range(0.05, 4.0) = 1.0;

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
	for (int i = 0; i < 4; i++) {
		value += noise2(p) * amplitude;
		p *= 2.07;
		amplitude *= 0.5;
	}
	return value;
}

float ridged(vec2 p) {
	float value = 0.0;
	float amplitude = 0.55;
	for (int i = 0; i < 3; i++) {
		value += (1.0 - abs(noise2(p) * 2.0 - 1.0)) * amplitude;
		p *= 2.13;
		amplitude *= 0.45;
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

// Micro surface height used for the per-pixel bump. Ranges roughly 0..1.
float micro_height(vec2 p) {
	float height = fbm(p * 3.1) * 0.55;
	height += fbm(p * 9.7) * 0.24;
	height += noise2(p * 31.0) * 0.08;
	return height;
}

vec3 micro_normal(vec2 p, float strength) {
	float step_size = 0.09;
	float h0 = micro_height(p);
	float hx = micro_height(p + vec2(step_size, 0.0));
	float hz = micro_height(p + vec2(0.0, step_size));
	return normalize(vec3((h0 - hx) / step_size * strength, 1.0, (h0 - hz) / step_size * strength));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = world_position.xz * detail_scale;
	float broad = fbm(uv * 0.30);
	float detail = fbm(uv * 2.1 + broad * 3.0);
	float grit = hash21(floor(uv * 8.0));
	float fine = noise2(uv * 26.0);
	float upward = clamp(world_normal.y, 0.0, 1.0);
	float slope = 1.0 - upward;

	vec3 dry = mix(base_color.rgb, secondary_color.rgb, broad * 0.75 + detail * 0.25);
	dry *= 0.86 + grit * 0.22;

	// Grass: short blade streaks plus a darker root shade.
	if (surface_type < 0.5) {
		float blades = noise2(vec2(uv.x * 34.0, uv.y * 5.0));
		float lush = smoothstep(0.35, 0.85, detail);
		dry = mix(dry, dry * vec3(0.72, 0.92, 0.66), blades * 0.30);
		dry = mix(dry, dry * vec3(1.14, 1.20, 0.92), lush * 0.24);
		dry += vec3(0.030, 0.036, 0.012) * fine;
	} else if (surface_type < 1.5) {
		// Packed road: aggregate speckle, dusty ruts and faint oil patches.
		float aggregate = smoothstep(0.58, 0.90, noise2(uv * 46.0));
		float patches = smoothstep(0.60, 0.90, fbm(uv * 0.6 + 4.7));
		dry = mix(dry, vec3(0.46, 0.45, 0.42), aggregate * 0.45);
		dry = mix(dry, vec3(0.16, 0.16, 0.16), patches * 0.16);
		dry *= 1.06 + fine * 0.22;
	} else if (surface_type < 2.5) {
		// Mud: wet bowls and dried crusts.
		float crust = smoothstep(0.55, 0.9, fbm(uv * 4.2));
		dry = mix(dry * vec3(0.80, 0.72, 0.62), dry * vec3(1.18, 1.10, 0.92), crust);
	} else {
		// Rock: horizontal strata, cracks and bright mineral facets.
		float strata = sin(world_position.y * 5.5 + fbm(uv * 0.45) * 5.0) * 0.5 + 0.5;
		float cracks = 1.0 - smoothstep(0.0, 0.18, abs(ridged(uv * 1.6) - 0.55));
		dry = mix(dry * 0.78, dry * 1.26, strata * 0.7);
		dry = mix(dry, dry * 0.55, cracks * 0.6);
		dry = mix(dry, vec3(0.52, 0.50, 0.46), smoothstep(0.72, 0.95, fine) * 0.30);
	}

	// Wet film and standing water.
	float puddle_noise = fbm(uv * 0.55 + 8.3);
	float puddle = smoothstep(0.58, 0.80, puddle_noise) * wetness * upward;
	if (surface_type > 0.5 && surface_type < 1.5) {
		puddle *= 0.55;
	}
	vec3 wet = dry * mix(0.76, 0.52, wetness);
	wet = mix(wet, vec3(0.045, 0.060, 0.070), puddle * 0.55);

	// Rain ripple rings on wet ground.
	float rings = rain_ring(uv, TIME) * rain_strength * upward;
	float ring_band = rain_ring(uv * 1.7 + 11.0, TIME * 1.2) * rain_strength * upward;
	wet = mix(wet, vec3(0.60, 0.68, 0.74), ring_band * 0.16);

	// Snow settles on flat ground and fades on steep ground.
	float snow_mask = snow_amount * smoothstep(0.35, 0.95, upward) * (0.55 + detail * 0.45);
	vec3 color = mix(wet, vec3(0.88, 0.92, 0.96), snow_mask);

	// Soft ground mist in fog weather.
	float mist = fog_mist(uv);
	color = mix(color, vec3(0.70, 0.74, 0.75), fog_amount * mist * 0.38);

	ALBEDO = color;

	// Bump: grass and mud get the strongest relief, roads stay smooth.
	float surface_bump = 1.0;
	if (surface_type > 0.5 && surface_type < 1.5) {
		surface_bump = 0.28;
	} else if (surface_type > 2.5) {
		surface_bump = 1.35;
	}
	vec3 macro_normal = normalize(world_normal);
	vec3 bump = micro_normal(uv, 0.055 * bump_strength * surface_bump * (0.55 + slope * 0.65));
	vec3 blended = normalize(macro_normal + vec3(bump.x, 0.0, bump.z) * (0.55 + slope * 0.75));
	NORMAL = normalize((VIEW_MATRIX * vec4(blended, 0.0)).xyz);

	float roughness = mix(roughness_value, 0.30, wetness * upward);
	roughness = mix(roughness, 0.05, puddle * 0.85);
	roughness = mix(roughness, 0.86, snow_mask * 0.7);
	ROUGHNESS = clamp(roughness + (grit - 0.5) * 0.06, 0.045, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.22, 0.55, wetness * upward);
	SPECULAR = mix(SPECULAR, 0.72, puddle);
	AO = clamp(1.0 - (1.0 - detail) * 0.18 - grit * 0.10 - snow_mask * 0.05, 0.55, 1.0);
}
