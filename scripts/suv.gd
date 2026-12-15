class_name OffroadSUV
extends VehicleBody3D

const WHEEL_STATE_SCRIPT := preload("res://scripts/wheel_state.gd")

const MASS_KG := 2600.0
const BRAKE_FORCE := VehicleDynamics.BRAKE_FORCE
const HANDBRAKE_FORCE := VehicleDynamics.HANDBRAKE_FORCE
const RESET_DELAY := 0.65
const WHEEL_PHYSICS_RADIUS := 0.66
const WHEEL_VISUAL_RADIUS := 0.69
const CONTACT_SHADOW_MAX_GAP := 0.40
const DRIVER_CAMERA_POSITION := Vector3(-0.55, 1.10, 0.74)
const COCKPIT_FOV := 82.0
const CAMERA_TRANSITION_TIME := 0.32

var _spawn_transform: Transform3D
var _reset_timer := 0.0
var _camera_yaw := 0.0
var _camera_pitch := -0.16
var _handbrake_engaged := false
var _visual: VehicleAssetVisual
var _contact_shadows: Array[MeshInstance3D] = []
var _wheel_states: Array[WheelState] = []
var _mechanics := VehicleDynamics.new()
var _current_surface := "road"
var _previous_velocity := Vector3.ZERO
var _surface_sound: AudioStreamPlayer
var _engine_sound: AudioStreamPlayer
var _skid_sound: AudioStreamPlayer
var _impact_sound: AudioStreamPlayer
var _telemetry_timer := 0.0
var _telemetry_samples: Array[Dictionary] = []
var _occupant: Node3D
var _occupant_seat := ""
var _fp_camera: Camera3D
var _steering_spinner: Node3D
var _first_person := false
var _camera_transition := 1.0
var _camera_transition_from := Transform3D.IDENTITY
var _camera_transition_from_fov := COCKPIT_FOV
var _camera_transition_to_cockpit := true
var _headlights_on := false
var _headlight_spots: Array[SpotLight3D] = []
var _speed_needle: Node3D
var _rpm_needle: Node3D
var _fuel_needle: Node3D
var _weather_system: WeatherSystem
var _wiper_pivots: Array[Node3D] = []
var _wiper_time := 0.0
var _wiper_sweep := 0.0
var _wiper_rain := 0.0
var _dust_emitters: Array[CPUParticles3D] = []

func _ready() -> void:
	_spawn_transform = global_transform
	mass = MASS_KG
	collision_layer = 1
	collision_mask = 2
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.22, 0.05)
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	_build_body()
	_build_wheels()
	_build_audio()
	_build_cockpit()
	_build_wheel_dust()
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _exit_tree() -> void:
	for audio_player: AudioStreamPlayer in [_engine_sound, _surface_sound, _skid_sound, _impact_sound]:
		if audio_player != null:
			audio_player.stop()
			audio_player.stream = null

func _physics_process(delta: float) -> void:
	var doors := get_doors()
	if doors != null:
		doors.set_locked(Vector2(linear_velocity.x, linear_velocity.z).length() > 0.35)
	if _occupant == null:
		engine_force = 0.0
		brake = BRAKE_FORCE
		steering = 0.0
	_handle_reset(delta)
	_handle_handbrake_toggle()
	_handle_vehicle_modes()
	_apply_driving()
	_update_wheel_states(delta)
	_update_contact_shadows()
	_update_wheel_visual_conditions()
	_update_wheel_dust()
	_update_audio(delta)
	_update_telemetry(delta)
	_previous_velocity = linear_velocity

func _get_weather_system() -> WeatherSystem:
	if not is_instance_valid(_weather_system):
		_weather_system = get_tree().get_first_node_in_group("weather_system") as WeatherSystem
	return _weather_system

func _update_wheel_states(delta: float) -> void:
	var speed := linear_velocity.length()
	var surface_counts := {}
	var rain := 0.0
	var wetness := 0.0
	var snow := 0.0
	var weather := _get_weather_system()
	if weather != null:
		var weather_snapshot: Dictionary = weather.get_weather_snapshot()
		rain = float(weather_snapshot.get("rain", 0.0))
		wetness = float(weather_snapshot.get("wetness", 0.0))
		snow = float(weather_snapshot.get("snow", 0.0))
	for index in range(_wheel_states.size()):
		var wheel := _get_wheel_by_index(index)
		if wheel == null:
			continue
		var detected_surface := _detect_wheel_surface(wheel)
		_wheel_states[index].update(delta, wheel, detected_surface, speed)
		if weather != null:
			_wheel_states[index].apply_rain(delta, rain, detected_surface, wetness, snow)
		if _wheel_states[index].contact:
			surface_counts[detected_surface] = int(surface_counts.get(detected_surface, 0)) + 1
	var dominant_surface := _current_surface
	var dominant_count := 0
	for surface_name in surface_counts:
		var count := int(surface_counts[surface_name])
		if count > dominant_count:
			dominant_surface = surface_name
			dominant_count = count
	_current_surface = dominant_surface

func _wheel_uses_traction(index: int) -> bool:
	return _mechanics.drive_mode == "4WD" or index < 2

func _detect_wheel_surface(wheel: VehicleWheel3D) -> String:
	var contact_body := wheel.get_contact_body()
	if contact_body == null:
		return "grass"
	return str(contact_body.get_meta("surface_type", "grass"))

func get_wheel_states() -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = []
	for index in range(_wheel_states.size()):
		var snapshot := _wheel_states[index].to_snapshot()
		snapshot["traction"] = _wheel_uses_traction(index)
		snapshots.append(snapshot)
	return snapshots

func get_mechanics_snapshot() -> Dictionary:
	var snapshot := _mechanics.get_snapshot(linear_velocity.length() * 3.6, _current_surface)
	snapshot["headlights"] = _headlights_on
	return snapshot

func get_surface_type() -> String:
	return _current_surface

func repair_vehicle() -> void:
	_mechanics.repair_vehicle(_wheel_states)

func refuel_vehicle() -> void:
	_mechanics.refuel_vehicle()

func apply_service(delta: float) -> void:
	_mechanics.service(delta)
	if _mechanics.damage <= 0.0 and _mechanics.engine_damage <= 0.0:
		for wheel_state in _wheel_states:
			wheel_state.repair()

func apply_discovery_reward(reward: Dictionary) -> void:
	_mechanics.apply_discovery_reward(reward)

func shift_gear_up() -> void:
	_mechanics.shift_up()

func shift_gear_down() -> void:
	_mechanics.shift_down()

func _on_body_entered(_body: Node) -> void:
	var impact_speed := (linear_velocity - _previous_velocity).length()
	if impact_speed > 2.5:
		_mechanics.apply_collision(impact_speed)
		if _impact_sound != null:
			_impact_sound.pitch_scale = clampf(0.65 + impact_speed * 0.08, 0.65, 1.8)
			_impact_sound.volume_db = clampf(-18.0 + impact_speed * 1.5, -18.0, -1.0)
			_impact_sound.play()
		if impact_speed > 7.0:
			for wheel_state in _wheel_states:
				if randf() < 0.22:
					wheel_state.puncture()

