extends Node3D

const SCREEN_GRADE := preload("res://scripts/screen_grade.gd")
const PAUSE_SETTINGS := preload("res://scripts/pause_settings.gd")

var _vehicle: OffroadSUV
var _run_time := 0.0
var _run_active := false
var _last_reset_count := 0

func _ready() -> void:
	name = "VehicleLab"
	add_to_group("vehicle_lab")
	var _sun := get_node_or_null("SunLight") as DirectionalLight3D
	if _sun and not _sun.is_in_group("sun_light"):
		_sun.add_to_group("sun_light")
	GameSettings.load_settings()
	InputActions.configure()
	if get_node_or_null("ScreenGrade") == null:
		add_child(SCREEN_GRADE.new())
	if get_tree().get_first_node_in_group("pause_settings") == null:
		add_child(PAUSE_SETTINGS.new())
	_vehicle = get_node("SUV") as OffroadSUV

func _process(delta: float) -> void:
	if not is_instance_valid(_vehicle):
		return
	var snapshot := _vehicle.get_mechanics_snapshot()
	var reset_count := int(snapshot.get("reset_count", 0))
	if reset_count != _last_reset_count:
		_last_reset_count = reset_count
		_run_time = 0.0
		_run_active = false
	if _vehicle.linear_velocity.length() > 0.35:
		_run_active = true
	if _run_active:
		_run_time += delta

func get_lab_snapshot() -> Dictionary:
	if not is_instance_valid(_vehicle):
		return {"run_time": 0.0, "run_active": false}
	return {
		"run_time": _run_time,
		"run_active": _run_active,
		"vehicle": _vehicle.get_mechanics_snapshot(),
		"wheel_states": _vehicle.get_wheel_states(),
	}
