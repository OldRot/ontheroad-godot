extends SceneTree

func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(1.0).timeout
	var camera: Camera3D = scene.get_node("ChaseCamera")
	var vehicle: VehicleBody3D = scene.get_node("SUV")
	camera.set_process(false)
	var front_left_wheel := vehicle.get_node("Wheel3") as VehicleWheel3D
	var wheel_position := front_left_wheel.global_position
	camera.current = true
	camera.global_position = wheel_position + Vector3(3.6, 0.55, 0.15)
	camera.look_at(wheel_position + Vector3(0.0, -0.04, 0.0), Vector3.UP)
	await create_timer(0.5).timeout
	quit()
