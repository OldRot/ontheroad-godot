extends Node3D

const SCREEN_GRADE := preload("res://scripts/screen_grade.gd")
const PAUSE_SETTINGS := preload("res://scripts/pause_settings.gd")

func _ready() -> void:
	GameSettings.load_settings()
	InputActions.configure()
	if get_node_or_null("ScreenGrade") == null:
		add_child(SCREEN_GRADE.new())
	if get_tree().get_first_node_in_group("pause_settings") == null:
		add_child(PAUSE_SETTINGS.new())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_weather"):
		var weather := get_node_or_null("WeatherSystem") as WeatherSystem
		if weather != null:
			weather.cycle_weather()
