class_name WeatherSystem
extends Node3D

const WEATHER_ORDER := ["sunny", "cloudy", "rain", "storm", "snow", "fog"]
const SKY_SHADER := preload("res://shaders/sky_weather.gdshader")
const MAX_FOG_DENSITY := 0.022
const LIGHTNING_SEED := 20260712
const WEATHER_LABELS := {
	"sunny": "CLEAR",
	"cloudy": "OVERCAST",
	"rain": "RAIN",
	"storm": "STORM",
	"snow": "SNOW",
	"fog": "FOG",
}

var current_weather := "sunny"
var target_weather := "sunny"
var wetness := 0.0
var target_wetness := 0.0
var rain_strength := 0.0
var target_rain_strength := 0.0
var snow_strength := 0.0
var target_snow_strength := 0.0
var fog_density := 0.001
var target_fog_density := 0.001
var atmospheric_fog_strength := 0.0
var target_atmospheric_fog_strength := 0.0
var wind_strength := 0.35
var target_wind_strength := 0.35
var wind_direction := Vector2(0.75, 0.25)
var lightning_timer := 5.0
var lightning_flash := 0.0
var lightning_trigger_count := 0
var lightning_sequence: Array[float] = []
var lightning_sequence_index := 0
var _atmosphere_profile := "clear"
var day_night_cycle := DayNightCycle.new()

var _environment: Environment
var _sky_material: ShaderMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _lightning: OmniLight3D
var _moon: DirectionalLight3D
var _stars: Node3D
var _rain: CPUParticles3D
var _snow: CPUParticles3D
var _atmospheric_fog: CPUParticles3D
var _atmospheric_fog_material: StandardMaterial3D
var _fog_bank: MeshInstance3D
var _puddles: Array[MeshInstance3D] = []
var _rain_material: StandardMaterial3D
var _snow_material: StandardMaterial3D
var _surface_materials: Array[ShaderMaterial] = []
var _tree_materials: Array[ShaderMaterial] = []
var _transition_speed := 1.35
var _lightning_rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "WeatherSystem"
	_lightning_rng.seed = LIGHTNING_SEED
	_build_lightning_sequence()
	add_to_group("weather_system")
	_build_environment()
	_build_lights()
	_build_stars()
	_build_precipitation()
	_build_atmospheric_fog()
	_build_fog_bank()
	_build_puddles()
	_apply_weather("sunny", true)

func _process(delta: float) -> void:
	day_night_cycle.advance_time(delta)
	var blend := clampf(delta * _transition_speed, 0.0, 1.0)
	wetness = lerpf(wetness, target_wetness, blend)
	rain_strength = lerpf(rain_strength, target_rain_strength, blend)
	snow_strength = lerpf(snow_strength, target_snow_strength, blend)
	fog_density = lerpf(fog_density, target_fog_density, blend)
	atmospheric_fog_strength = lerpf(atmospheric_fog_strength, target_atmospheric_fog_strength, blend)
	wind_strength = lerpf(wind_strength, target_wind_strength, blend)
	var puddle_visible := wetness > 0.35
	for puddle in _puddles:
		puddle.visible = puddle_visible
		var puddle_material := puddle.material_override as StandardMaterial3D
		if puddle_material != null:
			puddle_material.albedo_color.a = clampf((wetness - 0.35) * 1.2, 0.0, 0.6)
	_apply_atmosphere()
	_apply_precipitation()
	_apply_surface_wetness()
	_apply_surface_friction()
	_apply_tree_wind()
	_update_lightning(delta)

func set_weather(weather_name: String) -> void:
	if not WEATHER_ORDER.has(weather_name):
		return
	current_weather = weather_name
	target_weather = weather_name
	_set_weather_targets(weather_name)

func cycle_weather() -> void:
	var index := WEATHER_ORDER.find(target_weather)
	set_weather(WEATHER_ORDER[(index + 1) % WEATHER_ORDER.size()])

