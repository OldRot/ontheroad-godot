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
	var weather: WeatherSystem = scene.get_node("WeatherSystem")
	weather.day_night_cycle.set_time_of_day(8.5)
	vehicle.global_position = Vector3(0.0, 2.2, 96.0)
	vehicle.global_rotation = Vector3.ZERO
	camera.current = true
	camera.global_position = vehicle.global_position + Vector3(26.0, 17.0, 34.0)
	camera.look_at(vehicle.global_position + Vector3(0.0, -1.0, -42.0), Vector3.UP)
	await create_timer(0.8).timeout
	await _capture("open_world_day.png")

	weather.day_night_cycle.set_time_of_day(22.0)
	vehicle.global_position = Vector3(-72.0, 2.2, -52.0)
	camera.global_position = vehicle.global_position + Vector3(18.0, 10.0, 24.0)
	camera.look_at(vehicle.global_position + Vector3(-18.0, 3.0, -22.0), Vector3.UP)
	await create_timer(0.8).timeout
	await _capture("open_world_night.png")
	quit()

func _capture(file_name: String) -> void:
	for _frame in range(4):
		await process_frame
	var image := get_root().get_texture().get_image()
	image.save_png(OUTPUT_DIR + file_name)
