extends Node3D

func _ready() -> void:
	InputActions.configure()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_weather"):
		var weather := get_node_or_null("WeatherSystem") as WeatherSystem
		if weather != null:
			weather.cycle_weather()
