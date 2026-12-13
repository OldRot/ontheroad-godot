extends SceneTree

func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(0.8).timeout
	var camera: Camera3D = scene.get_node("ChaseCamera")
	var vehicle: VehicleBody3D = scene.get_node("SUV")
	camera.current = true
	camera.global_position = vehicle.global_position + Vector3(7.8, 3.9, -8.8)
	camera.look_at(vehicle.global_position + Vector3(0, 0.45, 0), Vector3.UP)
	await create_timer(0.3).timeout
	quit()
