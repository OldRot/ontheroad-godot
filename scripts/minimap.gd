class_name Minimap
extends Control

const MAP_SIZE := Vector2(190.0, 190.0)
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
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(center, radius, Color(0.035, 0.06, 0.075, 0.82))
	draw_arc(center, radius, 0.0, TAU, 64, Color(UiTheme.COLOR_BORDER, 0.9), 2.0, true)
	draw_arc(center, radius * 0.66, 0.0, TAU, 48, Color(0.45, 0.65, 0.68, 0.18), 1.0, true)
	draw_line(center + Vector2(-radius, 0.0), center + Vector2(radius, 0.0), Color(0.45, 0.65, 0.68, 0.14), 1.0)
	draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, radius), Color(0.45, 0.65, 0.68, 0.14), 1.0)
	draw_string(get_theme_default_font(), center + Vector2(-4.0, -radius + 16.0), "K", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, UiTheme.COLOR_ACCENT)
	if _snapshot.is_empty():
		return
	var explorer: Vector3 = _snapshot.get("explorer_position", Vector3.ZERO)
	# No region/objective markers: the minimap is a plain compass.
	var arrow := PackedVector2Array([
		center + Vector2(0.0, -8.0),
		center + Vector2(5.0, 6.0),
		center + Vector2(0.0, 2.5),
		center + Vector2(-5.0, 6.0),
	])
	draw_colored_polygon(arrow, UiTheme.COLOR_ACCENT)
	draw_circle(center + Vector2(0.0, 1.0), 2.0, Color.WHITE)

func _world_to_map(world_position: Vector3) -> Vector2:
	var explorer: Vector3 = _snapshot.get("explorer_position", Vector3.ZERO)
	var scale_factor := size.x / WORLD_VIEW_METERS
	var offset := Vector2(world_position.x - explorer.x, world_position.z - explorer.z)
	return size * 0.5 + offset * scale_factor