func register_collision(impact_speed: float) -> void:
	_mechanics.apply_collision(impact_speed)

func puncture_wheel(index: int) -> void:
	if index >= 0 and index < _wheel_states.size():
		_wheel_states[index].puncture()

func _build_audio() -> void:
	_engine_sound = _make_audio_player("EngineSound", _make_engine_stream(), -18.0)
	_surface_sound = _make_audio_player("SurfaceSound", _make_noise_stream(0.35), -28.0)
	_skid_sound = _make_audio_player("SkidSound", _make_noise_stream(0.8), -30.0)
	_impact_sound = _make_audio_player("ImpactSound", _make_impact_stream(), -12.0)
	_engine_sound.play()
	_surface_sound.play()
	_skid_sound.play()

func _make_audio_player(node_name: String, stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	return player

func _make_engine_stream() -> AudioStreamWAV:
	return _make_tone_stream(0.18, 72.0, 0.38, true)

func _make_noise_stream(roughness: float) -> AudioStreamWAV:
	return _make_tone_stream(0.22, 140.0, roughness, true)

func _make_impact_stream() -> AudioStreamWAV:
	return _make_tone_stream(0.16, 55.0, 0.9, false)

func _make_tone_stream(duration: float, frequency: float, noise_amount: float, looping: bool) -> AudioStreamWAV:
	var mix_rate := 11025
	var sample_count := int(duration * mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	var random := RandomNumberGenerator.new()
	random.seed = int(frequency * 100.0 + noise_amount * 1000.0)
	for index in range(sample_count):
		var time := float(index) / mix_rate
		var envelope := 1.0
		if not looping:
			envelope = 1.0 - float(index) / float(sample_count)
		var value := sin(time * TAU * frequency) * (1.0 - noise_amount) + random.randf_range(-1.0, 1.0) * noise_amount
		value = clampf(value * envelope, -1.0, 1.0)
		var pcm := int(value * 32767.0)
		bytes[index * 2] = pcm & 0xff
		bytes[index * 2 + 1] = (pcm >> 8) & 0xff
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = sample_count
	return stream

func _update_audio(_delta: float) -> void:
	if _engine_sound != null:
		_engine_sound.pitch_scale = clampf(0.65 + _mechanics.engine_rpm / 4200.0, 0.65, 2.4)
		var throttle := 0.0
		if _has_driver():
			throttle = Input.get_action_strength("drive_forward")
		_engine_sound.volume_db = lerpf(-24.0, -10.0, clampf(throttle, 0.0, 1.0))
	var max_slip := 0.0
	for wheel_state in _wheel_states:
		max_slip = maxf(max_slip, float(wheel_state.slip))
	if _skid_sound != null:
		_skid_sound.volume_db = lerpf(-40.0, -8.0, max_slip)
	if _surface_sound != null:
		var speed_volume := clampf(linear_velocity.length() / 28.0, 0.0, 1.0)
		_surface_sound.volume_db = lerpf(-40.0, -19.0, speed_volume)
		_surface_sound.pitch_scale = 0.75 + speed_volume * 0.65

func _update_telemetry(delta: float) -> void:
	_telemetry_timer += delta
	if _telemetry_timer < 1.0:
		return
	_telemetry_timer = 0.0
	var sample := get_mechanics_snapshot()
	sample["wheel_states"] = get_wheel_states()
	_telemetry_samples.append(sample)
	if _telemetry_samples.size() > 120:
		_telemetry_samples.remove_at(0)

func get_telemetry() -> Array[Dictionary]:
	return _telemetry_samples.duplicate()

func _update_wheel_visual_conditions() -> void:
	var weather := get_tree().get_first_node_in_group("weather_system") as WeatherSystem
	if weather != null and _visual != null:
		var weather_snapshot: Dictionary = weather.get_weather_snapshot()
		_visual.set_weather(float(weather_snapshot.get("wetness", 0.0)), float(weather_snapshot.get("rain", 0.0)))
	var average_mud := 0.0
	for state in _wheel_states:
		average_mud += float(state.mud)
	if not _wheel_states.is_empty():
		average_mud /= float(_wheel_states.size())
	if _visual != null:
		_visual.set_damage_level(float(_mechanics.damage), average_mud)
		for wheel_index in range(_wheel_states.size()):
			var wheel_state := _wheel_states[wheel_index]
			_visual.set_wheel_mud(wheel_index, float(wheel_state.mud))

func _update_contact_shadows() -> void:
	if _contact_shadows.is_empty():
		return
	var space_state := get_world_3d().direct_space_state
	for index in range(_contact_shadows.size()):
		var shadow := _contact_shadows[index]
		var wheel := _get_wheel_by_index(index)
		if wheel == null:
			shadow.visible = false
			continue
		var origin := wheel.global_position + Vector3.UP * 0.25
		var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 2.0)
		query.collision_mask = 2
		query.exclude = [get_rid()]
		var hit := space_state.intersect_ray(query)
		if hit.is_empty():
			shadow.visible = false
			continue
		var ground_y: float = hit.position.y
		var wheel_bottom := wheel.global_position.y - WHEEL_PHYSICS_RADIUS
		var gap := maxf(wheel_bottom - ground_y, 0.0)
		var contact_strength := 1.0 - clampf(gap / CONTACT_SHADOW_MAX_GAP, 0.0, 1.0)
		shadow.visible = contact_strength > 0.01
		shadow.global_position = Vector3(wheel.global_position.x, ground_y + 0.018, wheel.global_position.z)
		shadow.scale = Vector3.ONE * lerpf(0.62, 1.0, contact_strength)
		var material := shadow.material_override as StandardMaterial3D
		if material != null:
			material.albedo_color.a = lerpf(0.0, 0.42, contact_strength)

func _get_wheel_by_index(index: int) -> VehicleWheel3D:
	var wheel_index := 0
	for child in get_children():
		if child is VehicleWheel3D:
			if wheel_index == index:
				return child
			wheel_index += 1
	return null

func _process(delta: float) -> void:
	_update_wipers(delta)
	var camera := get_tree().get_first_node_in_group("vehicle_camera") as Camera3D
	if camera != null and _visual != null:
		_visual.set_lod(camera.global_position.distance_to(global_position) >= 38.0)
	if _steering_spinner != null:
		_steering_spinner.rotation.z = -steering * 2.4
	_update_gauges()
	_update_driver_camera(delta)

func _cockpit_local_transform() -> Transform3D:
	# Yaw flips vs chase orbit (mouse right looks right); pitch keeps the
	# chase sign with a wider FP range so up/down look natural in cockpit.
	var cockpit_rotation := Vector3(clampf(_camera_pitch * 1.4 + 0.30, -0.45, 0.45), PI + _camera_yaw, 0.0)
	return Transform3D(Basis.from_euler(cockpit_rotation), DRIVER_CAMERA_POSITION)

func _get_chase_camera() -> Camera3D:
	return get_tree().get_first_node_in_group("vehicle_camera") as Camera3D

func _update_driver_camera(delta: float) -> void:
	if _fp_camera == null:
		return
	if _steering_spinner != null:
		_steering_spinner.rotation.z = -steering * 2.4
	if _camera_transition >= 1.0:
		_fp_camera.transform = _cockpit_local_transform()
		return
	var chase := _get_chase_camera()
	var cockpit_global := _fp_camera.get_parent_node_3d().global_transform * _cockpit_local_transform()
	var target := cockpit_global
	var target_fov := COCKPIT_FOV
	if not _camera_transition_to_cockpit:
		if chase != null:
			target = chase.global_transform
			target_fov = chase.fov
	_camera_transition = minf(_camera_transition + delta / CAMERA_TRANSITION_TIME, 1.0)
	var eased := smoothstep(0.0, 1.0, _camera_transition)
	_fp_camera.global_transform = _camera_transition_from.interpolate_with(target, eased)
	_fp_camera.fov = lerpf(_camera_transition_from_fov, target_fov, eased)
	if _camera_transition >= 1.0 and not _camera_transition_to_cockpit:
		_fp_camera.current = false
		if chase != null:
			chase.current = true

func is_camera_transitioning() -> bool:
	return _camera_transition < 1.0

func _build_cockpit() -> void:
	var glb_wheel := _visual.find_child("SteeringWheel", true, false) as Node3D
	if glb_wheel != null:
		glb_wheel.visible = false
	var plastic := StandardMaterial3D.new()
	plastic.albedo_color = Color(0.07, 0.07, 0.08)
	plastic.roughness = 0.6
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.55, 0.58, 0.62)
	chrome.metallic = 0.9
	chrome.roughness = 0.3
	var pivot := Node3D.new()
	pivot.name = "SteeringPivot"
	pivot.position = Vector3(-0.55, 0.78, 1.22)
	pivot.rotation.x = 0.45
	_visual.add_child(pivot)
	_steering_spinner = Node3D.new()
	_steering_spinner.name = "SteeringSpinner"
	pivot.add_child(_steering_spinner)
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.045, 0.045, 0.05)
	rim_mat.roughness = 0.85
	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.09, 0.09, 0.095)
	grip_mat.roughness = 0.95
	var rim := MeshInstance3D.new()
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.135
	rim_mesh.outer_radius = 0.17
	rim_mesh.rings = 28
	rim_mesh.ring_segments = 10
	rim.mesh = rim_mesh
	rim.rotation.x = PI * 0.5
	rim.material_override = rim_mat
	_steering_spinner.add_child(rim)

	for trim_x in [-0.085, 0.085]:
		var trim := MeshInstance3D.new()
		var trim_mesh := BoxMesh.new()
		trim_mesh.size = Vector3(0.13, 0.012, 0.004)
		trim.mesh = trim_mesh
		trim.position = Vector3(trim_x, 0.0, -0.014)
		trim.material_override = chrome
		_steering_spinner.add_child(trim)
	for spoke_angle in [0.0, PI, -PI * 0.5]:
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.145, 0.032, 0.025)
		spoke.mesh = spoke_mesh
		spoke.position = Vector3(cos(spoke_angle), sin(spoke_angle), 0.0) * 0.0725
		spoke.rotation.z = spoke_angle
		spoke.material_override = plastic
		_steering_spinner.add_child(spoke)
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(0.90, 0.30, 0.12)
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(0.90, 0.30, 0.12)
	marker_mat.emission_energy_multiplier = 0.6
	var top_marker := MeshInstance3D.new()
	var top_marker_mesh := BoxMesh.new()
	top_marker_mesh.size = Vector3(0.055, 0.02, 0.042)
	top_marker.mesh = top_marker_mesh
	top_marker.position = Vector3(0.0, 0.152, 0.005)
	top_marker.material_override = marker_mat
	_steering_spinner.add_child(top_marker)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.07
	hub_mesh.bottom_radius = 0.07
	hub_mesh.height = 0.035
	hub.mesh = hub_mesh
	hub.rotation.x = PI * 0.5
	hub.material_override = plastic
	_steering_spinner.add_child(hub)
	var emblem := MeshInstance3D.new()
	var emblem_mesh := CylinderMesh.new()
	emblem_mesh.top_radius = 0.028
	emblem_mesh.bottom_radius = 0.028
	emblem_mesh.height = 0.012
	emblem.mesh = emblem_mesh
	emblem.rotation.x = PI * 0.5
	emblem.position = Vector3(0.0, 0.0, -0.020)
	emblem.material_override = chrome
	_steering_spinner.add_child(emblem)
	# Rear-view mirror: a small reflective panel at the top of the windshield,
	# so the driver camera has a cockpit reference point.
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.albedo_color = Color(0.18, 0.22, 0.28)
	mirror_mat.metallic = 0.6
	mirror_mat.roughness = 0.15
	mirror_mat.emission_enabled = true
	mirror_mat.emission = Color(0.12, 0.16, 0.22)
	mirror_mat.emission_energy_multiplier = 0.3
	var rear_mirror := MeshInstance3D.new()
	rear_mirror.name = "RearViewMirror"
	var rear_mirror_mesh := BoxMesh.new()
	rear_mirror_mesh.size = Vector3(0.26, 0.06, 0.02)
	rear_mirror.mesh = rear_mirror_mesh
	rear_mirror.position = Vector3(0.0, 1.18, 0.95)
	rear_mirror.rotation.x = 0.35
	rear_mirror.material_override = mirror_mat
	_visual.add_child(rear_mirror)
	# Dashboard skeleton: a low shelf under the gauges and screens, plus a
	# steering column linking the wheel to it. Visual only, no logic.
	var dashboard := MeshInstance3D.new()
	dashboard.name = "Dashboard"
	var dashboard_mesh := BoxMesh.new()
	dashboard_mesh.size = Vector3(1.15, 0.10, 0.34)
	dashboard.mesh = dashboard_mesh
	dashboard.position = Vector3(0.0, 0.56, 1.22)
	dashboard.rotation.x = 0.42
	dashboard.material_override = plastic
	_visual.add_child(dashboard)
	var steering_column := MeshInstance3D.new()
	steering_column.name = "SteeringColumn"
	var steering_column_mesh := CylinderMesh.new()
	steering_column_mesh.top_radius = 0.035
	steering_column_mesh.bottom_radius = 0.05
	steering_column_mesh.height = 0.32
	steering_column.mesh = steering_column_mesh
	steering_column.position = Vector3(-0.55, 0.62, 1.08)
	steering_column.rotation.x = 0.95
	steering_column.material_override = plastic
	_visual.add_child(steering_column)
	# Sun visors: small pads hanging from the roof above the windshield.
	for visor_x in [-0.22, 0.22]:
		var visor := MeshInstance3D.new()
		visor.name = "SunVisor_L" if visor_x < 0.0 else "SunVisor_R"
		var visor_mesh := BoxMesh.new()
		visor_mesh.size = Vector3(0.20, 0.025, 0.10)
		visor.mesh = visor_mesh
		visor.position = Vector3(visor_x, 1.20, 0.92)
		visor.rotation.x = 0.55
		visor.material_override = plastic
		_visual.add_child(visor)
	# A-pillars: thin posts framing the windshield.
	for pillar_x in [-0.78, 0.78]:
		var pillar := MeshInstance3D.new()
		pillar.name = "APillar_L" if pillar_x < 0.0 else "APillar_R"
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.05, 0.55, 0.06)
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(pillar_x, 0.95, 1.05)
		pillar.rotation.x = 0.35
		pillar.rotation.z = signf(pillar_x) * 0.18
		pillar.material_override = plastic
		_visual.add_child(pillar)
	_build_gauge_cluster(plastic, chrome)
	var screen_frame := MeshInstance3D.new()
	var screen_frame_mesh := BoxMesh.new()
	screen_frame_mesh.size = Vector3(0.38, 0.20, 0.02)
	screen_frame.mesh = screen_frame_mesh
	screen_frame.position = Vector3(0.10, 0.72, 1.28)
	screen_frame.rotation.x = 0.42
	screen_frame.material_override = chrome
	_visual.add_child(screen_frame)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.04, 0.08, 0.12)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.20, 0.40, 0.55)
	screen_mat.emission_energy_multiplier = 0.6
	var screen := MeshInstance3D.new()
	var screen_mesh := BoxMesh.new()
	screen_mesh.size = Vector3(0.34, 0.16, 0.012)
	screen.mesh = screen_mesh
	screen.position = Vector3(0.10, 0.725, 1.265)
	screen.rotation.x = 0.42
	screen.material_override = screen_mat
	_visual.add_child(screen)
	var screen_brow := MeshInstance3D.new()
	var screen_brow_mesh := BoxMesh.new()
	screen_brow_mesh.size = Vector3(0.38, 0.03, 0.03)
	screen_brow.mesh = screen_brow_mesh
	screen_brow.position = Vector3(0.0, 0.115, -0.005)
	screen_brow.rotation.x = -0.4
	screen_brow.material_override = chrome
	screen_frame.add_child(screen_brow)
	for vent_x in [-0.85, 0.85]:
		var vent := MeshInstance3D.new()
		var vent_mesh := BoxMesh.new()
		vent_mesh.size = Vector3(0.22, 0.07, 0.02)
		vent.mesh = vent_mesh
		vent.position = Vector3(vent_x, 0.62, 1.12)
		vent.rotation.x = 0.45
		vent.material_override = plastic
		_visual.add_child(vent)
	var column := MeshInstance3D.new()
	var column_mesh := CylinderMesh.new()
	column_mesh.top_radius = 0.065
	column_mesh.bottom_radius = 0.045
	column_mesh.height = 0.34
	column.mesh = column_mesh
	column.position = Vector3(-0.55, 0.665, 1.31)
	column.rotation.x = PI * 0.5 + 0.90
	column.material_override = plastic
	_visual.add_child(column)
	for visor_x in [-0.55, 0.55]:
		var visor := MeshInstance3D.new()
		var visor_mesh := BoxMesh.new()
		visor_mesh.size = Vector3(0.44, 0.18, 0.02)
		visor.mesh = visor_mesh
		visor.position = Vector3(visor_x, 1.42, 1.40)
		visor.rotation.x = 0.35
		var visor_mat := StandardMaterial3D.new()
		visor_mat.albedo_color = Color(0.16, 0.16, 0.17)
		visor_mat.roughness = 0.9
		visor.material_override = visor_mat
		_visual.add_child(visor)
	var dome_mat := StandardMaterial3D.new()
	dome_mat.albedo_color = Color(0.95, 0.88, 0.70)
	dome_mat.emission_enabled = true
	dome_mat.emission = Color(1.0, 0.85, 0.60)
	dome_mat.emission_energy_multiplier = 0.8
	var dome := MeshInstance3D.new()
	var dome_mesh := BoxMesh.new()
	dome_mesh.size = Vector3(0.18, 0.015, 0.09)
	dome.mesh = dome_mesh
	dome.position = Vector3(0.0, 1.48, 0.85)
	dome.material_override = dome_mat
	_visual.add_child(dome)
	var belt_mat := StandardMaterial3D.new()
	belt_mat.albedo_color = Color(0.30, 0.07, 0.07)
	belt_mat.roughness = 0.9
	for sx in [-0.55, 0.55]:
		var strap := MeshInstance3D.new()
		var strap_mesh := BoxMesh.new()
		strap_mesh.size = Vector3(0.09, 0.60, 0.015)
		strap.mesh = strap_mesh
		strap.position = Vector3(sx, 0.62, 0.655)
		strap.rotation.z = -signf(sx) * 0.64
		strap.material_override = belt_mat
		_visual.add_child(strap)
		var buckle := MeshInstance3D.new()
		var buckle_mesh := BoxMesh.new()
		buckle_mesh.size = Vector3(0.07, 0.09, 0.03)
		buckle.mesh = buckle_mesh
		buckle.position = Vector3(sx - signf(sx) * 0.23, 0.30, 0.66)
		buckle.material_override = chrome
		_visual.add_child(buckle)
	for pedal_x in [-0.68, -0.50]:
		var pedal := MeshInstance3D.new()
		var pedal_mesh := BoxMesh.new()
		pedal_mesh.size = Vector3(0.09, 0.14, 0.02)
		pedal.mesh = pedal_mesh
		pedal.position = Vector3(pedal_x, 0.12, 1.30)
		pedal.rotation.x = -0.5
		pedal.material_override = chrome
		_visual.add_child(pedal)
	var nav_mat := StandardMaterial3D.new()
	nav_mat.albedo_color = Color(0.3, 0.8, 0.9)
	nav_mat.emission_enabled = true
	nav_mat.emission = Color(0.3, 0.8, 0.9)
	nav_mat.emission_energy_multiplier = 0.7
	var nav_arrow := MeshInstance3D.new()
	var nav_mesh := BoxMesh.new()
	nav_mesh.size = Vector3(0.07, 0.07, 0.005)
	nav_arrow.mesh = nav_mesh
	nav_arrow.position = Vector3(-0.10, 0.02, -0.010)
	nav_arrow.rotation.z = PI * 0.25
	nav_arrow.material_override = nav_mat
	screen.add_child(nav_arrow)
	for bar_spec in [[Vector3(0.06, 0.03, -0.010), Vector3(0.16, 0.012, 0.005)], [Vector3(0.05, -0.015, -0.010), Vector3(0.12, 0.012, 0.005)]]:
		var bar := MeshInstance3D.new()
		var bar_mesh := BoxMesh.new()
		bar_mesh.size = bar_spec[1]
		bar.mesh = bar_mesh
		bar.position = bar_spec[0]
		bar.material_override = nav_mat
		screen.add_child(bar)
	var mirror_pivot := Node3D.new()
	mirror_pivot.name = "RearViewMirror"
	mirror_pivot.position = Vector3(-0.15, 1.32, 1.42)
	mirror_pivot.rotation.x = -0.35
	_visual.add_child(mirror_pivot)
	for spec in [[Vector3(0.30, 0.09, 0.02), Vector3.ZERO, plastic], [Vector3(0.26, 0.065, 0.012), Vector3(0.0, 0.0, -0.014), chrome]]:
		var part := MeshInstance3D.new()
		var part_mesh := BoxMesh.new()
		part_mesh.size = spec[0]
		part.mesh = part_mesh
		part.position = spec[1]
		part.material_override = spec[2]
		mirror_pivot.add_child(part)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(1.0, 0.88, 0.66, 0.055)
	beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for spot_x in [-0.93, 0.93]:
		var spot := SpotLight3D.new()
		spot.name = "HeadlightSpot_L" if spot_x < 0.0 else "HeadlightSpot_R"
		spot.position = Vector3(spot_x, 0.44, 2.95)
		spot.rotation_degrees = Vector3(-7.0, 180.0, 0.0)
		spot.light_color = Color(1.0, 0.88, 0.66)
		spot.light_energy = 3.5
		spot.spot_range = 32.0
		spot.spot_angle = 24.0
		spot.visible = false
		_visual.add_child(spot)
		_headlight_spots.append(spot)
		var beam := MeshInstance3D.new()
		var beam_mesh := CylinderMesh.new()
		beam_mesh.top_radius = 0.85
		beam_mesh.bottom_radius = 0.06
		beam_mesh.height = 7.0
		beam_mesh.radial_segments = 16
		beam.mesh = beam_mesh
		beam.rotation.x = -PI * 0.5
		beam.position = Vector3(0.0, 0.0, -3.5)
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.add_child(beam)
	var mirror_stalk := MeshInstance3D.new()
	var stalk_mesh := BoxMesh.new()
	stalk_mesh.size = Vector3(0.05, 0.14, 0.04)
	mirror_stalk.mesh = stalk_mesh
	mirror_stalk.position = Vector3(-0.15, 1.44, 1.43)
	mirror_stalk.rotation.x = -0.35
	mirror_stalk.material_override = plastic
	_visual.add_child(mirror_stalk)
	_build_wipers(plastic, chrome)
	_fp_camera = Camera3D.new()
	_fp_camera.name = "DriverCamera"
	_fp_camera.position = DRIVER_CAMERA_POSITION
	_fp_camera.rotation.y = PI
	_fp_camera.near = 0.05
	_fp_camera.far = 2500.0
	_fp_camera.fov = COCKPIT_FOV
	_fp_camera.current = false
	add_child(_fp_camera)

