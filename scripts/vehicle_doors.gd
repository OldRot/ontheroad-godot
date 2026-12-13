class_name VehicleDoors
extends Node3D

const DOOR_DEFINITIONS := [
	{"name": "Door_1_L", "label": "LEFT FRONT", "hinge_z": -1.55, "center_z": -1.05, "side": 1.0, "window": "FrontWindow_L"},
	{"name": "Door_1_R", "label": "RIGHT FRONT", "hinge_z": -1.55, "center_z": -1.05, "side": -1.0, "window": "FrontWindow_R"},
	{"name": "Door_2_L", "label": "LEFT REAR", "hinge_z": -0.50, "center_z": 0.025, "side": 1.0, "window": "RearWindow_L"},
	{"name": "Door_2_R", "label": "RIGHT REAR", "hinge_z": -0.50, "center_z": 0.025, "side": -1.0, "window": "RearWindow_R"},
	{"name": "Door_4", "label": "TAILGATE", "hinge_z": 3.175, "hinge_top": 2.53, "hinge_axis": "x", "side": 1.0, "window": "TailgateWindow"},
]
const OPEN_ANGLE := deg_to_rad(62.0)
const TAILGATE_OPEN_ANGLE := deg_to_rad(48.0)
const ANIMATION_SPEED := 7.5

var _doors: Dictionary = {}
var _body_root: Node3D
var _locked := false

func build(body_root: Node3D) -> void:
	name = "VehicleDoors"
	_body_root = body_root
	for definition in DOOR_DEFINITIONS:
		_build_door(definition)

func _build_door(definition: Dictionary) -> void:
	var door_name := str(definition["name"])
	var door_node := _find_node(_body_root, door_name)
	if door_node == null:
		return
	var handle_name := door_name.replace("Door_", "Handle_")
	var handle_node := _find_node(_body_root, handle_name)
	var window_node := _find_node(_body_root, str(definition["window"])) if not str(definition["window"]).is_empty() else null
	var hinge := Node3D.new()
	hinge.name = "%sHinge" % door_name
	# The imported glTF body root is rotated 180 degrees around Y. Convert the
	# desired world-space side/hinge into the root's local coordinates here.
	if definition.has("hinge_top"):
		hinge.position = Vector3(0.0, float(definition["hinge_top"]), -float(definition["hinge_z"]))
	else:
		var hinge_x := float(definition.get("hinge_x", -1.225 * float(definition["side"])))
		hinge.position = Vector3(hinge_x, 1.45, -float(definition["hinge_z"]))
	hinge.set_meta("front_hinge_z", float(definition["hinge_z"]))
	_body_root.add_child(hinge)
	var closed_transform := door_node.global_transform
	door_node.reparent(hinge, true)
	door_node.global_transform = closed_transform
	if handle_node != null:
		var handle_transform := handle_node.global_transform
		handle_node.reparent(hinge, true)
		handle_node.global_transform = handle_transform
	if window_node != null:
		var window_transform := window_node.global_transform
		window_node.reparent(hinge, true)
		window_node.global_transform = window_transform
	_doors[door_name] = {
		"definition": definition,
		"pivot": hinge,
		"open": false,
		"progress": 0.0,
	}

func _process(delta: float) -> void:
	for door_name in _doors:
		var door: Dictionary = _doors[door_name]
		var pivot := door["pivot"] as Node3D
		var target := 1.0 if bool(door["open"]) else 0.0
		door["progress"] = move_toward(float(door["progress"]), target, delta * ANIMATION_SPEED)
		var definition: Dictionary = door["definition"]
		var side := float(definition["side"])
		# Side doors swing outboard around their vertical hinge. Split tailgates
		# rotate the opposite way so their free edges move toward the rear.
		if str(definition.get("hinge_axis", "")) == "x":
			pivot.rotation.x = TAILGATE_OPEN_ANGLE * float(door["progress"])
			continue
		var direction := side
		if definition.has("hinge_x"):
			direction = -side
		pivot.rotation.y = OPEN_ANGLE * direction * float(door["progress"])

