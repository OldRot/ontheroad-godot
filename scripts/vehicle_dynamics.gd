class_name VehicleDynamics
extends RefCounted

const MAX_ENGINE_FORCE := 1550.0
const REVERSE_ENGINE_FORCE := 950.0
const MAX_STEERING := 0.52
const BRAKE_FORCE := 48.0
const HANDBRAKE_FORCE := 120.0
const GEAR_RATIOS := [3.40, 2.05, 1.38, 1.00, 0.78, 0.62]
const MAX_FUEL := 100.0
const IDLE_RPM := 850.0
const MAX_RPM := 4200.0
const SHIFT_UP_RPM := 3150.0
const SHIFT_DOWN_RPM := 1350.0
const SHIFT_DURATION := 0.24
const LONGITUDINAL_ACCELERATION_LIMIT := 8.0
const LONGITUDINAL_ACCELERATION_FILTER := 6.0
const LOAD_TRANSFER_MAX := 0.18
const MIN_AXLE_GRIP_BIAS := 0.82
const MAX_AXLE_GRIP_BIAS := 1.18
const CORNERING_GRIP_DEMAND_MAX := 0.34
const CORNERING_SPEED_REFERENCE_KMH := 80.0
const TRACTION_CONTROL_SLIP_THRESHOLD := 0.35
const TRACTION_CONTROL_MIN_FACTOR := 0.48
const IDLE_TEMPERATURE := 78.0
const OVERHEAT_TEMP := 110.0
const OVERHEAT_CRITICAL := 126.0
const OVERHEAT_POWER_FACTOR := 0.55
const ENGINE_BRAKE_FORCE := 7.0
const STATIONARY_HOLD_SPEED := 0.6

var gear := 0
var drive_mode := "4WD"
var engine_rpm := 850.0
var fuel := MAX_FUEL
var damage := 0.0
var engine_damage := 0.0
var odometer := 0.0
var trip_distance := 0.0
var traction_control := true
var cruise_control := false
var cruise_target_kmh := 0.0
var diff_lock := false
var gearbox_mode := "AUTO"
var last_collision_force := 0.0
var repair_count := 0
var transmission_shift_timer := 0.0
var drivetrain_efficiency := 0.88
var abs_enabled := true
var engine_temperature := 82.0
var collision_count := 0
var longitudinal_acceleration := 0.0
var traction_factor := 0.0
var front_grip_bias := 1.0
var rear_grip_bias := 1.0
var load_transfer := 0.0
var cornering_grip_demand := 0.0
var max_wheel_slip := 0.0
var overheat := 0.0
var engine_stalled := false
var shift_count := 0
var reset_count := 0
var _steering_angle := 0.0
var _last_forward_speed := 0.0
var _has_speed_sample := false

