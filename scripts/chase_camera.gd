extends Camera3D

const BASE_DISTANCE := 8.4
const BASE_HEIGHT := 2.35
const SPEED_DISTANCE_GAIN := 0.018
const SPEED_FOV_GAIN := 0.035

var _target: OffroadSUV
var _character_target: CharacterBody3D
var _follow_character := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	current = true
	add_to_group("vehicle_camera")
	fov = GameSettings.camera_fov
	near = 0.1
	far = 2500.0
	_target = get_parent().get_node("SUV") as OffroadSUV

func set_character_target(target: CharacterBody3D) -> void:
	_character_target = target

func set_follow_character(follow_character: bool) -> void:
	_follow_character = follow_character
	current = true

func _process(delta: float) -> void:
	if _follow_character and is_instance_valid(_character_target):
		var character := _character_target
		var character_offset := Vector3(0.0, 3.4, 6.2).rotated(Vector3.UP, character.global_rotation.y)
		global_position = global_position.lerp(character.global_position + character_offset, clampf(delta * 5.5, 0.0, 1.0))
		look_at(character.global_position + Vector3.UP * 1.1, Vector3.UP)
		return
	if not is_instance_valid(_target):
		return
	var speed := _target.linear_velocity.length()
	var desired_distance := (BASE_DISTANCE + minf(speed * SPEED_DISTANCE_GAIN, 2.5)) * GameSettings.camera_distance_multiplier
	var yaw: float = _target.global_rotation.y + _target.get_camera_yaw()
	var pitch: float = _target.get_camera_pitch()
	var offset := Vector3(
		0.0,
		BASE_HEIGHT + desired_distance * -sin(pitch),
		-desired_distance * cos(pitch)
	).rotated(Vector3.UP, yaw)
	var desired_position := _target.global_position + offset
	global_position = global_position.lerp(desired_position, clampf(delta * 5.5, 0.0, 1.0))
	var horizontal_velocity := _target.linear_velocity
	horizontal_velocity.y = 0.0
	var look_target := _target.global_position + Vector3.UP * 1.05 + horizontal_velocity.limit_length(12.0) * 0.12
	look_at(look_target, Vector3.UP)
	var base_fov := GameSettings.camera_fov
	fov = lerpf(fov, base_fov + minf(speed * SPEED_FOV_GAIN, 5.0), clampf(delta * 3.0, 0.0, 1.0))
