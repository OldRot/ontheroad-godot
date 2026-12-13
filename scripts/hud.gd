extends CanvasLayer

var _speed_label: Label
var _gear_label: Label
var _status_label: Label
var _weather_label: Label
var _weather: WeatherSystem
var _help_label: Label
var _interaction_label: Label
var _exploration_label: Label
var _exploration_target_label: Label
var _exploration_event_label: Label
var _discovery_event_visible_until_msec := 0
var _visible_discovery_event_id := ""
var _minimap: Minimap
var _world: OpenWorldController
var _vehicle: OffroadSUV
var _player: Node

func _ready() -> void:
	_vehicle = get_parent().get_node("SUV") as OffroadSUV
	_player = get_tree().get_first_node_in_group("player")
	_world = get_tree().get_first_node_in_group("open_world_controller") as OpenWorldController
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
		var hour := float(weather_snapshot.get("hour", 8.0))
		var hour_text := "%02d:%02d" % [floori(hour), roundi((hour - floori(hour)) * 60.0) % 60]
		_weather_label.text = "%s • %s • WIND %.1f • RAIN %d%%" % [
			hour_text,
			str(weather_snapshot.get("phase", "day")).to_upper(),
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
	if _world != null:
		var world_snapshot := _world.get_world_snapshot()
		if _minimap != null:
			_minimap.set_world_snapshot(world_snapshot)
		var exploration := _world.get_exploration_snapshot()
		var nearest_name := _get_landmark_name(str(exploration.get("nearest_landmark", "")), world_snapshot)
		_exploration_label.text = "KEŞİF %d%% (%d/%d)\nYAKIN: %s • %dm • %d°" % [
			roundi(float(exploration.get("discovery_percent", 0.0))),
			int(exploration.get("discovered_count", 0)),
			int(exploration.get("total_count", 0)),
			nearest_name,
			roundi(float(exploration.get("nearest_distance", 0.0))),
			roundi(float(exploration.get("nearest_bearing_degrees", 0.0))),
		]
		if _exploration_target_label != null:
			var target_name := str(exploration.get("active_target_name", ""))
			if target_name.is_empty():
				_exploration_target_label.text = "HEDEF: Tüm noktalar keşfedildi"
			else:
				_exploration_target_label.text = "HEDEF: %s • %.0f m • %s" % [
					target_name,
					float(exploration.get("active_target_distance", 0.0)),
					_compass_direction(float(exploration.get("active_target_bearing_degrees", 0.0))),
				]
		if _exploration_event_label != null:
			var discovery_event: Dictionary = exploration.get("last_event", {})
			var discovery_event_id := str(discovery_event.get("landmark_id", ""))
			if discovery_event_id != _visible_discovery_event_id:
				_visible_discovery_event_id = discovery_event_id
				_discovery_event_visible_until_msec = Time.get_ticks_msec() + 5000
			if discovery_event.is_empty() or Time.get_ticks_msec() >= _discovery_event_visible_until_msec:
				_exploration_event_label.text = ""
			else:
				var reward: Dictionary = discovery_event.get("reward", {})
				_exploration_event_label.text = "%s  (+%.0f yakıt, +%d%% onarım)" % [
					str(discovery_event.get("message", "Yeni keşif!")),
					float(reward.get("fuel", 0.0)),
					int(round(float(reward.get("damage", 0.0)) * 100.0)),
				]

func _get_landmark_name(landmark_id: String, world_snapshot: Dictionary) -> String:
	for landmark in world_snapshot.get("landmarks", []):
		if str(landmark.get("id", "")) == landmark_id:
			return str(landmark.get("name", "Bilinmeyen Nokta"))
	return "—"

func _compass_direction(bearing_degrees: float) -> String:
	var normalized := fmod(bearing_degrees + 360.0, 360.0)
	if normalized < 22.5 or normalized >= 337.5:
		return "Kuzey"
	if normalized < 67.5:
		return "Kuzeydoğu"
	if normalized < 112.5:
		return "Doğu"
	if normalized < 157.5:
		return "Güneydoğu"
	if normalized < 202.5:
		return "Güney"
	if normalized < 247.5:
		return "Güneybatı"
	if normalized < 292.5:
		return "Batı"
	return "Kuzeybatı"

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
	_exploration_label = Label.new()
	_exploration_label.text = "KEŞİF 0%"
	_exploration_label.add_theme_font_size_override("font_size", 13)
	column.add_child(_exploration_label)

	_exploration_target_label = Label.new()
	_exploration_target_label.name = "ExplorationTargetLabel"
	_exploration_target_label.text = "HEDEF: —"
	_exploration_target_label.add_theme_font_size_override("font_size", 13)
	_exploration_target_label.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	column.add_child(_exploration_target_label)

	_exploration_event_label = Label.new()
	_exploration_event_label.name = "ExplorationEventLabel"
	_exploration_event_label.text = ""
	_exploration_event_label.add_theme_font_size_override("font_size", 13)
	_exploration_event_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.62))
	column.add_child(_exploration_event_label)
	_minimap = Minimap.new()
	_minimap.position = Vector2(1020.0, 24.0)
	_minimap.size = Minimap.MAP_SIZE
	add_child(_minimap)