func _build_wipers(plastic: Material, chrome: Material) -> void:
	var arm_mat := StandardMaterial3D.new()
	arm_mat.albedo_color = Color(0.32, 0.33, 0.35)
	arm_mat.metallic = 0.7
	arm_mat.roughness = 0.4
	for pivot_x in [-0.52, 0.42]:
		var pivot := Node3D.new()
		pivot.name = "WiperPivot_L" if pivot_x < 0.0 else "WiperPivot_R"
		pivot.position = Vector3(pivot_x, 1.03, 1.66)
		pivot.rotation = Vector3(-0.42, 0.0, 1.35 if pivot_x < 0.0 else -1.35)
		_visual.add_child(pivot)
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.024, 0.52, 0.014)
		arm.mesh = arm_mesh
		arm.position = Vector3(0.0, 0.26, 0.0)
		arm.material_override = arm_mat
		pivot.add_child(arm)
		var blade := MeshInstance3D.new()
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.48, 0.042, 0.012)
		blade.mesh = blade_mesh
		blade.position = Vector3(0.0, 0.53, 0.0)
		blade.material_override = plastic
		pivot.add_child(blade)
		var spine := MeshInstance3D.new()
		var spine_mesh := BoxMesh.new()
		spine_mesh.size = Vector3(0.48, 0.014, 0.016)
		spine.mesh = spine_mesh
		spine.position = Vector3(0.0, 0.53, -0.004)
		spine.material_override = chrome
		pivot.add_child(spine)
		_wiper_pivots.append(pivot)

