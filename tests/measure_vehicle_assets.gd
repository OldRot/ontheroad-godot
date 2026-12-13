extends SceneTree

func _initialize() -> void:
	for path in ["res://assets/vehicle/offroad_suv_body_high.glb", "res://assets/vehicle/offroad_suv_body_lod.glb", "res://assets/vehicle/offroad_suv_wheel.glb"]:
		var packed: PackedScene = load(path)
		var root := packed.instantiate()
		var mesh_count := 0
		var triangle_count := 0
		var material_names := {}
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			mesh_count += 1
			for face in mesh.mesh.get_faces():
				triangle_count += 1
			for surface_index in range(mesh.mesh.get_surface_count()):
				var surface := mesh.mesh.surface_get_material(surface_index)
				if surface != null:
					material_names[surface.resource_name] = true
		print("[ASSET] path=", path, " meshes=", mesh_count, " triangles=", triangle_count, " materials=", material_names.keys())
		root.free()
	quit()
