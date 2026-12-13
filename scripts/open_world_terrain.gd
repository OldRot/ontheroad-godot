class_name OpenWorldTerrain
extends Node3D

const ROCK_SCENE := preload("res://scenes/rock.tscn")
const TERRAIN_SHADER := preload("res://shaders/terrain_weather.gdshader")
const TREE_SHADER := preload("res://shaders/tree_weather.gdshader")
const WORLD_HALF_SIZE := 230.0

var _surface_materials: Array[ShaderMaterial] = []
var _tree_materials: Array[ShaderMaterial] = []

func _ready() -> void:
	name = "OpenWorldTerrain"
	_add_world_ground()
	_add_road_network()
	_add_road_dashes()
	_add_biomes()
	_add_hills()
	_add_pond()
	_add_landmark_structures()
	_add_grass_tufts()
	_add_rocks_and_bushes()
	_add_forest_clusters()
	_add_boundary_markers()

func _add_world_ground() -> void:
	_add_surface_box(Vector3(0.0, -0.75, 0.0), Vector3(WORLD_HALF_SIZE * 2.0, 0.8, WORLD_HALF_SIZE * 2.0), Color(0.25, 0.34, 0.18), "WorldGround", "grass")

func _add_road_network() -> void:
	_add_road(Vector3(0.0, 0.08, 0.0), Vector2(18.0, 360.0))
	_add_road(Vector3(0.0, 0.085, 0.0), Vector2(360.0, 18.0))
	_add_road(Vector3(-88.0, 0.09, -58.0), Vector2(12.0, 260.0))
	_add_road(Vector3(92.0, 0.095, 54.0), Vector2(250.0, 12.0))
	_add_road(Vector3(-130.0, 0.1, 64.0), Vector2(230.0, 10.0))
	_add_road(Vector3(30.0, 0.105, 138.0), Vector2(10.0, 170.0))

func _add_biomes() -> void:
	_add_surface_box(Vector3(118.0, 0.10, 58.0), Vector3(62.0, 0.18, 48.0), Color(0.18, 0.42, 0.46), "BlueMeadow", "grass")
	_add_surface_box(Vector3(-132.0, 0.12, 74.0), Vector3(72.0, 0.22, 38.0), Color(0.42, 0.18, 0.12), "RedCanyon", "mud")
	_add_surface_box(Vector3(-92.0, 0.16, -74.0), Vector3(34.0, 0.30, 34.0), Color(0.32, 0.30, 0.27), "SunkenTowerGround", "rock")
	_add_surface_box(Vector3(162.0, 0.14, -12.0), Vector3(48.0, 0.24, 28.0), Color(0.48, 0.38, 0.20), "DryRiver", "rock")
	_add_surface_box(Vector3(-58.0, 0.12, 152.0), Vector3(52.0, 0.20, 42.0), Color(0.25, 0.31, 0.20), "ForestVillage", "grass")
	_add_surface_box(Vector3(88.0, 0.13, -82.0), Vector3(40.0, 0.22, 34.0), Color(0.38, 0.34, 0.22), "CampGround", "grass")

func _add_landmark_structures() -> void:
	_add_antenna_site()
	_add_station_site()

func _add_antenna_site() -> void:
	var position := Vector3(34.0, 0.0, 142.0)
	_add_surface_box(position + Vector3(0.0, 0.12, 0.0), Vector3(22.0, 0.18, 22.0), Color(0.38, 0.36, 0.33), "AntennaPad", "rock")
	var root := Node3D.new()
	root.name = "EskiAntenStructure"
	root.position = position
	add_child(root)
	_add_visual_box(root, "AntennaBase", Vector3(2.6, 1.0, 2.6), Vector3(0.0, 0.5, 0.0), Color(0.45, 0.44, 0.40), true)
	_add_visual_box(root, "AntennaMast", Vector3(0.35, 14.0, 0.35), Vector3(0.0, 8.0, 0.0), Color(0.30, 0.31, 0.33), true)
	_add_visual_box(root, "AntennaCrossarmLow", Vector3(5.0, 0.22, 0.22), Vector3(0.0, 11.0, 0.0), Color(0.35, 0.36, 0.38))
	_add_visual_box(root, "AntennaCrossarmMid", Vector3(4.0, 0.22, 0.22), Vector3(0.0, 12.8, 0.0), Color(0.35, 0.36, 0.38))
	_add_visual_box(root, "AntennaCrossarmHigh", Vector3(3.0, 0.22, 0.22), Vector3(0.0, 14.4, 0.0), Color(0.35, 0.36, 0.38))
	_add_visual_box(root, "AntennaBeacon", Vector3(0.5, 0.5, 0.5), Vector3(0.0, 15.3, 0.0), Color(0.90, 0.25, 0.15), false, 2.0)