func _update_wipers(delta: float) -> void:
	if _wiper_pivots.is_empty():
		return
	var rain := 0.0
	var snow := 0.0
	var weather := _get_weather_system()
	if weather != null:
		var snapshot := weather.get_weather_snapshot()
		rain = float(snapshot.get("rain", 0.0))
		snow = float(snapshot.get("snow", 0.0))
	_wiper_rain = rain
	var active := rain > 0.04 or snow > 0.25
	if active:
		_wiper_time += delta * lerpf(0.55, 1.25, clampf(rain + snow * 0.5, 0.0, 1.0))
		var cycle := fposmod(_wiper_time, 2.0)
		var raw := cycle if cycle < 1.0 else 2.0 - cycle
		_wiper_sweep = 0.5 - 0.5 * cos(raw * PI)
	else:
		_wiper_sweep = lerpf(_wiper_sweep, 0.0, clampf(delta * 3.0, 0.0, 1.0))
	for index in range(_wiper_pivots.size()):
		var pivot := _wiper_pivots[index]
		var parked := 1.35 if index == 0 else -1.35
		var swept := -0.85 if index == 0 else 0.85
		pivot.rotation = Vector3(-0.42, 0.0, lerpf(parked, swept, _wiper_sweep))

func get_wiper_state() -> Dictionary:
	var left_angle := 1.35
	var right_angle := -1.35
	if _wiper_pivots.size() >= 2:
		left_angle = _wiper_pivots[0].rotation.z
		right_angle = _wiper_pivots[1].rotation.z
	return {
		"rain": _wiper_rain,
		"sweep": _wiper_sweep,
		"sweeping": _wiper_rain > 0.04,
		"left_angle": left_angle,
		"right_angle": right_angle,
		"count": _wiper_pivots.size(),
	}