func set_locked(locked: bool) -> void:
	_locked = locked
	if locked:
		close_all_doors()

func toggle_door(door_name: String) -> bool:
	if _locked or not _doors.has(door_name):
		return false
	var door: Dictionary = _doors[door_name]
	door["open"] = not bool(door["open"])
	return true

func open_door(door_name: String) -> bool:
	if _locked or not _doors.has(door_name):
		return false
	var door: Dictionary = _doors[door_name]
	door["open"] = true
	return true

func close_door(door_name: String) -> bool:
	if not _doors.has(door_name):
		return false
	var door: Dictionary = _doors[door_name]
	door["open"] = false
	return true

func close_all_doors() -> void:
	for door_name in _doors:
		(_doors[door_name] as Dictionary)["open"] = false

func get_open_door_names() -> Array[String]:
	var result: Array[String] = []
	for door_name in _doors:
		if bool((_doors[door_name] as Dictionary)["open"]):
			result.append(str(door_name))
	return result

func get_door_count() -> int:
	return _doors.size()

func get_door_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for door_name in _doors:
		var door: Dictionary = _doors[door_name]
		var pivot := door["pivot"] as Node3D
		var definition: Dictionary = door["definition"]
		var door_node := _find_node(_body_root, str(door_name))
		var window_node := _find_node(_body_root, str(definition["window"])) if not str(definition["window"]).is_empty() else null
		result.append({
			"name": str(door_name),
			"label": str(definition["label"]),
			"open": bool(door["open"]),
			"progress": float(door["progress"]),
			"window": str(definition["window"]),
			"pivot": pivot.get_path(),
			"side": float(definition["side"]),
			"hinge_z": float(definition["hinge_z"]),
			"door_position": door_node.global_position if door_node != null else Vector3.ZERO,
			"window_position": window_node.global_position if window_node != null else Vector3.ZERO,
		})
	return result

func get_exit_position(door_name: String, vehicle_transform: Transform3D) -> Vector3:
	if not _doors.has(door_name):
		return vehicle_transform.origin + Vector3(-2.0, 0.15, -1.85)
	var door: Dictionary = _doors[door_name]
	var definition: Dictionary = door["definition"]
	# Definitions store Blender-axis values (front = -Y). The vehicle body uses
	# front = +Z and left = -X, so both horizontal axes flip here: the exit
	# point lands just outside the door's own side, beside its centre.
	if str(definition.get("hinge_axis", "")) == "x":
		return vehicle_transform * Vector3(0.0, 0.15, -float(definition["center_z"]) - 0.85)
	var side := float(definition["side"])
	var local_exit := Vector3(-side * 2.05, 0.15, -float(definition["center_z"]))
	return vehicle_transform * local_exit

func find_nearest_door(world_position: Vector3, max_distance := 2.8) -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := max_distance
	for door_name in _doors:
		var door: Dictionary = _doors[door_name]
		var pivot := door["pivot"] as Node3D
		var definition: Dictionary = door["definition"]
		var side := float(definition["side"])
		var door_node := _find_node(_body_root, door_name)
		var center := door_node.global_position if door_node != null else pivot.global_position
		var outward := center - _body_root.global_position
		outward.y = 0.0
		outward = outward.normalized()
		var interaction_point := center + outward * 0.85
		if str(definition.get("hinge_axis", "")) == "x":
			interaction_point.y = _body_root.global_position.y + 1.35
		var distance := world_position.distance_to(interaction_point)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = {
				"name": str(door_name),
				"label": str(definition["label"]),
				"open": bool(door["open"]),
				"distance": distance,
			}
	return nearest

func _find_node(root: Node, node_name: String) -> Node3D:
	if root.name == node_name and root is Node3D:
		return root as Node3D
	for child in root.get_children():
		var found := _find_node(child, node_name)
		if found != null:
			return found
	return null
