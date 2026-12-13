extends CanvasLayer

const WHEEL_NAMES := ["RL", "RR", "FL", "FR"]

var _vehicle: OffroadSUV
var _lab: Node
var _status_label: Label
var _transfer_label: Label
var _wheel_labels: Array[Label] = []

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
		_wheel_labels[index].text = "%s  %s  GRIP %.2f  SLIP %.2f" % [
			WHEEL_NAMES[index],
			contact_text,
			float(wheel_state.get("grip", 0.0)),
			float(wheel_state.get("slip", 0.0)),
		]

func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(390.0, 0.0)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	margin.add_child(column)

	var title := Label.new()
	title.text = "VEHICLE PHYSICS LAB"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.42, 0.88, 1.0))
	column.add_child(title)

	_status_label = Label.new()
	_status_label.text = "000 km/h  •  GEAR N  •  850 RPM"
	_status_label.add_theme_font_size_override("font_size", 16)
	column.add_child(_status_label)

	_transfer_label = Label.new()
	_transfer_label.text = "LOAD +0.00 → NEUTRAL  •  TRACTION 0.00  •  SLIP 0.00"
	_transfer_label.add_theme_font_size_override("font_size", 14)
	_transfer_label.add_theme_color_override("font_color", Color(0.92, 0.82, 0.42))
	column.add_child(_transfer_label)

	for wheel_name in WHEEL_NAMES:
		var wheel_label := Label.new()
		wheel_label.text = "%s  AIRBORNE  GRIP 0.00  SLIP 0.00" % wheel_name
		wheel_label.add_theme_font_size_override("font_size", 13)
		column.add_child(wheel_label)
		_wheel_labels.append(wheel_label)

	var help := Label.new()
	help.text = "WASD/Arrows: Drive  •  Space: Handbrake  •  R: Reset\nX: Drive  •  L: Diff  •  T: TC  •  B: ABS  •  G: Manual  •  Q/Z: Shift"
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color(0.72, 0.76, 0.78))
	column.add_child(help)
