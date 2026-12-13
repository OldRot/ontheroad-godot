class_name DayNightCycle
extends RefCounted

const HOURS_PER_DAY := 24.0
const DEFAULT_DAY_LENGTH_SECONDS := 600.0

var hour := 8.0
var day_length_seconds := DEFAULT_DAY_LENGTH_SECONDS
var paused := false

func advance_time(delta_seconds: float) -> void:
	if paused or day_length_seconds <= 0.0:
		return
	hour = fposmod(hour + delta_seconds / day_length_seconds * HOURS_PER_DAY, HOURS_PER_DAY)

func set_time_of_day(value: float) -> void:
	hour = fposmod(value, HOURS_PER_DAY)

func get_phase() -> String:
	if hour >= 5.0 and hour < 8.0:
		return "dawn"
	if hour >= 8.0 and hour < 17.0:
		return "day"
	if hour >= 17.0 and hour < 20.5:
		return "dusk"
	return "night"

func get_sun_elevation() -> float:
	var daylight_center := 12.5
	var half_daylight := 7.5
	return sin((hour - daylight_center) / half_daylight * PI)

func get_snapshot() -> Dictionary:
	return {
		"hour": hour,
		"phase": get_phase(),
		"sun_elevation": get_sun_elevation(),
		"day_length_seconds": day_length_seconds,
		"paused": paused,
	}
