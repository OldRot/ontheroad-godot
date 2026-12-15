class_name VehicleAssetVisual
extends Node3D

const BODY_HIGH_SCENE: PackedScene = preload("res://assets/vehicle/offroad_suv_body_high.glb")
const BODY_LOD_SCENE: PackedScene = preload("res://assets/vehicle/offroad_suv_body_lod.glb")
const WHEEL_SCENE: PackedScene = preload("res://assets/vehicle/offroad_suv_wheel.glb")
const ROOF_RACK_SCENE: PackedScene = preload("res://assets/vehicle/accessories/roof_rack.glb")
const JERRY_CAN_SCENE: PackedScene = preload("res://assets/vehicle/accessories/jerry_can.glb")
const SPARE_CARRIER_SCENE: PackedScene = preload("res://assets/vehicle/accessories/spare_carrier.glb")
const DIRTY_SHADER: Shader = preload("res://shaders/vehicle_dirty.gdshader")
const TIRE_MUD_SHADER: Shader = preload("res://shaders/vehicle_tire_mud.gdshader")
const LOD_DISTANCE := 38.0
const BODY_GROUND_OFFSET := -1.10
const WHEEL_PHYSICS_RADIUS := 0.66
const WHEEL_VISUAL_RADIUS := 0.70047

var _high_body: Node3D
var _lod_body: Node3D
var _dirty_materials: Array[ShaderMaterial] = []
var _wheel_materials: Dictionary = {}
var _doors: VehicleDoors

func build_visual() -> void:
	name = "VehicleVisual"
	_high_body = BODY_HIGH_SCENE.instantiate()
	_high_body.name = "BodyHigh"
	_high_body.position.y = BODY_GROUND_OFFSET
	add_child(_high_body)
	_apply_dirt_material(_high_body)
	_apply_glass_material(_high_body)
	_lod_body = BODY_LOD_SCENE.instantiate()
	_lod_body.name = "BodyLOD"
	_lod_body.position.y = BODY_GROUND_OFFSET
	_lod_body.visible = false
	add_child(_lod_body)
	_apply_dirt_material(_lod_body)
	_apply_glass_material(_lod_body)
	_doors = VehicleDoors.new()
	add_child(_doors)
	_doors.build(_high_body)
	_attach_accessory(ROOF_RACK_SCENE, "RoofRack", Vector3(0.0, 2.95, 0.0))
	_attach_accessory(JERRY_CAN_SCENE, "JerryCan", Vector3(1.35, 0.4, 1.9))
	_attach_accessory(SPARE_CARRIER_SCENE, "SpareCarrier", Vector3(0.0, 0.5, 3.2))

func build_wheel_visual(parent: Node3D, wheel_index := -1) -> void:
	var wheel_visual := WHEEL_SCENE.instantiate()
	wheel_visual.name = "WheelVisual"
	# The imported mesh has a 0.69 m visual radius while the physics wheel is
	# 0.66 m. Scale only Y/Z so the tire width and hub details stay intact.
	var radius_scale := WHEEL_PHYSICS_RADIUS / WHEEL_VISUAL_RADIUS
	wheel_visual.scale = Vector3(1.0, radius_scale, radius_scale)
	# The rim face (lip, spokes, hub cap) is modelled toward +X only; wheels on
	# the -X side (indices 0 and 2) must turn 180 degrees so the face points out.
	if wheel_index == 0 or wheel_index == 2:
		wheel_visual.rotation.y = PI
	_apply_tire_mud_material(wheel_visual, wheel_index)
	parent.add_child(wheel_visual)

func _apply_dirt_material(body: Node3D) -> void:
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var surface := mesh.get_surface_override_material(0)
		if surface == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			surface = mesh.get_active_material(0)
		if surface == null:
			continue
		var material_name := surface.resource_name.to_lower()
		if material_name.contains("bodypaint") or material_name.contains("armorpanel"):
			var dirty := ShaderMaterial.new()
			dirty.shader = DIRTY_SHADER
			dirty.set_shader_parameter("base_color", surface.albedo_color)
			dirty.set_shader_parameter("metallic", surface.metallic)
			dirty.set_shader_parameter("roughness", surface.roughness)
			dirty.set_shader_parameter("dirt_color", Color(0.19, 0.115, 0.055))
			mesh.set_surface_override_material(0, dirty)
			_dirty_materials.append(dirty)

