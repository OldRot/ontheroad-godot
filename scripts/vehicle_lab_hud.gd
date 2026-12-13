extends CanvasLayer

const WHEEL_NAMES := ["RL", "RR", "FL", "FR"]

var _vehicle: OffroadSUV
var _lab: Node
var _status_label: Label
var _transfer_label: Label
var _wheel_labels: Array[Label] = []
var _rpm_bar: ProgressBar
var _rpm_fill: StyleBoxFlat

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
	_status_label.text = "%03d km/h  •  GEAR %s  •  %d RPM\nSURFACE %s  •  %s  •  TC %s  •  DIFF %s" % [
		roundi(float(vehicle_snapshot.get("speed_kmh", 0.0))),
		gear_text,
		roundi(float(vehicle_snapshot.get("engine_rpm", 0.0))),
		str(vehicle_snapshot.get("surface", "grass")).to_upper(),
		str(vehicle_snapshot.get("drive_mode", "4WD")),
		"ON" if bool(vehicle_snapshot.get("traction_control", true)) else "OFF",
		"LOCK" if bool(vehicle_snapshot.get("diff_lock", false)) else "OPEN",
	]
	var rpm := float(vehicle_snapshot.get("engine_rpm", 0.0))
	if _rpm_bar != null:
		_rpm_bar.value = rpm
		_rpm_fill.bg_color = UiTheme.COLOR_WARN if rpm >= 3150.0 else UiTheme.COLOR_ACCENT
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
	var column := UiTheme.panel_column(self, Vector2(16.0, 16.0), 408.0, UiTheme.COLOR_ACCENT)
	UiTheme.make_label(column, "VEHICLE PHYSICS LAB", 22, UiTheme.COLOR_ACCENT)
	UiTheme.separator(column, UiTheme.COLOR_ACCENT)

	_status_label = UiTheme.make_label(column, "000 km/h  •  GEAR N  •  850 RPM", 17, UiTheme.COLOR_TEXT)
	_rpm_bar = ProgressBar.new()
	_rpm_bar.min_value = 0.0
	_rpm_bar.max_value = 4200.0
	_rpm_bar.value = 850.0
	_rpm_bar.show_percentage = false
	_rpm_bar.custom_minimum_size = Vector2(0.0, 10.0)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.10, 0.14, 0.17, 0.95)
	bar_bg.set_corner_radius_all(5)
	_rpm_fill = StyleBoxFlat.new()
	_rpm_fill.bg_color = UiTheme.COLOR_ACCENT
	_rpm_fill.set_corner_radius_all(5)
	_rpm_bar.add_theme_stylebox_override("background", bar_bg)
	_rpm_bar.add_theme_stylebox_override("fill", _rpm_fill)
	column.add_child(_rpm_bar)

	_transfer_label = UiTheme.make_label(column, "LOAD +0.00 → NEUTRAL  •  TRACTION 0.00  •  SLIP 0.00", 14, UiTheme.COLOR_WARN)

	UiTheme.separator(column)
	for wheel_name in WHEEL_NAMES:
		var wheel_label := UiTheme.make_label(column, "%s  AIRBORNE  GRIP 0.00  SLIP 0.00" % wheel_name, 13, UiTheme.COLOR_WARN)
		_wheel_labels.append(wheel_label)

	UiTheme.separator(column)
	UiTheme.make_label(column, "WASD/Oklar: Sürüş  •  Space: El freni  •  R: Sıfırla\nX: Sürüş modu  •  L: Diferansiyel  •  T: Çekiş  •  B: ABS  •  G: Manuel  •  Q/Z: Vites", 11, UiTheme.COLOR_MUTED)
