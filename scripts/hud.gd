extends CanvasLayer

var _speedometer: Speedometer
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
var _touch_controls: TouchControls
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
	var forward_speed := _vehicle.linear_velocity.dot(_vehicle.global_basis.z)
	var snapshot: Dictionary = _vehicle.get_mechanics_snapshot()
	var gear := int(snapshot.get("gear", 0))
	var gear_text := "N"
	var gear_alert := false
	if _vehicle.is_handbrake_engaged():
		gear_text = "HB"
		gear_alert = true
	elif Input.is_action_pressed("drive_reverse") and forward_speed > 0.5:
		gear_text = "!"
		gear_alert = true
	elif gear < 0:
		gear_text = "R"
	elif gear > 0:
		gear_text = str(gear)
	if _speedometer != null:
		_speedometer.set_values(speed_kmh, float(snapshot.get("engine_rpm", 0.0)), gear_text, gear_alert)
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
	var cruise_suffix := " • SABİT HIZ" if bool(snapshot.get("cruise_control", false)) else ""
	_status_label.text = "%s • DIFF %s • TC %s • ABS %s%s\nYAKIT %d%% • HASAR %d%% • %s • %d°" % [
		str(snapshot.get("drive_mode", "4WD")),
		"LOCK" if bool(snapshot.get("diff_lock", false)) else "OPEN",
		"ON" if bool(snapshot.get("traction_control", true)) else "OFF",
		"ON" if bool(snapshot.get("abs_active", false)) else "OFF",
		cruise_suffix,
		roundi(fuel),
		roundi(damage * 100.0),
		surface.to_upper(),
		roundi(float(snapshot.get("engine_temperature", 0.0))),
	]
	if _player != null:
		var interaction: Dictionary = _player.call("get_interaction_snapshot")
		var state := str(interaction.get("state", "in_vehicle"))
		if _speedometer != null:
			_speedometer.visible = state == "in_vehicle"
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
			_exploration_event_label.visible = not _exploration_event_label.text.is_empty()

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
	# Sağ üst: ince durum şeridi (saat/hava + araç parametreleri)
	var status_chip := UiTheme.panel_column(self, Vector2(964.0, 14.0), 300.0, Color(0.42, 0.50, 0.55, 0.40))
	_weather_label = UiTheme.make_label(status_chip, "08:00 • DAY • WIND 0.4 • RAIN 0%", 12, UiTheme.COLOR_TEXT)
	_status_label = UiTheme.make_label(status_chip, "4WD • DIFF OPEN • TC ON • ABS ON", 11, UiTheme.COLOR_MUTED)

	# Üst orta: keşif hedefi (ince panel)
	var objective := UiTheme.panel_column(self, Vector2(460.0, 14.0), 360.0, UiTheme.COLOR_ACCENT)
	_exploration_target_label = UiTheme.make_label(objective, "HEDEF: —", 15, UiTheme.COLOR_ACCENT)
	_exploration_target_label.name = "ExplorationTargetLabel"
	_exploration_event_label = UiTheme.make_label(objective, "", 13, UiTheme.COLOR_GOOD)
	_exploration_event_label.name = "ExplorationEventLabel"
	_exploration_event_label.visible = false
	_exploration_label = UiTheme.make_label(objective, "KEŞİF 0%", 11, UiTheme.COLOR_MUTED)

	# Sağ alt: gösterge paneli (hız halkası + RPM yayı + vites)
	_speedometer = Speedometer.new()
	_speedometer.position = Vector2(1002.0, 516.0)
	_speedometer.size = Vector2(260.0, 180.0)
	add_child(_speedometer)

	# Sol alt: dairesel mini harita
	_minimap = Minimap.new()
	_minimap.position = Vector2(20.0, 512.0)
	_minimap.size = Minimap.MAP_SIZE
	add_child(_minimap)

	# Alt orta: tek satırlık ipucu + etkileşim bildirimi
	_help_label = Label.new()
	_help_label.text = "WASD Sürüş  •  E İn/Bin  •  C Kokpit Kamerası  •  Space El Freni  •  V Hava Durumu  •  R Sıfırla"
	_help_label.position = Vector2(340.0, 630.0)
	_help_label.size = Vector2(600.0, 20.0)
	_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_label.add_theme_font_size_override("font_size", 11)
	_help_label.add_theme_color_override("font_color", Color(UiTheme.COLOR_MUTED, 0.75))
	add_child(_help_label)

	var prompt := UiTheme.panel_column(self, Vector2(390.0, 656.0), 500.0, UiTheme.COLOR_WARN)
	_interaction_label = UiTheme.make_label(prompt, "E: ARAÇTAN İN • WASD: ARAÇ", 15, UiTheme.COLOR_WARN)
	_interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_touch_controls = TouchControls.new()
	add_child(_touch_controls)
	_touch_controls.visible = DisplayServer.is_touchscreen_available()

func show_touch_controls() -> void:
	if _touch_controls != null:
		_touch_controls.visible = true
