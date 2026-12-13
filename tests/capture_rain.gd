extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://main.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.6).timeout
	var weather := get_first_node_in_group("weather_system")
	if weather != null:
		weather.call("set_weather", "rain")
		weather.set("rain_strength", 0.8)
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	vehicle.global_position = Vector3(-40.0, 1.2, 60.0)
	vehicle.global_rotation = Vector3(0.0, 0.6, 0.0)
	# Dust/spray shot from the chase camera while moving over grass.
	for _step in range(14):
		vehicle.linear_velocity = vehicle.global_basis.z * 11.0
		await create_timer(0.1).timeout
	await _capture("rain_dust.png")
	# Cockpit shot: wait until the wipers are mid-sweep.
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.call("set_first_person", true)
	for _wait in range(60):
		var state: Dictionary = vehicle.call("get_wiper_state")
		if float(state.get("sweep", 0.0)) > 0.35:
			break
		await create_timer(0.1).timeout
	await _capture("rain_cockpit.png")
	quit()

func _capture(file_name: String) -> void:
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/" + file_name)
	print("saved ", file_name)
