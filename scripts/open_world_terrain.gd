class_name OpenWorldTerrain
extends Node3D

const TERRAIN_SHADER := preload("res://shaders/terrain_weather.gdshader")
const TREE_SHADER := preload("res://shaders/tree_weather.gdshader")
const WORLD_HALF_SIZE := 230.0

var _surface_materials: Array[ShaderMaterial] = []
var _tree_materials: Array[ShaderMaterial] = []

func _ready() -> void:
	name = "OpenWorldTerrain"
	_add_world_ground()
	_add_road_network()
	_add_biomes()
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

func _add_surface_box(position: Vector3, size: Vector3, color: Color, node_name: String, surface_type: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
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
	var crown := MeshInstance3D.new()
	crown.name = "WorldTreeCrown"
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.0
	crown_mesh.bottom_radius = 1.85 * scale_factor
	crown_mesh.height = 5.4 * scale_factor
	crown_mesh.radial_segments = 7
	crown.mesh = crown_mesh
	crown.position = position + Vector3(0.0, 5.2 * scale_factor, 0.0)
	crown.rotation_degrees.y = fmod(position.x * 3.0, 360.0)
	crown.material_override = _tree_material(Color(0.12, 0.30, 0.16))
	crown.add_to_group("weather_tree_mesh")
	add_child(crown)

func _tree_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TREE_SHADER
	material.set_shader_parameter("base_color", color)
	_tree_materials.append(material)
	return material
