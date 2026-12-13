class_name InputActions
extends RefCounted

const ACTION_KEYS := {
	"drive_forward": [KEY_W, KEY_UP],
	"drive_reverse": [KEY_S, KEY_DOWN],
	"steer_left": [KEY_A, KEY_LEFT],
	"steer_right": [KEY_D, KEY_RIGHT],
	"toggle_handbrake": [KEY_SPACE],
	"reset_vehicle": [KEY_R],
	"toggle_drive_mode": [KEY_X],
	"toggle_diff_lock": [KEY_L],
	"toggle_traction_control": [KEY_T],
	"toggle_abs": [KEY_B],
	"repair_vehicle": [KEY_H],
	"refuel_vehicle": [KEY_F],
	"toggle_gearbox_mode": [KEY_G],
	"shift_up": [KEY_Z],
	"shift_down": [KEY_Q],
	"interact": [KEY_E],
	"cycle_weather": [KEY_V],
	"toggle_camera": [KEY_C],
	"toggle_cruise": [KEY_K],
	"toggle_lights": [KEY_J],
}

static func configure() -> void:
	for action_variant in ACTION_KEYS:
		var action := StringName(str(action_variant))
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
		for key_variant in ACTION_KEYS[action_variant]:
			var event := InputEventKey.new()
			event.physical_keycode = int(key_variant)
			InputMap.action_add_event(action, event)
