extends SceneTree

func _initialize() -> void:
	await process_frame
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await create_timer(1.0).timeout
	var vehicle := scene.get_node("SUV") as VehicleBody3D
	var doors := vehicle.call("get_doors") as Node
	print("VEHICLE_POS ", vehicle.global_position)
	for name in ["Door_1_L", "Door_2_L", "Door_3_L", "Door_4_L", "FrontWindow_L", "RearWindow_L", "CargoWindow_L"]:
		var node := _find(scene, name)
		if node == null:
			print(name, " MISSING")
		else:
			print(name, " pos=", (node as Node3D).global_position, " parent=", (node as Node3D).get_parent().name)
	for snapshot in doors.call("get_door_snapshot"):
		print("SNAP ", snapshot)
	for name in ["Door_1_L", "Door_2_L", "Door_3_L", "Door_4_L", "Door_4_R", "Door_1_L_Inset", "FrontWindow_L", "DoorSealTop_1_L"]:
		var node := _find(scene, name)
		if node == null:
			print("AABB ", name, " MISSING")
		else:
			var world_aabb: AABB = (node as Node3D).global_transform * (node as Node3D).get_aabb()
			print("AABB ", name, " pos=", (node as Node3D).global_position, " parent=", (node as Node3D).get_parent().name, " local_aabb=", (node as Node3D).get_aabb(), " world_aabb=", world_aabb)
	for door_name in ["Door_1_L", "Door_1_R", "Door_2_L", "Door_2_R", "Door_3_L", "Door_3_R", "Door_4_L", "Door_4_R"]:
		doors.call("open_door", door_name)
	await create_timer(0.5).timeout
	for name in ["Door_1_L", "Door_2_L", "Door_3_L", "Door_4_L", "FrontWindow_L", "RearWindow_L", "CargoWindow_L"]:
		var node := _find(scene, name)
		if node != null:
			print("OPEN ", name, " pos=", (node as Node3D).global_position, " parent=", (node as Node3D).get_parent().name)
	for snapshot in doors.call("get_door_snapshot"):
		print("OPEN_SNAP ", snapshot)
	quit()

func _find(root: Node, target: String) -> Node3D:
	if root.name == target and root is Node3D:
		return root as Node3D
	for child in root.get_children():
		var found := _find(child, target)
		if found != null:
			return found
	return null
