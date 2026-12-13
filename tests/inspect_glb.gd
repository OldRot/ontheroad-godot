extends SceneTree

func _initialize() -> void:
	var root_scene := Node3D.new()
	get_root().add_child(root_scene)
	for path in ["res://assets/vehicle/offroad_suv_body_high.glb", "res://assets/vehicle/offroad_suv_wheel.glb"]:
		var packed: PackedScene = load(path)
		print("[GLB] path=", path, " loaded=", packed != null)
		if packed == null:
			continue
		var root := packed.instantiate()
		root_scene.add_child(root)
		var meshes := root.find_children("*", "MeshInstance3D", true, false)
		print("[GLB] meshes=", meshes.size())
		for wanted in ["FrontBumper", "Splitter", "HeadlightLens_L", "RearBumper", "SpareTire", "SnorkelHead", "Tire", "Hub"]:
			var node := root.find_child(wanted, true, false)
			if node != null:
				var transformed: AABB = node.transform * node.get_aabb()
				print("[GLB] axis node=", wanted, " local_position=", node.position, " transformed_aabb=", transformed)
		root.queue_free()
	quit()
