class_name OpenWorldTerrain
extends Node3D

const ROCK_SCENE := preload("res://scenes/rock.tscn")
const TERRAIN_SHADER := preload("res://shaders/terrain_weather.gdshader")
const TREE_SHADER := preload("res://shaders/tree_weather.gdshader")
const WATER_SHADER := preload("res://shaders/water_weather.gdshader")
const FOREST_STREAM := preload("res://scripts/forest_stream.gd")
# 10 km x 10 km = 100 km2 of continuous terrain.
const WORLD_HALF_SIZE := 5000.0

var _surface_materials: Array[ShaderMaterial] = []
var _tree_materials: Array[ShaderMaterial] = []
var _trail_lines: Array[PackedVector2Array] = []
var _mountains: Array[Vector3] = []

func _ready() -> void:
	name = "OpenWorldTerrain"
	_add_world_ground()
	_add_road_network()
	_add_road_dashes()
	_add_hills()
	_add_mountains()
	_add_pond()
	_add_landmark_structures()
	_add_route_markers()
	_add_grass_tufts()
	_add_rocks_and_bushes()
	_add_trails()
	_add_power_lines()
	_add_mist_sheets()
	_add_far_hills()
	_add_forest_stream()

func _add_world_ground() -> void:
	_add_surface_box(Vector3(0.0, -0.75, 0.0), Vector3(WORLD_HALF_SIZE * 2.0, 0.8, WORLD_HALF_SIZE * 2.0), Color(0.25, 0.34, 0.18), "WorldGround", "grass")

func _add_road_network() -> void:
	_add_road(Vector3(0.0, 0.08, 0.0), Vector2(18.0, 9000.0))
	_add_road(Vector3(0.0, 0.085, 0.0), Vector2(9000.0, 18.0))
	_add_road(Vector3(-88.0, 0.09, -58.0), Vector2(12.0, 260.0))
	_add_road(Vector3(92.0, 0.095, 54.0), Vector2(250.0, 12.0))
	_add_road(Vector3(-130.0, 0.1, 64.0), Vector2(230.0, 10.0))
	_add_road(Vector3(30.0, 0.105, 138.0), Vector2(10.0, 170.0))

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

func _add_route_markers() -> void:
	var root := Node3D.new()
	root.name = "RouteMarkers"
	add_child(root)
	var points := [
		Vector3(34.0, 0.0, 142.0),
		Vector3(-20.0, 0.0, 90.0),
		Vector3(-80.0, 0.0, 40.0),
		Vector3(-120.0, 0.0, -10.0),
		Vector3(-168.0, 0.0, -14.0),
	]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.78, 0.20)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.78, 0.20)
	mat.emission_energy_multiplier = 0.6
	for i in range(points.size()):
		var p: Vector3 = points[i]
		var post := MeshInstance3D.new()
		post.name = "RouteMarker_%d" % i
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.12
		cyl.bottom_radius = 0.18
		cyl.height = 1.6
		post.mesh = cyl
		post.position = p + Vector3(0.0, 0.8, 0.0)
		post.material_override = mat
		root.add_child(post)
		var cap := MeshInstance3D.new()
		cap.name = "RouteMarkerCap_%d" % i
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		cap.mesh = sphere
		cap.position = p + Vector3(0.0, 1.8, 0.0)
		cap.material_override = mat
		root.add_child(cap)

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
	for step_index in range(-66, 67):
		if step_index == 0:
			continue
		for axis in [0, 1]:
			var dash := MeshInstance3D.new()
			dash.mesh = dash_mesh
			dash.material_override = dash_material
			var along := float(step_index) * 12.0
			if absi(step_index) > 15:
				along = signf(along) * (180.0 + float(absi(step_index) - 15) * 24.0)
			if axis == 0:
				dash.position = Vector3(0.0, 0.19, along)
			else:
				dash.position = Vector3(along, 0.19, 0.0)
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
	mud_ring.position = Vector3(104.0, -0.28, 72.0)
	mud_ring.material_override = _surface_material(Color(0.30, 0.22, 0.14), "mud")
	add_child(mud_ring)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = WATER_SHADER
	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 9.0
	pond_mesh.bottom_radius = 9.0
	pond_mesh.height = 0.12
	pond_mesh.radial_segments = 24
	pond.mesh = pond_mesh
	pond.position = Vector3(104.0, -0.22, 72.0)
	pond.material_override = water_mat
	pond.add_to_group("weather_surface_mesh")
	add_child(pond)