func step(
    delta: float,
    speed_mps: float,
    forward_speed_mps: float,
    throttle: float,
    reverse_input: float,
    steering_input: float,
    wheel_snapshots: Array[Dictionary]
) -> Dictionary:
    if cruise_control and reverse_input <= 0.0:
        var cruise_error := cruise_target_kmh - absf(forward_speed_mps) * 3.6
        throttle = maxf(throttle, clampf(cruise_error / 15.0, 0.0, 1.0))
    odometer += speed_mps * delta
    trip_distance += speed_mps * delta
    if fuel > 0.0:
        var moving := speed_mps >= 2.0
        var idle_burn := 0.05 if moving else 0.0
        var rolling_burn := absf(forward_speed_mps) * 0.007 if moving else 0.0
        fuel = maxf(0.0, fuel - (idle_burn + throttle * 0.34 + rolling_burn) * delta)

    _update_longitudinal_acceleration(delta, forward_speed_mps)
    _update_load_transfer()
    _update_gear(delta, forward_speed_mps, throttle)
    _update_engine_rpm(delta, forward_speed_mps, maxf(throttle, reverse_input))
    _update_engine_temperature(delta, throttle)
    # A dry tank stops the engine: no idle, no gear, no drive force until refuel.
    engine_stalled = fuel <= 0.0
    if engine_stalled:
        gear = 0
    elif absf(forward_speed_mps) < 0.5 and throttle < 0.05 and gearbox_mode == "AUTO":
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
    var torque_curve := 0.72 + 0.28 * sin(clampf(engine_rpm / MAX_RPM, 0.0, 1.0) * PI)
    var damage_factor := 1.0 - engine_damage * 0.65
    var fuel_factor := 1.0 if fuel > 0.0 else 0.0
    # Heat loss of power: an overheated engine pulls timing and delivers less force.
    var thermal_factor := lerpf(1.0, OVERHEAT_POWER_FACTOR, overheat)
    var power_factor := damage_factor * fuel_factor * thermal_factor
    cornering_grip_demand = clampf(
        absf(steering_input) * (speed_kmh / CORNERING_SPEED_REFERENCE_KMH) * CORNERING_GRIP_DEMAND_MAX,
        0.0,
        CORNERING_GRIP_DEMAND_MAX
    )
    var traction_snapshot := _get_contact_traction(wheel_snapshots)
    traction_factor = float(traction_snapshot.get("traction_factor", 0.0)) * drivetrain_efficiency
    max_wheel_slip = float(traction_snapshot.get("max_slip", 0.0))
    var engine_force := 0.0
    var brake_force := BRAKE_FORCE * 0.18
    # Hill hold: with no pedal pressed a standing vehicle is braked hard enough
    # to stay parked on a slope instead of creeping away.
    var coasting := throttle < 0.02 and reverse_input < 0.02
    if coasting and absf(forward_speed_mps) < STATIONARY_HOLD_SPEED:
        brake_force = BRAKE_FORCE * 2.2
    elif coasting and forward_speed_mps > 1.5 and gear > 0:
        # Engine braking gives a light, speed-dependent deceleration off throttle.
        brake_force = BRAKE_FORCE * 0.18 + ENGINE_BRAKE_FORCE * clampf(forward_speed_mps / 14.0, 0.0, 1.0)

    if throttle > 0.0 and gear > 0:
        engine_force = MAX_ENGINE_FORCE * throttle * gear_ratio * torque_curve * power_factor * traction_factor
    elif reverse_input > 0.0:
        if forward_speed_mps > 0.4:
            brake_force = BRAKE_FORCE
        else:
            engine_force = -REVERSE_ENGINE_FORCE * reverse_input * power_factor * traction_factor

    if reverse_input > 0.0 and forward_speed_mps < -0.4:
        brake_force = BRAKE_FORCE * 0.18

    return {
        "engine_force": engine_force,
        "brake_force": brake_force,
        "steering": _steering_angle,
        "traction_factor": traction_factor,
        "front_grip_bias": front_grip_bias,
        "rear_grip_bias": rear_grip_bias,
        "load_transfer": load_transfer,
        "longitudinal_acceleration": longitudinal_acceleration,
        "cornering_grip_demand": cornering_grip_demand,
        "max_wheel_slip": max_wheel_slip,
    }

func _get_contact_traction(wheel_snapshots: Array[Dictionary]) -> Dictionary:
    var contacted_wheels := 0
    var total_effective_grip := 0.0
    var maximum_slip := 0.0
    for index in range(wheel_snapshots.size()):
        var snapshot := wheel_snapshots[index]
        if not bool(snapshot.get("contact", false)):
            continue
        maximum_slip = maxf(maximum_slip, float(snapshot.get("slip", 0.0)))
        if not bool(snapshot.get("traction", true)):
            continue
        contacted_wheels += 1
        var axle_bias := rear_grip_bias if index < 2 else front_grip_bias
        total_effective_grip += float(snapshot.get("grip", 1.0)) * axle_bias
    if contacted_wheels == 0:
        return {"traction_factor": 0.0, "max_slip": maximum_slip}
    var average_grip := total_effective_grip / float(contacted_wheels)
    var traction_control_factor := 1.0
    if traction_control:
        var slip_excess := clampf(
            (maximum_slip - TRACTION_CONTROL_SLIP_THRESHOLD) / (1.0 - TRACTION_CONTROL_SLIP_THRESHOLD),
            0.0,
            1.0
        )
        traction_control_factor = lerpf(1.0, TRACTION_CONTROL_MIN_FACTOR, slip_excess)
    var cornering_factor := 1.0 - cornering_grip_demand
    var available_traction := clampf(average_grip * cornering_factor * traction_control_factor, 0.0, 1.25)
    return {"traction_factor": available_traction, "max_slip": maximum_slip}


