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
	var side_dir: Vector3 = vehicle.global_basis.x
	var target := origin + Vector3(0.0, 0.35, 0.0)

	await _shot(camera, origin - side_dir * 9.5 + Vector3(0.0, 1.2, 0.0), target, "doors_closed_left.png")
	await _shot(camera, origin + side_dir * 9.5 + Vector3(0.0, 1.2, 0.0), target, "doors_closed_right.png")

	doors.call("open_door", "Door_1_L")
	doors.call("open_door", "Door_2_L")
	doors.call("open_door", "Door_1_R")
	doors.call("open_door", "Door_2_R")
	await create_timer(1.0).timeout
	origin = vehicle.global_position
	side_dir = vehicle.global_basis.x
	target = origin + Vector3(0.0, 0.35, 0.0)
	await _shot(camera, origin - side_dir * 9.5 + Vector3(0.0, 1.2, 0.0), target, "doors_open_left.png")
	await _shot(camera, origin + side_dir * 9.5 + Vector3(0.0, 1.2, 0.0), target, "doors_open_right.png")
	quit()

func _shot(camera: Camera3D, pos: Vector3, target: Vector3, file_name: String) -> void:
	camera.global_position = pos
	camera.look_at(target, Vector3.UP)
	for _frame in range(5):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
