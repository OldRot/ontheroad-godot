class_name Minimap
extends Control

const MAP_SIZE := Vector2(210.0, 210.0)
const WORLD_VIEW_METERS := 180.0

var _snapshot: Dictionary = {}
var _bounds := Rect2(Vector2(-230.0, -230.0), Vector2(460.0, 460.0))

func _ready() -> void:
	custom_minimum_size = MAP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_world_snapshot(snapshot: Dictionary) -> void:
	_snapshot = snapshot
	var bounds = snapshot.get("world_bounds", _bounds)
	if bounds is Rect2:
		_bounds = bounds
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.055, 0.065, 0.82), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.50, 0.72, 0.70, 0.72), false, 2.0)
	draw_circle(size * 0.5, 72.0, Color(0.07, 0.11, 0.12, 0.52))
	draw_arc(size * 0.5, 72.0, 0.0, TAU, 48, Color(0.45, 0.65, 0.64, 0.35), 1.0)
	if _snapshot.is_empty():
		return
	var explorer: Vector3 = _snapshot.get("explorer_position", Vector3.ZERO)
	for landmark in _snapshot.get("landmarks", []):
		var position: Vector3 = landmark.get("position", Vector3.ZERO)
		var map_point := _world_to_map(position)
		var discovered := bool(landmark.get("discovered", false))
		var active_target := bool(landmark.get("active_target", false))
		var color := Color(0.95, 0.72, 0.30) if discovered else Color(0.62, 0.66, 0.70, 0.78)
		if active_target:
			color = Color(0.30, 0.90, 1.0)
		draw_circle(map_point, 5.0 if active_target else (4.0 if discovered else 3.0), color)
		if discovered:
			draw_arc(map_point, 7.0, 0.0, TAU, 16, Color(color, 0.5), 1.0)
		if active_target:
			draw_arc(map_point, 10.0, 0.0, TAU, 20, Color(color, 0.85), 2.0)
			draw_line(map_point + Vector2(-4.0, 4.0), map_point + Vector2(4.0, -4.0), color, 2.0)
			draw_line(map_point + Vector2(4.0, 4.0), map_point + Vector2(-4.0, -4.0), color, 2.0)
	var player_point := _world_to_map(explorer)
	draw_circle(player_point, 5.0, Color(0.30, 0.85, 1.0))
	draw_line(player_point, player_point + Vector2(0.0, -10.0), Color(0.30, 0.85, 1.0), 2.0)

func _world_to_map(world_position: Vector3) -> Vector2:
	var world_center := _bounds.position + _bounds.size * 0.5
	var scale_factor := minf(size.x / _bounds.size.x, size.y / _bounds.size.y)
	var offset := Vector2(world_position.x - world_center.x, world_position.z - world_center.y)
	return size * 0.5 + offset * scale_factor
