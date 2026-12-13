class_name OpenWorldController
extends Node3D

const MARKER_COLORS := {
	"ruin": Color(0.78, 0.45, 0.28),
	"camp": Color(0.95, 0.72, 0.25),
	"nature": Color(0.25, 0.85, 0.55),
	"geology": Color(0.86, 0.28, 0.18),
	"technology": Color(0.30, 0.72, 0.95),
	"village": Color(0.86, 0.58, 0.88),
}

const SERVICE_POINTS := [Vector3(88.0, 0.0, -82.0), Vector3(-168.0, 0.0, -14.0)]
const SERVICE_RADIUS := 7.0

var exploration := ExplorationSystem.new()
var open_world_map := OpenWorldMap.new()
var _landmark_nodes: Dictionary = {}
var _explorer_position := Vector3.ZERO

func _ready() -> void:
	name = "OpenWorldController"
	add_to_group("open_world_controller")
	exploration.register_map_landmarks(open_world_map)
	_build_landmark_markers()

func _process(delta: float) -> void:
	var explorer := _get_explorer()
	if explorer == null:
		return
	_explorer_position = explorer.global_position
	var snapshot := exploration.update_explorer_position(_explorer_position)
	_apply_discovery_event(snapshot.get("event", {}))
	_update_marker_state()
	_apply_service(delta, explorer)

func _apply_service(delta: float, explorer: Node3D) -> void:
	var vehicle := explorer as OffroadSUV
	if vehicle == null or Vector2(vehicle.linear_velocity.x, vehicle.linear_velocity.z).length() > 0.6:
		return
	for point in SERVICE_POINTS:
		if explorer.global_position.distance_to(point) <= SERVICE_RADIUS:
			vehicle.apply_service(delta)
			return

func _apply_discovery_event(event: Dictionary) -> void:
	if event.is_empty() or str(event.get("type", "")) != "discovery":
		return
	var vehicle := get_tree().get_first_node_in_group("vehicle")
	if vehicle is OffroadSUV:
		(vehicle as OffroadSUV).apply_discovery_reward(event.get("reward", {}))

func _get_explorer() -> Node3D:
	var vehicle := get_tree().get_first_node_in_group("vehicle")
	if vehicle is Node3D:
		return vehicle
	return get_tree().get_first_node_in_group("player") as Node3D

func _build_landmark_markers() -> void:
	for landmark in open_world_map.get_landmarks():
		var landmark_id := str(landmark.get("id", ""))
		var kind := str(landmark.get("kind", "nature"))
		var marker := Node3D.new()
		marker.name = "Landmark_%s" % landmark_id
		marker.position = landmark.get("position", Vector3.ZERO)
		marker.set_meta("landmark_id", landmark_id)
		marker.set_meta("landmark_kind", kind)
		add_child(marker)
		_landmark_nodes[landmark_id] = marker
		_add_marker_visual(marker, kind)

func _add_marker_visual(marker: Node3D, kind: String) -> void:
	var beacon := MeshInstance3D.new()
	beacon.name = "Beacon"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.18 if kind == "technology" else 0.75
	mesh.bottom_radius = 1.1
	mesh.height = 7.0 if kind == "technology" else 2.2
	mesh.radial_segments = 8
	beacon.mesh = mesh
	beacon.position.y = mesh.height * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = MARKER_COLORS.get(kind, Color(0.85, 0.85, 0.75))
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 1.4
	beacon.material_override = material
	marker.add_child(beacon)

func _update_marker_state() -> void:
	for landmark_id in _landmark_nodes:
		var marker := _landmark_nodes[landmark_id] as Node3D
		if marker == null:
			continue
		var beacon := marker.get_node_or_null("Beacon") as MeshInstance3D
		if beacon == null:
			continue
		var material := beacon.material_override as StandardMaterial3D
		if material == null:
			continue
		if exploration.is_discovered(landmark_id):
			material.emission_energy_multiplier = 2.4
		else:
			material.emission_energy_multiplier = 0.8 + sin(Time.get_ticks_msec() * 0.003) * 0.35

func get_world_snapshot() -> Dictionary:
	var snapshot := exploration.get_minimap_snapshot()
	snapshot["world_bounds"] = open_world_map.get_world_bounds()
	snapshot["explorer_position"] = _explorer_position
	return snapshot

func get_exploration_snapshot() -> Dictionary:
	return exploration.get_snapshot()
