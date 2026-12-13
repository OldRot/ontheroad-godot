extends SceneTree

func _initialize() -> void:
	var packed_scene: PackedScene = load("res://scenes/main_menu.tscn")
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await create_timer(2.6).timeout
	var image := get_root().get_texture().get_image()
	image.save_png("res://tests/main_menu.png")
	quit()