func _build_wheel_dust() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.55),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var puff_texture := GradientTexture2D.new()
	puff_texture.gradient = gradient
	puff_texture.width = 128
	puff_texture.height = 128
	puff_texture.fill = GradientTexture2D.FILL_RADIAL
	puff_texture.fill_from = Vector2(0.5, 0.5)
	puff_texture.fill_to = Vector2(1.0, 0.5)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.75),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var wheel_positions := [
		Vector3(-1.34, -1.02, -2.62), Vector3(1.34, -1.02, -2.62),
		Vector3(-1.34, -1.02, 1.92), Vector3(1.34, -1.02, 1.92),
	]
	for index in range(wheel_positions.size()):
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.62, 0.58, 0.50, 0.42)
		material.albedo_texture = puff_texture
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var puff_mesh := QuadMesh.new()
		puff_mesh.size = Vector2(0.9, 0.9)
		puff_mesh.material = material
		var emitter := CPUParticles3D.new()
		emitter.name = "WheelDust%d" % (index + 1)
		emitter.position = wheel_positions[index]
		emitter.amount = 22
		emitter.lifetime = 0.9
		emitter.local_coords = false
		emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		emitter.emission_box_extents = Vector3(0.16, 0.06, 0.16)
		emitter.direction = Vector3(0.0, 0.45, -1.0)
		emitter.spread = 26.0
		emitter.initial_velocity_min = 0.4
		emitter.initial_velocity_max = 1.2
		emitter.gravity = Vector3(0.0, -0.12, 0.0)
		emitter.damping_min = 0.8
		emitter.damping_max = 1.6
		emitter.scale_amount_min = 0.5
		emitter.scale_amount_max = 1.5
		emitter.color = Color(0.62, 0.58, 0.50, 0.55)
		emitter.color_ramp = ramp
		emitter.mesh = puff_mesh
		emitter.emitting = false
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(emitter)
		_dust_emitters.append(emitter)

