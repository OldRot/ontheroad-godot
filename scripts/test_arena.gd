extends Node3D

const ROCK_SCENE := preload("res://scenes/rock.tscn")
const TERRAIN_SHADER := preload("res://shaders/terrain_weather.gdshader")
const TREE_SHADER := preload("res://shaders/tree_weather.gdshader")
const TREE_PINE := preload("res://assets/trees/tree_pine.glb")
const TREE_OAK := preload("res://assets/trees/tree_oak.glb")
const TREE_BIRCH := preload("res://assets/trees/tree_birch.glb")
const TREE_MAPLE := preload("res://assets/trees/tree_maple.glb")
const TREE_SPRUCE := preload("res://assets/trees/tree_spruce.glb")
const TREE_CYPRESS := preload("res://assets/trees/tree_cypress.glb")
const TREE_POPLAR := preload("res://assets/trees/tree_poplar.glb")
const TREE_WILLOW := preload("res://assets/trees/tree_willow.glb")
const TREE_LINDEN := preload("res://assets/trees/tree_linden.glb")
const TREE_BEECH := preload("res://assets/trees/tree_beech.glb")
const TREE_ELM := preload("res://assets/trees/tree_elm.glb")
const TREE_CHESTNUT := preload("res://assets/trees/tree_chestnut.glb")
const TREE_PALM := preload("res://assets/trees/tree_palm.glb")
const TREE_CHERRY := preload("res://assets/trees/tree_cherry.glb")

func _ready() -> void:
	_add_ground()
	_add_road()
	_add_hill()
	_add_mud()
	_add_rocks()
	_add_trees()
	_add_grass_tufts()
	_add_backdrop_hills()
	_add_forest_edge()
	_add_markers()

func _add_ground() -> void:
	_add_static_box(
		Vector3(0.0, -0.35, 0.0),
		Vector3(110.0, 0.7, 150.0),
		Color(0.33, 0.39, 0.22),
		"Ground",
		"grass"
	)

func _add_road() -> void:
	_add_static_box(
		Vector3(0.0, 0.03, 5.0),
		Vector3(14.0, 0.12, 105.0),
		Color(0.24, 0.25, 0.23),
		"PackedRoad",
		"road"
	)

func _add_hill() -> void:
	var hill := _add_static_box(
		Vector3(0.0, 0.85, -28.0),
		Vector3(28.0, 1.5, 24.0),
		Color(0.38, 0.43, 0.25),
		"Hill"
	)
	hill.rotation_degrees = Vector3(10.0, 0.0, 0.0)

func _add_mud() -> void:
	_add_static_box(
		Vector3(13.0, 0.07, 12.0),
		Vector3(18.0, 0.16, 20.0),
		Color(0.25, 0.19, 0.12),
		"Mud",
		"mud"
	)

func _add_rocks() -> void:
	var rock_positions := [
		Vector3(-15.0, 0.65, -7.0),
		Vector3(-11.0, 0.45, -12.0),
		Vector3(-18.0, 0.85, -16.0),
		Vector3(15.0, 0.55, -9.0),
		Vector3(19.0, 0.75, -13.0),
		Vector3(17.0, 0.40, -18.0),
	]
	for index in range(rock_positions.size()):
		var rock := ROCK_SCENE.instantiate()
		rock.position = rock_positions[index]
		rock.rotation_degrees = Vector3(
			float(index % 3) * 7.0,
			fmod(float(index * 47), 360.0),
			float(index % 2) * 5.0
		)
		rock.set_meta("surface_type", "rock")
		add_child(rock)

func _add_trees() -> void:
	var tree_positions := [
		Vector3(-28.0, 0.0, 25.0), Vector3(-31.0, 0.0, 8.0),
		Vector3(-26.0, 0.0, -18.0), Vector3(-35.0, 0.0, -36.0),
		Vector3(28.0, 0.0, 28.0), Vector3(31.0, 0.0, 4.0),
		Vector3(26.0, 0.0, -22.0), Vector3(36.0, 0.0, -42.0),
	]
	for index in range(tree_positions.size()):
		_add_tree(tree_positions[index], index)

func _add_tree(position: Vector3, index: int) -> void:
	var tree_scenes := [TREE_OAK, TREE_PINE, TREE_BIRCH, TREE_MAPLE, TREE_SPRUCE, TREE_CYPRESS, TREE_POPLAR, TREE_WILLOW, TREE_LINDEN, TREE_BEECH, TREE_ELM, TREE_CHESTNUT, TREE_PALM, TREE_CHERRY]
	var tree: Node3D = tree_scenes[index % tree_scenes.size()].instantiate()
	tree.position = position
	tree.rotation.y = float(index) * 0.7
	var tree_scale := 0.9 + 0.25 * fmod(float(index) * 0.37, 1.0)
	tree.scale = Vector3.ONE * tree_scale
	var trunk_body := StaticBody3D.new()
	trunk_body.collision_layer = 2
	trunk_body.collision_mask = 1
	var trunk_shape := CollisionShape3D.new()
	var trunk_cylinder := CylinderShape3D.new()
	trunk_cylinder.radius = 0.30
	trunk_cylinder.height = 3.4
	trunk_shape.shape = trunk_cylinder
	trunk_shape.position = Vector3(0.0, 1.7, 0.0)
	trunk_body.add_child(trunk_shape)
	tree.add_child(trunk_body)
	add_child(tree)