func _apply_glass_material(body: Node3D) -> void:
	# Lighten the imported smoked glass so the cabin reads from outside and the
	# driver can see out through the windshield in first person.
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		for surface_index in range(mesh.mesh.get_surface_count()):
			var surface := mesh.get_surface_override_material(surface_index)
			if surface == null:
				surface = mesh.get_active_material(surface_index)
			if surface == null or not surface.resource_name.to_lower().contains("smokedglass"):
				continue
			var glass := surface.duplicate() as BaseMaterial3D
			if glass == null:
				continue
			var albedo := glass.albedo_color
			albedo.a = 0.38
			glass.albedo_color = albedo
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.metallic = 0.1
			glass.roughness = 0.08
			mesh.set_surface_override_material(surface_index, glass)

func _apply_tire_mud_material(wheel_visual: Node3D, wheel_index := -1) -> void:
	for node in wheel_visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var surface := mesh.get_surface_override_material(0)
		if surface == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			surface = mesh.get_active_material(0)
		if surface == null:
			continue
		var material_name := surface.resource_name.to_lower()
		if not (material_name.contains("tirerubber") or material_name.contains("tiretread") or material_name.contains("tiresidewall")):
			continue
		var muddy := ShaderMaterial.new()
		muddy.shader = TIRE_MUD_SHADER
		muddy.set_shader_parameter("base_color", surface.albedo_color)
		muddy.set_shader_parameter("roughness", surface.roughness)
		mesh.set_surface_override_material(0, muddy)
		if not _wheel_materials.has(wheel_index):
			_wheel_materials[wheel_index] = []
		(_wheel_materials[wheel_index] as Array).append(muddy)


func set_weather(wetness: float, rain_strength: float) -> void:
	for dirty in _dirty_materials:
		dirty.set_shader_parameter("wetness", wetness)
		dirty.set_shader_parameter("rain_strength", rain_strength)
	for tire_materials in _wheel_materials.values():
		for tire in tire_materials as Array:
			(tire as ShaderMaterial).set_shader_parameter("wetness", wetness)

func set_damage_level(damage: float, mud: float) -> void:
	var dirt := clampf(0.34 + float(damage) * 0.28 + float(mud) * 0.16, 0.0, 1.0)
	for dirty in _dirty_materials:
		dirty.set_shader_parameter("dirt_amount", dirt)
		dirty.set_shader_parameter("dirt_color", Color(0.19 + damage * 0.08, 0.115, 0.055, 1.0))
	for tire_materials in _wheel_materials.values():
		for tire in tire_materials as Array:
			(tire as ShaderMaterial).set_shader_parameter("mud_amount", clampf(float(mud), 0.0, 1.0))


func set_wheel_mud(wheel_index: int, mud: float) -> void:
	if not _wheel_materials.has(wheel_index):
		return
	for tire in _wheel_materials[wheel_index] as Array:
		(tire as ShaderMaterial).set_shader_parameter("mud_amount", clampf(float(mud), 0.0, 1.0))

func _attach_accessory(scene: PackedScene, accessory_name: String, position: Vector3) -> void:
	if scene == null:
		return
	for body in [_high_body, _lod_body]:
		if body == null:
			continue
		var instance := scene.instantiate()
		instance.name = accessory_name
		instance.position = position
		body.add_child(instance)
		_apply_accessory_dirt(instance)

func _apply_accessory_dirt(root: Node3D) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var surface := mesh.get_surface_override_material(0)
		if surface == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			surface = mesh.get_active_material(0)
		if surface == null:
			continue
		var dirty := ShaderMaterial.new()
		dirty.shader = DIRTY_SHADER
		dirty.set_shader_parameter("base_color", surface.albedo_color)
		dirty.set_shader_parameter("metallic", surface.metallic)
		dirty.set_shader_parameter("roughness", surface.roughness)
		dirty.set_shader_parameter("dirt_color", Color(0.19, 0.115, 0.055))
		mesh.set_surface_override_material(0, dirty)
		_dirty_materials.append(dirty)

func get_doors() -> VehicleDoors:
	return _doors

func set_lod(active: bool) -> void:
	if is_instance_valid(_high_body):
		_high_body.visible = not active
	if is_instance_valid(_lod_body):
		_lod_body.visible = active
