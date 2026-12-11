extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
    _test_airborne_wheel_does_not_limit_traction()
    _test_contacting_mud_wheel_limits_traction()
    _test_no_contact_wheel_produces_no_traction()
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

func _assert_true(condition: bool, label: String) -> void:
    if condition:
        passed += 1
        print("PASS: %s" % label)
    else:
        failed += 1
        push_error("FAIL: %s" % label)
