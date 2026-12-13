extends Node3D

var _vehicle: OffroadSUV
var _run_time := 0.0
var _run_active := false
var _last_reset_count := 0

func _ready() -> void:
	name = "VehicleLab"
	add_to_group("vehicle_lab")
	InputActions.configure()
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
