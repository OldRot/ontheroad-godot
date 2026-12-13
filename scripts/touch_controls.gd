class_name TouchControls
extends Control

# On-screen driving controls for touch devices. Buttons drive the same
# InputMap actions as the keyboard, so physics and HUD stay unchanged.

func _ready() -> void:
	name = "TouchControls"
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_button("<", "steer_left", Vector2(24.0, 404.0), Vector2(84.0, 84.0))
	_make_button(">", "steer_right", Vector2(120.0, 404.0), Vector2(84.0, 84.0))
	_make_button("FREN", "drive_reverse", Vector2(978.0, 428.0), Vector2(112.0, 84.0))
	_make_button("GAZ", "drive_forward", Vector2(1102.0, 428.0), Vector2(112.0, 84.0))
	_make_button("EL", "toggle_handbrake", Vector2(898.0, 446.0), Vector2(68.0, 66.0))

func _make_button(text: String, action: StringName, pos: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = button_size
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", UiTheme.COLOR_ACCENT)
	button.add_theme_color_override("font_pressed_color", UiTheme.COLOR_ACCENT)
	button.add_theme_stylebox_override("normal", UiTheme.panel_style(Color(UiTheme.COLOR_BORDER, 0.5)))
	button.add_theme_stylebox_override("hover", UiTheme.panel_style(Color(UiTheme.COLOR_ACCENT, 0.7)))
	button.add_theme_stylebox_override("pressed", UiTheme.panel_style(Color(UiTheme.COLOR_ACCENT, 0.9)))
	button.add_theme_stylebox_override("focus", UiTheme.panel_style(Color(0.0, 0.0, 0.0, 0.0)))
	button.button_down.connect(_press_action.bind(action))
	button.button_up.connect(_release_action.bind(action))
	add_child(button)
	return button

func _press_action(action: StringName) -> void:
	Input.action_press(action, 1.0)

func _release_action(action: StringName) -> void:
	Input.action_release(action)
