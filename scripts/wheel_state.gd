class_name WheelState
extends RefCounted


var surface := "road"
var grip := 1.0
var pressure := 2.4
var wear := 0.0
var mud := 0.0
var temperature := 18.0
var punctured := false
var slip := 0.0
var contact := false
var rolling_resistance := 0.012
var distance := 0.0
var wetness := 0.0
var snow := 0.0

func update(delta: float, wheel: VehicleWheel3D, detected_surface: String, vehicle_speed: float) -> void:
	surface = SurfaceProfile.normalize(detected_surface)
	contact = wheel.is_in_contact()
	refresh_grip()
	rolling_resistance = SurfaceProfile.get_rolling_resistance(surface)
	var skid := 1.0 - wheel.get_skidinfo()
	slip = clampf(skid * clampf(absf(wheel.get_rpm()) / 30.0, 0.0, 1.0), 0.0, 1.0)
	if contact:
		var step_distance := absf(vehicle_speed) * delta
		distance += step_distance
		wear = clampf(wear + step_distance * 0.000018, 0.0, 1.0)
		temperature = clampf(temperature + (absf(vehicle_speed) * 0.015 + slip * 2.5) * delta, 18.0, 140.0)
		var mud_rate := SurfaceProfile.get_mud_rate(surface)
		mud = clampf(mud + mud_rate * delta * (0.35 + slip), 0.0, 1.0)
	else:
		temperature = maxf(18.0, temperature - delta * 1.5)
	if punctured:
		pressure = maxf(0.0, pressure - delta * 0.035)
		if pressure <= 0.05:
			pressure = 0.0

func refresh_grip() -> void:
	var base_grip := SurfaceProfile.get_grip(surface)
	var pressure_factor := clampf(pressure / 2.4, 0.55, 1.10)
	var wear_factor := clampf(1.0 - wear * 0.45, 0.35, 1.0)
	var puncture_factor := 0.18 if punctured else 1.0
	var mud_factor := clampf(1.0 - mud * 0.22, 0.45, 1.0)
	# Wet tarmac loses the most grip, mud is already slippery, and standing water
	# or snow cut grip on every surface.
	var wet_factor := 1.0
	match surface:
		"road":
			wet_factor = lerpf(1.0, 0.72, wetness)
		"rock":
			wet_factor = lerpf(1.0, 0.80, wetness)
		"grass":
			wet_factor = lerpf(1.0, 0.86, wetness)
		"mud":
			wet_factor = lerpf(1.0, 0.92, wetness)
	wet_factor *= lerpf(1.0, 0.66, snow)
	grip = base_grip * pressure_factor * wear_factor * puncture_factor * mud_factor * wet_factor

func apply_rain(
	delta: float,
	rain_amount: float,
	surface_name: String,
	wetness_amount: float = 0.0,
	snow_amount: float = 0.0
) -> void:
	wetness = clampf(wetness_amount, 0.0, 1.0)
	snow = clampf(snow_amount, 0.0, 1.0)
	refresh_grip()
	if rain_amount <= 0.0 or surface_name == "road":
		return
	mud = clampf(mud + rain_amount * delta * (0.015 if surface_name == "mud" else 0.006), 0.0, 1.0)

func puncture() -> void:
	punctured = true
	pressure = minf(pressure, 0.35)

func repair() -> void:
	punctured = false
	pressure = 2.4
	wear = 0.0
	mud = 0.0
	temperature = 18.0

func to_snapshot() -> Dictionary:
	return {
		"surface": surface,
		"grip": grip,
		"pressure": pressure,
		"wear": wear,
		"mud": mud,
		"temperature": temperature,
		"punctured": punctured,
		"slip": slip,
		"contact": contact,
		"rolling_resistance": rolling_resistance,
		"distance": distance,
		"wetness": wetness,
		"snow": snow,
	}