func _build_lightning_sequence() -> void:
	_lightning_rng.seed = LIGHTNING_SEED
	lightning_sequence.clear()
	for _index in range(64):
		lightning_sequence.append(_lightning_rng.randf_range(4.0, 10.0))
	lightning_sequence_index = 0
	lightning_timer = lightning_sequence[0]

func reset_lightning_schedule() -> void:
	_build_lightning_sequence()

func trigger_lightning() -> void:
	lightning_flash = 1.0
	_lightning.light_energy = 7.5
	lightning_trigger_count += 1
	var follow_target := _get_follow_target()
	if follow_target != null:
		_lightning.global_position = follow_target.global_position + Vector3(0.0, 25.0, 0.0)

func get_lightning_snapshot() -> Dictionary:
	return {
		"flash": lightning_flash,
		"light_energy": _lightning.light_energy,
		"trigger_count": lightning_trigger_count,
		"timer": lightning_timer,
		"seed": LIGHTNING_SEED,
		"sequence_index": lightning_sequence_index,
		"next_interval": lightning_sequence[lightning_sequence_index] if lightning_sequence_index < lightning_sequence.size() else 0.0,
		"schedule": lightning_sequence.duplicate(),
	}

func get_environment_snapshot() -> Dictionary:
	return {
		"fog_enabled": _environment.fog_enabled,
		"fog_mode": _environment.fog_mode,
		"fog_density": _environment.fog_density,
		"fog_light_energy": _environment.fog_light_energy,
		"fog_sky_affect": _environment.fog_sky_affect,
		"atmosphere_profile": _atmosphere_profile,
	}

func get_weather_snapshot() -> Dictionary:
	var day_snapshot := day_night_cycle.get_snapshot()
	return {
		"weather": target_weather,
		"label": WEATHER_LABELS.get(target_weather, target_weather.to_upper()),
		"wetness": wetness,
		"rain": rain_strength,
		"snow": snow_strength,
		"fog": fog_density,
		"atmospheric_fog": atmospheric_fog_strength,
		"wind": wind_strength,
		"hour": day_snapshot.get("hour", 8.0),
		"phase": day_snapshot.get("phase", "day"),
	}

func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	sky.sky_material = _sky_material
	# A shader sky is rendered once by default; realtime keeps the cloud drift and
	# the weather-driven colours updating, and refreshes the ambient light.
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.95
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_environment.tonemap_exposure = 0.92
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.55
	_environment.glow_strength = 1.0
	_environment.glow_bloom = 0.06
	_environment.glow_hdr_threshold = 1.0
	_environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	_environment.adjustment_enabled = true
	_environment.adjustment_brightness = 1.02
	_environment.adjustment_contrast = 1.05
	_environment.adjustment_saturation = 1.10
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_environment.fog_density = 0.004
	_environment.fog_light_color = Color(0.62, 0.68, 0.65)
	_environment.fog_light_energy = 0.75
	_environment.fog_sun_scatter = 0.35
	_environment.fog_sky_affect = 0.35
	world_environment.environment = _environment
	add_child(world_environment)

func _build_lights() -> void:
	_sun = DirectionalLight3D.new()
	_sun.name = "WeatherSun"
	_sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	_sun.light_energy = 1.15
	_sun.light_color = Color(1.0, 0.94, 0.82)
	_sun.shadow_enabled = true
	_sun.add_to_group("sun_light")
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_max_distance = 180.0
	_sun.directional_shadow_fade_start = 0.8
	_sun.shadow_bias = 0.03
	_sun.shadow_normal_bias = 1.2
	_sun.light_angular_distance = 0.5
	add_child(_sun)

	_fill = DirectionalLight3D.new()
	_fill.name = "VehicleFill"
	_fill.rotation_degrees = Vector3(-24.0, 145.0, 0.0)
	_fill.light_energy = 0.42
	_fill.light_color = Color(0.66, 0.76, 0.88)
	_fill.shadow_enabled = false
	add_child(_fill)

	_moon = DirectionalLight3D.new()
	_moon.name = "MoonLight"
	_moon.rotation_degrees = Vector3(-58.0, 138.0, 0.0)
	_moon.light_energy = 0.0
	_moon.light_color = Color(0.46, 0.62, 1.0)
	_moon.shadow_enabled = false
	add_child(_moon)

	_lightning = OmniLight3D.new()
	_lightning.name = "LightningFlash"
	_lightning.light_color = Color(0.78, 0.86, 1.0)
	_lightning.light_energy = 0.0
	_lightning.omni_range = 80.0
	_lightning.shadow_enabled = false
	add_child(_lightning)