func _add_station_site() -> void:
	var position := Vector3(-168.0, 0.0, -14.0)
	_add_surface_box(position + Vector3(0.0, 0.12, 0.0), Vector3(26.0, 0.18, 22.0), Color(0.32, 0.32, 0.31), "StationPad", "road")
	var root := Node3D.new()
	root.name = "HaritaIstasyonuStructure"
	root.position = position
	add_child(root)
	_add_visual_box(root, "StationPlatform", Vector3(10.0, 0.6, 6.0), Vector3(0.0, 0.3, 0.0), Color(0.42, 0.40, 0.36), true)
	_add_visual_box(root, "StationBackWall", Vector3(10.0, 3.2, 0.4), Vector3(0.0, 2.2, -2.8), Color(0.48, 0.38, 0.26), true)
	for corner in [Vector3(-4.6, 0.0, 2.6), Vector3(4.6, 0.0, 2.6), Vector3(-4.6, 0.0, -2.6), Vector3(4.6, 0.0, -2.6)]:
		_add_visual_box(root, "StationPost", Vector3(0.35, 3.4, 0.35), corner + Vector3(0.0, 2.3, 0.0), Color(0.36, 0.27, 0.18), true)
	_add_visual_box(root, "StationRoof", Vector3(11.0, 0.3, 7.0), Vector3(0.0, 4.15, 0.0), Color(0.55, 0.32, 0.20), true)
	_add_visual_box(root, "StationSignPost", Vector3(0.25, 2.4, 0.25), Vector3(7.5, 1.2, 4.5), Color(0.36, 0.27, 0.18), true)
	_add_visual_box(root, "StationSignBoard", Vector3(2.2, 0.9, 0.12), Vector3(7.5, 2.2, 4.5), Color(0.85, 0.68, 0.28))

func _add_visual_box(parent: Node3D, box_name: String, size: Vector3, offset: Vector3, color: Color, collide := false, emission_energy := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = offset
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission_energy
	instance.material_override = material
	parent.add_child(instance)
	if collide:
		var body := StaticBody3D.new()
		body.name = box_name + "Collision"
		body.position = offset
		body.collision_layer = 2
		body.collision_mask = 1
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		parent.add_child(body)
	return instance

func _add_road_dashes() -> void:
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.18, 0.02, 2.2)
	var dash_material := StandardMaterial3D.new()
	dash_material.albedo_color = Color(0.85, 0.78, 0.45)
	dash_material.roughness = 0.7
	for step_index in range(-14, 15):
		if step_index == 0:
			continue
		for axis in [0, 1]:
			var dash := MeshInstance3D.new()
			dash.mesh = dash_mesh
			dash.material_override = dash_material
			if axis == 0:
				dash.position = Vector3(0.0, 0.19, float(step_index) * 12.0)
			else:
				dash.position = Vector3(float(step_index) * 12.0, 0.19, 0.0)
				dash.rotation.y = PI * 0.5
			add_child(dash)

func _add_hills() -> void:
	_add_hill_dome(Vector3(-170.0, 0.0, -140.0), 42.0, 0.20, Color(0.30, 0.37, 0.22), "grass")
	_add_hill_dome(Vector3(180.0, 0.0, -60.0), 38.0, 0.22, Color(0.34, 0.35, 0.28), "rock")
	_add_hill_dome(Vector3(60.0, 0.0, -190.0), 45.0, 0.19, Color(0.30, 0.37, 0.22), "grass")
	_add_hill_dome(Vector3(-60.0, 0.0, 190.0), 42.0, 0.20, Color(0.32, 0.36, 0.24), "grass")
	_add_hill_dome(Vector3(190.0, 0.0, 120.0), 36.0, 0.21, Color(0.35, 0.34, 0.27), "rock")
	_add_hill_dome(Vector3(-190.0, 0.0, 90.0), 36.0, 0.20, Color(0.30, 0.37, 0.22), "grass")

func _add_hill_dome(position: Vector3, radius: float, height_scale: float, color: Color, surface_type: String) -> void:
	var body := StaticBody3D.new()
	body.name = "HillDome"
	body.position = Vector3(position.x, -radius * height_scale * 0.55, position.z)
	body.scale = Vector3(1.0, height_scale, 0.85)
	body.collision_layer = 2
	body.collision_mask = 1
	body.set_meta("surface_type", surface_type)
	body.set_meta("base_friction", SurfaceProfile.get_physics_friction(surface_type))
	body.add_to_group("weather_terrain_body")
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = SurfaceProfile.get_physics_friction(surface_type)
	physics_material.rough = true
	body.physics_material_override = physics_material
	var mesh_instance := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = radius
	sphere_mesh.height = radius * 2.0
	sphere_mesh.radial_segments = 20
	sphere_mesh.rings = 10
	mesh_instance.mesh = sphere_mesh
	mesh_instance.material_override = _surface_material(color, surface_type)
	mesh_instance.add_to_group("weather_surface_mesh")
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = radius
	collision.shape = sphere_shape
	body.add_child(collision)
	add_child(body)

