class_name Minimap
extends Control

const MAP_SIZE := Vector2(210.0, 210.0)
const WORLD_VIEW_METERS := 180.0

var _snapshot: Dictionary = {}
var _bounds := Rect2(Vector2(-230.0, -230.0), Vector2(460.0, 460.0))
var _bg_style: StyleBoxFlat

func _ready() -> void:
	custom_minimum_size = MAP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_style = UiTheme.panel_style()
	_bg_style.bg_color = Color(0.035, 0.06, 0.075, 0.85)

func set_world_snapshot(snapshot: Dictionary) -> void:
	_snapshot = snapshot
	var bounds = snapshot.get("world_bounds", _bounds)
	if bounds is Rect2:
		_bounds = bounds
	queue_redraw()

func _draw() -> void:
	if _bg_style == null:
		_bg_style = UiTheme.panel_style()
		_bg_style.bg_color = Color(0.035, 0.06, 0.075, 0.85)
	draw_style_box(_bg_style, Rect2(Vector2.ZERO, size))
	var center := size * 0.5
	var range_radius := minf(size.x, size.y) * 0.34
	draw_circle(center, range_radius, Color(0.07, 0.12, 0.13, 0.45))
	draw_arc(center, range_radius, 0.0, TAU, 48, Color(0.45, 0.70, 0.72, 0.40), 1.0)
	draw_line(center + Vector2(-range_radius, 0.0), center + Vector2(range_radius, 0.0), Color(0.45, 0.65, 0.68, 0.16), 1.0)
	draw_line(center + Vector2(0.0, -range_radius), center + Vector2(0.0, range_radius), Color(0.45, 0.65, 0.68, 0.16), 1.0)
	draw_string(get_theme_default_font(), center + Vector2(-4.0, -range_radius - 8.0), "K", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, UiTheme.COLOR_ACCENT)
	if _snapshot.is_empty():
		return
	var explorer: Vector3 = _snapshot.get("explorer_position", Vector3.ZERO)
	for landmark in _snapshot.get("landmarks", []):
		var position: Vector3 = landmark.get("position", Vector3.ZERO)
		var map_point := _world_to_map(position)
		var discovered := bool(landmark.get("discovered", false))
		var active_target := bool(landmark.get("active_target", false))
		var color := UiTheme.COLOR_GOOD if discovered else Color(0.62, 0.69, 0.73, 0.80)
		if active_target:
			color = UiTheme.COLOR_ACCENT
		draw_circle(map_point, 5.5 if active_target else (4.5 if discovered else 3.0), color)
		if discovered:
			draw_arc(map_point, 7.5, 0.0, TAU, 16, Color(color, 0.55), 1.0)
		if active_target:
			var pulse := 11.0 + sin(Time.get_ticks_msec() * 0.005) * 2.0
			draw_arc(map_point, pulse, 0.0, TAU, 24, Color(color, 0.85), 2.0)
			draw_arc(map_point, pulse + 5.0, 0.0, TAU, 24, Color(color, 0.30), 1.0)
	var player_point := _world_to_map(explorer)
	var arrow := PackedVector2Array([
		player_point + Vector2(0.0, -8.0),
		player_point + Vector2(5.0, 6.0),
		player_point + Vector2(0.0, 2.5),
		player_point + Vector2(-5.0, 6.0),
	])
	draw_colored_polygon(arrow, UiTheme.COLOR_ACCENT)
	draw_circle(player_point + Vector2(0.0, 1.0), 2.0, Color.WHITE)

func _world_to_map(world_position: Vector3) -> Vector2:
	var world_center := _bounds.position + _bounds.size * 0.5
	var scale_factor := minf(size.x / _bounds.size.x, size.y / _bounds.size.y)
	var offset := Vector2(world_position.x - world_center.x, world_position.z - world_center.y)
	return size * 0.5 + offset * scale_factor
