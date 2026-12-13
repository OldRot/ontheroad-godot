extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.4).timeout
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	vehicle.call("set_first_person", true)
	await create_timer(0.5).timeout
	await _capture("fp_straight.png")
	Input.action_press("steer_left")
	await create_timer(0.9).timeout
	await _capture("fp_left.png")
	Input.action_release("steer_left")
	vehicle.set("_camera_yaw", -0.6)
	await create_timer(0.4).timeout
	await _capture("fp_right.png")
	quit()

func _capture(file_name: String) -> void:
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
