class_name OpenWorldController
extends Node3D

const SERVICE_POINTS := [Vector3(88.0, 0.0, -82.0), Vector3(-168.0, 0.0, -14.0)]
const SERVICE_RADIUS := 7.0
const WORLD_BOUNDS := Rect2(Vector2(-2000.0, -2000.0), Vector2(4000.0, 4000.0))

var _explorer_position := Vector3.ZERO
var _service_available := false

func _ready() -> void:
	name = "OpenWorldController"
	add_to_group("open_world_controller")

func _process(delta: float) -> void:
	var explorer := _get_explorer()
	if explorer == null:
		return
	_explorer_position = explorer.global_position
	_apply_service(delta, explorer)
	_service_available = _is_near_service(_explorer_position)

func _apply_service(delta: float, explorer: Node3D) -> void:
	var vehicle := explorer as OffroadSUV
	if vehicle == null or Vector2(vehicle.linear_velocity.x, vehicle.linear_velocity.z).length() > 0.6:
		return
	for point in SERVICE_POINTS:
		if explorer.global_position.distance_to(point) <= SERVICE_RADIUS:
			vehicle.apply_service(delta)
			return

func _is_near_service(position: Vector3) -> bool:
	for point in SERVICE_POINTS:
		if position.distance_to(point) <= SERVICE_RADIUS + 4.0:
			return true
	return false

func _get_explorer() -> Node3D:
	var vehicle := get_tree().get_first_node_in_group("vehicle")
	if vehicle is Node3D:
		return vehicle
	return get_tree().get_first_node_in_group("player") as Node3D

func get_world_snapshot() -> Dictionary:
	return {
		"landmarks": [],
		"world_bounds": WORLD_BOUNDS,
		"explorer_position": _explorer_position,
		"service_available": _service_available,
		"service_points": SERVICE_POINTS,
	}