func _add_pond() -> void:
	var mud_ring := MeshInstance3D.new()
	var mud_mesh := CylinderMesh.new()
	mud_mesh.top_radius = 10.5
	mud_mesh.bottom_radius = 10.5
	mud_mesh.height = 0.08
	mud_mesh.radial_segments = 24
	mud_ring.mesh = mud_mesh
	mud_ring.position = Vector3(104.0, 0.20, 72.0)
	mud_ring.material_override = _surface_material(Color(0.30, 0.22, 0.14), "mud")
	add_child(mud_ring)
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.15, 0.35, 0.45)
	water_mat.metallic = 0.85
	water_mat.roughness = 0.12
	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 9.0
	pond_mesh.bottom_radius = 9.0
	pond_mesh.height = 0.12
	pond_mesh.radial_segments = 24
	pond.mesh = pond_mesh
	pond.position = Vector3(104.0, 0.24, 72.0)
	pond.material_override = water_mat
	add_child(pond)

func _add_rocks_and_bushes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var landmarks := OpenWorldMap.new().get_landmarks()
	var placed_rocks := 0
	var attempts := 0
	while placed_rocks < 26 and attempts < 300:
		attempts += 1
		var pos := Vector3(rng.randf_range(-215.0, 215.0), 0.0, rng.randf_range(-215.0, 215.0))
		if absf(pos.x) < 12.0 or absf(pos.z) < 12.0:
			continue
		var near_landmark := false
		for landmark in landmarks:
			if pos.distance_to(landmark.get("position", Vector3.ZERO)) < 24.0:
				near_landmark = true
				break
		if near_landmark:
			continue
		var rock := ROCK_SCENE.instantiate()
		var rock_scale := rng.randf_range(0.7, 1.6)
		rock.scale = Vector3(rock_scale, rock_scale, rock_scale)
		rock.position = Vector3(pos.x, 0.35 * rock_scale, pos.z)
		rock.rotation.y = rng.randf_range(0.0, TAU)
		add_child(rock)
		placed_rocks += 1
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.55
	bush_mesh.height = 1.1
	bush_mesh.radial_segments = 8
	bush_mesh.rings = 4
	var bush_materials := [_tree_material(Color(0.14, 0.28, 0.13)), _tree_material(Color(0.19, 0.33, 0.16))]
	var placed_bushes := 0
	attempts = 0
	while placed_bushes < 70 and attempts < 400:
		attempts += 1
		var bush_pos := Vector3(rng.randf_range(-215.0, 215.0), 0.30, rng.randf_range(-215.0, 215.0))
		if absf(bush_pos.x) < 11.0 or absf(bush_pos.z) < 11.0:
			continue
		var bush := MeshInstance3D.new()
		bush.mesh = bush_mesh
		bush.position = bush_pos
		bush.scale = Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.5, 0.8), rng.randf_range(0.8, 1.5))
		bush.rotation.y = rng.randf_range(0.0, TAU)
		bush.material_override = bush_materials[placed_bushes % bush_materials.size()]
		bush.add_to_group("weather_tree_mesh")
		add_child(bush)
		placed_bushes += 1

