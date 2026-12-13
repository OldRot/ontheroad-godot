extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.4).timeout
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	var camera := scene.get_node("ChaseCamera") as Camera3D
	camera.set_process(false)

	# External view through the open driver door.
	var doors: Node = vehicle.call("get_doors")
	doors.call("open_door", "Door_1_L")
	await create_timer(0.9).timeout
	var spinner := vehicle.find_child("SteeringSpinner", true, false) as Node3D
	var wheel_pos := spinner.global_position if spinner != null else vehicle.global_position
	var side_dir: Vector3 = vehicle.global_basis.x
	var front_dir: Vector3 = vehicle.global_basis.z
	camera.current = true
	await _shot(camera, wheel_pos - side_dir * 2.6 + front_dir * 0.4 + Vector3(0.0, 0.75, 0.0), wheel_pos, "wheel_detail_external.png")

	# Driver view looking down at the wheel.
	doors.call("close_door", "Door_1_L")
	vehicle.call("set_first_person", true)
	vehicle.set("_camera_pitch", -0.55)
	await create_timer(0.4).timeout
	await _capture("wheel_detail_down.png")

	vehicle.set("_camera_pitch", -0.16)
	Input.action_press("steer_left")
	await create_timer(0.8).timeout
	await _capture("wheel_detail_left.png")
	Input.action_release("steer_left")
	quit()

func _shot(camera: Camera3D, pos: Vector3, target: Vector3, file_name: String) -> void:
	camera.global_position = pos
	camera.look_at(target, Vector3.UP)
	for _frame in range(5):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)

func _capture(file_name: String) -> void:
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