func _build_stars() -> void:
	_stars = Node3D.new()
	_stars.name = "NightStars"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260712
	for index in range(180):
		var star := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.18
		mesh.height = 0.36
		mesh.radial_segments = 4
		mesh.rings = 2
		star.mesh = mesh
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(130.0, 210.0)
		star.position = Vector3(cos(angle) * radius, rng.randf_range(80.0, 145.0), sin(angle) * radius)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.82, 0.90, 1.0, 0.88)
		material.emission_enabled = true
		material.emission = Color(0.65, 0.78, 1.0)
		material.emission_energy_multiplier = 1.8
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star.material_override = material
		_stars.add_child(star)
	_stars.visible = false
	add_child(_stars)

func _build_precipitation() -> void:
	_rain = CPUParticles3D.new()
	_rain.name = "RainParticles"
	_rain.amount = 360
	_rain.lifetime = 1.7
	_rain.preprocess = 1.5
	_rain.randomness = 0.65
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(42.0, 1.0, 42.0)
	_rain.direction = Vector3.DOWN
	_rain.spread = 2.0
	_rain.initial_velocity_min = 22.0
	_rain.initial_velocity_max = 28.0
	_rain.gravity = Vector3(0.0, -12.0, 0.0)
	_rain.scale_amount_min = 0.75
	_rain.scale_amount_max = 1.15
	var rain_mesh := BoxMesh.new()
	rain_mesh.size = Vector3(0.025, 0.82, 0.025)
	_rain.mesh = rain_mesh
	_rain_material = StandardMaterial3D.new()
	_rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain_material.albedo_color = Color(0.68, 0.80, 0.92, 0.42)
	_rain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rain_material.vertex_color_use_as_albedo = true
	_rain.mesh.surface_set_material(0, _rain_material)
	_rain.emitting = false
	add_child(_rain)

	_snow = CPUParticles3D.new()
	_snow.name = "SnowParticles"
	_snow.amount = 220
	_snow.lifetime = 5.5
	_snow.preprocess = 4.0
	_snow.randomness = 0.85
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(38.0, 1.0, 38.0)
	_snow.direction = Vector3.DOWN
	_snow.spread = 12.0
	_snow.initial_velocity_min = 0.5
	_snow.initial_velocity_max = 1.8
	_snow.gravity = Vector3(0.35, -1.1, 0.0)
	_snow.scale_amount_min = 0.45
	_snow.scale_amount_max = 1.05
	var snow_mesh := SphereMesh.new()
	snow_mesh.radius = 0.035
	snow_mesh.height = 0.07
	snow_mesh.radial_segments = 5
	snow_mesh.rings = 3
	_snow.mesh = snow_mesh
	_snow_material = StandardMaterial3D.new()
	_snow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_snow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_snow_material.albedo_color = Color(0.94, 0.97, 1.0, 0.82)
	_snow_material.vertex_color_use_as_albedo = true
	_snow.mesh.surface_set_material(0, _snow_material)
	_snow.emitting = false
	add_child(_snow)

