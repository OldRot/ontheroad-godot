class_name Speedometer
extends Control

const MAX_SPEED_KMH := 240.0
const MAX_RPM_VALUE := 4200.0
const START_ANGLE := PI * 0.75
const SWEEP_ANGLE := PI * 1.5

var speed_kmh := 0.0
var rpm := 0.0
var gear_text := "N"
var alert := false

func _ready() -> void:
	custom_minimum_size = Vector2(260.0, 180.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_values(new_speed_kmh: float, new_rpm: float, new_gear_text: String, new_alert: bool) -> void:
	speed_kmh = new_speed_kmh
	rpm = new_rpm
	gear_text = new_gear_text
	alert = new_alert
	queue_redraw()

func _angle_for_fraction(fraction: float) -> float:
	return START_ANGLE + clampf(fraction, 0.0, 1.0) * SWEEP_ANGLE

func _point_at(center: Vector2, radius: float, angle: float) -> Vector2:
	return center + Vector2(cos(angle), sin(angle)) * radius

func _segment_color(rpm_value: float) -> Color:
	if rpm_value >= 3800.0:
		return UiTheme.COLOR_DANGER
	if rpm_value >= 3150.0:
		return UiTheme.COLOR_WARN
	if rpm_value >= 1500.0:
		return UiTheme.COLOR_ACCENT
	return UiTheme.COLOR_GOOD

func _draw_centered(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	draw_string(font, pos + Vector2(-width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)

func _draw() -> void:
	var font := get_theme_default_font()
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	var speed_radius := minf(size.x, size.y) * 0.48

	# Dış halka: zemin yayı + dolu hız yayı
	draw_arc(center, speed_radius, START_ANGLE, START_ANGLE + SWEEP_ANGLE, 64, Color(0.10, 0.14, 0.17, 0.85), 13.0, true)
	var speed_fraction := clampf(speed_kmh / MAX_SPEED_KMH, 0.0, 1.0)
	if speed_fraction > 0.001:
		draw_arc(center, speed_radius, START_ANGLE, _angle_for_fraction(speed_fraction), 64, UiTheme.COLOR_ACCENT, 13.0, true)

	# Hız kadran sayıları
	for value in [0, 60, 120, 180]:
		var angle := _angle_for_fraction(float(value) / MAX_SPEED_KMH)
		var tick_pos := _point_at(center, speed_radius - 16.0, angle)
		_draw_centered(font, str(value), tick_pos + Vector2(0.0, 4.0), 11, UiTheme.COLOR_MUTED)

	# İç RPM yayı: segment segment, renge göre
	var rpm_radius := speed_radius - 30.0
	draw_arc(center, rpm_radius, START_ANGLE, START_ANGLE + SWEEP_ANGLE, 64, Color(0.10, 0.14, 0.17, 0.85), 7.0, true)
	var rpm_fraction := clampf(rpm / MAX_RPM_VALUE, 0.0, 1.0)
	var segments := 48
	for index in range(segments):
		var seg_start := float(index) / float(segments)
		if seg_start >= rpm_fraction:
			break
		var seg_end := minf(float(index + 1) / float(segments), rpm_fraction)
		var seg_rpm := seg_end * MAX_RPM_VALUE
		draw_arc(center, rpm_radius, _angle_for_fraction(seg_start), _angle_for_fraction(seg_end), 3, _segment_color(seg_rpm), 7.0, true)

	# İbre
	var needle_angle := _angle_for_fraction(speed_fraction)
	var needle_tip := _point_at(center, speed_radius - 26.0, needle_angle)
	var needle_side := Vector2(cos(needle_angle + PI * 0.5), sin(needle_angle + PI * 0.5))
	var needle := PackedVector2Array([
		center + needle_side * 4.0,
		needle_tip,
		center - needle_side * 4.0,
	])
	draw_colored_polygon(needle, Color(0.96, 0.98, 1.0))
	draw_circle(center, 6.0, Color(0.85, 0.90, 0.95))
	draw_circle(center, 3.0, Color(0.08, 0.11, 0.13))

	# Dijital hız + birim + vites (ibre kısaltıldı, metinler göbeğin altında)
	_draw_centered(font, str(roundi(speed_kmh)), center + Vector2(-16.0, 62.0), 38, UiTheme.COLOR_TEXT)
	_draw_centered(font, "km/h", center + Vector2(-16.0, 78.0), 11, UiTheme.COLOR_MUTED)
	var gear_color := UiTheme.COLOR_DANGER if alert else UiTheme.COLOR_ACCENT
	_draw_centered(font, gear_text, center + Vector2(46.0, 64.0), 26, gear_color)
