extends Node3D

func _ready() -> void:
	_configure_input()

func _configure_input() -> void:
	_add_key_action("drive_forward", [KEY_W, KEY_UP])
	_add_key_action("drive_reverse", [KEY_S, KEY_DOWN])
	_add_key_action("steer_left", [KEY_A, KEY_LEFT])
	_add_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_key_action("toggle_handbrake", [KEY_SPACE])
	_add_key_action("reset_vehicle", [KEY_R])
	_add_key_action("toggle_drive_mode", [KEY_X])
	_add_key_action("toggle_diff_lock", [KEY_L])
	_add_key_action("toggle_traction_control", [KEY_T])
	_add_key_action("toggle_abs", [KEY_B])
	_add_key_action("repair_vehicle", [KEY_H])
	_add_key_action("refuel_vehicle", [KEY_F])
	_add_key_action("toggle_gearbox_mode", [KEY_G])
	_add_key_action("shift_up", [KEY_Z])
	_add_key_action("shift_down", [KEY_Q])
	_add_key_action("interact", [KEY_E])
	_add_key_action("cycle_weather", [KEY_V])

func _add_key_action(action: StringName, keys: Array[int]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_weather"):
		var weather := get_node_or_null("WeatherSystem") as WeatherSystem
		if weather != null:
			weather.cycle_weather()
