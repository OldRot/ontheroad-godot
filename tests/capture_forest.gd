extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://main.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.6).timeout
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	vehicle.global_position = Vector3(-92.0, 1.2, 156.0)
	vehicle.global_rotation = Vector3(0.0, -0.85, 0.0)
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	await create_timer(1.6).timeout
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/forest_zone.png")
	quit()
