shader_type canvas_item;
render_mode unshaded;

// Full-screen grade applied under the HUD: gentle film contrast, cool shadows,
// warm highlights, a soft vignette and a touch of grain. It runs on the
// compatibility renderer because it only reads the screen texture.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float saturation : hint_range(0.0, 2.0) = 1.10;
uniform float contrast : hint_range(0.5, 2.0) = 1.06;
uniform float brightness : hint_range(0.5, 2.0) = 1.02;
uniform float shadow_tint : hint_range(0.0, 0.2) = 0.020;
uniform float highlight_tint : hint_range(0.0, 0.2) = 0.016;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.22;
uniform float grain_amount : hint_range(0.0, 0.1) = 0.008;

// Sun shafts: bright pixels are smeared toward the sun to fake light scattering
// through the trees. The script feeds the sun's screen position every frame.
uniform vec2 sun_screen = vec2(0.5, 0.5);
uniform float sun_visibility : hint_range(0.0, 1.0) = 0.0;
uniform float ray_strength : hint_range(0.0, 1.5) = 0.55;
uniform vec4 ray_color : source_color = vec4(1.0, 0.87, 0.68, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));

	// Saturation and contrast around mid grey.
	color = mix(vec3(luma), color, saturation);
	color = (color - 0.5) * contrast + 0.5;
	color *= brightness;

	// Split tone: cool shaded areas, warm lit areas.
	color += vec3(-shadow_tint, 0.0, shadow_tint) * (1.0 - smoothstep(0.0, 0.55, luma));
	color += vec3(highlight_tint, highlight_tint * 0.45, -highlight_tint) * smoothstep(0.55, 1.0, luma);

	// Sun shafts.
	if (sun_visibility > 0.001) {
		vec2 delta = (sun_screen - SCREEN_UV) * 0.85;
		vec3 rays = vec3(0.0);
		vec2 coord = SCREEN_UV;
		for (int i = 0; i < 12; i++) {
			coord += delta * 0.06;
			vec3 tap = texture(screen_texture, clamp(coord, vec2(0.001), vec2(0.999))).rgb;
			float tap_luma = dot(tap, vec3(0.2126, 0.7152, 0.0722));
			rays += tap * smoothstep(0.66, 0.98, tap_luma);
		}
		rays /= 12.0;
		color += rays * ray_color.rgb * ray_strength * sun_visibility;
	}

	// Vignette.
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vignette = 1.0 - dot(centered, centered) * vignette_strength * 1.7;
	color *= clamp(vignette, 0.0, 1.0);

	// Very light grain keeps flat sky gradients from banding.
	float grain = hash21(SCREEN_UV * vec2(1920.0, 1080.0) + fract(TIME) * 57.0) - 0.5;
	color += grain * grain_amount;

	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
