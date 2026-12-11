class_name VehicleDynamics
extends RefCounted

const MAX_ENGINE_FORCE := 1550.0
const REVERSE_ENGINE_FORCE := 950.0
const MAX_STEERING := 0.52
const BRAKE_FORCE := 48.0
const HANDBRAKE_FORCE := 120.0
const GEAR_RATIOS := [3.40, 2.05, 1.38, 1.00, 0.78, 0.62]
const MAX_FUEL := 100.0

var gear := 0
var drive_mode := "4WD"
var engine_rpm := 850.0
var fuel := MAX_FUEL
var damage := 0.0
var engine_damage := 0.0
var odometer := 0.0
var trip_distance := 0.0
var traction_control := true
var abs_active := true
var diff_lock := false
var gearbox_mode := "AUTO"
var last_collision_force := 0.0
var repair_count := 0
var transmission_shift_timer := 0.0
var drivetrain_efficiency := 0.88
var abs_enabled := true
var engine_temperature := 82.0
var collision_count := 0
var _steering_angle := 0.0
var _reset_count := 0

func step(
    delta: float,
    speed_mps: float,
    forward_speed_mps: float,
    throttle: float,
    reverse_input: float,
    steering_input: float,
    wheel_snapshots: Array[Dictionary]
) -> Dictionary:
    odometer += speed_mps * delta
    trip_distance += speed_mps * delta
    if fuel > 0.0 and throttle > 0.0:
        fuel = maxf(0.0, fuel - (0.12 + throttle * 0.38 + absf(forward_speed_mps) * 0.008) * delta)

    var target_rpm := 850.0 + absf(forward_speed_mps) * 115.0 + throttle * 1250.0
    engine_rpm = lerpf(engine_rpm, target_rpm, clampf(delta * 4.0, 0.0, 1.0)) * (1.0 - engine_damage * 0.45)
    var cooling := (92.0 - engine_temperature) * 0.08
    engine_temperature = clampf(engine_temperature + (engine_rpm * 0.012 + throttle * 18.0 - cooling) * delta, 70.0, 135.0)
    _update_gear(delta, forward_speed_mps, throttle)
    if absf(forward_speed_mps) < 0.5 and throttle < 0.05 and gearbox_mode == "AUTO":
        gear = 0

    var command := _build_drive_command(
        delta,
        throttle,
        reverse_input,
        steering_input,
        forward_speed_mps,
        wheel_snapshots
    )
    command["gear"] = gear
    command["engine_rpm"] = engine_rpm
    command["fuel"] = fuel
    return command



func _build_drive_command(
    delta: float,
    throttle: float,
    reverse_input: float,
    steering_input: float,
    forward_speed_mps: float,
    wheel_snapshots: Array[Dictionary]
) -> Dictionary:
    var speed_kmh := absf(forward_speed_mps) * 3.6
    var steering_limit := lerpf(MAX_STEERING, MAX_STEERING * 0.28, clampf(speed_kmh / 75.0, 0.0, 1.0))
    _steering_angle = lerpf(
        _steering_angle,
        steering_input * steering_limit,
        clampf(delta * 7.0, 0.0, 1.0)
    )
    var gear_ratio := 1.0
    if gear > 0 and gear < GEAR_RATIOS.size():
        gear_ratio = clampf(float(GEAR_RATIOS[gear - 1]) / 3.40, 0.45, 1.0)
    var torque_curve := 0.72 + 0.28 * sin(clampf(engine_rpm / 4200.0, 0.0, 1.0) * PI)
    var damage_factor := 1.0 - engine_damage * 0.65
    var fuel_factor := 1.0 if fuel > 0.0 else 0.0
    var traction_factor := _get_contact_traction(wheel_snapshots) * drivetrain_efficiency
    var engine_force := 0.0
    var brake_force := BRAKE_FORCE * 0.18

    if throttle > 0.0 and gear > 0:
        engine_force = MAX_ENGINE_FORCE * throttle * gear_ratio * torque_curve * damage_factor * fuel_factor * traction_factor
    elif reverse_input > 0.0:
        if forward_speed_mps > 0.4:
            brake_force = BRAKE_FORCE
        else:
            engine_force = -REVERSE_ENGINE_FORCE * reverse_input * damage_factor * fuel_factor * traction_factor

    if reverse_input > 0.0 and forward_speed_mps < -0.4:
        brake_force = BRAKE_FORCE * 0.18

    return {
        "engine_force": engine_force,
        "brake_force": brake_force,
        "steering": _steering_angle,
        "traction_factor": traction_factor,
    }