func _build_atmospheric_fog() -> void:
	_atmospheric_fog = CPUParticles3D.new()
	_atmospheric_fog.name = "AtmosphericFogParticles"
	_atmospheric_fog.amount = 72
	_atmospheric_fog.lifetime = 8.0
	_atmospheric_fog.preprocess = 6.0
	_atmospheric_fog.randomness = 0.9
	_atmospheric_fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_atmospheric_fog.emission_box_extents = Vector3(32.0, 1.5, 32.0)
	_atmospheric_fog.direction = Vector3.UP
	_atmospheric_fog.spread = 18.0
	_atmospheric_fog.initial_velocity_min = 0.05
	_atmospheric_fog.initial_velocity_max = 0.18
	_atmospheric_fog.gravity = Vector3(0.025, 0.012, 0.0)
	_atmospheric_fog.scale_amount_min = 1.8
	_atmospheric_fog.scale_amount_max = 3.8
	var fog_mesh := QuadMesh.new()
	fog_mesh.size = Vector2(18.0, 7.0)
	_atmospheric_fog_material = StandardMaterial3D.new()
	_atmospheric_fog_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_atmospheric_fog_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_atmospheric_fog_material.albedo_color = Color(0.72, 0.78, 0.80, 0.18)
	_atmospheric_fog_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_atmospheric_fog_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fog_gradient := Gradient.new()
	fog_gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fog_gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.9),
		Color(1.0, 1.0, 1.0, 0.42),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var fog_texture := GradientTexture2D.new()
	fog_texture.gradient = fog_gradient
	fog_texture.fill = GradientTexture2D.FILL_RADIAL
	fog_texture.fill_from = Vector2(0.5, 0.5)
	fog_texture.fill_to = Vector2(1.0, 0.5)
	fog_texture.width = 128
	fog_texture.height = 128
	_atmospheric_fog_material.albedo_texture = fog_texture
	fog_mesh.material = _atmospheric_fog_material
	_atmospheric_fog.mesh = fog_mesh
	_atmospheric_fog.emitting = false
	add_child(_atmospheric_fog)

func _build_puddles() -> void:
	var root := Node3D.new()
	root.name = "Puddles"
	add_child(root)
	var positions := [
		Vector3(0.0, 0.05, 0.0),
		Vector3(5.0, 0.05, 3.0),
		Vector3(-4.0, 0.05, -2.0),
		Vector3(8.0, 0.05, -5.0),
		Vector3(-6.0, 0.05, 6.0),
		Vector3(2.0, 0.05, -8.0),
	]
	for i in range(positions.size()):
		var puddle := MeshInstance3D.new()
		puddle.name = "Puddle_%d" % i
		var mesh := BoxMesh.new()
		mesh.size = Vector3(2.2, 0.02, 1.4)
		puddle.mesh = mesh
		puddle.position = positions[i]
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.18, 0.22, 0.30, 0.55)
		material.metallic = 0.6
		material.roughness = 0.05
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		puddle.material_override = material
		puddle.visible = false
		root.add_child(puddle)
		_puddles.append(puddle)

func _build_fog_bank() -> void:
	_fog_bank = MeshInstance3D.new()
	_fog_bank.name = "FogBank"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(180.0, 0.6, 180.0)
	_fog_bank.mesh = mesh
	_fog_bank.position = Vector3(0.0, 0.4, 0.0)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.78, 0.82, 0.84, 0.22)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fog_bank.material_override = material
	_fog_bank.visible = false
	add_child(_fog_bank)