func _add_rocks_and_bushes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var landmarks := OpenWorldMap.new().get_landmarks()
	var placed_rocks := 0
	var attempts := 0
	while placed_rocks < 110 and attempts < 1400:
		attempts += 1
		var pos := Vector3(rng.randf_range(-2600.0, 2600.0), 0.0, rng.randf_range(-2600.0, 2600.0))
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
	while placed_bushes < 260 and attempts < 1600:
		attempts += 1
		var bush_pos := Vector3(rng.randf_range(-2600.0, 2600.0), 0.30, rng.randf_range(-2600.0, 2600.0))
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
	var tuft_colors := [Color(0.16, 0.30, 0.14), Color(0.22, 0.36, 0.17), Color(0.13, 0.25, 0.12)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < 240 and attempts < 900:
		attempts += 1
		var x := rng.randf_range(-700.0, 700.0)
		var z := rng.randf_range(-700.0, 700.0)
		if absf(x) < 11.0 or absf(z) < 11.0:
			continue
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(rng.randf_range(0.6, 1.2), 0.55, rng.randf_range(0.6, 1.2)))
		transforms.append(Transform3D(basis, Vector3(x, 0.12, z)))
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
	_add_flowers()

func _add_flowers() -> void:
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.07
	flower_mesh.height = 0.14
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 3
	var flower_material := StandardMaterial3D.new()
	flower_material.albedo_color = Color.WHITE
	flower_material.vertex_color_use_as_albedo = true
	flower_material.roughness = 0.6
	flower_mesh.material = flower_material
	var flower_colors := [Color(0.95, 0.92, 0.85), Color(0.95, 0.80, 0.30), Color(0.78, 0.62, 0.92)]
	var flower_rng := RandomNumberGenerator.new()
	flower_rng.seed = 778
	var flower_transforms: Array[Transform3D] = []
	var flower_instance_colors: Array[Color] = []
	var flower_attempts := 0
	while flower_transforms.size() < 140 and flower_attempts < 600:
		flower_attempts += 1
		var fx := flower_rng.randf_range(-450.0, 450.0)
		var fz := flower_rng.randf_range(-450.0, 450.0)
		if absf(fx) < 11.0 or absf(fz) < 11.0:
			continue
		var flower_basis := Basis(Vector3.UP, flower_rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * flower_rng.randf_range(0.8, 1.4))
		flower_transforms.append(Transform3D(flower_basis, Vector3(fx, 0.16, fz)))
		flower_instance_colors.append(flower_colors[flower_transforms.size() % flower_colors.size()])
	var flower_multimesh := MultiMesh.new()
	flower_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	flower_multimesh.use_colors = true
	flower_multimesh.mesh = flower_mesh
	flower_multimesh.instance_count = flower_transforms.size()
	for instance_index in range(flower_transforms.size()):
		flower_multimesh.set_instance_transform(instance_index, flower_transforms[instance_index])
		flower_multimesh.set_instance_color(instance_index, flower_instance_colors[instance_index])
	var flower_instance := MultiMeshInstance3D.new()
	flower_instance.multimesh = flower_multimesh
	flower_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flower_instance)

