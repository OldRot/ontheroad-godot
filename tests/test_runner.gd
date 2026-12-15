extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	await process_frame
	await _run_tests()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _run_tests() -> void:
	var packed_scene: PackedScene = load("res://main.tscn")
	_assert_true(packed_scene != null, "main scene loads")
	if packed_scene == null:
		return
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(1.0).timeout
	_assert_true(str(ProjectSettings.get_setting("application/run/main_scene", "")) == "res://scenes/main_menu.tscn", "main menu is the default main scene")
	_assert_true(scene.get_node_or_null("TestArena") == null, "open-world scene excludes the controlled vehicle test arena")
	_assert_true(scene.get_node_or_null("OpenWorldTerrain") != null, "open-world scene keeps its dedicated terrain")
	var terrain := scene.get_node_or_null("OpenWorldTerrain")
	_assert_true(terrain != null and terrain.get_node_or_null("EskiAntenStructure") != null, "antenna landmark has a terrain structure")
	_assert_true(terrain != null and terrain.get_node_or_null("HaritaIstasyonuStructure") != null, "station landmark has a terrain structure")
	var route_markers := terrain.get_node_or_null("RouteMarkers") if terrain != null else null
	_assert_true(route_markers != null and route_markers.get_child_count() >= 6, "open world has a route marker set")

	var vehicle: VehicleBody3D = scene.get_node_or_null("SUV")
	_assert_true(vehicle != null, "SUV exists")
	if vehicle == null:
		return
	_assert_true(vehicle.mass == 2600.0, "SUV mass is configured")
	var collision := vehicle.get_node_or_null("BodyCollision")
	_assert_true(collision != null, "SUV has body collision")
	var wheel_count := 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D:
			wheel_count += 1
			var wheel_visual := child.get_node_or_null("WheelVisual")
			if wheel_visual != null:
				var wheel_meshes := wheel_visual.find_children("*", "MeshInstance3D", true, false)
				var wheel_surface_count := 0
				for wheel_mesh_node in wheel_meshes:
					var wheel_mesh := wheel_mesh_node as MeshInstance3D
					if wheel_mesh != null and wheel_mesh.mesh != null:
						wheel_surface_count += wheel_mesh.mesh.get_faces().size()
				_assert_true(wheel_meshes.size() >= 8, "Blender wheel has grouped detailed components")
				_assert_true(wheel_surface_count >= 12000, "Blender wheel retains substantial tread and rim geometry")
				_assert_true(is_equal_approx(wheel_visual.scale.y, 0.66 / 0.70047), "wheel visual radius matches physics radius")
	_assert_true(wheel_count == 4, "SUV has four physical wheels")
	var contact_shadow_count := 0
	for index in range(1, 5):
		var contact_shadow := vehicle.get_node_or_null("ContactShadow%d" % index) as MeshInstance3D
		if contact_shadow != null:
			contact_shadow_count += 1
	_assert_true(contact_shadow_count == 4, "SUV has four wheel contact shadows")
	var visual := vehicle.get_node_or_null("VehicleVisual")
	_assert_true(visual != null, "detailed vehicle visual exists")
	if visual != null:
		var high_body := visual.get_node_or_null("BodyHigh")
		var lod_body := visual.get_node_or_null("BodyLOD")
		_assert_true(high_body != null, "Blender high-detail body is loaded")
		_assert_true(lod_body != null, "Blender LOD body is loaded")
		if high_body != null:
			_assert_true(high_body.find_children("*", "MeshInstance3D", true, false).size() >= 80, "high-detail body contains substantial geometry")
			for accessory_name in ["RoofRack", "JerryCan", "SpareCarrier"]:
				_assert_true(high_body.get_node_or_null(accessory_name) != null, "SUV accessory %s is attached" % accessory_name)
			if lod_body != null:
				for accessory_name in ["RoofRack", "JerryCan", "SpareCarrier"]:
					_assert_true(lod_body.get_node_or_null(accessory_name) != null, "SUV accessory %s is attached to LOD body" % accessory_name)
		_assert_true(lod_body != null and not lod_body.visible, "LOD body starts hidden")
		visual.call("set_lod", true)
		_assert_true(lod_body != null and lod_body.visible and not high_body.visible, "LOD body replaces high-detail body")
		visual.call("set_lod", false)
		_assert_true(high_body != null and high_body.visible and not lod_body.visible, "high-detail body restores near camera")
	var hud := scene.get_node_or_null("HUD")
	var exploration_target_labels := hud.find_children("ExplorationTargetLabel", "Label", true, false) if hud != null else []
	_assert_true(exploration_target_labels.is_empty(), "HUD shows no quest objective labels")
	var camera: Camera3D = scene.get_node_or_null("ChaseCamera")
	_assert_true(camera != null and camera.current, "chase camera is current")
	if camera != null:
		_assert_true(camera.global_position.z > vehicle.global_position.z, "chase camera stays behind the SUV")
	var weather_system := scene.get_node_or_null("WeatherSystem")
	_assert_true(weather_system != null and weather_system.get_node_or_null("WorldEnvironment") != null, "world environment exists")
	_assert_true(weather_system != null, "weather system exists")
	if weather_system != null:
		var weather_snapshot: Dictionary = weather_system.call("get_weather_snapshot")
		_assert_true(str(weather_snapshot.get("weather", "")) == "sunny", "weather starts sunny")
		for weather_key in ["weather", "label", "wetness", "rain", "snow", "fog", "atmospheric_fog", "wind"]:
			_assert_true(weather_snapshot.has(weather_key), "weather snapshot exposes %s" % weather_key)
		weather_system.call("set_weather", "rain")
		await create_timer(1.8).timeout
		weather_snapshot = weather_system.call("get_weather_snapshot")
		_assert_true(str(weather_snapshot.get("weather", "")) == "rain", "rain weather can be selected")
		_assert_true(float(weather_snapshot.get("wetness", 0.0)) > 0.5, "rain wets the environment")
		_assert_true(float(weather_snapshot.get("rain", 0.0)) > 0.5, "rain precipitation becomes active")
		var puddles := weather_system.get_node_or_null("Puddles")
		_assert_true(puddles != null and puddles.get_child_count() >= 4, "rain puddle set exists")
		if puddles != null and puddles.get_child_count() > 0:
			var puddle := puddles.get_child(0) as MeshInstance3D
			_assert_true(puddle != null and puddle.visible, "rain puddles become visible when wet")
		_assert_true(weather_system.get_node_or_null("RainParticles") != null, "rain particle system exists")
		_assert_true(weather_system.get_node_or_null("SnowParticles") != null, "snow particle system exists")
		weather_system.call("set_weather", "fog")
		await create_timer(1.8).timeout
		weather_snapshot = weather_system.call("get_weather_snapshot")
		_assert_true(float(weather_snapshot.get("fog", 0.0)) > 0.02, "fog reaches its visible density target")
		_assert_true(float(weather_snapshot.get("atmospheric_fog", 0.0)) > 0.9, "fog reaches its atmospheric strength target")
		var atmospheric_fog := weather_system.get_node_or_null("AtmosphericFogParticles")
		_assert_true(atmospheric_fog != null, "atmospheric fog particle system exists")
		if atmospheric_fog != null:
			_assert_true(atmospheric_fog.emitting, "atmospheric fog activates in fog weather")
		var fog_bank := weather_system.get_node_or_null("FogBank")
		_assert_true(fog_bank != null, "fog bank visual exists")
		if fog_bank != null:
			_assert_true(bool(fog_bank.visible), "fog bank becomes visible in fog weather")
		var environment := weather_system.get_node_or_null("WorldEnvironment") as WorldEnvironment
		_assert_true(environment != null and environment.environment.fog_density > 0.02, "environment applies fog density")
		var environment_snapshot: Dictionary = weather_system.call("get_environment_snapshot")
		_assert_true(bool(environment_snapshot.get("fog_enabled", false)), "atmospheric fog mode is enabled")
		_assert_true(int(environment_snapshot.get("fog_mode", -1)) == Environment.FOG_MODE_EXPONENTIAL, "atmosphere uses exponential fog")
		_assert_true(float(environment_snapshot.get("fog_density", 0.0)) > 0.02, "atmosphere snapshot exposes dense fog")
		_assert_true(str(environment_snapshot.get("atmosphere_profile", "")) == "fog", "fog selects a dedicated render atmosphere profile")
		_assert_true(float(environment_snapshot.get("fog_sky_affect", 0.0)) > 0.85, "fog atmosphere affects the rendered sky")
		weather_system.call("set_weather", "storm")
		await create_timer(0.2).timeout
		weather_system.call("trigger_lightning")
		await process_frame
		var lightning_snapshot: Dictionary = weather_system.call("get_lightning_snapshot")
		_assert_true(float(lightning_snapshot.get("flash", 0.0)) > 0.0, "manual lightning produces a deterministic flash")
		_assert_true(float(lightning_snapshot.get("light_energy", 0.0)) > 0.0, "manual lightning illuminates the scene")
		_assert_true(int(lightning_snapshot.get("trigger_count", 0)) > 0, "lightning snapshot records the trigger")
		_assert_true(int(lightning_snapshot.get("seed", 0)) == 20260712, "lightning uses a fixed deterministic seed")
		var first_schedule: Array = (lightning_snapshot.get("schedule", []) as Array).duplicate()
		_assert_true(first_schedule.size() == 64, "lightning exposes a complete deterministic schedule")
		weather_system.call("reset_lightning_schedule")
		var reset_snapshot: Dictionary = weather_system.call("get_lightning_snapshot")
		_assert_true((reset_snapshot.get("schedule", []) as Array) == first_schedule, "resetting lightning reproduces the identical seeded schedule")
		var seeded_rng := RandomNumberGenerator.new()
		seeded_rng.seed = 20260712
		var expected_delay := seeded_rng.randf_range(4.0, 10.0)
		weather_system.set("lightning_timer", expected_delay)
		await create_timer(expected_delay + 0.1).timeout
		lightning_snapshot = weather_system.call("get_lightning_snapshot")
		_assert_true(int(lightning_snapshot.get("trigger_count", 0)) >= 2, "automatic lightning triggers from the deterministic schedule")
		_assert_true(int(lightning_snapshot.get("sequence_index", 0)) > 0, "automatic lightning advances the deterministic sequence")
		_assert_true(float(lightning_snapshot.get("next_interval", 0.0)) >= 4.0 and float(lightning_snapshot.get("next_interval", 0.0)) <= 10.0, "next lightning interval stays within the deterministic bounds")
		weather_system.call("set_weather", "sunny")
		await create_timer(1.8).timeout
	var has_light := false
	for node in scene.find_children("*", "DirectionalLight3D", true, false):
		if not node.is_queued_for_deletion():
			has_light = true
			break
	_assert_true(has_light, "directional sunlight exists")
	var wheel_contacts := 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D and child.is_in_contact():
			wheel_contacts += 1
	_assert_true(wheel_contacts >= 3, "at least three wheels contact the ground")
	_assert_true(vehicle.global_position.y > 0.0, "SUV remains above ground")
	var visible_contact_shadows := 0
	for index in range(1, 5):
		var contact_shadow := vehicle.get_node_or_null("ContactShadow%d" % index) as MeshInstance3D
		if contact_shadow != null and contact_shadow.visible:
			visible_contact_shadows += 1
	_assert_true(visible_contact_shadows >= 3, "contact shadows appear under grounded wheels")

	var wheel_states: Array = vehicle.call("get_wheel_states")
	_assert_true(wheel_states.size() == 4, "vehicle exposes four independent wheel states")
	if wheel_states.size() == 4:
		for wheel_state in wheel_states:
			_assert_true(wheel_state.has("surface"), "wheel state exposes its current surface")
			_assert_true(wheel_state.has("grip"), "wheel state exposes calculated grip")
			_assert_true(wheel_state.has("pressure"), "wheel state exposes tire pressure")
			_assert_true(wheel_state.has("wear"), "wheel state exposes tire wear")
			_assert_true(wheel_state.has("mud"), "wheel state exposes accumulated mud")
			_assert_true(wheel_state.has("temperature"), "wheel state exposes tire heat")
			_assert_true(wheel_state.has("punctured"), "wheel state exposes puncture state")
	var snapshot: Dictionary = vehicle.call("get_mechanics_snapshot")
	for mechanic_key in ["gear", "drive_mode", "engine_rpm", "speed_kmh", "fuel", "damage", "odometer", "trip_distance", "surface", "traction_control", "abs_active", "diff_lock"]:
		_assert_true(snapshot.has(mechanic_key), "mechanics snapshot exposes %s" % mechanic_key)
	_assert_true(float(snapshot.get("fuel", 0.0)) > 0.0, "vehicle starts with fuel")
	_assert_true(float(snapshot.get("damage", 1.0)) == 0.0, "vehicle starts undamaged")
	_assert_true(int(snapshot.get("gear", 0)) == 0, "vehicle starts in neutral")
	_assert_true(str(snapshot.get("drive_mode", "")) == "4WD", "vehicle starts in four-wheel drive")
	_assert_true(vehicle.call("get_surface_type") in ["road", "grass", "mud", "rock"], "current ground has a recognized surface type")
	var open_world_controller := scene.get_tree().get_first_node_in_group("open_world_controller")
	_assert_true(open_world_controller != null, "open world controller is registered")
	if open_world_controller != null:
		_assert_true(not open_world_controller.has_method("_apply_discovery_event"), "open world has no discovery reward handler")

	await _press_keys_for(["X"], 0.1)
	var mode_snapshot: Dictionary = vehicle.call("get_mechanics_snapshot")
	_assert_true(str(mode_snapshot.get("drive_mode", "")) == "2WD", "X switches between four-wheel and rear-wheel drive")
	await _press_keys_for(["X"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(str(mode_snapshot.get("drive_mode", "")) == "4WD", "X restores four-wheel drive")
	await _press_keys_for(["L"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(bool(mode_snapshot.get("diff_lock", false)), "L engages differential lock")
	await _press_keys_for(["T"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(not bool(mode_snapshot.get("traction_control", true)), "T disables traction control")
	await _press_keys_for(["B"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(not bool(mode_snapshot.get("abs_active", false)), "B disables ABS")
	await _press_keys_for(["G"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(str(mode_snapshot.get("gearbox_mode", "")) == "MANUAL", "G toggles gearbox mode")
	await _press_keys_for(["G"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(str(mode_snapshot.get("gearbox_mode", "")) == "AUTO", "G restores automatic gearbox mode")

	vehicle.call("register_collision", 12.0)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(float(mode_snapshot.get("damage", 0.0)) > 0.0, "collision increases vehicle damage")
	_assert_true(int(mode_snapshot.get("collision_count", 0)) > 0, "collision count is recorded")
	vehicle.call("puncture_wheel", 0)
	var punctured_states: Array = vehicle.call("get_wheel_states")
	_assert_true(bool(punctured_states[0].get("punctured", false)), "wheel can be punctured independently")
	vehicle.call("repair_vehicle")
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	punctured_states = vehicle.call("get_wheel_states")
	_assert_true(float(mode_snapshot.get("damage", 1.0)) == 0.0, "repair clears vehicle damage")
	_assert_true(float(mode_snapshot.get("fuel", 0.0)) == 100.0, "repair refills fuel")
	_assert_true(not bool(punctured_states[0].get("punctured", true)), "repair restores punctured wheels")
	vehicle.call("refuel_vehicle")
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(float(mode_snapshot.get("fuel", 0.0)) == 100.0, "F refuels the vehicle")
	vehicle.call("register_collision", 12.0)
	vehicle.call("puncture_wheel", 0)
	vehicle.call("reset_vehicle")
	await create_timer(0.8).timeout
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	punctured_states = vehicle.call("get_wheel_states")
	_assert_true(float(mode_snapshot.get("damage", 1.0)) == 0.0, "full reset clears vehicle damage")
	_assert_true(float(mode_snapshot.get("fuel", 0.0)) == 100.0, "full reset refills fuel")
	_assert_true(not bool(punctured_states[0].get("punctured", true)), "full reset restores punctured wheels")
	_assert_true(str(mode_snapshot.get("drive_mode", "")) == "4WD", "full reset restores four-wheel drive")
	_assert_true(str(mode_snapshot.get("gearbox_mode", "")) == "AUTO", "full reset restores automatic gearbox")
	_assert_true(vehicle.get_node_or_null("EngineSound") != null, "procedural engine audio exists")
	var vehicle_visual := vehicle.get_node_or_null("VehicleVisual") as Node
	_assert_true(vehicle_visual != null and vehicle_visual.has_method("set_wheel_mud"), "tyre mud supports per-wheel updates")
	var vehicle_doors := vehicle.call("get_doors") as Node
	_assert_true(vehicle_doors != null, "SUV exposes an interactive door system")
	if vehicle_doors != null:
		_assert_true(int(vehicle_doors.call("get_door_count")) == 5, "SUV has five independently animated door panels")
		_assert_true(bool(vehicle_doors.call("toggle_door", "Door_1_L")), "driver-side front door opens")
		await create_timer(0.2).timeout
		_assert_true(bool(vehicle_doors.call("close_door", "Door_1_L")), "driver-side front door closes")
		await create_timer(0.4).timeout
		var door_snapshots: Array = vehicle_doors.call("get_door_snapshot")
		var closed_door_positions := {}
		for door_snapshot in door_snapshots:
			closed_door_positions[str(door_snapshot.get("name", ""))] = door_snapshot.get("door_position", Vector3.ZERO)
		var front_door_snapshot: Dictionary = {}
		for door_snapshot in door_snapshots:
			if str(door_snapshot.get("name", "")) == "Door_1_L":
				front_door_snapshot = door_snapshot
				break
		_assert_true(str(front_door_snapshot.get("window", "")) == "FrontWindow_L", "front door owns the matching side window")
		_assert_true(str(front_door_snapshot.get("pivot", "")) != "", "door snapshot exposes its hinge pivot")
		for door_name in ["Door_1_L", "Door_1_R", "Door_2_L", "Door_2_R", "Door_4"]:
			_assert_true(bool(vehicle_doors.call("open_door", door_name)), "%s opens" % door_name)
		await create_timer(0.6).timeout
		_assert_true((vehicle_doors.call("get_open_door_names") as Array[String]).size() == 5, "all five SUV door panels can animate open")
		for open_snapshot in vehicle_doors.call("get_door_snapshot"):
			var open_name := str(open_snapshot.get("name", ""))
			var closed_position := closed_door_positions.get(open_name, Vector3.ZERO) as Vector3
			var open_position := open_snapshot.get("door_position", Vector3.ZERO) as Vector3
			var side := float(open_snapshot.get("side", 0.0))
			if open_name == "Door_4":
				# The single tailgate hinges at the top and swings up and rearward, carrying the spare tyre.
				_assert_true(open_position.y > closed_position.y + 0.15 and (open_position - closed_position).length() > 0.3, "%s opens upward and rearward" % open_name)
			else:
				_assert_true((open_position.x - closed_position.x) * side > 0.20, "%s opens outboard" % open_name)
			var window_name := str(open_snapshot.get("window", ""))
			if not window_name.is_empty():
				var window_position := open_snapshot.get("window_position", Vector3.ZERO) as Vector3
				if open_name == "Door_4":
					_assert_true(window_position.y > closed_position.y + 0.10, "%s travels with the tailgate" % window_name)
				else:
					_assert_true((window_position.x - closed_position.x) * side > 0.15, "%s travels with its matching door" % window_name)
		vehicle_doors.call("close_all_doors")
	var player := scene.get_node_or_null("Player") as CharacterBody3D
	_assert_true(player != null, "player character exists")
	if player != null:
		_assert_true(vehicle.call("has_occupant"), "player occupies the SUV at startup")
		var interaction_snapshot: Dictionary = player.call("get_interaction_snapshot")
		_assert_true(str(interaction_snapshot.get("state", "")) == "in_vehicle", "player starts inside the SUV")
		_assert_true(str(interaction_snapshot.get("seat_door", "")) == "Door_1_L", "player starts in the driver seat")
		player.call("_exit_vehicle")
		await process_frame
		interaction_snapshot = player.call("get_interaction_snapshot")
		_assert_true(str(interaction_snapshot.get("state", "")) == "on_foot", "player exits onto foot")
		_assert_true(not vehicle.call("has_occupant"), "exiting clears the SUV occupant")
		var first_person_camera := player.get_node_or_null("FirstPersonCamera") as Camera3D
		_assert_true(first_person_camera != null and first_person_camera.current, "character mode activates the first-person camera")
		if first_person_camera != null:
			player.set("_look_pitch", 0.37)
			player.call("_apply_mouse_look", Vector2(0.0, -1.0))
			_assert_true(is_equal_approx(first_person_camera.rotation.x, float(player.get("_look_pitch"))), "mouse pitch is applied to the first-person camera")
		_assert_true(camera != null and not camera.current, "character mode deactivates the chase camera")
		_assert_true(player.visible, "character is visible after exiting the SUV")
		_assert_true(player.collision_layer == 4, "character collision is restored after exiting the SUV")
		var vehicle_position_before_walk := vehicle.global_position
		var player_position_before_walk := player.global_position
		await _press_keys_for(["W"], 0.25)
		var walked_delta := player.global_position - player_position_before_walk
		var expected_walk_direction := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, player.global_rotation.y)
		_assert_true(walked_delta.dot(expected_walk_direction) > 0.1, "W walks the character toward the first-person view direction")
		_assert_true(vehicle.global_position.distance_to(vehicle_position_before_walk) < 0.05, "walking input does not move the unoccupied SUV")
		_assert_true(is_zero_approx(vehicle.engine_force), "walking input does not apply engine force to the unoccupied SUV")
		_assert_true(not bool(player.call("try_enter_vehicle", "Door_1_R")), "passenger seat rejects entry")
		await process_frame
		interaction_snapshot = player.call("get_interaction_snapshot")
		_assert_true(str(interaction_snapshot.get("state", "")) == "on_foot", "passenger door cannot create an undrivable occupied state")
		_assert_true(bool(player.call("try_enter_vehicle", "Door_1_L")), "driver seat accepts entry")
		await process_frame
		_assert_true(vehicle.call("has_occupant"), "player can re-enter the SUV")
		_assert_true(not player.visible, "character model is hidden while seated in the SUV")
		_assert_true(player.collision_layer == 0, "character collision is disabled while seated in the SUV")
		_assert_true(camera != null and camera.current, "vehicle mode restores the chase camera")
		_assert_true(first_person_camera != null and not first_person_camera.current, "vehicle mode deactivates the first-person camera")
		var driver_camera := vehicle.get_node_or_null("DriverCamera") as Camera3D
		_assert_true(driver_camera != null, "driver first-person camera exists")
		vehicle.call("set_first_person", true)
		await process_frame
		_assert_true(driver_camera != null and driver_camera.current, "first-person mode activates the driver camera")
		_assert_true(bool(vehicle.call("is_camera_transitioning")), "cockpit entry eases instead of cutting")
		var steering_spinner := vehicle.get_node_or_null("VehicleVisual/SteeringPivot/SteeringSpinner") as Node3D
		vehicle.steering = 0.4
		await process_frame
		_assert_true(steering_spinner != null and is_equal_approx(steering_spinner.rotation.z, -0.4 * 2.4), "steering wheel turns with the steering angle")
		var dashboard_skeleton := vehicle.get_node_or_null("VehicleVisual/Dashboard") as MeshInstance3D
		_assert_true(dashboard_skeleton != null, "cockpit dashboard skeleton exists")
		var steering_column := vehicle.get_node_or_null("VehicleVisual/SteeringColumn") as MeshInstance3D
		_assert_true(steering_column != null, "cockpit steering column exists")
		var rear_mirror := vehicle.get_node_or_null("VehicleVisual/RearViewMirror") as MeshInstance3D
		_assert_true(rear_mirror != null, "cockpit rear-view mirror exists")
		var sun_visor := vehicle.get_node_or_null("VehicleVisual/SunVisor_L") as MeshInstance3D
		_assert_true(sun_visor != null, "cockpit sun visor exists")
		var a_pillar := vehicle.get_node_or_null("VehicleVisual/APillar_R") as MeshInstance3D
		_assert_true(a_pillar != null, "cockpit A-pillar exists")
		vehicle.steering = 0.0
		await create_timer(0.45).timeout
		_assert_true(driver_camera != null and driver_camera.current, "cockpit entry settles on the driver camera")
		_assert_true(not bool(vehicle.call("is_camera_transitioning")), "cockpit entry transition ends")
		vehicle.call("set_first_person", false)
		await process_frame
		_assert_true(driver_camera != null and driver_camera.current, "cockpit exit keeps the driver camera while it eases out")
		await create_timer(0.45).timeout
		_assert_true(driver_camera != null and not driver_camera.current, "cockpit exit releases the driver camera")
		vehicle.call("set_headlights", true)
		mode_snapshot = vehicle.call("get_mechanics_snapshot")
		_assert_true(bool(mode_snapshot.get("headlights", false)), "headlights state toggles on")
		var headlight_spot := vehicle.get_node_or_null("VehicleVisual/HeadlightSpot_L") as SpotLight3D
		_assert_true(headlight_spot != null and headlight_spot.visible, "headlight spotlights turn on")
		vehicle.call("set_headlights", false)
		var wiper_pivot := vehicle.get_node_or_null("VehicleVisual/WiperPivot_L") as Node3D
		_assert_true(wiper_pivot != null, "windshield wiper pivots exist for rainy weather")
		var dust_state: Dictionary = vehicle.call("get_dust_state")
		_assert_true(int(dust_state.get("emitters", 0)) == 4, "every wheel has a dust emitter")
		var rain_system := scene.get_tree().get_first_node_in_group("weather_system")
		if rain_system != null:
			rain_system.call("set_weather", "rain")
			rain_system.set("rain_strength", 0.8)
			vehicle.call("_update_wipers", 0.6)
			await process_frame
			var wiper_state: Dictionary = vehicle.call("get_wiper_state")
			_assert_true(bool(wiper_state.get("sweeping", false)), "wipers sweep when it rains")
			_assert_true(absf(float(wiper_state.get("left_angle", 1.35)) - 1.35) > 0.05, "wiper arm leaves its parked position while sweeping")
			rain_system.call("set_weather", "sunny")
			rain_system.set("rain_strength", 0.0)
		vehicle.linear_velocity = vehicle.global_basis.z * 18.0
		await process_frame
		await physics_frame
		vehicle.call("_update_wheel_dust")
		var dust_moving: Dictionary = vehicle.call("get_dust_state")
		_assert_true(int(dust_moving.get("emitting", 0)) >= 1, "wheel dust emits while driving")
		vehicle.linear_velocity = vehicle.global_basis.z * 20.0
		await process_frame
		var speed_needle := vehicle.get_node_or_null("VehicleVisual/GaugeCluster/SpeedNeedle") as Node3D
		_assert_true(speed_needle != null and speed_needle.rotation.z > -1.6 and speed_needle.rotation.z < 0.0, "speedometer needle sweeps clockwise with vehicle speed")
		var gauge_cluster := vehicle.get_node_or_null("VehicleVisual/GaugeCluster") as Node3D
		_assert_true(gauge_cluster != null and gauge_cluster.get_child_count() > 12, "gauge cluster has dials, rims and tick marks")
		vehicle.linear_velocity = Vector3.ZERO
		await process_frame
		_assert_true(camera != null and camera.current, "leaving first-person restores the chase camera")
	_assert_true(vehicle.get_node_or_null("SurfaceSound") != null, "procedural surface audio exists")
	_assert_true(vehicle.get_node_or_null("SkidSound") != null, "procedural skid audio exists")
	_assert_true(vehicle.get_node_or_null("ImpactSound") != null, "procedural impact audio exists")
	var traction_wheels := 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D and child.use_as_traction:
			traction_wheels += 1
	_assert_true(traction_wheels == 4, "4WD mode uses all four traction wheels")
	await _press_keys_for(["X"], 0.1)
	traction_wheels = 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D and child.use_as_traction:
			traction_wheels += 1
	_assert_true(traction_wheels == 2, "2WD mode uses two rear traction wheels")
	await _press_keys_for(["X"], 0.1)
	await _press_keys_for(["G"], 0.1)
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(str(mode_snapshot.get("gearbox_mode", "")) == "MANUAL", "manual gearbox mode is active for shift test")
	var manual_gear := int(mode_snapshot.get("gear", 0))
	vehicle.call("shift_gear_up")
	_assert_true(int(vehicle.call("get_mechanics_snapshot").get("gear", 0)) > manual_gear, "manual gearbox shifts up")
	await create_timer(1.2).timeout
	_assert_true(vehicle.call("get_telemetry").size() >= 1, "mechanics telemetry is recorded")
	await _press_keys_for(["G"], 0.1)
	await _press_keys_for(["L"], 0.1)
	await _press_keys_for(["T"], 0.1)
	await _press_keys_for(["B"], 0.1)
	await _press_keys_for(["L"], 0.1)
	await _press_keys_for(["T"], 0.1)
	await _press_keys_for(["B"], 0.1)
	var restored_modes: Dictionary = vehicle.call("get_mechanics_snapshot")
	_assert_true(not bool(restored_modes.get("diff_lock", true)), "mechanics test restores differential lock")
	_assert_true(bool(restored_modes.get("traction_control", false)), "mechanics test restores traction control")
	_assert_true(bool(restored_modes.get("abs_active", false)), "mechanics test restores ABS")
	_assert_true(str(restored_modes.get("gearbox_mode", "")) == "AUTO", "mechanics test restores automatic gearbox")
	await _press_keys_for(["G"], 0.1)
	var physical_manual_gear := int(vehicle.call("get_mechanics_snapshot").get("gear", 0))
	await _press_keys_for(["Z"], 0.1)
	_assert_true(int(vehicle.call("get_mechanics_snapshot").get("gear", 0)) > physical_manual_gear, "Z key shifts manual gearbox up")
	await _press_keys_for(["G"], 0.1)

	var spawn_origin := (vehicle.get("_spawn_transform") as Transform3D).origin
	var start_position := vehicle.global_position
	await _press_keys_for(["W"], 1.0)
	var driven_distance := start_position.distance_to(vehicle.global_position)
	_assert_true(driven_distance > 0.5, "physical W key event moves the SUV")
	var rear_wheel := vehicle.get_node("Wheel1") as VehicleWheel3D
	var wheel_visual_before := rear_wheel.get_node("WheelVisual") as Node3D
	var wheel_rotation_before := wheel_visual_before.global_transform.basis.get_rotation_quaternion()
	await _press_keys_for(["W"], 0.4)
	var wheel_rotation_after := wheel_visual_before.global_transform.basis.get_rotation_quaternion()
	_assert_true(wheel_rotation_before.angle_to(wheel_rotation_after) > 0.001, "wheel visuals rotate with physical wheel transform")
	_assert_true(absf(rear_wheel.get_rpm()) > 0.1, "physical wheel reports contact-driven RPM")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["W", "A"], 1.0)
	_assert_true(vehicle.global_position.x < start_position.x - 0.15, "A steers left")
	var a_key := InputEventKey.new()
	a_key.physical_keycode = KEY_A
	a_key.pressed = true
	Input.parse_input_event(a_key)
	await create_timer(0.15).timeout
	_assert_true(vehicle.steering > 0.0, "A applies positive left steering")
	a_key.pressed = false
	Input.parse_input_event(a_key)
	await process_frame
	var steering_wheel_count := 0
	var non_steering_wheel_count := 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D:
			if child.use_as_steering:
				steering_wheel_count += 1
			else:
				non_steering_wheel_count += 1
	_assert_true(steering_wheel_count == 2, "exactly two front wheels accept steering")
	_assert_true(non_steering_wheel_count == 2, "two rear wheels do not accept steering")
	for child in vehicle.get_children():
		if child is VehicleWheel3D and child.use_as_steering:
			_assert_true(child.get_node_or_null("WheelVisual") != null, "front wheel has Blender visual")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["W", "UP"], 1.0)
	_assert_true(vehicle.global_position.z < start_position.z - 0.15, "UP arrow drives forward")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["W", "D"], 1.0)
	_assert_true(vehicle.global_position.x > start_position.x + 0.15, "D steers right")
	var d_key := InputEventKey.new()
	d_key.physical_keycode = KEY_D
	d_key.pressed = true
	Input.parse_input_event(d_key)
	await create_timer(0.15).timeout
	_assert_true(vehicle.steering < 0.0, "D applies negative right steering")
	d_key.pressed = false
	Input.parse_input_event(d_key)
	await process_frame
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["S"], 1.0)
	_assert_true(vehicle.global_position.z > start_position.z + 0.15, "S reverses the SUV")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["W"], 1.0)
	var speed_before_brake := vehicle.linear_velocity.length()
	await _press_keys_for(["S"], 0.7)
	_assert_true(vehicle.linear_velocity.length() < speed_before_brake * 0.7, "S brakes the SUV")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["W"], 1.0)
	var speed_before_handbrake := vehicle.linear_velocity.length()
	var front_brake_before_handbrake := 0.0
	var wheel_index_before := 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D:
			if wheel_index_before >= 2:
				front_brake_before_handbrake = child.brake
			wheel_index_before += 1
	await _press_keys_for(["SPACE"], 0.1)
	_assert_true(vehicle.is_handbrake_engaged(), "SPACE engages the handbrake")
	_assert_true(vehicle.linear_velocity.length() > speed_before_handbrake * 0.7, "handbrake does not stop the SUV instantly")
	var rear_wheel_brake := 0.0
	var front_wheel_brake := 0.0
	var wheel_index := 0
	for child in vehicle.get_children():
		if child is VehicleWheel3D:
			if wheel_index < 2:
				rear_wheel_brake = child.brake
			else:
				front_wheel_brake = child.brake
			wheel_index += 1
	_assert_true(rear_wheel_brake > 0.0, "handbrake applies to the rear wheels")
	_assert_true(is_equal_approx(front_wheel_brake, front_brake_before_handbrake), "handbrake does not apply to the front wheels")
	await create_timer(1.0).timeout
	_assert_true(vehicle.linear_velocity.length() < speed_before_handbrake, "engaged handbrake slows the SUV progressively")
	_assert_true(vehicle.is_handbrake_engaged(), "handbrake stays engaged after key release")
	await _press_keys_for(["SPACE"], 0.1)
	_assert_true(not vehicle.is_handbrake_engaged(), "second SPACE releases the handbrake")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["W", "SHIFT"], 1.0)
	_assert_true(vehicle.global_position.distance_to(start_position) > 0.5, "SHIFT does not engage handbrake")
	_assert_true(not vehicle.is_handbrake_engaged(), "SHIFT is not a handbrake control")
	start_position = await _reset_to_spawn(vehicle, spawn_origin)

	await _press_keys_for(["R"], 0.1)
	await _wait_until_settled(vehicle)
	_assert_true(vehicle.global_position.distance_to(spawn_origin) < 0.5, "R resets the SUV")

	var service_mechanics: Object = vehicle.get("_mechanics")
	service_mechanics.set("fuel", 10.0)
	service_mechanics.set("damage", 0.6)
	service_mechanics.set("engine_damage", 0.3)
	vehicle.global_position = Vector3(88.0, 2.0, -82.0)
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	await create_timer(1.6).timeout
	mode_snapshot = vehicle.call("get_mechanics_snapshot")
	_assert_true(float(mode_snapshot.get("fuel", 0.0)) > 25.0, "camp service refuels a parked SUV")
	_assert_true(float(mode_snapshot.get("damage", 1.0)) < 0.6, "camp service repairs a parked SUV")
	vehicle.call("reset_vehicle")
	await create_timer(0.8).timeout

	scene.queue_free()
	await process_frame

	var lab_packed_scene: PackedScene = load("res://scenes/vehicle_lab.tscn")
	_assert_true(lab_packed_scene != null, "vehicle laboratory scene loads")
	if lab_packed_scene != null:
		var lab_scene := lab_packed_scene.instantiate()
		root.add_child(lab_scene)
		await process_frame
		await create_timer(0.5).timeout
		_assert_true(lab_scene.get_node_or_null("TestArena") != null, "vehicle laboratory includes the controlled test arena")
		_assert_true(lab_scene.get_node_or_null("OpenWorldTerrain") == null, "vehicle laboratory excludes the open-world terrain")
		_assert_true(lab_scene.get_node_or_null("WeatherSystem") == null, "vehicle laboratory excludes weather simulation")
		_assert_true(lab_scene.get_node_or_null("VehicleLabHUD") != null, "vehicle laboratory includes its dedicated telemetry HUD")
		var lab_vehicle := lab_scene.get_node_or_null("SUV") as VehicleBody3D
		_assert_true(lab_vehicle != null, "vehicle laboratory exposes the SUV")
		var lab_snapshot: Dictionary = lab_scene.call("get_lab_snapshot")
		_assert_true(lab_snapshot.has("run_time"), "vehicle laboratory exposes run timing")
		_assert_true(lab_snapshot.has("wheel_states"), "vehicle laboratory exposes per-wheel telemetry")
		var lab_hud := lab_scene.get_node_or_null("VehicleLabHUD")
		lab_hud.call("show_touch_controls")
		await process_frame
		var touch_layer := lab_hud.get_node_or_null("TouchControls") if lab_hud != null else null
		_assert_true(touch_layer != null and touch_layer.visible, "lab HUD can show touch controls")
		var gas_button: Button = null
		if touch_layer != null:
			for candidate in touch_layer.find_children("*", "Button", true, false):
				if candidate.text == "GAZ":
					gas_button = candidate
		_assert_true(gas_button != null, "touch controls expose a throttle button")
		if gas_button != null:
			gas_button.emit_signal("button_down")
			_assert_true(Input.is_action_pressed("drive_forward"), "touch throttle presses the drive action")
			gas_button.emit_signal("button_up")
			_assert_true(not Input.is_action_pressed("drive_forward"), "touch throttle release frees the drive action")
		lab_scene.queue_free()
		await process_frame

	var menu_packed_scene: PackedScene = load("res://scenes/main_menu.tscn")
	_assert_true(menu_packed_scene != null, "main menu scene loads")
	if menu_packed_scene != null:
		var menu_scene := menu_packed_scene.instantiate()
		root.add_child(menu_scene)
		await process_frame
		await create_timer(0.5).timeout
		var menu_background := menu_scene.get_node_or_null("MenuUI/MenuBackground")
		_assert_true(menu_background != null, "main menu draws its own animated background")
		_assert_true(menu_scene.get_node_or_null("TestArena") == null, "main menu does not borrow the game arena")
		_assert_true(menu_scene.get_node_or_null("MenuUI") != null, "main menu exposes its UI layer")
		var menu_buttons := menu_scene.find_children("*", "Button", true, false)
		_assert_true(menu_buttons.size() >= 5, "main menu exposes navigation buttons")
		menu_scene.queue_free()
		await process_frame

func _mouse_motion_event(relative_x: float, relative_y: float) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(relative_x, relative_y)
	return event


func _press_keys_for(key_names: Array[String], duration: float) -> void:
	var events: Array[InputEventKey] = []
	for key_name in key_names:
		var event := InputEventKey.new()
		event.physical_keycode = OS.find_keycode_from_string(key_name)
		event.pressed = true
		events.append(event)
		Input.parse_input_event(event)
	await create_timer(duration).timeout
	for event in events:
		event.pressed = false
		Input.parse_input_event(event)
	await process_frame

# Reset the SUV and return its settled position. The assertion compares against the
# vehicle's own spawn transform, because a parked SUV creeps slowly on the spawn slope.
func _reset_to_spawn(vehicle: VehicleBody3D, spawn_origin: Vector3) -> Vector3:
	vehicle.call("reset_vehicle")
	await _wait_until_settled(vehicle)
	var settled := vehicle.global_position
	_assert_true(settled.distance_to(spawn_origin) < 0.5, "reset returns the SUV to spawn")
	return settled

# The SUV drops onto the terrain after a reset. Let the suspension settle before the
# position is read, so a slow machine cannot fail the test on a fixed frame count.
func _wait_until_settled(vehicle: VehicleBody3D, max_seconds: float = 4.0) -> void:
	var physics_step := 1.0 / float(Engine.physics_ticks_per_second)
	var elapsed := 0.0
	while elapsed < max_seconds:
		await physics_frame
		elapsed += physics_step
		if elapsed >= 0.5 and vehicle.linear_velocity.length() < 0.2 and vehicle.angular_velocity.length() < 0.2:
			break
	await process_frame

func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)