func _update_wheel_dust() -> void:
	if _dust_emitters.is_empty():
		return
	var speed := linear_velocity.length()
	var forward_speed := linear_velocity.dot(global_basis.z)
	var rain := 0.0
	var wetness := 0.0
	var weather := _get_weather_system()
	if weather != null:
		var snapshot := weather.get_weather_snapshot()
		rain = float(snapshot.get("rain", 0.0))
		wetness = float(snapshot.get("wetness", 0.0))
	var kick_dir := -signf(forward_speed) if absf(forward_speed) > 0.5 else -1.0
	for index in range(mini(_dust_emitters.size(), _wheel_states.size())):
		var emitter := _dust_emitters[index]
		var state := _wheel_states[index]
		var surface_factor := 0.3
		match state.surface:
			"grass":
				surface_factor = 0.75
			"mud":
				surface_factor = 1.15
			"rock":
				surface_factor = 0.45
			"road":
				surface_factor = lerpf(0.22, 0.55, clampf(wetness, 0.0, 1.0))
		if rain > 0.25 and state.surface != "mud":
			surface_factor *= lerpf(1.0, 0.45, rain)
		var intensity := 0.0
		if state.contact and speed > 1.2:
			intensity = clampf(speed / 14.0, 0.0, 1.0) * surface_factor * (0.55 + 0.9 * clampf(state.slip, 0.0, 1.0))
		intensity = clampf(intensity, 0.0, 1.0)
		emitter.emitting = intensity > 0.04
		emitter.initial_velocity_max = lerpf(0.8, 3.4, intensity)
		emitter.direction = Vector3(0.0, 0.45, kick_dir)
		var tint := Color(0.62, 0.58, 0.50, 0.55)
		match state.surface:
			"grass":
				tint = Color(0.42, 0.47, 0.30, 0.60)
			"mud":
				tint = Color(0.34, 0.25, 0.17, 0.65)
			"rock":
				tint = Color(0.55, 0.52, 0.47, 0.50)
			"road":
				tint = Color(0.55, 0.53, 0.47, 0.45).lerp(Color(0.45, 0.50, 0.55, 0.55), wetness)
		emitter.color = tint.darkened(0.18 + rain * 0.22)

func get_dust_state() -> Dictionary:
	var emitting := 0
	for emitter in _dust_emitters:
		if emitter.emitting:
			emitting += 1
	return {"emitters": _dust_emitters.size(), "emitting": emitting}

func _update_gauges() -> void:
	if _speed_needle != null:
		var speed_fraction := clampf(linear_velocity.length() * 3.6 / 240.0, 0.0, 1.0)
		_speed_needle.rotation.z = lerpf(-2.35, 2.35, speed_fraction)
	if _rpm_needle != null:
		var rpm_fraction := clampf(_mechanics.engine_rpm / 4200.0, 0.0, 1.0)
		_rpm_needle.rotation.z = lerpf(-2.35, 2.35, rpm_fraction)
	if _fuel_needle != null:
		_fuel_needle.rotation.z = lerpf(-1.2, 1.2, clampf(_mechanics.fuel / 100.0, 0.0, 1.0))

func _build_gauge_cluster(plastic: Material, chrome: Material) -> void:
	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_color = Color(0.05, 0.07, 0.10)
	face_mat.emission_enabled = true
	face_mat.emission = Color(0.30, 0.45, 0.60)
	face_mat.emission_energy_multiplier = 0.35
	var white_mat := StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.92, 0.94, 0.96)
	white_mat.emission_enabled = true
	white_mat.emission = Color(0.9, 0.92, 0.95)
	white_mat.emission_energy_multiplier = 0.5
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.85, 0.25, 0.12)
	red_mat.emission_enabled = true
	red_mat.emission = Color(0.85, 0.25, 0.12)
	red_mat.emission_energy_multiplier = 0.5
	var amber_mat := StandardMaterial3D.new()
	amber_mat.albedo_color = Color(0.95, 0.65, 0.20)
	amber_mat.emission_enabled = true
	amber_mat.emission = Color(0.95, 0.65, 0.20)
	amber_mat.emission_energy_multiplier = 0.5
	var cluster := Node3D.new()
	cluster.name = "GaugeCluster"
	cluster.position = Vector3(-0.55, 0.88, 1.34)
	cluster.rotation.x = 0.42
	_visual.add_child(cluster)
	var panel := MeshInstance3D.new()
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(0.56, 0.22, 0.035)
	panel.mesh = panel_mesh
	panel.material_override = plastic
	cluster.add_child(panel)
	var hood := MeshInstance3D.new()
	var hood_mesh := PrismMesh.new()
	hood_mesh.size = Vector3(0.56, 0.07, 0.20)
	hood_mesh.left_to_right = 0.5
	hood.mesh = hood_mesh
	hood.position = Vector3(0.0, 0.13, 0.03)
	hood.material_override = plastic
	cluster.add_child(hood)
	for cheek_x in [-0.29, 0.29]:
		var cheek := MeshInstance3D.new()
		var cheek_mesh := BoxMesh.new()
		cheek_mesh.size = Vector3(0.05, 0.20, 0.04)
		cheek.mesh = cheek_mesh
		cheek.position = Vector3(cheek_x, 0.0, 0.0)
		cheek.rotation.z = signf(cheek_x) * 0.5
		cheek.material_override = plastic
		cluster.add_child(cheek)
	var gauge_specs := [
		[Vector3(-0.10, 0.01, -0.025), 0.095, white_mat, "SpeedNeedle", 9],
		[Vector3(0.16, 0.01, -0.025), 0.072, red_mat, "RpmNeedle", 8],
		[Vector3(-0.245, 0.0, -0.025), 0.038, amber_mat, "FuelNeedle", 3],
	]
	for spec in gauge_specs:
		var gauge_pos: Vector3 = spec[0]
		var radius: float = spec[1]
		var needle_mat: Material = spec[2]
		var face := MeshInstance3D.new()
		var face_mesh := CylinderMesh.new()
		face_mesh.top_radius = radius
		face_mesh.bottom_radius = radius
		face_mesh.height = 0.015
		face_mesh.radial_segments = 24
		face.mesh = face_mesh
		face.position = gauge_pos
		face.rotation.x = PI * 0.5
		face.material_override = face_mat
		cluster.add_child(face)
		var rim_ring := MeshInstance3D.new()
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = radius - 0.008
		rim_mesh.outer_radius = radius + 0.004
		rim_mesh.rings = 28
		rim_mesh.ring_segments = 8
		rim_ring.mesh = rim_mesh
		rim_ring.position = gauge_pos + Vector3(0.0, 0.0, -0.008)
		rim_ring.rotation.x = PI * 0.5
		rim_ring.material_override = chrome
		cluster.add_child(rim_ring)
		var tick_count: int = spec[4]
		for tick_index in range(tick_count):
			var tick_fraction := float(tick_index) / float(maxi(tick_count - 1, 1))
			var tick_angle := lerpf(-2.35, 2.35, tick_fraction) if String(spec[3]) != "FuelNeedle" else lerpf(-1.2, 1.2, tick_fraction)
			var tick := MeshInstance3D.new()
			var tick_mesh := BoxMesh.new()
			tick_mesh.size = Vector3(0.008, 0.02, 0.004)
			tick.mesh = tick_mesh
			var tick_dir := Vector2(-sin(tick_angle), cos(tick_angle))
			tick.position = gauge_pos + Vector3(tick_dir.x, tick_dir.y, -0.012) * (radius - 0.014) + Vector3(0.0, 0.0, -0.004)
			tick.rotation.z = tick_angle
			tick.material_override = needle_mat
			cluster.add_child(tick)
		var needle_pivot := Node3D.new()
		needle_pivot.name = spec[3]
		needle_pivot.position = gauge_pos + Vector3(0.0, 0.0, -0.020)
		cluster.add_child(needle_pivot)
		var needle := MeshInstance3D.new()
		var needle_mesh := BoxMesh.new()
		needle_mesh.size = Vector3(0.012, radius * 1.5, 0.008)
		needle.mesh = needle_mesh
		needle.position = Vector3(0.0, radius * 0.32, 0.0)
		needle.material_override = needle_mat
		needle_pivot.add_child(needle)
		var needle_hub := MeshInstance3D.new()
		var needle_hub_mesh := CylinderMesh.new()
		needle_hub_mesh.top_radius = 0.013
		needle_hub_mesh.bottom_radius = 0.013
		needle_hub_mesh.height = 0.02
		needle_hub.mesh = needle_hub_mesh
		needle_hub.rotation.x = PI * 0.5
		needle_hub.position = Vector3(0.0, 0.0, 0.004)
		needle_hub.material_override = chrome
		needle_pivot.add_child(needle_hub)
		match String(spec[3]):
			"SpeedNeedle":
				_speed_needle = needle_pivot
			"RpmNeedle":
				_rpm_needle = needle_pivot
			"FuelNeedle":
				_fuel_needle = needle_pivot

