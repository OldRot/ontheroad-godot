extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(1.4).timeout
	var hud := scene.get_node("VehicleLabHUD")
	hud.call("show_touch_controls")
	await create_timer(0.4).timeout
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/touch_controls.png")
	quit()
