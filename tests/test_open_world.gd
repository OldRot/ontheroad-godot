extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	_test_map_exposes_open_world_bounds_and_landmarks()
	_test_entering_landmark_discovery_radius_marks_it_discovered()
	_test_nearest_landmark_reports_distance_and_direction()
	_test_minimap_snapshot_contains_discovered_and_undiscovered_landmarks()
	_test_nearest_unknown_landmark_becomes_active_target()
	_test_reaching_active_target_completes_it_and_reports_reward()
	_test_completing_target_selects_next_unknown_landmark()
	_test_minimap_snapshot_marks_active_target()
	_test_day_cycle_time_is_controlled_and_bounded()
	print("Open world results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _test_map_exposes_open_world_bounds_and_landmarks() -> void:
	var map := OpenWorldMap.new()
	_assert_true(map.get_world_bounds().size.x >= 420.0, "open world is at least 420 metres wide")
	_assert_true(map.get_world_bounds().size.y >= 420.0, "open world is at least 420 metres deep")
	_assert_true(map.get_landmarks().size() >= 8, "open world exposes at least eight landmarks")
	var landmark_ids: Array[String] = []
	for landmark in map.get_landmarks():
		landmark_ids.append(str(landmark.get("id", "")))
	_assert_true(landmark_ids.has("sunken_tower"), "world includes the sunken tower landmark")

func _test_entering_landmark_discovery_radius_marks_it_discovered() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("camp", Vector3(20.0, 0.0, 10.0), 8.0, "Dizüstü Kampı")
	var snapshot := exploration.update_explorer_position(Vector3(19.0, 0.0, 10.0))
	_assert_true(bool(snapshot.get("discovered", false)), "entering the discovery radius discovers a landmark")
	_assert_true(int(snapshot.get("discovered_count", 0)) == 1, "discovery count increases once")

func _test_nearest_landmark_reports_distance_and_direction() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("camp", Vector3(30.0, 0.0, 40.0), 8.0, "Dizüstü Kampı")
	exploration.register_landmark("tower", Vector3(-60.0, 0.0, 30.0), 8.0, "Batık Kule")
	var snapshot := exploration.update_explorer_position(Vector3.ZERO)
	_assert_true(str(snapshot.get("nearest_landmark", "")) == "camp", "nearest landmark is selected by distance")
	_assert_true(is_equal_approx(float(snapshot.get("nearest_distance", 0.0)), 50.0), "nearest landmark distance is reported")
	_assert_true(float(snapshot.get("nearest_bearing_degrees", 0.0)) > 35.0, "nearest landmark bearing points northeast")

func _test_minimap_snapshot_contains_discovered_and_undiscovered_landmarks() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("camp", Vector3(10.0, 0.0, 0.0), 5.0, "Dizüstü Kampı")
	exploration.register_landmark("tower", Vector3(-30.0, 0.0, 20.0), 5.0, "Batık Kule")
	exploration.update_explorer_position(Vector3(9.0, 0.0, 0.0))
	var snapshot := exploration.get_minimap_snapshot()
	var landmarks: Array = snapshot.get("landmarks", [])
	_assert_true(landmarks.size() == 2, "minimap exposes every registered landmark")
	var discovered_count := 0
	for landmark in landmarks:
		if bool(landmark.get("discovered", false)):
			discovered_count += 1
	_assert_true(discovered_count == 1, "minimap distinguishes discovered landmarks")

func _test_nearest_unknown_landmark_becomes_active_target() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("far", Vector3(60.0, 0.0, 0.0), 8.0, "Uzak Nokta")
	exploration.register_landmark("near", Vector3(20.0, 0.0, 0.0), 8.0, "Yakın Nokta")
	var snapshot := exploration.update_explorer_position(Vector3.ZERO)
	_assert_true(str(snapshot.get("active_target", "")) == "near", "nearest unknown landmark becomes the active target")
	_assert_true(str(snapshot.get("active_target_state", "")) == "UNKNOWN", "active target starts in UNKNOWN state")
	_assert_true(is_equal_approx(float(snapshot.get("active_target_distance", 0.0)), 20.0), "active target distance is reported")
	_assert_true(float(snapshot.get("active_target_bearing_degrees", 0.0)) > 80.0, "active target bearing points east")

func _test_reaching_active_target_completes_it_and_reports_reward() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("camp", Vector3(20.0, 0.0, 0.0), 8.0, "Dizüstü Kampı")
	var snapshot := exploration.update_explorer_position(Vector3(19.0, 0.0, 0.0))
	_assert_true(str(snapshot.get("active_target", "")) == "camp", "reached landmark remains reported as active target")
	_assert_true(str(snapshot.get("active_target_state", "")) == "COMPLETED", "reached target completes")
	var event: Dictionary = snapshot.get("event", {})
	_assert_true(str(event.get("type", "")) == "discovery", "discovery event is reported")
	_assert_true(str(event.get("landmark_id", "")) == "camp", "discovery event identifies the landmark")
	_assert_true(not str(event.get("message", "")).is_empty(), "discovery event includes a player message")
	var reward: Dictionary = event.get("reward", {})
	_assert_true(float(reward.get("fuel", 0.0)) > 0.0, "discovery reward restores fuel")

func _test_completing_target_selects_next_unknown_landmark() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("near", Vector3(20.0, 0.0, 0.0), 8.0, "Yakın Nokta")
	exploration.register_landmark("far", Vector3(60.0, 0.0, 0.0), 8.0, "Uzak Nokta")
	exploration.update_explorer_position(Vector3.ZERO)
	var completed := exploration.update_explorer_position(Vector3(19.0, 0.0, 0.0))
	_assert_true(str(completed.get("active_target", "")) == "near", "completed target remains visible in the completion event")
	var snapshot := exploration.update_explorer_position(Vector3(19.0, 0.0, 0.0))
	_assert_true(str(snapshot.get("active_target", "")) == "far", "next update selects the next unknown landmark")
	_assert_true(str(snapshot.get("active_target_state", "")) == "UNKNOWN", "next active target starts in UNKNOWN state")

func _test_minimap_snapshot_marks_active_target() -> void:
	var exploration := ExplorationSystem.new()
	exploration.register_landmark("camp", Vector3(20.0, 0.0, 0.0), 8.0, "Dizüstü Kampı")
	exploration.register_landmark("tower", Vector3(-40.0, 0.0, 0.0), 8.0, "Batık Kule")
	exploration.update_explorer_position(Vector3.ZERO)
	var snapshot := exploration.get_minimap_snapshot()
	_assert_true(str(snapshot.get("active_target", "")) == "camp", "minimap exposes the active target")
	var active_count := 0
	for landmark in snapshot.get("landmarks", []):
		if bool(landmark.get("active_target", false)):
			active_count += 1
	_assert_true(active_count == 1, "minimap marks exactly one active target")

func _test_day_cycle_time_is_controlled_and_bounded() -> void:
	var cycle := DayNightCycle.new()
	cycle.set_time_of_day(6.5)
	var sunrise := cycle.get_snapshot()
	_assert_true(is_equal_approx(float(sunrise.get("hour", 0.0)), 6.5), "day cycle exposes exact controlled time")
	cycle.advance_time(450.0)
	var night := cycle.get_snapshot()
	_assert_true(float(night.get("hour", 0.0)) > 23.0 or float(night.get("hour", 0.0)) < 1.0, "advancing eighteen hours crosses midnight")
	_assert_true(str(night.get("phase", "")) == "night", "midnight is classified as night")

func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)
