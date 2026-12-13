extends CanvasLayer

const WHEEL_NAMES := ["RL", "RR", "FL", "FR"]

var _vehicle: OffroadSUV
var _lab: Node
var _status_label: Label
var _transfer_label: Label
var _wheel_labels: Array[Label] = []
var _speedometer: Speedometer
var _touch_controls: TouchControls

func _ready() -> void:
	_vehicle = get_parent().get_node("SUV") as OffroadSUV
	_lab = get_parent()
	_build_hud()

func _process(_delta: float) -> void:
	if not is_instance_valid(_vehicle) or _lab == null:
		return
	var vehicle_snapshot := _vehicle.get_mechanics_snapshot()
	var lab_snapshot: Dictionary = _lab.call("get_lab_snapshot")
	var wheel_states: Array = lab_snapshot.get("wheel_states", [])
	var gear := int(vehicle_snapshot.get("gear", 0))
	var gear_text := "R" if gear < 0 else ("N" if gear == 0 else str(gear))
	if _speedometer != null:
		_speedometer.set_values(float(vehicle_snapshot.get("speed_kmh", 0.0)), float(vehicle_snapshot.get("engine_rpm", 0.0)), gear_text, _vehicle.is_handbrake_engaged())
	_status_label.text = "%s  •  %s  •  TC %s  •  DIFF %s  •  CRZ %s  •  FAR %s" % [
		str(vehicle_snapshot.get("surface", "grass")).to_upper(),
		str(vehicle_snapshot.get("drive_mode", "4WD")),
		"ON" if bool(vehicle_snapshot.get("traction_control", true)) else "OFF",
		"LOCK" if bool(vehicle_snapshot.get("diff_lock", false)) else "OPEN",
		("ON %.0f" % float(vehicle_snapshot.get("cruise_speed_kmh", 0.0))) if bool(vehicle_snapshot.get("cruise_control", false)) else "OFF",
		"ON" if bool(vehicle_snapshot.get("headlights", false)) else "OFF",
	]
	var load_transfer := float(vehicle_snapshot.get("load_transfer", 0.0))
	var transfer_direction := "NEUTRAL"
	if load_transfer > 0.01:
		transfer_direction = "REAR"
	elif load_transfer < -0.01:
		transfer_direction = "FRONT"
	_transfer_label.text = "LOAD %+.2f → %s  •  TRACTION %.2f  •  SLIP %.2f\nCORNER COST %.2f  •  ACCEL %+.2f m/s²  •  TIME %.2fs" % [
		load_transfer,
		transfer_direction,
		float(vehicle_snapshot.get("traction_factor", 0.0)),
		float(vehicle_snapshot.get("max_wheel_slip", 0.0)),
		float(vehicle_snapshot.get("cornering_grip_demand", 0.0)),
		float(vehicle_snapshot.get("longitudinal_acceleration", 0.0)),
		float(lab_snapshot.get("run_time", 0.0)),
	]
	for index in range(_wheel_labels.size()):
		if index >= wheel_states.size():
			continue
		var wheel_state: Dictionary = wheel_states[index]
		var contact_text := "CONTACT" if bool(wheel_state.get("contact", false)) else "AIRBORNE"
		_wheel_labels[index].add_theme_color_override("font_color", UiTheme.COLOR_GOOD if bool(wheel_state.get("contact", false)) else UiTheme.COLOR_WARN)
		_wheel_labels[index].text = "%s  %s  GRIP %.2f  SLIP %.2f" % [
			WHEEL_NAMES[index],
			contact_text,
			float(wheel_state.get("grip", 0.0)),
			float(wheel_state.get("slip", 0.0)),
		]

func _build_hud() -> void:
	UiTheme.vignette(self)
	# Sol üst: ince başlık şeridi
	var chip := UiTheme.panel_column(self, Vector2(16.0, 14.0), 320.0, UiTheme.COLOR_ACCENT)
	UiTheme.make_label(chip, "VEHICLE PHYSICS LAB", 13, UiTheme.COLOR_ACCENT)
	_status_label = UiTheme.make_label(chip, "ROAD  •  4WD  •  TC ON  •  DIFF OPEN", 12, UiTheme.COLOR_MUTED)

	# Sağ alt: gösterge paneli (hız halkası + RPM yayı + vites)
	_speedometer = Speedometer.new()
	_speedometer.position = Vector2(1002.0, 516.0)
	_speedometer.size = Vector2(260.0, 180.0)
	add_child(_speedometer)

	# Sol alt: telemetri paneli
	var column := UiTheme.panel_column(self, Vector2(16.0, 478.0), 460.0)
	_transfer_label = UiTheme.make_label(column, "LOAD +0.00 → NEUTRAL  •  TRACTION 0.00  •  SLIP 0.00", 13, UiTheme.COLOR_WARN)
	UiTheme.separator(column)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 2)
	column.add_child(grid)
	for wheel_name in WHEEL_NAMES:
		var wheel_label := UiTheme.make_label(grid, "%s  AIRBORNE  GRIP 0.00  SLIP 0.00" % wheel_name, 12, UiTheme.COLOR_WARN)
		_wheel_labels.append(wheel_label)
	UiTheme.separator(column)
	UiTheme.make_label(column, "WASD Sürüş  •  Space El Freni  •  R Sıfırla  •  C Kamera  •  X/L/T/B/G/Q/Z Sistemler", 11, UiTheme.COLOR_MUTED)

	_touch_controls = TouchControls.new()
	add_child(_touch_controls)
	_touch_controls.visible = DisplayServer.is_touchscreen_available()

func show_touch_controls() -> void:
	if _touch_controls != null:
		_touch_controls.visible = true