func set_headlights(on: bool) -> void:
	_headlights_on = on
	for spot in _headlight_spots:
		spot.visible = on

func set_first_person(on: bool, immediate := false) -> void:
	_first_person = on
	if _fp_camera == null:
		return
	if immediate:
		_camera_transition = 1.0
		_fp_camera.current = on
		if not on:
			var instant_chase := _get_chase_camera()
			if instant_chase != null:
				instant_chase.current = true
		return
	if on:
		var chase := _get_chase_camera()
		_camera_transition_from = chase.global_transform if chase != null else _fp_camera.get_parent_node_3d().global_transform * _cockpit_local_transform()
		_camera_transition_from_fov = chase.fov if chase != null else COCKPIT_FOV
		_camera_transition_to_cockpit = true
		_fp_camera.current = true
	else:
		_camera_transition_from = _fp_camera.global_transform
		_camera_transition_from_fov = _fp_camera.fov
		_camera_transition_to_cockpit = false
	_camera_transition = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera") and _has_driver():
		set_first_person(not _first_person)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_camera_yaw = wrapf(_camera_yaw - event.relative.x * 0.003, -PI, PI)
		_camera_pitch = clampf(_camera_pitch - event.relative.y * 0.0025, -0.55, 0.22)

func _handle_reset(delta: float) -> void:
	if _reset_timer > 0.0:
		_reset_timer -= delta
		return
	if Input.is_action_just_pressed("reset_vehicle"):
		reset_vehicle()

func is_handbrake_engaged() -> bool:
	return _handbrake_engaged

func _handle_handbrake_toggle() -> void:
	if Input.is_action_just_pressed("toggle_handbrake"):
		_handbrake_engaged = not _handbrake_engaged
		_set_rear_wheel_brake(HANDBRAKE_FORCE if _handbrake_engaged else 0.0)

func _set_rear_wheel_brake(force: float) -> void:
	var wheel_index := 0
	for child in get_children():
		if child is VehicleWheel3D:
			# VehicleBody3D forward is local +Z in this project, so wheel
			# indices 0-1 are the rear axle and 2-3 are the front axle.
			if wheel_index < 2:
				child.brake = force
			wheel_index += 1

func can_enter_seat(seat_door: String) -> bool:
	return seat_door == "Door_1_L"

func set_occupant(occupant: Node3D, seat_door: String) -> void:
	_occupant = occupant
	_occupant_seat = seat_door

func clear_occupant() -> void:
	_occupant = null
	_occupant_seat = ""
	set_first_person(false, true)

func has_occupant() -> bool:
	return _occupant != null

func _has_driver() -> bool:
	return _occupant != null and _occupant_seat == "Door_1_L"

func get_occupant_seat() -> String:
	return _occupant_seat

func get_doors() -> VehicleDoors:
	if _visual == null:
		return null
	return _visual.get_doors()

func get_exit_position(door_name: String) -> Vector3:
	var door := get_doors()
	if door != null:
		return door.get_exit_position(door_name, global_transform)
	return global_position + global_basis * Vector3(-2.0, 0.15, -1.85)

func toggle_door(door_name: String) -> bool:
	var doors := get_doors()
	if doors == null:
		return false
	return doors.toggle_door(door_name)

func get_camera_yaw() -> float:
	return _camera_yaw

func get_camera_pitch() -> float:
	return _camera_pitch

func _apply_driving() -> void:
	if not _has_driver():
		engine_force = 0.0
		brake = BRAKE_FORCE
		steering = 0.0
		constant_force = Vector3.ZERO
		return
	var throttle := Input.get_action_strength("drive_forward")
	var reverse_input := Input.get_action_strength("drive_reverse")
	var steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var forward_speed := linear_velocity.dot(global_basis.z)
	var speed_kmh := linear_velocity.length() * 3.6
	var command: Dictionary = _mechanics.step(
		get_physics_process_delta_time(),
		linear_velocity.length(),
		forward_speed,
		throttle,
		reverse_input,
		steer,
		get_wheel_states()
	)
	engine_force = float(command.get("engine_force", 0.0))
	brake = float(command.get("brake_force", BRAKE_FORCE * 0.18))
	steering = float(command.get("steering", 0.0))

	_apply_surface_friction(command)
	_clear_wheel_brakes()
	if _handbrake_engaged:
		engine_force = 0.0
		brake = 0.0
		_set_rear_wheel_brake(HANDBRAKE_FORCE)
	else:
		_set_rear_wheel_brake(0.0)

	_apply_brake_distribution(reverse_input, speed_kmh)
	_apply_rolling_resistance()