func _add_grass_tufts() -> void:
	var tuft_mesh := SphereMesh.new()
	tuft_mesh.radius = 0.5
	tuft_mesh.height = 1.0
	tuft_mesh.radial_segments = 8
	tuft_mesh.rings = 4
	var tuft_materials := [
		_tree_material(Color(0.16, 0.30, 0.14)),
		_tree_material(Color(0.22, 0.36, 0.17)),
		_tree_material(Color(0.13, 0.25, 0.12)),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for index in range(130):
		var x := rng.randf_range(-215.0, 215.0)
		var z := rng.randf_range(-215.0, 215.0)
		if absf(x) < 11.0 or absf(z) < 11.0:
			continue
		var tuft := MeshInstance3D.new()
		tuft.mesh = tuft_mesh
		tuft.position = Vector3(x, 0.12, z)
		tuft.scale = Vector3(rng.randf_range(0.6, 1.2), 0.55, rng.randf_range(0.6, 1.2))
		tuft.rotation.y = rng.randf_range(0.0, TAU)
		tuft.material_override = tuft_materials[index % tuft_materials.size()]
		add_child(tuft)

func _add_forest_clusters() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 74123
	var clusters := [
		Vector3(-178.0, 0.0, -148.0), Vector3(152.0, 0.0, 142.0),
		Vector3(172.0, 0.0, -118.0), Vector3(-160.0, 0.0, 158.0),
		Vector3(62.0, 0.0, -172.0), Vector3(-72.0, 0.0, 192.0),
	]
	for cluster in clusters:
		for index in range(14):
			var offset := Vector3(rng.randf_range(-22.0, 22.0), 0.0, rng.randf_range(-22.0, 22.0))
			_add_tree(cluster + offset, rng.randf_range(0.8, 1.5))

func _add_boundary_markers() -> void:
	for side in [-1.0, 1.0]:
		_add_surface_box(Vector3(side * (WORLD_HALF_SIZE - 4.0), 1.5, 0.0), Vector3(6.0, 3.0, WORLD_HALF_SIZE * 2.0), Color(0.22, 0.20, 0.18), "WorldBoundaryX", "rock")
		_add_surface_box(Vector3(0.0, 1.5, side * (WORLD_HALF_SIZE - 4.0)), Vector3(WORLD_HALF_SIZE * 2.0, 3.0, 6.0), Color(0.22, 0.20, 0.18), "WorldBoundaryZ", "rock")

func _add_road(position: Vector3, size: Vector2) -> void:
	_add_surface_box(position, Vector3(size.x, 0.14, size.y), Color(0.20, 0.21, 0.20), "WorldRoad", "road")

func _add_surface_box(position: Vector3, size: Vector3, color: Color, node_name: String, surface_type: String, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	body.rotation_degrees = rotation_degrees
	body.collision_layer = 2
	body.collision_mask = 1
	body.set_meta("surface_type", surface_type)
	body.set_meta("base_friction", SurfaceProfile.get_physics_friction(surface_type))
	body.add_to_group("weather_terrain_body")
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _surface_material(color, surface_type)
	mesh_instance.add_to_group("weather_surface_mesh")
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = SurfaceProfile.get_physics_friction(surface_type)
	physics_material.rough = true
	body.physics_material_override = physics_material
	add_child(body)

func _surface_material(color: Color, surface_type: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("secondary_color", color.lightened(0.12) if surface_type != "mud" else color.darkened(0.04))
	var type_value := 0.0
	if surface_type == "road": type_value = 1.0
	elif surface_type == "mud": type_value = 2.0
	elif surface_type == "rock": type_value = 3.0
	material.set_shader_parameter("surface_type", type_value)
	material.set_shader_parameter("roughness_value", 0.48 if surface_type == "road" else 0.96)
	_surface_materials.append(material)
	return material

func _add_tree(position: Vector3, scale_factor: float) -> void:
	var trunk := MeshInstance3D.new()
	trunk.name = "WorldTreeTrunk"
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18 * scale_factor
	trunk_mesh.bottom_radius = 0.30 * scale_factor
	trunk_mesh.height = 3.8 * scale_factor
	trunk_mesh.radial_segments = 7
	trunk.mesh = trunk_mesh
	trunk.position = position + Vector3(0.0, 1.9 * scale_factor, 0.0)
	trunk.material_override = _tree_material(Color(0.27, 0.18, 0.11))
	trunk.add_to_group("weather_tree_mesh")
	add_child(trunk)
	var crown_offsets := [
		Vector3(0.0, 5.2, 0.0), Vector3(0.9, 4.4, 0.3), Vector3(-0.85, 4.6, -0.25), Vector3(0.1, 6.1, -0.4),
	]
	var crown_radii := [1.7, 1.15, 1.0, 0.9]
	for blob_index in range(crown_offsets.size()):
		var crown := MeshInstance3D.new()
		crown.name = "WorldTreeCrown"
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = crown_radii[blob_index] * scale_factor
		crown_mesh.height = crown_radii[blob_index] * 2.0 * scale_factor
		crown_mesh.radial_segments = 10
		crown_mesh.rings = 6
		crown.mesh = crown_mesh
		crown.position = position + crown_offsets[blob_index] * scale_factor
		crown.scale = Vector3(1.0, 0.82, 1.0)
		crown.rotation_degrees.y = fmod(position.x * 3.0 + float(blob_index) * 40.0, 360.0)
		crown.material_override = _tree_material(Color(0.12, 0.30, 0.16).lightened(float(blob_index) * 0.03))
		crown.add_to_group("weather_tree_mesh")
		add_child(crown)

func _tree_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TREE_SHADER
	material.set_shader_parameter("base_color", color)
	_tree_materials.append(material)
	return material
