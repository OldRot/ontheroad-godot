class_name GameSettings
extends RefCounted

# Persistent user settings. Values live in user://ot_settings.cfg and are
# applied to the audio bus, the window, the viewport and the sun lights.

const SETTINGS_PATH := "user://ot_settings.cfg"

const SHADOW_DISTANCES := [60.0, 140.0, 240.0]
const SHADOW_NAMES := ["DÜŞÜK", "ORTA", "YÜKSEK"]
const MSAA_OPTIONS := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
const MSAA_NAMES := ["KAPALI", "2X", "4X", "8X"]
const FPS_OPTIONS := [0, 30, 60, 120, 144]
const FPS_NAMES := ["SINIRSIZ", "30", "60", "120", "144"]
const PRESET_NAMES := ["DÜŞÜK", "ORTA", "YÜKSEK", "ÖZEL"]

static var master_volume := 1.0
static var camera_distance_multiplier := 1.0
static var camera_fov := 68.0

static var quality_preset := 2
static var msaa: int = Viewport.MSAA_2X
static var render_scale := 1.0
static var shadow_quality := 2
static var fullscreen := false
static var vsync := true
static var max_fps := 0

static func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(config.get_value("audio", "volume", 1.0)), 0.0, 1.0)
		camera_distance_multiplier = clampf(float(config.get_value("camera", "distance_multiplier", 1.0)), 0.6, 1.6)
		camera_fov = clampf(float(config.get_value("camera", "fov", 68.0)), 55.0, 90.0)
		quality_preset = clampi(int(config.get_value("graphics", "preset", 2)), 0, 3)
		msaa = clampi(int(config.get_value("graphics", "msaa", Viewport.MSAA_2X)), 0, 4)
		render_scale = clampf(float(config.get_value("graphics", "render_scale", 1.0)), 0.6, 1.0)
		shadow_quality = clampi(int(config.get_value("graphics", "shadows", 2)), 0, 2)
		fullscreen = bool(config.get_value("graphics", "fullscreen", false))
		vsync = bool(config.get_value("graphics", "vsync", true))
		max_fps = clampi(int(config.get_value("graphics", "max_fps", 0)), 0, 240)
	apply_audio()
	apply_graphics()

static func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "volume", master_volume)
	config.set_value("camera", "distance_multiplier", camera_distance_multiplier)
	config.set_value("camera", "fov", camera_fov)
	config.set_value("graphics", "preset", quality_preset)
	config.set_value("graphics", "msaa", msaa)
	config.set_value("graphics", "render_scale", render_scale)
	config.set_value("graphics", "shadows", shadow_quality)
	config.set_value("graphics", "fullscreen", fullscreen)
	config.set_value("graphics", "vsync", vsync)
	config.set_value("graphics", "max_fps", max_fps)
	config.save(SETTINGS_PATH)
	apply_audio()
	apply_graphics()

static func reset_to_defaults() -> void:
	master_volume = 1.0
	camera_distance_multiplier = 1.0
	camera_fov = 68.0
	quality_preset = 2
	msaa = Viewport.MSAA_2X
	render_scale = 1.0
	shadow_quality = 2
	fullscreen = false
	vsync = true
	max_fps = 0
	save_settings()

static func apply_preset(index: int) -> void:
	quality_preset = clampi(index, 0, 2)
	match quality_preset:
		0:
			msaa = Viewport.MSAA_DISABLED
			render_scale = 0.7
			shadow_quality = 0
		1:
			msaa = Viewport.MSAA_2X
			render_scale = 0.85
			shadow_quality = 1
		_:
			msaa = Viewport.MSAA_4X
			render_scale = 1.0
			shadow_quality = 2
	save_settings()

static func msaa_index() -> int:
	return maxi(MSAA_OPTIONS.find(msaa), 0)

static func fps_index() -> int:
	return maxi(FPS_OPTIONS.find(max_fps), 0)

static func apply_audio() -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index < 0:
		return
	if master_volume <= 0.01:
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(master_volume))

static func apply_graphics() -> void:
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
		var vsync_mode := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
		DisplayServer.window_set_vsync_mode(vsync_mode)
	Engine.max_fps = max_fps
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	tree.root.msaa_3d = msaa
	tree.root.scaling_3d_scale = render_scale
	var shadow_distance: float = SHADOW_DISTANCES[clampi(shadow_quality, 0, 2)]
	for light in tree.get_nodes_in_group("sun_light"):
		if light is DirectionalLight3D:
			light.directional_shadow_max_distance = shadow_distance
