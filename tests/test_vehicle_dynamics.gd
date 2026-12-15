extends SceneTree

const WHEEL_STATE := preload("res://scripts/wheel_state.gd")

var passed := 0
var failed := 0

func _initialize() -> void:
    _test_airborne_wheel_does_not_limit_traction()
    _test_contacting_mud_wheel_limits_traction()
    _test_no_contact_wheel_produces_no_traction()
    _test_non_traction_wheel_does_not_limit_traction()
    _test_reset_preserves_lifetime_telemetry()
    _test_discovery_reward_restores_fuel_and_reduces_damage()
    _test_service_restores_fuel_and_repairs_damage_over_time()
    _test_cruise_control_holds_target_speed()
    _test_cornering_consumes_available_traction()
    _test_acceleration_loads_rear_and_braking_loads_front()
    _test_automatic_gearbox_uses_rpm_for_sequential_shift()
    _test_automatic_gearbox_downshifts_at_low_rpm()
    _test_drive_command_exposes_tuning_telemetry()
    _test_engine_damage_does_not_compound_rpm_decay()
    _test_coasting_holds_a_standing_vehicle()
    _test_overheat_derates_engine_power()
    _test_empty_tank_stalls_the_engine()
    _test_wet_road_reduces_tyre_grip()
    print("Vehicle dynamics results: %d passed, %d failed" % [passed, failed])
    quit(1 if failed > 0 else 0)