func _update_longitudinal_acceleration(delta: float, forward_speed: float) -> void:
    if not _has_speed_sample:
        _last_forward_speed = forward_speed
        _has_speed_sample = true
        longitudinal_acceleration = 0.0
        return
    var raw_acceleration := (forward_speed - _last_forward_speed) / maxf(delta, 0.001)
    _last_forward_speed = forward_speed
    var limited_acceleration := clampf(
        raw_acceleration,
        -LONGITUDINAL_ACCELERATION_LIMIT,
        LONGITUDINAL_ACCELERATION_LIMIT
    )
    longitudinal_acceleration = lerpf(
        longitudinal_acceleration,
        limited_acceleration,
        clampf(delta * LONGITUDINAL_ACCELERATION_FILTER, 0.0, 1.0)
    )

func _update_engine_temperature(delta: float, throttle: float) -> void:
    var rpm_load := clampf(engine_rpm / MAX_RPM, 0.0, 1.0)
    var heat_target := IDLE_TEMPERATURE + throttle * 9.0 + rpm_load * 12.0 + engine_damage * 26.0
    var heat_rate := 3.2 if heat_target > engine_temperature else 1.4
    engine_temperature = move_toward(engine_temperature, heat_target, heat_rate * delta)
    overheat = clampf(
        (engine_temperature - OVERHEAT_TEMP) / maxf(1.0, OVERHEAT_CRITICAL - OVERHEAT_TEMP),
        0.0,
        1.0
    )
    if overheat > 0.0:
        engine_damage = clampf(engine_damage + overheat * 0.0025 * delta, 0.0, 1.0)

func _update_load_transfer() -> void:
    var normalized_acceleration := clampf(longitudinal_acceleration / 6.0, -1.0, 1.0)
    load_transfer = normalized_acceleration * LOAD_TRANSFER_MAX
    front_grip_bias = clampf(1.0 - load_transfer, MIN_AXLE_GRIP_BIAS, MAX_AXLE_GRIP_BIAS)
    rear_grip_bias = clampf(1.0 + load_transfer, MIN_AXLE_GRIP_BIAS, MAX_AXLE_GRIP_BIAS)

func _update_engine_rpm(delta: float, forward_speed: float, engine_load: float) -> void:
    if fuel <= 0.0:
        # No fuel: the engine cannot hold idle, so RPM falls to a stop.
        engine_rpm = maxf(0.0, engine_rpm - 900.0 * delta)
        return
    var gear_speed_factor := 1.0
    if gear > 0 and gear <= GEAR_RATIOS.size():
        var gear_progress := float(gear - 1) / float(maxi(1, GEAR_RATIOS.size() - 1))
        gear_speed_factor = lerpf(1.0, 0.48, gear_progress)
    elif gear < 0:
        gear_speed_factor = 0.72
    var target_rpm := IDLE_RPM + absf(forward_speed) * 115.0 * gear_speed_factor + engine_load * 900.0
    if gear == 0 and engine_load < 0.05:
        target_rpm = IDLE_RPM
    target_rpm = clampf(target_rpm, IDLE_RPM, MAX_RPM) * (1.0 - engine_damage * 0.45)
    engine_rpm = lerpf(engine_rpm, target_rpm, clampf(delta * 4.0, 0.0, 1.0))

func _update_gear(delta: float, forward_speed: float, throttle: float) -> void:
    transmission_shift_timer = maxf(0.0, transmission_shift_timer - delta)
    if forward_speed < -0.4:
        gear = -1
        return
    if gearbox_mode != "AUTO":
        return
    if absf(forward_speed) < 0.5:
        if throttle > 0.05 and gear == 0:
            _set_gear(1)
        return
    if transmission_shift_timer > 0.0:
        return
    if engine_rpm >= SHIFT_UP_RPM and gear < GEAR_RATIOS.size():
        _set_gear(gear + 1)
    elif engine_rpm <= SHIFT_DOWN_RPM and gear > 1:
        _set_gear(gear - 1)

