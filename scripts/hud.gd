extends CanvasLayer

var _speed_label: Label
var _gear_label: Label
var _status_label: Label
var _weather_label: Label
var _weather: WeatherSystem
var _help_label: Label
var _interaction_label: Label
var _vehicle: OffroadSUV
var _player: Node

func _ready() -> void:
	_vehicle = get_parent().get_node("SUV") as OffroadSUV
	_player = get_tree().get_first_node_in_group("player")
	_build_hud()

func _process(_delta: float) -> void:
	if not is_instance_valid(_vehicle):
		return
	var speed_kmh := _vehicle.linear_velocity.length() * 3.6
	_speed_label.text = "%03d km/h" % roundi(speed_kmh)
	var forward_speed := _vehicle.linear_velocity.dot(_vehicle.global_basis.z)
	var snapshot: Dictionary = _vehicle.get_mechanics_snapshot()
	var gear := int(snapshot.get("gear", 0))
	if _vehicle.is_handbrake_engaged():
		_gear_label.text = "HANDBRAKE: LOCKED"
	elif Input.is_action_pressed("drive_reverse") and forward_speed > 0.5:
		_gear_label.text = "BRAKE"
	elif gear < 0:
		_gear_label.text = "GEAR: R"
	elif gear == 0:
		_gear_label.text = "GEAR: N"
	else:
		_gear_label.text = "GEAR: %d" % gear
	var fuel := float(snapshot.get("fuel", 0.0))
	var damage := float(snapshot.get("damage", 0.0))
	var surface := str(snapshot.get("surface", "grass"))
	_weather = get_tree().get_first_node_in_group("weather_system") as WeatherSystem
	if _weather != null:
		var weather_snapshot: Dictionary = _weather.get_weather_snapshot()
		_weather_label.text = "WEATHER: %s • WIND %.1f • RAIN %d%%" % [
			str(weather_snapshot.get("label", "CLEAR")),
			float(weather_snapshot.get("wind", 0.0)),
			roundi(float(weather_snapshot.get("rain", 0.0)) * 100.0),
		]
	_status_label.text = "%s • DIFF %s • TC %s\nRPM %d • FUEL %d%% • DMG %d%%\nSURFACE %s • ABS %s • TEMP %d°" % [
		str(snapshot.get("drive_mode", "4WD")),
		"LOCK" if bool(snapshot.get("diff_lock", false)) else "OPEN",
		"ON" if bool(snapshot.get("traction_control", true)) else "OFF",
		roundi(float(snapshot.get("engine_rpm", 0.0))),
		roundi(fuel),
		roundi(damage * 100.0),
		surface.to_upper(),
		"ON" if bool(snapshot.get("abs_active", false)) else "OFF",
		roundi(float(snapshot.get("engine_temperature", 0.0))),
	]
	if _player != null:
		var interaction: Dictionary = _player.call("get_interaction_snapshot")
		var state := str(interaction.get("state", "in_vehicle"))
		if state == "in_vehicle":
			_interaction_label.text = "E: ARAÇTAN İN • WASD: ARAÇ"
		else:
			var door_label := str(interaction.get("nearest_door_label", ""))
			if door_label.is_empty():
				_interaction_label.text = "WASD: YÜRÜ • E: ETKİLEŞİM"
			elif bool(interaction.get("nearest_door_open", false)):
				_interaction_label.text = "E: %s KAPIYA GİR" % door_label
			else:
				_interaction_label.text = "E: %s KAPIYI AÇ" % door_label
		var status := str(interaction.get("status", ""))
		if not status.is_empty():
			_interaction_label.text = status

func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(205.0, 0.0)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	margin.add_child(column)

	_speed_label = Label.new()
	_speed_label.text = "000 km/h"
	_speed_label.add_theme_font_size_override("font_size", 28)
	column.add_child(_speed_label)

	_gear_label = Label.new()
	_gear_label.text = "GEAR: N"
	_gear_label.add_theme_font_size_override("font_size", 16)
	column.add_child(_gear_label)

	_status_label = Label.new()
	_status_label.text = "4WD • DIFF OPEN • TC ON"
	_status_label.add_theme_font_size_override("font_size", 12)
	column.add_child(_status_label)

	_weather_label = Label.new()
	_weather_label.text = "WEATHER: CLEAR • WIND 0.4"
	_weather_label.add_theme_font_size_override("font_size", 12)
	column.add_child(_weather_label)

	_help_label = Label.new()
	_help_label.text = "W / Up: Forward  •  S / Down: Brake / Reverse\nA / D: Steer  •  Mouse: Camera  •  E: Enter / Exit\nSpace: Handbrake  •  X: Drive  •  L: Diff\nT: TC  •  B: ABS  •  G: Gearbox  •  Q/Z: Shift\nV: Weather  •  H: Repair  •  F: Refuel  •  R: Reset"
	_help_label.add_theme_font_size_override("font_size", 13)
	column.add_child(_help_label)

	_interaction_label = Label.new()
	_interaction_label.text = "E: ARAÇTAN İN • WASD: ARAÇ"
	_interaction_label.add_theme_font_size_override("font_size", 16)
	_interaction_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	column.add_child(_interaction_label)