func _add_forest_edge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	for index in range(10):
		var pos := Vector3(rng.randf_range(-46.0, -27.0), 0.0, rng.randf_range(-38.0, -16.0))
		_add_tree(pos, 4 + index)

func _add_grass_tufts() -> void:
	var tuft_mesh := SphereMesh.new()
	tuft_mesh.radius = 0.5
	tuft_mesh.height = 1.0
	tuft_mesh.radial_segments = 8
	tuft_mesh.rings = 4
	var tuft_colors := [Color(0.20, 0.32, 0.15), Color(0.27, 0.39, 0.18), Color(0.17, 0.28, 0.13)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < 90 and attempts < 300:
		attempts += 1
		var x := rng.randf_range(-52.0, 52.0)
		var z := rng.randf_range(-60.0, 68.0)
		if absf(x) < 8.5 and z > -50.0 and z < 60.0:
			continue
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(rng.randf_range(0.55, 1.0), 0.55, rng.randf_range(0.55, 1.0)))
		transforms.append(Transform3D(basis, Vector3(x, 0.10, z)))
		colors.append(tuft_colors[transforms.size() % tuft_colors.size()].lightened(rng.randf_range(0.0, 0.06)))
	var tuft_material := StandardMaterial3D.new()
	tuft_material.albedo_color = Color.WHITE
	tuft_material.vertex_color_use_as_albedo = true
	tuft_material.roughness = 1.0
	tuft_mesh.material = tuft_material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = tuft_mesh
	multimesh.instance_count = transforms.size()
	for instance_index in range(transforms.size()):
		multimesh.set_instance_transform(instance_index, transforms[instance_index])
		multimesh.set_instance_color(instance_index, colors[instance_index])
	var multimesh_instance := MultiMeshInstance3D.new()
	multimesh_instance.multimesh = multimesh
	multimesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(multimesh_instance)

func _add_backdrop_hills() -> void:
	_add_hill_dome(Vector3(-48.0, 0.0, -55.0), 26.0, 0.22, Color(0.36, 0.42, 0.25))
	_add_hill_dome(Vector3(0.0, 0.0, -66.0), 30.0, 0.24, Color(0.34, 0.40, 0.26))
	_add_hill_dome(Vector3(50.0, 0.0, -50.0), 24.0, 0.21, Color(0.38, 0.39, 0.30))
	_add_hill_dome(Vector3(-58.0, 0.0, 32.0), 24.0, 0.20, Color(0.36, 0.42, 0.25))
	_add_hill_dome(Vector3(58.0, 0.0, 42.0), 24.0, 0.21, Color(0.37, 0.40, 0.28))

func _add_hill_dome(position: Vector3, radius: float, height_scale: float, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "BackdropHill"
	body.position = Vector3(position.x, -radius * height_scale * 0.55, position.z)
	body.scale = Vector3(1.0, height_scale, 0.85)
	body.collision_layer = 2
	body.collision_mask = 1
	body.set_meta("surface_type", "grass")
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = SurfaceProfile.get_physics_friction("grass")
	physics_material.rough = true
	body.physics_material_override = physics_material
	var mesh_instance := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = radius
	sphere_mesh.height = radius * 2.0
	sphere_mesh.radial_segments = 20
	sphere_mesh.rings = 10
	mesh_instance.mesh = sphere_mesh
	mesh_instance.material_override = _surface_material(color, "grass")
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = radius
	collision.shape = sphere_shape
	body.add_child(collision)
	add_child(body)

func _add_markers() -> void:
	var start := MeshInstance3D.new()
	var start_mesh := BoxMesh.new()
	start_mesh.size = Vector3(10.0, 0.08, 1.0)
	start.mesh = start_mesh
	start.position = Vector3(0.0, 0.12, 24.0)
	start.material_override = _material(Color(0.82, 0.76, 0.25))
	add_child(start)

func _add_static_box(
	position: Vector3,
	size: Vector3,
	color: Color,
	node_name: String,
	surface_type: String = "grass"
) -> StaticBody3D:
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
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	collision.shape = box_shape
	body.add_child(collision)

	var physics_material := PhysicsMaterial.new()
	physics_material.friction = SurfaceProfile.get_physics_friction(surface_type)
	physics_material.rough = true
	body.physics_material_override = physics_material
	add_child(body)
	return body

func _surface_material(color: Color, surface_type: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("secondary_color", color.lightened(0.12) if surface_type != "mud" else color.darkened(0.04))
	var type_value := 0.0
	if surface_type == "road":
		type_value = 1.0
	elif surface_type == "mud":
		type_value = 2.0
	elif surface_type == "rock":
		type_value = 3.0
	material.set_shader_parameter("surface_type", type_value)
	material.set_shader_parameter("roughness_value", 0.48 if surface_type == "road" else 0.96)
	return material

func _tree_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TREE_SHADER
	material.set_shader_parameter("base_color", color)
	return material

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material
