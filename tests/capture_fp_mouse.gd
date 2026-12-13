extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.4).timeout
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	vehicle.call("set_first_person", true)
	await create_timer(0.4).timeout
	await _capture("fp_mouse_center.png")

	_send_motion(Vector2(500.0, 0.0))
	await create_timer(0.35).timeout
	await _capture("fp_mouse_right.png")

	vehicle.set("_camera_yaw", 0.0)
	vehicle.set("_camera_pitch", -0.16)
	await create_timer(0.25).timeout
	_send_motion(Vector2(-500.0, 0.0))
	await create_timer(0.35).timeout
	await _capture("fp_mouse_left.png")

	vehicle.set("_camera_yaw", 0.0)
	vehicle.set("_camera_pitch", -0.16)
	await create_timer(0.25).timeout
	_send_motion(Vector2(0.0, -400.0))
	await create_timer(0.35).timeout
	await _capture("fp_mouse_up.png")

	vehicle.set("_camera_yaw", 0.0)
	vehicle.set("_camera_pitch", -0.16)
	await create_timer(0.25).timeout
	_send_motion(Vector2(0.0, 400.0))
	await create_timer(0.35).timeout
	await _capture("fp_mouse_down.png")
	quit()

func _send_motion(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	Input.parse_input_event(event)

func _capture(file_name: String) -> void:
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