func _apply_rolling_resistance() -> void:
	if _wheel_states.is_empty():
		return
	var average_resistance := 0.0
	for state in _wheel_states:
		average_resistance += float(state.rolling_resistance)
	average_resistance /= float(_wheel_states.size())
	var resistance_force := average_resistance * mass * 0.25
	if linear_velocity.length() > 0.2:
		constant_force = -linear_velocity.normalized() * resistance_force
	else:
		constant_force = Vector3.ZERO

func _clear_wheel_brakes() -> void:
	for child in get_children():
		if child is VehicleWheel3D:
			child.brake = 0.0

func _apply_surface_friction(command: Dictionary) -> void:
	for index in range(_wheel_states.size()):
		var wheel := _get_wheel_by_index(index)
		if wheel == null:
			continue
		var state := _wheel_states[index]
		var is_rear := index < 2
		wheel.use_as_traction = _wheel_uses_traction(index)
		var diff_bonus := 0.10 if _mechanics.diff_lock and is_rear else 0.0
		var axle_bias := float(command.get("rear_grip_bias", 1.0)) if is_rear else float(command.get("front_grip_bias", 1.0))
		var effective_grip := float(state.grip) * axle_bias
		wheel.wheel_friction_slip = clampf((effective_grip + diff_bonus) * (1.0 - float(state.mud) * 0.18), 0.12, 1.25)
		wheel.suspension_stiffness = lerpf(34.0, 44.0, clampf(effective_grip - 0.45, 0.0, 0.8))
		wheel.damping_compression = lerpf(0.55, 0.72, clampf(float(state.mud), 0.0, 1.0))

func _apply_brake_distribution(reverse_input: float, speed_kmh: float) -> void:
	if _handbrake_engaged:
		return
	var braking := reverse_input > 0.0 and linear_velocity.dot(global_basis.z) > 0.4
	if not braking:
		return
	var front_force := BRAKE_FORCE * 0.62
	var rear_force := BRAKE_FORCE * 0.38
	# ABS only modulates the brakes while the vehicle is rolling fast enough for a
	# wheel to lock; below that threshold full braking pressure is safe and useful.
	var abs_modulating := bool(_mechanics.abs_enabled) and speed_kmh > 12.0
	var wheel_index := 0
	for child in get_children():
		if child is VehicleWheel3D:
			var child_force := front_force if wheel_index >= 2 else rear_force
			if abs_modulating:
				child_force *= 0.72
			child.brake = child_force
			wheel_index += 1

func _handle_vehicle_modes() -> void:
	if Input.is_action_just_pressed("toggle_drive_mode"):
		_mechanics.drive_mode = "2WD" if _mechanics.drive_mode == "4WD" else "4WD"
	if Input.is_action_just_pressed("toggle_diff_lock"):
		_mechanics.diff_lock = not _mechanics.diff_lock
	if Input.is_action_just_pressed("toggle_traction_control"):
		_mechanics.traction_control = not _mechanics.traction_control
	if Input.is_action_just_pressed("toggle_abs"):
		_mechanics.abs_enabled = not _mechanics.abs_enabled
	if Input.is_action_just_pressed("toggle_cruise"):
		_mechanics.toggle_cruise(linear_velocity.length() * 3.6)
	if Input.is_action_just_pressed("toggle_lights"):
		set_headlights(not _headlights_on)
	if Input.is_action_just_pressed("toggle_gearbox_mode"):
		_mechanics.gearbox_mode = "MANUAL" if _mechanics.gearbox_mode == "AUTO" else "AUTO"
	if Input.is_action_just_pressed("shift_up"):
		_mechanics.shift_up()
	if Input.is_action_just_pressed("shift_down"):
		_mechanics.shift_down()
	if Input.is_action_just_pressed("repair_vehicle"):
		repair_vehicle()
	if Input.is_action_just_pressed("refuel_vehicle"):
		refuel_vehicle()


func reset_vehicle() -> void:
	_reset_timer = RESET_DELAY
	_handbrake_engaged = false
	_mechanics.reset()
	for wheel_state in _wheel_states:
		wheel_state.repair()
	_previous_velocity = Vector3.ZERO
	_set_rear_wheel_brake(0.0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = _spawn_transform
	_camera_yaw = 0.0
	_camera_pitch = -0.16

func _build_body() -> void:
	_visual = VehicleAssetVisual.new()
	add_child(_visual)
	_visual.build_visual()

	var collision := CollisionShape3D.new()
	collision.name = "BodyCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.30, 1.55, 5.65)
	collision.shape = shape
	collision.position = Vector3(0, 1.18, 0.15)
	add_child(collision)

func _build_wheels() -> void:
	var wheel_positions := [
		Vector3(-1.34, -0.45, -2.30), Vector3(1.34, -0.45, -2.30),
		Vector3(-1.34, -0.45, 2.30), Vector3(1.34, -0.45, 2.30),
	]
	for index in range(wheel_positions.size()):
		var wheel := VehicleWheel3D.new()
		wheel.name = "Wheel%d" % (index + 1)
		wheel.position = wheel_positions[index]
		wheel.use_as_traction = true
		wheel.use_as_steering = index >= 2
		wheel.wheel_rest_length = 0.24
		wheel.wheel_radius = 0.66
		wheel.wheel_friction_slip = 1.0
		wheel.wheel_roll_influence = 0.12
		wheel.suspension_travel = 0.36
		wheel.suspension_stiffness = 34.0
		wheel.suspension_max_force = 16000.0
		wheel.damping_compression = 0.55
		wheel.damping_relaxation = 0.65
		add_child(wheel)
		var wheel_state := WHEEL_STATE_SCRIPT.new()
		_wheel_states.append(wheel_state)
		_visual.build_wheel_visual(wheel, index)
		_build_contact_shadow(index, wheel_positions[index])

func _build_contact_shadow(index: int, wheel_position: Vector3) -> void:
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow%d" % (index + 1)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.78, 0.78)
	shadow.mesh = mesh
	shadow.top_level = true
	shadow.rotation_degrees.x = -90.0
	shadow.position = Vector3(wheel_position.x, -1.08, wheel_position.z)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.extra_cull_margin = 0.5
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.055, 0.045, 0.03, 0.42)
	material.albedo_texture = _contact_shadow_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow.material_override = material
	add_child(shadow)
	_contact_shadows.append(shadow)

func _contact_shadow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_offset(0, 0.0)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.set_offset(1, 1.0)
	gradient.add_point(0.48, Color(1.0, 1.0, 1.0, 0.72))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material
