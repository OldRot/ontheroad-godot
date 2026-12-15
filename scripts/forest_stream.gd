class_name ForestStream
extends Node3D

# Dense forest that follows the driver. Trees are grouped per species into nine
# MultiMeshes, so a whole forest costs nine draw calls. The layout is stable:
# every tree position comes from a hash of its grid cell, so a rebuild only adds
# or removes trees at the edge of the radius.

const SPECIES_SCRIPT := preload("res://scripts/tree_species.gd")
const TREE_SHADER := preload("res://shaders/tree_weather.gdshader")

const CELL := 9.5
const RADIUS := 500.0
const REBUILD_DISTANCE := 40.0
const COLLISION_RADIUS := 85.0
const MAX_COLLISION_TREES := 110
const TREE_GROUND_Y := 0.0

var trails: Array[PackedVector2Array] = []
var landmarks: Array[Vector2] = []
var mountains: Array[Vector3] = []
var trail_clearance := 9.0
var landmark_clearance := 26.0

var _mesh_count := 0
var _multimeshes: Array[MultiMesh] = []
var _material: ShaderMaterial
var _collision_body: StaticBody3D
var _forest_noise := FastNoiseLite.new()
var _species_noise := FastNoiseLite.new()
var _last_center := Vector3(1.0e9, 1.0e9, 1.0e9)
var _tree_count := 0

func _ready() -> void:
	name = "ForestStream"
	_forest_noise.seed = 90210
	_forest_noise.frequency = 0.0016
	_forest_noise.fractal_octaves = 3
	_species_noise.seed = 4711
	_species_noise.frequency = 0.0035

	_material = ShaderMaterial.new()
	_material.shader = TREE_SHADER
	_material.set_shader_parameter("use_vertex_color", true)
	_material.set_shader_parameter("leaf_translucency", 0.4)

	var meshes: Array = SPECIES_SCRIPT.build_species()
	_mesh_count = meshes.size()
	for index in range(_mesh_count):
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = meshes[index]
		multimesh.instance_count = 0
		var instance := MultiMeshInstance3D.new()
		instance.name = "Species%d" % index
		instance.multimesh = multimesh
		instance.material_override = _material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		instance.add_to_group("weather_tree_mesh")
		add_child(instance)
		_multimeshes.append(multimesh)

	_collision_body = StaticBody3D.new()
	_collision_body.name = "ForestCollision"
	_collision_body.collision_layer = 2
	_collision_body.collision_mask = 1
	add_child(_collision_body)

func get_tree_count() -> int:
	return _tree_count

func _process(_delta: float) -> void:
	var center := _target_position()
	if center.distance_to(_last_center) < REBUILD_DISTANCE:
		return
	_last_center = center
	_rebuild(center)

func _target_position() -> Vector3:
	var vehicle := get_tree().get_first_node_in_group("vehicle")
	if vehicle is Node3D:
		return (vehicle as Node3D).global_position
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		return camera.global_position
	return Vector3.ZERO

