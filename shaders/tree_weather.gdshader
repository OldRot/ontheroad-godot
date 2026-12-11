shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

uniform vec4 base_color : source_color = vec4(0.16, 0.34, 0.19, 1.0);
uniform float wind_strength : hint_range(0.0, 3.0) = 0.35;
uniform vec3 wind_direction = vec3(0.75, 0.0, 0.25);

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
	float sway = sin(TIME * 1.65 + VERTEX.y * 0.7) * 0.5 + sin(TIME * 2.7 + VERTEX.x * 1.4) * 0.18;
	float height_mask = smoothstep(0.2, 2.6, VERTEX.y);
	VERTEX += wind_direction * sway * wind_strength * height_mask * 0.045;
}

void fragment() {
	float variation = fract(sin(dot(local_position.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 color = base_color.rgb * (0.82 + variation * 0.28);
	ALBEDO = color;
	ROUGHNESS = 0.95;
}