func _set_weather_targets(weather_name: String) -> void:
	match weather_name:
		"sunny":
			target_wetness = 0.0
			target_rain_strength = 0.0
			target_snow_strength = 0.0
			target_fog_density = 0.00028
			target_atmospheric_fog_strength = 0.0
			target_wind_strength = 0.35
		"cloudy":
			target_wetness = 0.08
			target_rain_strength = 0.0
			target_snow_strength = 0.0
			target_fog_density = 0.0008
			target_atmospheric_fog_strength = 0.12
			target_wind_strength = 0.65
		"rain":
			target_wetness = 0.92
			target_rain_strength = 0.72
			target_snow_strength = 0.0
			target_fog_density = 0.006
			target_atmospheric_fog_strength = 0.28
			target_wind_strength = 0.85
		"storm":
			target_wetness = 1.0
			target_rain_strength = 1.0
			target_snow_strength = 0.0
			target_fog_density = 0.009
			target_atmospheric_fog_strength = 0.42
			target_wind_strength = 1.65
		"snow":
			target_wetness = 0.38
			target_rain_strength = 0.0
			target_snow_strength = 0.9
			target_fog_density = 0.007
			target_atmospheric_fog_strength = 0.24
			target_wind_strength = 0.9
		"fog":
			target_wetness = 0.32
			target_rain_strength = 0.0
			target_snow_strength = 0.0
			target_fog_density = MAX_FOG_DENSITY
			target_atmospheric_fog_strength = 1.0
			target_wind_strength = 0.18

func _apply_weather(weather_name: String, immediate: bool) -> void:
	target_weather = weather_name
	_set_weather_targets(weather_name)
	if immediate:
		wetness = target_wetness
		rain_strength = target_rain_strength
		snow_strength = target_snow_strength
		fog_density = target_fog_density
		atmospheric_fog_strength = target_atmospheric_fog_strength
		wind_strength = target_wind_strength
	_apply_atmosphere()

