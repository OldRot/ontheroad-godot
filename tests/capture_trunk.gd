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
	var doors: Node = vehicle.call("get_doors") as Node
	var origin := vehicle.global_position
	var front_dir: Vector3 = vehicle.global_basis.z
	var side_dir: Vector3 = vehicle.global_basis.x
	var rear_center := origin - front_dir * 3.17 + Vector3(0.0, 0.55, 0.0)

	await _shot(camera, origin - front_dir * 6.4 + Vector3(0.0, 1.3, 0.0), rear_center, "trunk_closed_rear.png")
	await _shot(camera, origin - front_dir * 5.0 - side_dir * 3.6 + Vector3(0.0, 1.7, 0.0), rear_center, "trunk_closed_left.png")
	await _shot(camera, origin - front_dir * 5.0 + side_dir * 3.6 + Vector3(0.0, 1.7, 0.0), rear_center, "trunk_closed_right.png")
	await _shot(camera, origin - front_dir * 3.4 + Vector3(0.0, 4.6, 0.0), rear_center, "trunk_closed_top.png")

	doors.call("open_door", "Door_4")
	await create_timer(1.2).timeout
	origin = vehicle.global_position
	front_dir = vehicle.global_basis.z
	side_dir = vehicle.global_basis.x
	rear_center = origin - front_dir * 3.17 + Vector3(0.0, 0.55, 0.0)

	await _shot(camera, origin - front_dir * 6.4 + Vector3(0.0, 1.3, 0.0), rear_center, "trunk_open_rear.png")
	await _shot(camera, origin - front_dir * 5.0 - side_dir * 3.6 + Vector3(0.0, 1.7, 0.0), rear_center, "trunk_open_left.png")
	await _shot(camera, origin - side_dir * 6.8 + Vector3(0.0, 1.1, 0.0), rear_center, "trunk_open_side.png")
	await _shot(camera, origin - front_dir * 4.4 + Vector3(0.0, 2.4, 0.0), origin - front_dir * 3.17 + Vector3(0.0, 1.45, 0.0), "trunk_open_hinge.png")
	quit()

func _shot(camera: Camera3D, pos: Vector3, target: Vector3, file_name: String) -> void:
	camera.global_position = pos
	camera.look_at(target, Vector3.UP)
	for _frame in range(5):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
