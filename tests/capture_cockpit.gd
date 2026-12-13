extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.4).timeout
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	vehicle.call("set_first_person", true)
	await create_timer(0.4).timeout
	await _capture("cockpit_idle.png")
	vehicle.call("set_headlights", true)
	vehicle.linear_velocity = vehicle.global_basis.z * 16.0
	var mechanics: Object = vehicle.get("_mechanics")
	mechanics.set("engine_rpm", 3200.0)
	await create_timer(0.45).timeout
	await _capture("cockpit_driving.png")
	quit()

func _capture(file_name: String) -> void:
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
