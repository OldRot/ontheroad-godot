extends SceneTree

func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(0.6).timeout
	var requested_weather := "rain"
	var output_path := "user://weather_capture.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not str(args[0]).begins_with("--"):
		requested_weather = str(args[0])
	if args.size() > 1 and not str(args[1]).begins_with("--"):
		output_path = str(args[1])
	var weather := scene.get_node("WeatherSystem")
	weather.call("set_weather", requested_weather)
	await create_timer(2.4).timeout
	var camera: Camera3D = scene.get_node("ChaseCamera")
	var vehicle: VehicleBody3D = scene.get_node("SUV")
	camera.set_process(false)
	camera.current = true
	camera.global_position = vehicle.global_position + Vector3(7.8, 3.9, -8.8)
	camera.look_at(vehicle.global_position + Vector3(0.0, 0.45, 0.0), Vector3.UP)
	if requested_weather == "storm":
		weather.call("trigger_lightning")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := get_root().get_texture().get_image()
	var error := image.save_png(output_path)
	if error != OK:
		push_error("Could not save weather capture: %s" % error_string(error))
	else:
		print("WEATHER_CAPTURE=", ProjectSettings.globalize_path(output_path))
	quit()
