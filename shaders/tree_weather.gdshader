shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Foliage material for every tree and bush. The procedural species bake their
// bark and leaf colours into vertex colours; the imported GLB trees use
// base_color instead. The shader adds gusts, leaf translucency and depth shade.

uniform vec4 base_color : source_color = vec4(0.16, 0.34, 0.19, 1.0);
uniform vec4 tip_color : source_color = vec4(0.30, 0.48, 0.20, 1.0);
uniform float wind_strength : hint_range(0.0, 3.0) = 0.35;
uniform vec3 wind_direction = vec3(0.75, 0.0, 0.25);
uniform float leaf_translucency : hint_range(0.0, 1.0) = 0.35;
uniform bool use_vertex_color = false;

varying vec3 local_position;
varying float sway_amount;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	local_position = VERTEX;
	float phase = hash21(VERTEX.xz * 0.31) * 6.2831;
	float gust = 0.72 + 0.28 * sin(TIME * 0.47 + phase * 0.4);
	float sway = sin(TIME * 1.65 + VERTEX.y * 0.7 + phase) * 0.5
		+ sin(TIME * 2.7 + VERTEX.x * 1.4 + phase) * 0.18
		+ sin(TIME * 4.1 + VERTEX.z * 2.1) * 0.06;
	float height_mask = smoothstep(0.2, 2.6, VERTEX.y);
	sway_amount = height_mask;
	VERTEX += wind_direction * sway * wind_strength * height_mask * 0.045 * gust;
}

void fragment() {
	float variation = hash21(floor(local_position.xz * 3.0));
	float canopy = clamp(local_position.y / 5.5, 0.0, 1.0);
	float mottle = sin(local_position.x * 4.3 + local_position.y * 3.1) * 0.5 + 0.5;

	vec3 color;
	if (use_vertex_color) {
		color = COLOR.rgb;
	} else {
		color = mix(base_color.rgb, tip_color.rgb, canopy * 0.55 + variation * 0.30);
	}
	color *= 0.86 + variation * 0.20 + mottle * 0.10;
	// Low bark and shadowed branches stay darker.
	color *= mix(0.82, 1.0, smoothstep(0.0, 1.6, local_position.y));

	ALBEDO = color;
	ROUGHNESS = mix(0.94, 0.76, canopy);
	SPECULAR = 0.18;
	BACKLIGHT = color * leaf_translucency * (0.35 + canopy * 0.65) * (0.8 + sway_amount * 0.4);
	AO = clamp(0.62 + canopy * 0.38, 0.0, 1.0);
}
