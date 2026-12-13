class_name MenuBackground
extends Control

# Hand-drawn animated menu backdrop: sunset gradient sky, low sun with glow,
# drifting clouds, three parallax mountain ridges scrolling at different
# speeds, a foreground ridge with an SUV silhouette (headlight cone on),
# floating dust and two flapping birds. Pure _draw, no game-scene assets.

var _time := 0.0

func _ready() -> void:
	name = "MenuBackground"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.02, 0.02, 0.05, 0.48))
	gradient.set_color(1, Color(0.02, 0.02, 0.05, 0.0))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 512
	gradient_texture.height = 4
	gradient_texture.fill = GradientTexture2D.FILL_LINEAR
	gradient_texture.fill_from = Vector2(0.0, 0.5)
	gradient_texture.fill_to = Vector2(1.0, 0.5)
	var scrim := TextureRect.new()
	scrim.texture = gradient_texture
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _ridge_y(x: float, base: float, amplitude: float, scroll: float, seed: float) -> float:
	var t := _time * scroll + seed
	return base - (sin(x * 0.004 + t) * amplitude + sin(x * 0.011 + t * 1.7) * amplitude * 0.45 + sin(x * 0.023 - t * 0.6) * amplitude * 0.22)

func _draw_ridge(base: float, amplitude: float, scroll: float, seed: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	points.append(Vector2(0.0, get_viewport_rect().size.y))
	var step := 28.0
	var x := 0.0
	while x <= width:
		points.append(Vector2(x, _ridge_y(x, base, amplitude, scroll, seed)))
		x += step
	points.append(Vector2(width, get_viewport_rect().size.y))
	draw_colored_polygon(points, color)

func _draw_cloud(center: Vector2, scale_factor: float, alpha: float) -> void:
	var color := Color(0.98, 0.74, 0.58, alpha)
	draw_circle(center + Vector2(-26.0, 4.0) * scale_factor, 20.0 * scale_factor, color)
	draw_circle(center + Vector2(-8.0, -4.0) * scale_factor, 27.0 * scale_factor, color)
	draw_circle(center + Vector2(14.0, 2.0) * scale_factor, 23.0 * scale_factor, color)
	draw_circle(center + Vector2(30.0, 7.0) * scale_factor, 16.0 * scale_factor, color)

func _draw_suv_silhouette(origin: Vector2, scale_factor: float) -> void:
	var body := Color(0.045, 0.05, 0.075)
	var glass := Color(0.30, 0.24, 0.32, 0.95)
	var points := PackedVector2Array()
	for p in [Vector2(16, -30), Vector2(12, -62), Vector2(34, -68), Vector2(78, -102), Vector2(188, -100), Vector2(205, -68), Vector2(290, -64), Vector2(298, -56), Vector2(294, -32)]:
		points.append(origin + p * scale_factor)
	draw_colored_polygon(points, body)
	var glass_points := PackedVector2Array()
	for p in [Vector2(192, -72), Vector2(203, -95), Vector2(94, -96), Vector2(62, -74)]:
		glass_points.append(origin + p * scale_factor)
	draw_colored_polygon(glass_points, glass)
	for wheel_x in [52.0, 238.0]:
		var center := origin + Vector2(wheel_x, -26.0) * scale_factor
		draw_circle(center, 25.0 * scale_factor, body)
		draw_circle(center, 12.0 * scale_factor, Color(0.32, 0.33, 0.38))
		draw_circle(center, 4.0 * scale_factor, Color(0.10, 0.10, 0.12))
	# Roof beacon pulse + headlight cone reaching forward
	var beacon_pos := origin + Vector2(96.0, -106.0) * scale_factor
	var beacon_alpha := 0.55 + sin(_time * 3.2) * 0.4
	draw_circle(beacon_pos, 5.0 * scale_factor, Color(1.0, 0.62, 0.15, beacon_alpha))
	var lamp_pos := origin + Vector2(292.0, -56.0) * scale_factor
	for i in range(3):
		var reach := (150.0 - float(i) * 35.0) * scale_factor
		var spread := (26.0 + float(i) * 16.0) * scale_factor
		var cone := PackedVector2Array([
			lamp_pos,
			lamp_pos + Vector2(reach, spread),
			lamp_pos + Vector2(reach, -spread * 0.4),
		])
		draw_colored_polygon(cone, Color(1.0, 0.85, 0.55, 0.10 - float(i) * 0.03))
	draw_circle(lamp_pos, 4.0 * scale_factor, Color(1.0, 0.9, 0.65))

func _draw() -> void:
	var view_size := get_viewport_rect().size
	var width := view_size.x
	var height := view_size.y
	# Sunset gradient sky in horizontal bands
	var top_color := Color(0.10, 0.18, 0.38)
	var mid_color := Color(0.45, 0.34, 0.52)
	var horizon_color := Color(0.98, 0.62, 0.35)
	var horizon_y := height * 0.72
	var bands := 90
	for i in range(bands):
		var t0 := float(i) / float(bands)
		var t1 := float(i + 1) / float(bands)
		var color: Color
		if t0 < 0.55:
			color = top_color.lerp(mid_color, t0 / 0.55)
		else:
			color = mid_color.lerp(horizon_color, (t0 - 0.55) / 0.45)
		draw_rect(Rect2(0.0, t0 * horizon_y, width, (t1 - t0) * horizon_y + 1.0), color)
	draw_rect(Rect2(0.0, horizon_y, width, height - horizon_y), Color(0.16, 0.12, 0.16))

	# Low sun with soft glow rings
	var sun_pos := Vector2(width * 0.72, height * 0.66)
	for ring in range(4):
		var ring_radius := 120.0 - float(ring) * 24.0
		draw_circle(sun_pos, ring_radius, Color(1.0, 0.62, 0.30, 0.05 + float(ring) * 0.015))
	draw_circle(sun_pos, 34.0, Color(1.0, 0.80, 0.52, 0.95))

	# Drifting clouds
	for i in range(5):
		var speed := 6.0 + float(i) * 2.5
		var cx := fmod(float(i) * 340.0 + _time * speed, width + 360.0) - 180.0
		var cy := height * (0.14 + float(i % 3) * 0.09)
		_draw_cloud(Vector2(cx, cy), 0.8 + float(i % 2) * 0.5, 0.5)

	# Birds: two arcs flapping
	for i in range(3):
		var bx := fmod(float(i) * 260.0 + _time * (14.0 + float(i) * 3.0), width + 120.0) - 60.0
		var by := height * (0.20 + float(i) * 0.05) + sin(_time * 0.9 + float(i)) * 6.0
		var flap := sin(_time * 6.0 + float(i) * 2.0) * 5.0
		var bird_color := Color(0.08, 0.07, 0.12, 0.8)
		draw_line(Vector2(bx - 9.0, by - flap), Vector2(bx, by), bird_color, 2.0)
		draw_line(Vector2(bx, by), Vector2(bx + 9.0, by - flap), bird_color, 2.0)

	# Parallax mountain ridges, far to near
	_draw_ridge(height * 0.66, 26.0, 0.05, 1.7, Color(0.38, 0.28, 0.45, 0.85), width)
	_draw_ridge(height * 0.72, 34.0, 0.11, 4.2, Color(0.24, 0.18, 0.32, 0.95), width)
	_draw_ridge(height * 0.80, 30.0, 0.20, 8.9, Color(0.13, 0.11, 0.19), width)

	# Foreground ridge with the SUV silhouette parked on it
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, height), Vector2(0.0, height * 0.90),
		Vector2(width * 0.35, height * 0.855), Vector2(width * 0.62, height * 0.875),
		Vector2(width * 0.85, height * 0.905), Vector2(width, height * 0.93),
		Vector2(width, height),
	]), Color(0.07, 0.06, 0.11))
	_draw_suv_silhouette(Vector2(width * 0.56, height * 0.885), 1.25)

	# Floating dust motes catching the light
	for i in range(36):
		var fx := fmod(float(i) * 97.0 + _time * (8.0 + float(i % 5) * 2.0), width)
		var fy := height * 0.45 + fmod(float(i) * 61.0 + sin(_time * 0.7 + float(i)) * 14.0, height * 0.45)
		draw_circle(Vector2(fx, fy), 1.6, Color(1.0, 0.85, 0.6, 0.35 + 0.25 * sin(_time * 2.0 + float(i))))

	# (Left-side readability scrim is a gradient TextureRect child, see _ready.)
