class_name GameSettings
extends RefCounted

const SETTINGS_PATH := "user://ot_settings.cfg"

static var master_volume := 1.0
static var camera_distance_multiplier := 1.0

static func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(config.get_value("audio", "volume", 1.0)), 0.0, 1.0)
		camera_distance_multiplier = clampf(float(config.get_value("camera", "distance_multiplier", 1.0)), 0.6, 1.6)
	apply_audio()

static func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "volume", master_volume)
	config.set_value("camera", "distance_multiplier", camera_distance_multiplier)
	config.save(SETTINGS_PATH)
	apply_audio()

static func apply_audio() -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index < 0:
		return
	if master_volume <= 0.01:
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(master_volume))
