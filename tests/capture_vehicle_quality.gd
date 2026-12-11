extends SceneTree

const OUTPUT_DIR := "res://tests/"

func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(1.2).timeout
	var camera: Camera3D = scene.get_node("ChaseCamera")
	var vehicle: VehicleBody3D = scene.get_node("SUV")
	var doors: Node = vehicle.call("get_doors") as Node
	camera.current = true

	# Closed vehicle, three-quarter view.
	doors.call("close_all_doors")
	await create_timer(0.8).timeout
	camera.global_position = vehicle.global_position + Vector3(7.2, 3.4, -7.6)
	camera.look_at(vehicle.global_position + Vector3(0.0, 0.45, 0.0), Vector3.UP)
	await _capture("vehicle_quality_closed.png")

	# Force distinct per-wheel mud levels for a close visual check.
	doors.call("close_all_doors")
	await create_timer(0.5).timeout
	var visual := vehicle.get_node_or_null("VehicleVisual") as Node
	if visual != null:
		visual.call("set_wheel_mud", 0, 1.0)
		visual.call("set_wheel_mud", 1, 0.35)
		visual.call("set_wheel_mud", 2, 0.60)
		visual.call("set_wheel_mud", 3, 0.85)
	var target_wheel: VehicleWheel3D = null
	for child in vehicle.get_children():
		if child is VehicleWheel3D:
			target_wheel = child
			break
	if target_wheel != null:
		var wheel_target := target_wheel.global_position
		camera.global_position = wheel_target + Vector3(2.1, 0.65, 2.1)
		camera.look_at(wheel_target + Vector3(0.0, 0.12, 0.0), Vector3.UP)
	await _capture("vehicle_quality_tyre_mud.png")

	# Open side and tailgate panels, rear three-quarter view.
	for door_name in ["Door_1_L", "Door_2_L", "Door_3_L", "Door_4_L", "Door_4_R"]:
		doors.call("open_door", door_name)
	await create_timer(0.9).timeout
	camera.global_position = vehicle.global_position + Vector3(7.8, 3.5, 7.9)
	camera.look_at(vehicle.global_position + Vector3(0.0, 0.55, 0.5), Vector3.UP)
	await _capture("vehicle_quality_doors_open.png")
	quit()


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_root().get_texture().get_image()
	image.save_png(OUTPUT_DIR + file_name)
