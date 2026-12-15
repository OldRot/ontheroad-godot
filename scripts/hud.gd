extends CanvasLayer

var _speedometer: Speedometer
var _status_label: Label
var _weather_label: Label
var _weather: WeatherSystem
var _help_label: Label
var _interaction_label: Label
var _warning_label: Label
var _warning_cache := ""
var _service_available := false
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
		_service_available = bool(world_snapshot.get("service_available", false))
		if _minimap != null:
			_minimap.set_world_snapshot(world_snapshot)
	_update_warnings(snapshot, fuel, damage)

func _update_warnings(snapshot: Dictionary, fuel: float, damage: float) -> void:
	if _warning_label == null:
		return
	var warnings: Array[String] = []
	if bool(snapshot.get("engine_stalled", false)):
		warnings.append("YAKIT BİTTİ")
	elif fuel < 12.0:
		warnings.append("YAKIT AZ")
	if bool(snapshot.get("temperature_warning", false)):
		warnings.append("MOTOR AŞIRI ISINDI")
	if damage >= 0.65:
		warnings.append("AĞIR HASAR")
	var punctures := 0
	for wheel_state in _vehicle.get_wheel_states():
		if bool(wheel_state.get("punctured", false)):
			punctures += 1
	if punctures > 0:
		warnings.append("PATLAK LASTİK x%d" % punctures)
	if _service_available:
		warnings.append("SERVİS NOKTASI")
	var text := " • ".join(warnings)
	if text == _warning_cache:
		return
	_warning_cache = text
	_warning_label.text = text
	_warning_label.add_theme_color_override(
		"font_color",
		UiTheme.COLOR_DANGER if warnings.size() > 0 else UiTheme.COLOR_WARN
	)


func _build_hud() -> void:
	UiTheme.vignette(self)
	# Sağ üst: ince durum şeridi (saat/hava + araç parametreleri)
	var status_chip := UiTheme.panel_column(self, Vector2(964.0, 14.0), 300.0, Color(0.42, 0.50, 0.55, 0.40))
	_weather_label = UiTheme.make_label(status_chip, "08:00 • DAY • WIND 0.4 • RAIN 0%", 12, UiTheme.COLOR_TEXT)
	_status_label = UiTheme.make_label(status_chip, "4WD • DIFF OPEN • TC ON • ABS ON", 11, UiTheme.COLOR_MUTED)

	# Sağ üst: sürüş uyarıları (yakıt, ısı, hasar, lastik, servis)
	_warning_label = Label.new()
	_warning_label.position = Vector2(964.0, 68.0)
	_warning_label.size = Vector2(300.0, 18.0)
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_warning_label.add_theme_font_size_override("font_size", 13)
	_warning_label.add_theme_color_override("font_color", UiTheme.COLOR_DANGER)
	add_child(_warning_label)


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
