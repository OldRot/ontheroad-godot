extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
    _test_airborne_wheel_does_not_limit_traction()
    _test_contacting_mud_wheel_limits_traction()
    _test_no_contact_wheel_produces_no_traction()
    _test_non_traction_wheel_does_not_limit_traction()
    _test_reset_preserves_lifetime_telemetry()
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

func _assert_true(condition: bool, label: String) -> void:
    if condition:
        passed += 1
        print("PASS: %s" % label)
    else:
        failed += 1
        push_error("FAIL: %s" % label)