func _get_contact_traction(wheel_snapshots: Array[Dictionary]) -> float:
    var contacted_wheels := 0
    var minimum_grip := 1.0
    var maximum_slip := 0.0
    for snapshot in wheel_snapshots:
        if not bool(snapshot.get("contact", false)):
            continue
        contacted_wheels += 1
        minimum_grip = minf(minimum_grip, float(snapshot.get("grip", 1.0)))
        maximum_slip = maxf(maximum_slip, float(snapshot.get("slip", 0.0)))
    if contacted_wheels == 0:
        return 0.0
    var traction := minimum_grip
    if traction_control and maximum_slip > 0.45:
        traction *= 0.55
    return traction


func _update_gear(delta: float, forward_speed: float, throttle: float) -> void:
    transmission_shift_timer = maxf(0.0, transmission_shift_timer - delta)
    if forward_speed < -0.4:
        gear = -1
        return
    if absf(forward_speed) < 0.5:
        if throttle > 0.05 and gear == 0:
            gear = 1
            transmission_shift_timer = 0.18
        return
    var speed_kmh := absf(forward_speed) * 3.6
    var desired := 1
    if speed_kmh > 12.0:
        desired = 2
    if speed_kmh > 27.0:
        desired = 3
    if speed_kmh > 48.0:
        desired = 4
    if speed_kmh > 72.0:
        desired = 5
    if transmission_shift_timer <= 0.0:
        if gear < desired and throttle > 0.05:
            gear = desired
            transmission_shift_timer = 0.18
        elif gear > desired and speed_kmh < 8.0:
            gear = desired
            transmission_shift_timer = 0.18

func shift_up() -> void:
    if gearbox_mode == "MANUAL" and gear < GEAR_RATIOS.size():
        gear += 1
        transmission_shift_timer = 0.18

func shift_down() -> void:
    if gearbox_mode == "MANUAL" and gear > 1:
        gear -= 1
        transmission_shift_timer = 0.18

func apply_collision(impact_speed: float) -> void:
    last_collision_force = impact_speed
    collision_count += 1
    if impact_speed < 3.0:
        return
    var severity := clampf((impact_speed - 3.0) / 16.0, 0.0, 1.0)
    damage = clampf(damage + severity * 0.18, 0.0, 1.0)
    engine_damage = clampf(engine_damage + severity * 0.08, 0.0, 1.0)

func repair_vehicle(wheel_states: Array) -> void:
    damage = 0.0
    engine_damage = 0.0
    fuel = MAX_FUEL
    repair_count += 1
    for wheel_state in wheel_states:
        wheel_state.repair()

func refuel_vehicle() -> void:
    fuel = MAX_FUEL

func reset() -> void:
    gear = 0
    drive_mode = "4WD"
    engine_rpm = 850.0
    fuel = MAX_FUEL
    damage = 0.0
    engine_damage = 0.0
    odometer = 0.0
    trip_distance = 0.0
    traction_control = true
    abs_active = true
    diff_lock = false
    gearbox_mode = "AUTO"
    last_collision_force = 0.0
    repair_count = 0
    transmission_shift_timer = 0.0
    drivetrain_efficiency = 0.88
    abs_enabled = true
    engine_temperature = 82.0
    collision_count = 0
    _steering_angle = 0.0
    _reset_count += 1


func get_snapshot(speed_kmh: float, current_surface: String) -> Dictionary:
    return {
        "gear": gear,
        "drive_mode": drive_mode,
        "engine_rpm": engine_rpm,
        "speed_kmh": speed_kmh,
        "fuel": fuel,
        "damage": damage,
        "engine_damage": engine_damage,
        "odometer": odometer,
        "trip_distance": trip_distance,
        "surface": current_surface,
        "traction_control": traction_control,
        "abs_active": abs_active,
        "diff_lock": diff_lock,
        "gearbox_mode": gearbox_mode,
        "last_collision_force": last_collision_force,
        "repair_count": repair_count,
        "transmission_shift_timer": transmission_shift_timer,
        "drivetrain_efficiency": drivetrain_efficiency,
        "abs_enabled": abs_enabled,
        "engine_temperature": engine_temperature,
        "collision_count": collision_count,
    }
