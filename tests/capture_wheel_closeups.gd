extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.6).timeout
	var camera := scene.get_node("ChaseCamera") as Camera3D
	camera.set_process(false)
	camera.current = true
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	var wheel_fl := vehicle.get_node("Wheel3") as VehicleWheel3D
	var wheel_fr := vehicle.get_node("Wheel4") as VehicleWheel3D
	var wheel_rr := vehicle.get_node("Wheel2") as VehicleWheel3D
	var side_dir: Vector3 = vehicle.global_basis.x
	var front_dir: Vector3 = vehicle.global_basis.z

	await _shot(camera, wheel_fl.global_position + side_dir * -3.0 + front_dir * 0.7 + Vector3(0.0, 0.55, 0.0), wheel_fl.global_position, "wheel_closeup_fl_side.png")
	await _shot(camera, wheel_fl.global_position + front_dir * 2.3 + side_dir * -0.9 + Vector3(0.0, 0.25, 0.0), wheel_fl.global_position, "wheel_closeup_fl_front.png")
	await _shot(camera, wheel_rr.global_position + side_dir * 3.0 - front_dir * 0.7 + Vector3(0.0, 0.5, 0.0), wheel_rr.global_position, "wheel_closeup_rr_side.png")
	await _shot(camera, wheel_fr.global_position + side_dir * 3.0 + front_dir * 0.7 + Vector3(0.0, 0.55, 0.0), wheel_fr.global_position, "wheel_closeup_fr_side.png")
	await _shot(camera, vehicle.global_position + front_dir * 6.5 + Vector3(0.0, -0.35, 0.0), vehicle.global_position + Vector3(0.0, -0.35, 0.0), "wheel_closeup_front_both.png")
	await _shot(camera, vehicle.global_position - front_dir * 6.2 + side_dir * 2.2 + Vector3(0.0, 0.9, 0.0), vehicle.global_position + Vector3(0.0, 0.2, 0.0), "wheel_closeup_rear.png")
	var under_pos := vehicle.global_position + front_dir * 4.6 + Vector3(0.0, -0.55, 0.0)
	await _shot(camera, under_pos, vehicle.global_position + Vector3(0.0, -0.55, 0.0), "wheel_closeup_underbody.png")
	quit()

func _shot(camera: Camera3D, pos: Vector3, target: Vector3, file_name: String) -> void:
	camera.global_position = pos
	camera.look_at(target, Vector3.UP)
	for _frame in range(5):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