func _apply_atmosphere() -> void:
	var overcast := clampf(rain_strength + snow_strength + atmospheric_fog_strength * 0.7, 0.0, 1.0)
	_atmosphere_profile = "fog" if target_weather == "fog" else ("storm" if target_weather == "storm" else "standard")
	_sun.light_energy = lerpf(1.80, 0.24, overcast)
	_sun.light_color = Color(1.0, 0.94, 0.82).lerp(Color(0.70, 0.78, 0.88), overcast)
	_fill.light_energy = lerpf(0.42, 0.62, overcast)
	_environment.ambient_light_energy = lerpf(0.55, 0.36, overcast)
	_environment.fog_density = fog_density
	_environment.fog_light_color = Color(0.70, 0.77, 0.86).lerp(Color(0.46, 0.50, 0.53), overcast)
	_environment.fog_light_energy = lerpf(0.75, 1.05, overcast)
	_environment.fog_sun_scatter = lerpf(0.35, 0.08, overcast)
	# A low value keeps the blue sky blue in clear weather; overcast weather
	# still washes the sky toward the fog colour.
	_environment.fog_sky_affect = lerpf(0.14, 0.70, overcast)
	if _atmosphere_profile == "fog":
		# Fog needs a distinct render-atmosphere profile, not only a HUD label.
		# Keep the near vehicle readable while suppressing distant contrast.
		_environment.fog_light_color = Color(0.70, 0.75, 0.76)
		_environment.fog_light_energy = 1.0
		_environment.fog_sun_scatter = 0.0
		_environment.fog_sky_affect = 0.92
	var hour := float(day_night_cycle.get_snapshot().get("hour", 8.0))
	var sun_progress := clampf((hour - 6.0) / 12.0, 0.0, 1.0)
	# Daylight follows the sun height but switches quickly, so most of the day is
	# bright and only the sunrise and sunset hours keep their warm low light.
	var daylight := smoothstep(-0.02, 0.30, sin(sun_progress * PI))
	var twilight := clampf(1.0 - absf(hour - 6.5) / 1.8, 0.0, 1.0)
	twilight = maxf(twilight, clampf(1.0 - absf(hour - 18.0) / 1.8, 0.0, 1.0))
	var night := 1.0 - daylight

	# Night blue -> day blue, with a warm band at dawn and dusk. Overcast pulls
	# every colour toward neutral grey.
	var day_top := Color(0.22, 0.50, 0.86)
	var day_horizon := Color(0.58, 0.75, 0.90)
	var dusk_top := Color(0.22, 0.28, 0.54)
	var dusk_horizon := Color(0.98, 0.52, 0.26)
	var night_top := Color(0.020, 0.040, 0.100)
	var night_horizon := Color(0.070, 0.110, 0.200)
	var top_color := night_top.lerp(day_top, daylight).lerp(dusk_top, twilight * 0.65)
	var horizon_color := night_horizon.lerp(day_horizon, daylight).lerp(dusk_horizon, twilight * 0.80)
	top_color = top_color.lerp(Color(0.34, 0.38, 0.42), overcast * 0.85)
	horizon_color = horizon_color.lerp(Color(0.54, 0.57, 0.60), overcast * 0.75)
	_sky_material.set_shader_parameter("top_color", top_color)
	_sky_material.set_shader_parameter("horizon_color", horizon_color)
	_sky_material.set_shader_parameter("ground_color", Color(0.10, 0.12, 0.10).lerp(Color(0.16, 0.18, 0.15), daylight))
	_sky_material.set_shader_parameter("sun_color", Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.55, 0.28), twilight * 0.85))
	_sky_material.set_shader_parameter("haze", clampf(0.12 + overcast * 0.60 + twilight * 0.25, 0.0, 1.0))
	_sky_material.set_shader_parameter("stars", clampf(night * 1.15 - 0.15, 0.0, 1.0))
	_sky_material.set_shader_parameter("energy", lerpf(1.0, 0.62, overcast) * lerpf(0.22, 1.0, daylight))
	_sun.light_energy *= lerpf(0.08, 1.0, daylight)
	_sun.light_color = _sun.light_color.lerp(Color(1.0, 0.52, 0.26), twilight * 0.78)
	# The sun travels across the sky with the day cycle. Low morning and evening
	# suns put the disk in the driving view, which is what makes the light shafts
	# and the long shadows read.
	var sun_elevation := sin(sun_progress * PI) * 62.0
	if daylight < 0.01:
		sun_elevation = 2.0
	var sun_azimuth := lerpf(-105.0, 105.0, sun_progress)
	_sun.rotation_degrees = Vector3(-sun_elevation, sun_azimuth, 0.0)
	_moon.light_energy = night * 0.32 * (1.0 - overcast * 0.75)
	_environment.ambient_light_energy = lerpf(0.95, 0.50, overcast) * lerpf(0.16, 1.0, daylight)
	if _fog_bank != null:
		var fog_visible := fog_density > 0.003 or atmospheric_fog_strength > 0.15
		_fog_bank.visible = fog_visible
		var fog_material := _fog_bank.material_override as StandardMaterial3D
		if fog_material != null:
			fog_material.albedo_color.a = clampf((fog_density - 0.003) * 8.0 + atmospheric_fog_strength * 0.2, 0.0, 0.45)
	if _stars != null:
		_stars.visible = night > 0.38
	var cloud_amount := clampf(0.26 + overcast * 0.72, 0.0, 1.0)
	var cloud_color := Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.72, 0.54), twilight * 0.55)
	cloud_color = cloud_color.lerp(Color(0.62, 0.66, 0.70), overcast * 0.55)
	cloud_color = cloud_color.lerp(Color(0.10, 0.13, 0.20), night * 0.80)
	_sky_material.set_shader_parameter("cloud_amount", cloud_amount)
	_sky_material.set_shader_parameter("cloud_color", cloud_color)
	_sky_material.set_shader_parameter("cloud_shade", clampf(0.18 + overcast * 0.30, 0.0, 0.8))
	var fog_amount := clampf(atmospheric_fog_strength, 0.0, 1.0)
	_atmospheric_fog.emitting = fog_amount > 0.015
	_atmospheric_fog_material.albedo_color.a = lerpf(0.0, 0.32, fog_amount)
	var fog_target := _get_follow_target()
	if fog_target != null:
		_atmospheric_fog.global_position = fog_target.global_position + Vector3(0.0, 1.1, 0.0)