func _set_gear(new_gear: int) -> void:
    gear = clampi(new_gear, -1, GEAR_RATIOS.size())
    transmission_shift_timer = SHIFT_DURATION
    shift_count += 1

func shift_up() -> void:
    if gearbox_mode == "MANUAL" and gear < GEAR_RATIOS.size():
        _set_gear(gear + 1)

func shift_down() -> void:
    if gearbox_mode == "MANUAL" and gear > 1:
        _set_gear(gear - 1)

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
    engine_temperature = IDLE_TEMPERATURE + 4.0
    overheat = 0.0
    engine_stalled = false
    repair_count += 1
    for wheel_state in wheel_states:
        wheel_state.repair()

func toggle_cruise(current_speed_kmh: float) -> void:
    cruise_control = not cruise_control
    if cruise_control:
        cruise_target_kmh = maxf(current_speed_kmh, 20.0)

func refuel_vehicle() -> void:
    fuel = MAX_FUEL

func service(delta: float) -> void:
    fuel = minf(MAX_FUEL, fuel + 25.0 * delta)
    damage = maxf(0.0, damage - 0.25 * delta)
    engine_damage = maxf(0.0, engine_damage - 0.15 * delta)

func apply_discovery_reward(reward: Dictionary) -> void:
    fuel = clampf(fuel + float(reward.get("fuel", 0.0)), 0.0, MAX_FUEL)
    var damage_repair := clampf(float(reward.get("damage", 0.0)), 0.0, 1.0)
    damage = clampf(damage - damage_repair, 0.0, 1.0)
    engine_damage = clampf(engine_damage - damage_repair, 0.0, 1.0)

func reset() -> void:
    gear = 0
    drive_mode = "4WD"
    engine_rpm = IDLE_RPM
    fuel = MAX_FUEL
    damage = 0.0
    engine_damage = 0.0
    trip_distance = 0.0
    traction_control = true
    cruise_control = false
    cruise_target_kmh = 0.0
    diff_lock = false
    gearbox_mode = "AUTO"
    last_collision_force = 0.0
    transmission_shift_timer = 0.0
    drivetrain_efficiency = 0.88
    abs_enabled = true
    engine_temperature = IDLE_TEMPERATURE + 4.0
    overheat = 0.0
    engine_stalled = false
    longitudinal_acceleration = 0.0
    traction_factor = 0.0
    front_grip_bias = 1.0
    rear_grip_bias = 1.0
    load_transfer = 0.0
    cornering_grip_demand = 0.0
    max_wheel_slip = 0.0
    shift_count = 0
    reset_count += 1
    _steering_angle = 0.0
    _last_forward_speed = 0.0
    _has_speed_sample = false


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
        "abs_active": abs_enabled,
        "diff_lock": diff_lock,
        "gearbox_mode": gearbox_mode,
        "last_collision_force": last_collision_force,
        "repair_count": repair_count,
        "transmission_shift_timer": transmission_shift_timer,
        "drivetrain_efficiency": drivetrain_efficiency,
        "abs_enabled": abs_enabled,
        "engine_temperature": engine_temperature,
        "overheat": overheat,
        "engine_stalled": engine_stalled,
        "temperature_warning": engine_temperature >= OVERHEAT_TEMP - 5.0,
        "thermal_power_factor": lerpf(1.0, OVERHEAT_POWER_FACTOR, overheat),
        "collision_count": collision_count,
        "traction_factor": traction_factor,
        "front_grip_bias": front_grip_bias,
        "rear_grip_bias": rear_grip_bias,
        "load_transfer": load_transfer,
        "longitudinal_acceleration": longitudinal_acceleration,
        "cornering_grip_demand": cornering_grip_demand,
        "max_wheel_slip": max_wheel_slip,
        "shift_count": shift_count,
        "reset_count": reset_count,
        "cruise_control": cruise_control,
        "cruise_speed_kmh": cruise_target_kmh,
    }