func _rebuild(center: Vector3) -> void:
	var buckets: Array = []
	for index in range(_mesh_count):
		buckets.append({"transforms": [] as Array[Transform3D], "colors": [] as Array[Color]})
	var collisions: Array[Transform3D] = []
	var min_x := int(floor((center.x - RADIUS) / CELL))
	var max_x := int(ceil((center.x + RADIUS) / CELL))
	var min_z := int(floor((center.z - RADIUS) / CELL))
	var max_z := int(ceil((center.z + RADIUS) / CELL))
	for cell_x in range(min_x, max_x):
		for cell_z in range(min_z, max_z):
			var jitter_x := _hash01(cell_x * 73 + 11, cell_z * 31 + 7)
			var jitter_z := _hash01(cell_x * 17 + 3, cell_z * 97 + 23)
			var position := Vector3(
				(float(cell_x) + jitter_x) * CELL,
				TREE_GROUND_Y,
				(float(cell_z) + jitter_z) * CELL
			)
			if Vector2(position.x - center.x, position.z - center.z).length() > RADIUS:
				continue
			var density := _forest_density(position)
			if _hash01(cell_x * 131 + 5, cell_z * 191 + 13) > density:
				continue
			if not _is_clear(position):
				continue
			var species := _pick_species(position)
			var scale_factor := lerpf(0.85, 1.45, _hash01(cell_x * 29 + 41, cell_z * 53 + 19))
			var yaw := TAU * _hash01(cell_x * 211 + 71, cell_z * 37 + 61)
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_factor)
			var transform := Transform3D(basis, position)
			var tint := lerpf(0.86, 1.12, _hash01(cell_x * 47 + 101, cell_z * 83 + 5))
			buckets[species]["transforms"].append(transform)
			buckets[species]["colors"].append(Color(tint, tint, tint * 0.97))
			if collisions.size() < MAX_COLLISION_TREES:
				var flat := Vector2(position.x - center.x, position.z - center.z).length()
				if flat < COLLISION_RADIUS:
					collisions.append(transform)
	_tree_count = 0
	for index in range(_mesh_count):
		var transforms: Array = buckets[index]["transforms"]
		var colors: Array = buckets[index]["colors"]
		var multimesh := _multimeshes[index]
		multimesh.instance_count = 0
		multimesh.instance_count = transforms.size()
		_tree_count += transforms.size()
		for instance_index in range(transforms.size()):
			multimesh.set_instance_transform(instance_index, transforms[instance_index])
			multimesh.set_instance_color(instance_index, colors[instance_index])
	_rebuild_collisions(collisions)

func _rebuild_collisions(transforms: Array[Transform3D]) -> void:
	for child in _collision_body.get_children():
		child.queue_free()
	for transform in transforms:
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.34
		cylinder.height = 5.0
		shape.shape = cylinder
		shape.position = transform.origin + Vector3(0.0, 2.5, 0.0)
		_collision_body.add_child(shape)

func _forest_density(position: Vector3) -> float:
	# Two noise fields: broad woodland belts plus small clearings and meadows.
	var belt := _forest_noise.get_noise_2d(position.x, position.z)
	var meadow := _forest_noise.get_noise_2d(position.z * 3.0 + 800.0, position.x * 3.0 - 400.0)
	var density := clampf((belt + 0.55) * 1.8, 0.0, 0.96)
	if belt > 0.08:
		density = 0.96
	density *= 1.0 - clampf((meadow - 0.46) * 0.9, 0.0, 0.45)
	return density

func _pick_species(position: Vector3) -> int:
	if _hash01(int(position.x * 3.0), int(position.z * 7.0)) > 0.985:
		return 8
	var belt := _species_noise.get_noise_2d(position.x, position.z)
	if belt < -0.46:
		return 4
	if belt < -0.18:
		return 3
	if belt < 0.10:
		return 0
	if belt < 0.34:
		return 1
	if belt < 0.52:
		return 2
	if belt < 0.62:
		return 6
	if belt < 0.70:
		return 5
	return 7

func _is_clear(position: Vector3) -> bool:
	var point := Vector2(position.x, position.z)
	if absf(position.x) < 13.0 or absf(position.z) < 13.0:
		return false
	for trail in trails:
		for index in range(trail.size() - 1):
			if _distance_to_segment(point, trail[index], trail[index + 1]) < trail_clearance:
				return false
	for landmark in landmarks:
		if point.distance_to(landmark) < landmark_clearance:
			return false
	for mountain in mountains:
		if point.distance_to(Vector2(mountain.x, mountain.z)) < mountain.z * 0.9:
			return false
	return true

func _distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var segment := b - a
	var length_squared := segment.length_squared()
	if length_squared < 0.0001:
		return point.distance_to(a)
	var t := clampf((point - a).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(a + segment * t)

func _hash01(x: int, z: int) -> float:
	var value := x * 374761393 + z * 668265263
	value = (value ^ (value >> 13)) * 1274126177
	value = value ^ (value >> 16)
	return float(absi(value % 100000)) / 100000.0