func _apply_precipitation() -> void:
	var follow_target := _get_follow_target()
	if follow_target != null:
		_rain.global_position = follow_target.global_position + Vector3(0.0, 18.0, 0.0)
		_snow.global_position = follow_target.global_position + Vector3(0.0, 16.0, 0.0)
	_rain.emitting = rain_strength > 0.015
	_rain.speed_scale = lerpf(0.75, 1.45, rain_strength)
	_rain.direction = Vector3(wind_direction.x, -1.0, wind_direction.y).normalized()
	_rain.initial_velocity_min = lerpf(18.0, 27.0, rain_strength)
	_rain.initial_velocity_max = lerpf(23.0, 34.0, rain_strength)
	_rain_material.albedo_color.a = lerpf(0.0, 0.58, rain_strength)
	_snow.emitting = snow_strength > 0.015
	_snow.speed_scale = lerpf(0.55, 1.0, snow_strength)
	_snow.direction = Vector3(wind_direction.x * wind_strength, -1.0, wind_direction.y * wind_strength).normalized()
	_snow_material.albedo_color.a = lerpf(0.0, 0.86, snow_strength)

func _get_follow_target() -> Node3D:
	var vehicle := get_tree().get_first_node_in_group("vehicle")
	if vehicle is Node3D:
		return vehicle
	var camera := get_tree().get_first_node_in_group("vehicle_camera")
	return camera as Node3D

func _apply_surface_wetness() -> void:
	if _surface_materials.is_empty():
		_surface_materials = _collect_materials("weather_surface_mesh", _surface_materials)
	for material in _surface_materials:
		material.set_shader_parameter("wetness", wetness)
		material.set_shader_parameter("rain_strength", rain_strength)
		material.set_shader_parameter("snow_amount", snow_strength)
		material.set_shader_parameter("fog_amount", clampf(atmospheric_fog_strength, 0.0, 1.0))

func _apply_surface_friction() -> void:
	for node in get_tree().get_nodes_in_group("weather_terrain_body"):
		var body := node as StaticBody3D
		if body == null or body.physics_material_override == null:
			continue
		var surface_type := str(body.get_meta("surface_type", "grass"))
		var base_friction := SurfaceProfile.get_physics_friction(surface_type)
		var wet_factor := 1.0
		if surface_type == "road":
			wet_factor = lerpf(1.0, 0.62, wetness)
		elif surface_type == "mud":
			wet_factor = lerpf(1.0, 0.82, wetness)
		body.physics_material_override.friction = base_friction * wet_factor

func _apply_tree_wind() -> void:
	if _tree_materials.is_empty():
		_tree_materials = _collect_materials("weather_tree_mesh", _tree_materials)
	for material in _tree_materials:
		material.set_shader_parameter("wind_strength", wind_strength)
		material.set_shader_parameter("wind_direction", Vector3(wind_direction.x, 0.0, wind_direction.y))

func _collect_materials(group_name: String, materials: Array[ShaderMaterial]) -> Array[ShaderMaterial]:
	var result: Array[ShaderMaterial] = []
	for node in get_tree().get_nodes_in_group(group_name):
		var mesh_node := node as MeshInstance3D
		if mesh_node == null:
			continue
		var material := mesh_node.material_override as ShaderMaterial
		if material != null and not result.has(material):
			result.append(material)
	return result

func _update_lightning(delta: float) -> void:
	lightning_flash = maxf(0.0, lightning_flash - delta * 5.5)
	_lightning.light_energy = lightning_flash * 7.5
	if target_weather != "storm":
		return
	lightning_timer -= delta
	if lightning_timer <= 0.0:
		lightning_sequence_index = (lightning_sequence_index + 1) % maxi(1, lightning_sequence.size())
		lightning_timer = lightning_sequence[lightning_sequence_index]
		trigger_lightning()