func _add_mountains() -> void:
	_mountains.clear()
	var ranges := [
		[Vector3(-1450.0, 0.0, -1050.0), 520.0, 0.55],
		[Vector3(-900.0, 0.0, -1650.0), 430.0, 0.62],
		[Vector3(-160.0, 0.0, -2100.0), 610.0, 0.58],
		[Vector3(780.0, 0.0, -1750.0), 480.0, 0.60],
		[Vector3(1500.0, 0.0, -1080.0), 560.0, 0.56],
		[Vector3(1950.0, 0.0, -180.0), 620.0, 0.52],
		[Vector3(1700.0, 0.0, 950.0), 500.0, 0.58],
		[Vector3(900.0, 0.0, 1700.0), 570.0, 0.62],
		[Vector3(-120.0, 0.0, 2050.0), 640.0, 0.55],
		[Vector3(-1050.0, 0.0, 1620.0), 470.0, 0.61],
		[Vector3(-1880.0, 0.0, 820.0), 540.0, 0.57],
		[Vector3(-2050.0, 0.0, -220.0), 450.0, 0.64],
		[Vector3(-3100.0, 0.0, 1400.0), 900.0, 0.50],
		[Vector3(2800.0, 0.0, -2200.0), 950.0, 0.48],
		[Vector3(3400.0, 0.0, 1900.0), 1000.0, 0.46],
		[Vector3(-2900.0, 0.0, -2600.0), 880.0, 0.52],
	]
	for entry in ranges:
		var base: Vector3 = entry[0]
		var radius := float(entry[1])
		var height := float(entry[2])
		var rocky := Color(0.24, 0.25, 0.23).lerp(Color(0.18, 0.22, 0.18), fmod(radius, 3.0) / 3.0)
		_add_hill_dome(base, radius, height, rocky, "rock")
		# Satellite peaks turn a single dome into a readable ridge.
		for offset_index in range(3):
			var angle := float(offset_index) * 2.1 + fmod(radius, 6.0)
			var offset := Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.62
			_add_hill_dome(base + offset, radius * 0.66, height * (0.72 + 0.10 * float(offset_index)), rocky.lightened(0.04), "rock")
		_mountains.append(Vector3(base.x, base.z, radius * 1.7))

func _add_trails() -> void:
	_trail_lines.clear()
	_add_trail(PackedVector3Array([
		Vector3(0.0, 0.0, 26.0), Vector3(18.0, 0.0, 6.0), Vector3(46.0, 0.0, -24.0),
		Vector3(70.0, 0.0, -54.0), Vector3(88.0, 0.0, -80.0),
	]))
	_add_trail(PackedVector3Array([
		Vector3(0.0, 0.0, 18.0), Vector3(-42.0, 0.0, -2.0), Vector3(-96.0, 0.0, -10.0),
		Vector3(-140.0, 0.0, -13.0), Vector3(-168.0, 0.0, -14.0),
	]))
	_add_trail(PackedVector3Array([
		Vector3(0.0, 0.0, 34.0), Vector3(8.0, 0.0, 74.0), Vector3(20.0, 0.0, 112.0),
		Vector3(34.0, 0.0, 140.0),
	]))
	_add_trail(PackedVector3Array([
		Vector3(34.0, 0.0, -8.0), Vector3(62.0, 0.0, 16.0), Vector3(86.0, 0.0, 46.0),
		Vector3(102.0, 0.0, 70.0),
	]))
	_add_trail(PackedVector3Array([
		Vector3(-14.0, 0.0, 44.0), Vector3(-40.0, 0.0, 96.0), Vector3(-78.0, 0.0, 150.0),
		Vector3(-120.0, 0.0, 196.0),
	]))
	_add_trail(PackedVector3Array([
		Vector3(6.0, 0.0, -40.0), Vector3(12.0, 0.0, -110.0), Vector3(4.0, 0.0, -190.0),
		Vector3(-18.0, 0.0, -270.0),
	]))

