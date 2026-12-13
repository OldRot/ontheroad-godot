extends SceneTree

const OUTPUT_DIR := "res://tests/"

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(1.2).timeout
	var camera: Camera3D = scene.get_node("ChaseCamera")
	var vehicle: VehicleBody3D = scene.get_node("SUV")
	camera.current = true
	camera.global_position = vehicle.global_position + Vector3(7.2, 3.4, -7.6)
	camera.look_at(vehicle.global_position + Vector3(0.0, 0.45, 0.0), Vector3.UP)
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png(OUTPUT_DIR + "vehicle_lab.png")
	quit()
