class_name ExplorationSystem
extends RefCounted

const STATE_UNKNOWN := "UNKNOWN"
const STATE_DISCOVERED := "DISCOVERED"
const STATE_VISITED := "VISITED"
const STATE_COMPLETED := "COMPLETED"

var _landmarks: Array[Dictionary] = []
var _discovered_ids: Dictionary = {}
var _explorer_position := Vector3.ZERO
var _active_target_id := ""
var _completion_reported := false
var _last_event: Dictionary = {}

func register_landmark(landmark_id: String, position: Vector3, discovery_radius: float, display_name: String, reward: Dictionary = {}) -> void:
	for landmark in _landmarks:
		if str(landmark.get("id", "")) == landmark_id:
			return
	var resolved_reward := reward.duplicate(true)
	if resolved_reward.is_empty():
		resolved_reward = {"fuel": 12.0, "damage": 0.15}
	_landmarks.append({
		"id": landmark_id,
		"name": display_name,
		"position": position,
		"discovery_radius": maxf(1.0, discovery_radius),
		"state": STATE_UNKNOWN,
		"reward": resolved_reward,
	})

func register_map_landmarks(map: OpenWorldMap) -> void:
	for landmark in map.get_landmarks():
		register_landmark(
			str(landmark.get("id", "")),
			landmark.get("position", Vector3.ZERO),
			float(landmark.get("discovery_radius", 12.0)),
			str(landmark.get("name", "Bilinmeyen Nokta")),
			landmark.get("reward", {})
		)

func update_explorer_position(position: Vector3) -> Dictionary:
	_explorer_position = position
	_prepare_active_target()
	var newly_discovered := false
	var completion_event: Dictionary = {}
	for landmark in _landmarks:
		var state := str(landmark.get("state", STATE_UNKNOWN))
		if state != STATE_UNKNOWN:
			continue
		var landmark_position: Vector3 = landmark.get("position", Vector3.ZERO)
		var radius := float(landmark.get("discovery_radius", 12.0))
		if position.distance_to(landmark_position) <= radius:
			landmark["state"] = STATE_DISCOVERED
			_discovered_ids[str(landmark.get("id", ""))] = true
			newly_discovered = true
			if _active_target_id == str(landmark.get("id", "")):
				landmark["state"] = STATE_VISITED
				landmark["state"] = STATE_COMPLETED
				completion_event = _build_completion_event(landmark)
				_last_event = completion_event.duplicate(true)
				_completion_reported = true
	_ensure_active_target()
	var snapshot := get_snapshot()
	snapshot["discovered"] = newly_discovered
	snapshot["event"] = completion_event
	return snapshot

func _prepare_active_target() -> void:
	if _active_target_id != "" and _completion_reported:
		_active_target_id = ""
		_completion_reported = false
	_ensure_active_target()

func _ensure_active_target() -> void:
	if _active_target_id != "":
		return
	var nearest_id := ""
	var nearest_distance := INF
	for landmark in _landmarks:
		if str(landmark.get("state", STATE_UNKNOWN)) != STATE_UNKNOWN:
			continue
		var distance := _explorer_position.distance_to(landmark.get("position", Vector3.ZERO))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = str(landmark.get("id", ""))
	_active_target_id = nearest_id

func _build_completion_event(landmark: Dictionary) -> Dictionary:
	var landmark_name := str(landmark.get("name", "Bilinmeyen Nokta"))
	var reward: Dictionary = landmark.get("reward", {})
	return {
		"type": "discovery",
		"landmark_id": str(landmark.get("id", "")),
		"message": "%s keşfedildi!" % landmark_name,
		"reward": reward.duplicate(true),
	}

func get_snapshot() -> Dictionary:
	var nearest_id := ""
	var nearest_distance := INF
	var nearest_bearing := 0.0
	for landmark in _landmarks:
		var landmark_position: Vector3 = landmark.get("position", Vector3.ZERO)
		var distance := _explorer_position.distance_to(landmark_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = str(landmark.get("id", ""))
			nearest_bearing = _bearing_to(landmark_position - _explorer_position)
	var total := _landmarks.size()
	var active_target := _get_landmark(_active_target_id)
	var active_distance := 0.0
	var active_bearing := 0.0
	if not active_target.is_empty():
		var active_position: Vector3 = active_target.get("position", Vector3.ZERO)
		active_distance = _explorer_position.distance_to(active_position)
		active_bearing = _bearing_to(active_position - _explorer_position)
	return {
		"explorer_position": _explorer_position,
		"discovered_count": _discovered_ids.size(),
		"total_count": total,
		"discovery_percent": 0.0 if total == 0 else float(_discovered_ids.size()) / float(total) * 100.0,
		"nearest_landmark": nearest_id,
		"nearest_distance": nearest_distance if not is_inf(nearest_distance) else 0.0,
		"nearest_bearing_degrees": nearest_bearing,
		"active_target": _active_target_id,
		"active_target_name": str(active_target.get("name", "")) if not active_target.is_empty() else "",
		"active_target_state": str(active_target.get("state", STATE_UNKNOWN)) if not active_target.is_empty() else "",
		"active_target_distance": active_distance,
		"active_target_bearing_degrees": active_bearing,
		"last_event": _last_event.duplicate(true),
	}

func get_minimap_snapshot() -> Dictionary:
	var landmarks: Array[Dictionary] = []
	for landmark in _landmarks:
		var landmark_id := str(landmark.get("id", ""))
		landmarks.append({
			"id": landmark_id,
			"name": str(landmark.get("name", "")),
			"position": landmark.get("position", Vector3.ZERO),
			"discovery_radius": float(landmark.get("discovery_radius", 12.0)),
			"discovered": str(landmark.get("state", STATE_UNKNOWN)) != STATE_UNKNOWN,
			"state": str(landmark.get("state", STATE_UNKNOWN)),
			"active_target": landmark_id == _active_target_id,
		})
	var snapshot := get_snapshot()
	snapshot["landmarks"] = landmarks
	return snapshot

func is_discovered(landmark_id: String) -> bool:
	return _discovered_ids.has(landmark_id)

func _get_landmark(landmark_id: String) -> Dictionary:
	for landmark in _landmarks:
		if str(landmark.get("id", "")) == landmark_id:
			return landmark
	return {}

func _bearing_to(direction: Vector3) -> float:
	var planar := Vector2(direction.x, direction.z)
	if planar.length_squared() < 0.000001:
		return 0.0
	return rad_to_deg(atan2(planar.x, -planar.y))