func _add_trail(points: PackedVector3Array) -> void:
	var line := PackedVector2Array()
	for point in points:
		line.append(Vector2(point.x, point.z))
	_trail_lines.append(line)
	for index in range(points.size() - 1):
		var start := points[index]
		var end := points[index + 1]
		var direction := end - start
		if Vector2(direction.x, direction.z).length() < 0.1:
			continue
		var middle := start + direction * 0.5
		middle.y = 0.07
		var yaw := rad_to_deg(atan2(direction.x, direction.z))
		_add_surface_box(middle, Vector3(5.0, 0.12, direction.length() + 2.5), Color(0.35, 0.28, 0.18), "Trail", "mud", Vector3(0.0, yaw, 0.0))

func _add_forest_stream() -> void:
	var stream := FOREST_STREAM.new()
	stream.trails = _trail_lines
	stream.mountains = _mountains
	var landmark_points: Array[Vector2] = []
	for landmark in OpenWorldMap.new().get_landmarks():
		var landmark_position: Vector3 = landmark.get("position", Vector3.ZERO)
		landmark_points.append(Vector2(landmark_position.x, landmark_position.z))
	stream.landmarks = landmark_points
	add_child(stream)

func _add_far_hills() -> void:
	_add_hill_dome(Vector3(-650.0, 0.0, -420.0), 190.0, 0.16, Color(0.32, 0.36, 0.26), "grass")
	_add_hill_dome(Vector3(620.0, 0.0, -380.0), 170.0, 0.17, Color(0.34, 0.35, 0.28), "rock")
	_add_hill_dome(Vector3(80.0, 0.0, -760.0), 210.0, 0.15, Color(0.31, 0.37, 0.24), "grass")
	_add_hill_dome(Vector3(-420.0, 0.0, 620.0), 180.0, 0.16, Color(0.33, 0.37, 0.25), "grass")
	_add_hill_dome(Vector3(560.0, 0.0, 520.0), 160.0, 0.18, Color(0.35, 0.34, 0.28), "rock")
	_add_hill_dome(Vector3(-120.0, 0.0, 780.0), 200.0, 0.15, Color(0.31, 0.37, 0.24), "grass")

func _add_power_lines() -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 7.0
	pole_mesh.radial_segments = 7
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(2.4, 0.09, 0.09)
	var pole_material := _tree_material(Color(0.24, 0.18, 0.12))
	var step_index := -10
	while step_index <= 10:
		if step_index != 0:
			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_material
			pole.position = Vector3(13.0, 3.5, float(step_index) * 60.0)
			add_child(pole)
			var arm := MeshInstance3D.new()
			arm.mesh = arm_mesh
			arm.material_override = pole_material
			arm.position = Vector3(13.0, 6.6, float(step_index) * 60.0)
			arm.rotation.y = PI * 0.5
			add_child(arm)
		step_index += 1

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

func _add_mist_sheets() -> void:
	var mist_material := StandardMaterial3D.new()
	mist_material.albedo_color = Color(0.85, 0.90, 0.95, 0.10)
	mist_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mist_mesh := PlaneMesh.new()
	mist_mesh.size = Vector2(30.0, 30.0)
	mist_mesh.material = mist_material
	var spots := [
		Vector3(-120.0, 1.5, 180.0), Vector3(220.0, 1.2, -160.0), Vector3(-260.0, 1.7, -60.0),
		Vector3(300.0, 1.3, 240.0), Vector3(104.0, 1.1, 72.0), Vector3(0.0, 1.6, 120.0),
		Vector3(150.0, 1.4, 40.0), Vector3(-180.0, 1.2, -100.0),
	]
	for spot_index in range(spots.size()):
		var sheet := MeshInstance3D.new()
		sheet.mesh = mist_mesh
		sheet.position = spots[spot_index]
		sheet.rotation.y = float(spot_index) * 0.7
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)

func _tree_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TREE_SHADER
	material.set_shader_parameter("base_color", color)
	_tree_materials.append(material)
	return material