func _test_airborne_wheel_does_not_limit_traction() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.90, "slip": 0.0},
        {"contact": true, "grip": 0.90, "slip": 0.0},
        {"contact": false, "grip": 0.20, "slip": 0.0},
        {"contact": false, "grip": 0.20, "slip": 0.0},
    ]
    var command: Dictionary = dynamics.step(0.016, 10.0, 10.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(float(command.get("traction_factor", 0.0)) > 0.75, "airborne wheels do not limit grounded traction")

func _test_contacting_mud_wheel_limits_traction() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.48, "slip": 0.0},
        {"contact": true, "grip": 0.48, "slip": 0.0},
        {"contact": false, "grip": 1.10, "slip": 0.0},
        {"contact": false, "grip": 1.10, "slip": 0.0},
    ]
    var command: Dictionary = dynamics.step(0.016, 5.0, 5.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(float(command.get("traction_factor", 1.0)) < 0.50, "contacting mud wheels limit traction")

func _test_no_contact_wheel_produces_no_traction() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    var wheels: Array[Dictionary] = [
        {"contact": false, "grip": 1.10, "slip": 0.0},
        {"contact": false, "grip": 1.10, "slip": 0.0},
        {"contact": false, "grip": 1.10, "slip": 0.0},
        {"contact": false, "grip": 1.10, "slip": 0.0},
    ]
    var command: Dictionary = dynamics.step(0.016, 0.0, 0.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(is_zero_approx(float(command.get("traction_factor", 1.0))), "airborne vehicle produces no traction")

func _test_non_traction_wheel_does_not_limit_traction() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    dynamics.drive_mode = "2WD"
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.20, "slip": 0.0, "traction": false},
        {"contact": true, "grip": 0.20, "slip": 0.0, "traction": false},
        {"contact": true, "grip": 0.90, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.90, "slip": 0.0, "traction": true},
    ]
    var command: Dictionary = dynamics.step(0.016, 8.0, 8.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(float(command.get("traction_factor", 0.0)) > 0.75, "non-traction wheels do not limit driven-wheel traction")

func _test_reset_preserves_lifetime_telemetry() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.odometer = 1234.5
    dynamics.repair_count = 3
    dynamics.collision_count = 7
    dynamics.reset()
    _assert_true(is_equal_approx(dynamics.odometer, 1234.5), "reset preserves lifetime odometer")
    _assert_true(dynamics.repair_count == 3, "reset preserves lifetime repair count")
    _assert_true(dynamics.collision_count == 7, "reset preserves lifetime collision count")

func _test_discovery_reward_restores_fuel_and_reduces_damage() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.fuel = 40.0
    dynamics.damage = 0.50
    dynamics.engine_damage = 0.20
    dynamics.apply_discovery_reward({"fuel": 15.0, "damage": 0.25})
    var snapshot := dynamics.get_snapshot(0.0, "grass")
    _assert_true(is_equal_approx(float(snapshot.get("fuel", 0.0)), 55.0), "discovery reward restores the configured fuel amount")
    _assert_true(is_equal_approx(float(snapshot.get("damage", 1.0)), 0.25), "discovery reward reduces vehicle damage")
    _assert_true(is_equal_approx(float(snapshot.get("engine_damage", 1.0)), 0.0), "discovery reward also repairs engine damage")

func _test_cornering_consumes_available_traction() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var straight_dynamics := VehicleDynamics.new()
    straight_dynamics.gear = 1
    var straight := straight_dynamics.step(0.016, 15.0, 15.0, 0.5, 0.0, 0.0, wheels)
    var cornering_dynamics := VehicleDynamics.new()
    cornering_dynamics.gear = 1
    var cornering := cornering_dynamics.step(0.016, 15.0, 15.0, 0.5, 0.0, 1.0, wheels)
    _assert_true(float(cornering.get("traction_factor", 1.0)) < float(straight.get("traction_factor", 0.0)) * 0.90, "cornering consumes available traction")

func _test_acceleration_loads_rear_and_braking_loads_front() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var acceleration_dynamics := VehicleDynamics.new()
    acceleration_dynamics.gear = 1
    var acceleration := acceleration_dynamics.step(0.05, 4.0, 4.0, 1.0, 0.0, 0.0, wheels)
    acceleration = acceleration_dynamics.step(0.05, 8.0, 8.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(float(acceleration.get("front_grip_bias", 1.0)) < 1.0, "acceleration transfers load away from the front axle")
    _assert_true(float(acceleration.get("rear_grip_bias", 1.0)) > 1.0, "acceleration transfers load onto the rear axle")

    var braking_dynamics := VehicleDynamics.new()
    braking_dynamics.gear = 1
    braking_dynamics.step(0.05, 8.0, 8.0, 0.0, 0.0, 0.0, wheels)
    braking_dynamics.step(0.05, 4.0, 4.0, 0.0, 1.0, 0.0, wheels)
    var braking := braking_dynamics.step(0.05, 0.0, 0.0, 0.0, 1.0, 0.0, wheels)
    _assert_true(float(braking.get("front_grip_bias", 1.0)) > 1.0, "braking transfers load onto the front axle")
    _assert_true(float(braking.get("rear_grip_bias", 1.0)) < 1.0, "braking transfers load away from the rear axle")

func _test_automatic_gearbox_uses_rpm_for_sequential_shift() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    dynamics.engine_rpm = 3500.0
    dynamics.step(0.05, 12.0, 12.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(dynamics.gear == 2, "automatic gearbox shifts one gear at the RPM threshold")
    _assert_true(int(dynamics.get_snapshot(43.2, "grass").get("shift_count", -1)) == 1, "automatic gearbox records the RPM-triggered shift")

func _test_automatic_gearbox_downshifts_at_low_rpm() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 3
    dynamics.engine_rpm = 1200.0
    dynamics.step(0.05, 4.0, 4.0, 0.0, 0.0, 0.0, wheels)
    _assert_true(dynamics.gear == 2, "automatic gearbox downshifts when engine RPM falls below the threshold")
    _assert_true(int(dynamics.get_snapshot(14.4, "grass").get("shift_count", -1)) == 1, "automatic gearbox records the downshift")

func _test_drive_command_exposes_tuning_telemetry() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.1, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.1, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.1, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.1, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    var command := dynamics.step(0.016, 8.0, 8.0, 0.5, 0.0, 0.25, wheels)
    for key in ["traction_factor", "front_grip_bias", "rear_grip_bias", "load_transfer", "longitudinal_acceleration", "cornering_grip_demand", "max_wheel_slip"]:
        _assert_true(command.has(key), "drive command exposes %s" % key)
    var snapshot := dynamics.get_snapshot(28.8, "grass")
    for key in ["traction_factor", "front_grip_bias", "rear_grip_bias", "load_transfer", "longitudinal_acceleration", "cornering_grip_demand", "max_wheel_slip", "shift_count", "reset_count"]:
        _assert_true(snapshot.has(key), "vehicle snapshot exposes %s" % key)

func _test_engine_damage_does_not_compound_rpm_decay() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    dynamics.engine_damage = 0.5
    for step_index in range(120):
        dynamics.step(0.05, 10.0, 10.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(dynamics.engine_rpm > 1500.0, "engine damage limits RPM without compounding decay to zero")

func _test_coasting_holds_a_standing_vehicle() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    var holding := dynamics.step(0.05, 0.2, 0.2, 0.0, 0.0, 0.0, wheels)
    _assert_true(
        float(holding.get("brake_force", 0.0)) >= VehicleDynamics.BRAKE_FORCE * 0.8,
        "hill hold brakes a vehicle that is standing still"
    )
    var launching := dynamics.step(0.05, 0.2, 0.2, 1.0, 0.0, 0.0, wheels)
    _assert_true(
        float(launching.get("brake_force", 1.0)) <= VehicleDynamics.BRAKE_FORCE * 0.3,
        "throttle releases the hill hold"
    )

func _test_overheat_derates_engine_power() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var cool := VehicleDynamics.new()
    cool.gear = 1
    var hot := VehicleDynamics.new()
    hot.gear = 1
    hot.engine_temperature = 130.0
    var cool_command := cool.step(0.05, 10.0, 10.0, 1.0, 0.0, 0.0, wheels)
    var hot_command := hot.step(0.05, 10.0, 10.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(hot.overheat > 0.5, "engine temperature above the limit registers as overheat")
    _assert_true(
        float(hot_command.get("engine_force", 0.0)) < float(cool_command.get("engine_force", 0.0)) * 0.75,
        "an overheated engine delivers less drive force"
    )
    _assert_true(
        bool(hot.get_snapshot(0.0, "grass").get("temperature_warning", false)),
        "vehicle snapshot reports the temperature warning"
    )

func _test_empty_tank_stalls_the_engine() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    dynamics.fuel = 0.0
    var command := dynamics.step(0.05, 10.0, 10.0, 1.0, 0.0, 0.0, wheels)
    _assert_true(dynamics.engine_stalled, "empty tank stalls the engine")
    _assert_true(is_zero_approx(float(command.get("engine_force", 1.0))), "a stalled engine produces no drive force")
    _assert_true(dynamics.engine_rpm < VehicleDynamics.IDLE_RPM, "a stalled engine falls below idle RPM")
    dynamics.refuel_vehicle()
    dynamics.step(0.05, 0.0, 0.0, 0.0, 0.0, 0.0, wheels)
    _assert_true(not dynamics.engine_stalled, "refuelling lets the engine run again")

func _test_wet_road_reduces_tyre_grip() -> void:
    var dry := WHEEL_STATE.new()
    dry.surface = "road"
    dry.refresh_grip()
    var wet := WHEEL_STATE.new()
    wet.surface = "road"
    wet.wetness = 1.0
    wet.refresh_grip()
    var snowy := WHEEL_STATE.new()
    snowy.surface = "road"
    snowy.snow = 1.0
    snowy.refresh_grip()
    _assert_true(wet.grip < dry.grip * 0.80, "wet tarmac reduces tyre grip")
    _assert_true(snowy.grip < wet.grip, "snow reduces tyre grip more than rain")

func _test_service_restores_fuel_and_repairs_damage_over_time() -> void:
    var dynamics := VehicleDynamics.new()
    dynamics.fuel = 10.0
    dynamics.damage = 0.5
    dynamics.engine_damage = 0.4
    dynamics.service(1.0)
    _assert_true(dynamics.fuel > 30.0, "service refuels gradually")
    _assert_true(dynamics.damage < 0.5 and dynamics.engine_damage < 0.4, "service repairs damage gradually")
    dynamics.service(10.0)
    _assert_true(is_equal_approx(dynamics.fuel, 100.0) and is_zero_approx(dynamics.damage) and is_zero_approx(dynamics.engine_damage), "service eventually restores fuel and clears damage")

func _test_cruise_control_holds_target_speed() -> void:
    var wheels: Array[Dictionary] = [
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
        {"contact": true, "grip": 0.95, "slip": 0.0, "traction": true},
    ]
    var dynamics := VehicleDynamics.new()
    dynamics.gear = 1
    dynamics.toggle_cruise(50.0)
    _assert_true(dynamics.cruise_control and is_equal_approx(dynamics.cruise_target_kmh, 50.0), "cruise toggle arms at the current speed")
    var below := dynamics.step(0.05, 10.0, 10.0, 0.0, 0.0, 0.0, wheels)
    _assert_true(float(below.get("engine_force", 0.0)) > 0.0, "cruise applies throttle below the target speed")
    var above := dynamics.step(0.05, 20.0, 20.0, 0.0, 0.0, 0.0, wheels)
    _assert_true(is_zero_approx(float(above.get("engine_force", 0.0))), "cruise lifts throttle above the target speed")
    dynamics.toggle_cruise(0.0)
    _assert_true(not dynamics.cruise_control, "cruise toggle disengages")

func _assert_true(condition: bool, label: String) -> void:
    if condition:
        passed += 1
        print("PASS: %s" % label)
    else:
        failed += 1
        push_error("FAIL: %s" % label)
