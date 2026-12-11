extends CharacterBody3D

const WALK_SPEED := 4.2
const GRAVITY := 18.0
const INTERACT_RANGE := 2.9

enum State { IN_VEHICLE, ON_FOOT }

var state := State.IN_VEHICLE
var seat_door := "Door_1_L"
var _vehicle: OffroadSUV
var _chase_camera: Camera3D
var _first_person_camera: Camera3D
var _look_yaw := 0.0
var _look_pitch := -0.05
var _nearest_door: Dictionary = {}
var _status_message := ""
var _status_timer := 0.0

func _ready() -> void:
	name = "Player"
	add_to_group("player")
	collision_layer = 4
	collision_mask = 3
	floor_max_angle = deg_to_rad(48.0)
	_build_collision()
	_build_first_person_camera()
	_vehicle = get_tree().get_first_node_in_group("vehicle") as OffroadSUV
	_chase_camera = get_tree().get_first_node_in_group("vehicle_camera") as Camera3D
	if _vehicle != null:
		seat_door = "Door_1_L"
		visible = false
		collision_layer = 0
		collision_mask = 0
		global_position = _vehicle.global_position + _vehicle.global_basis * Vector3(-0.48, 0.45, 1.10)
		_vehicle.set_occupant(self, seat_door)
	_set_camera_mode(true)

func _physics_process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0:
			_status_message = ""
	if state == State.IN_VEHICLE:
		velocity = Vector3.ZERO
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.1
	var input := Vector2.ZERO
	input.x = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	input.y = Input.get_action_strength("drive_forward") - Input.get_action_strength("drive_reverse")
	if input.length() > 1.0:
		input = input.normalized()
	var look_basis := Basis(Vector3.UP, _look_yaw)
	var direction := look_basis * Vector3(input.x, 0.0, -input.y)
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	move_and_slide()
	_update_nearest_door()

func _unhandled_input(event: InputEvent) -> void:
	if state == State.ON_FOOT and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_mouse_look(event.relative)
		return
	if not event.is_action_pressed("interact"):
		return
	if state == State.IN_VEHICLE:
		_exit_vehicle()
	else:
		_interact_with_door()

func _apply_mouse_look(relative: Vector2) -> void:
	_look_yaw = wrapf(_look_yaw - relative.x * 0.003, -PI, PI)
	_look_pitch = clampf(_look_pitch - relative.y * 0.0025, -1.25, 0.85)
	rotation.y = _look_yaw
	if _first_person_camera != null:
		_first_person_camera.rotation.x = _look_pitch

func _interact_with_door() -> void:
	if _vehicle == null or _nearest_door.is_empty():
		return
	var door_name := str(_nearest_door.get("name", ""))
	if bool(_nearest_door.get("open", false)):
		try_enter_vehicle(door_name)
		return
	var doors := _vehicle.call("get_doors") as Node
	if doors != null:
		doors.call("open_door", door_name)
		_status_message = "%s kapısı açıldı" % str(_nearest_door.get("label", "KAPI"))
		_status_timer = 2.5
		_refresh_nearest_door()

func try_enter_vehicle(door_name: String) -> bool:
	if _vehicle == null:
		return false
	if not _vehicle.can_enter_seat(door_name):
		_status_message = "Sürücü koltuğuna giriş gerekli"
		_status_timer = 2.5
		return false
	_enter_vehicle(door_name)
	return true

func _enter_vehicle(door_name: String) -> void:
	if _vehicle == null:
		return
	seat_door = door_name
	state = State.IN_VEHICLE
	visible = false
	collision_layer = 0
	collision_mask = 0
	global_position = _vehicle.global_position + _vehicle.global_basis * Vector3(-0.48, 0.45, 1.10)
	_vehicle.set_occupant(self, seat_door)
	_set_camera_mode(true)
	_status_message = ""
	_status_timer = 0.0

func _exit_vehicle() -> void:
	if _vehicle == null:
		return
	if _vehicle.linear_velocity.length() > 0.6:
		_status_message = "Araç durmadan inilemez"
		_status_timer = 2.5
		return
	var exit_position := _vehicle.call("get_exit_position", seat_door) as Vector3
	var doors := _vehicle.call("get_doors") as Node
	if doors != null:
		doors.call("open_door", seat_door)
	state = State.ON_FOOT
	visible = true
	collision_layer = 4
	collision_mask = 3
	global_position = exit_position
	_look_yaw = wrapf(_vehicle.global_rotation.y + PI, -PI, PI)
	rotation.y = _look_yaw
	_vehicle.clear_occupant()
	_set_camera_mode(false)
	_status_message = ""
	_status_timer = 0.0
	_refresh_nearest_door()

func _update_nearest_door() -> void:
	if _vehicle == null:
		_nearest_door = {}
		return
	var doors := _vehicle.call("get_doors") as Node
	if doors == null:
		return
	_nearest_door = doors.call("find_nearest_door", global_position, INTERACT_RANGE)

func _refresh_nearest_door() -> void:
	if _vehicle == null:
		return
	var doors := _vehicle.call("get_doors") as Node
	if doors != null:
		_nearest_door = doors.call("find_nearest_door", global_position, INTERACT_RANGE)

func _set_camera_mode(in_vehicle: bool) -> void:
	if _chase_camera != null:
		_chase_camera.current = in_vehicle
	if _first_person_camera != null:
		_first_person_camera.current = not in_vehicle

func get_interaction_snapshot() -> Dictionary:
	return {
		"state": "in_vehicle" if state == State.IN_VEHICLE else "on_foot",
		"seat_door": seat_door,
		"nearest_door": _nearest_door.get("name", ""),
		"nearest_door_label": _nearest_door.get("label", ""),
		"nearest_door_open": bool(_nearest_door.get("open", false)),
		"status": _status_message,
		"look_yaw": _look_yaw,
		"look_pitch": _look_pitch,
	}

func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.72
	collision.shape = shape
	collision.position = Vector3(0.0, 0.86, 0.0)
	add_child(collision)

func _build_first_person_camera() -> void:
	_first_person_camera = Camera3D.new()
	_first_person_camera.name = "FirstPersonCamera"
	_first_person_camera.position = Vector3(0.0, 1.62, 0.0)
	_first_person_camera.fov = 78.0
	_first_person_camera.near = 0.05
	_first_person_camera.far = 300.0
	_first_person_camera.rotation.x = _look_pitch
	add_child(_first_person_camera)
