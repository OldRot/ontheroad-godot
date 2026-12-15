---
goal: Build an isolated vehicle physics laboratory with measurable traction, transmission, and telemetry behavior
version: 1.0
date_created: 2026-12-12
last_updated: 2026-12-14
owner: OpenCode
status: 'Complete'
tags: [godot, vehicle, physics, prototype, telemetry]
---

# Introduction

![Status: Complete](https://img.shields.io/badge/status-Complete-brightgreen)

This package converts the current combined open-world scene into two isolated play spaces while improving the bounded vehicle model needed to evaluate driving feel. The main menu is the default scene (see TASK-013); the vehicle laboratory and the open-world demonstration both launch from it. The laboratory exposes deterministic physics telemetry and avoids introducing a full custom tire simulation.

## 1. Requirements & Constraints

- **REQ-001**: The vehicle laboratory and open-world demonstration must not load overlapping terrain systems in the same scene.
- **REQ-002**: The vehicle laboratory must contain the controlled `TestArena`, SUV, chase camera, player, and a dedicated laboratory HUD. The main menu (`res://scenes/main_menu.tscn`) is the `application/run/main_scene` and is the single entry point to the laboratory and to the open-world scene (superseded by TASK-013).
- **REQ-003**: The laboratory HUD must display speed, gear, RPM, surface, drive mode, traction-control state, per-wheel contact/grip/slip, load-transfer estimate, and run timer.
- **REQ-004**: Vehicle command output must expose deterministic traction, front/rear grip-bias, slip, and longitudinal-acceleration values without replacing Godot's `VehicleBody3D` solver.
- **REQ-005**: Automatic transmission behavior must use RPM thresholds with hysteresis while preserving manual shift controls and existing public methods.
- **CON-001**: The implementation must use Godot 4.7.2 and `GodotPhysics3D` as configured by the project.
- **CON-002**: All vehicle simulation changes must occur in the fixed physics step and must not depend on rendered frame rate.
- **CON-003**: Existing uncommitted open-world, exploration, weather, and visual work must remain intact and recoverable.
- **CON-004**: The package must not add external packages, custom tire raycasts, vehicle AI, traffic, or a new progression system.
- **GUD-001**: Prefer small deterministic functions over polling or frame-by-frame event detection.
- **GUD-002**: Keep tuning constants named and centralized in `VehicleDynamics`.
- **GUD-003**: Every model behavior change must have a deterministic unit test.
- **PAT-001**: Compose the laboratory from existing focused scenes/scripts rather than duplicating vehicle, player, or camera implementations.

## 2. Implementation Steps

### Implementation Phase 1

- GOAL-001: Establish a tested baseline and isolate the laboratory from the open-world scene.

| Task | Description | Completed | Date |
|------|-------------|-----------|------|
| TASK-001 | Record Godot 4.7.2 baseline results for script compilation, `tests/test_runner.gd`, `tests/test_vehicle_dynamics.gd`, and `tests/test_open_world.gd`. | ✅ | 2026-12-12 |
| TASK-002 | Add `scripts/input_actions.gd` with one idempotent `configure()` implementation for all keyboard actions, then replace duplicated runtime action creation in `scripts/main.gd` with the shared helper. | ✅ | 2026-12-12 |
| TASK-003 | Add `scenes/vehicle_lab.tscn`, `scripts/vehicle_lab.gd`, and `scripts/vehicle_lab_hud.gd`; compose only `TestArena`, `SUV`, `ChaseCamera`, `Player`, and `VehicleLabHUD`. | ✅ | 2026-12-12 |
| TASK-004 | Remove `TestArena` from `main.tscn`, set `project.godot` main scene to `res://scenes/vehicle_lab.tscn`, and preserve the open-world nodes in `main.tscn` as the separate demonstration scene. | ✅ | 2026-12-12 |
| TASK-005 | Extend `tests/test_runner.gd` to assert that the laboratory has no `OpenWorldTerrain` or `WeatherSystem`, has the laboratory HUD, and that `main.tscn` has exactly one terrain system. | ✅ | 2026-12-12 |

### Implementation Phase 2

- GOAL-002: Add bounded slip sensitivity, load-transfer effects, and RPM-based automatic transmission to the scene-independent vehicle model.

| Task | Description | Completed | Date |
|------|-------------|-----------|------|
| TASK-006 | Extend `VehicleDynamics` with filtered longitudinal acceleration, a cornering grip-demand term, per-axle load-transfer bias, and named command dictionary telemetry while preserving existing keys and method signatures. | ✅ | 2026-12-12 |
| TASK-007 | Replace speed-threshold-only automatic shifting in `VehicleDynamics._update_gear()` with RPM-based up/down thresholds plus a shift timer; retain manual `shift_up()` and `shift_down()` behavior. | ✅ | 2026-12-12 |
| TASK-008 | Integrate the returned front/rear grip-bias values into `OffroadSUV._apply_surface_friction()` without changing collision layers, public snapshot methods, or manual mode controls. | ✅ | 2026-12-12 |
| TASK-009 | Add deterministic unit tests to `tests/test_vehicle_dynamics.gd` for cornering grip reduction, acceleration/braking load-transfer direction, RPM upshift, RPM downshift hysteresis, and command telemetry. | ✅ | 2026-12-12 |

### Implementation Phase 3

- GOAL-003: Prove the laboratory and existing features remain functional.

| Task | Description | Completed | Date |
|------|-------------|-----------|------|
| TASK-010 | Run the Godot project checker, compile checker, all three headless test runners, and a 300-frame laboratory smoke run; fail the package on any script error, failed assertion, missing resource, or non-zero runner exit code. | ✅ | 2026-12-13 |
| TASK-011 | Capture a laboratory screenshot in daylight and inspect that the SUV, terrain, current camera, HUD, and telemetry are visible without overlapping terrain artifacts. | ✅ | 2026-12-13 |
| TASK-012 | Update `BRIEF.md` with the laboratory evidence and leave the keep/kill/retune result pending an uncoached player playtest. | ✅ | 2026-12-14 |

### Implementation Phase 4

- GOAL-004: Keep the documented entry points and verification numbers in step with the shipped scenes.

| Task | Description | Completed | Date |
|------|-------------|-----------|------|
| TASK-013 | Add `scenes/main_menu.tscn` as the default `application/run/main_scene`, keep the laboratory and `main.tscn` reachable from the menu, and record this supersession of REQ-002. | ✅ | 2026-12-14 |
| TASK-014 | Make the reset/keyboard integration assertions wait for the SUV suspension to settle instead of a fixed 0.8 s, so a slow machine cannot fail them. | ✅ | 2026-12-14 |

## 3. Alternatives

- **ALT-001**: Keep one combined scene and toggle terrain nodes at runtime. Rejected because hidden collisions and duplicated terrain construction remain error-prone.
- **ALT-002**: Implement a custom raycast tire model. Rejected for this iteration because it exceeds the prototype scope and risks replacing readable Godot vehicle behavior with an unstable simulation.
- **ALT-003**: Add more open-world content before the vehicle laboratory is validated. Rejected because it expands scope without answering the original driving-feel question.
- **ALT-004**: Place all vehicle tuning values in the SUV scene. Rejected because scene-independent unit tests cannot validate the model deterministically.

## 4. Dependencies

- **DEP-001**: Godot 4.7.2 console executable at `C:\Users\balta\Downloads\Compressed\Godot_v4.7.2-stable_win64_console.exe`.
- **DEP-002**: Existing `VehicleBody3D` implementation in `scripts/suv.gd` and surface/wheel models in `scripts/wheel_state.gd` and `scripts/surface_profile.gd`.
- **DEP-003**: Existing scenes `main.tscn`, `scenes/rock.tscn`, and the runtime-built `TestArena` surface layout.

## 5. Files

- **FILE-001**: `scripts/vehicle_dynamics.gd` — scene-independent traction, transmission, and command telemetry model.
- **FILE-002**: `scripts/suv.gd` — applies model command output to Godot wheel friction and exposes laboratory telemetry.
- **FILE-003**: `scripts/input_actions.gd` — shared idempotent keyboard action registration.
- **FILE-004**: `scripts/main.gd` — open-world scene entry behavior using shared input registration.
- **FILE-005**: `scripts/vehicle_lab.gd` — laboratory entry and run timing behavior.
- **FILE-006**: `scripts/vehicle_lab_hud.gd` — dedicated vehicle development telemetry display.
- **FILE-007**: `scenes/vehicle_lab.tscn` — isolated controlled vehicle laboratory scene.
- **FILE-008**: `main.tscn` — open-world demonstration without the controlled test arena.
- **FILE-009**: `project.godot` — default laboratory scene and shared input configuration.
- **FILE-010**: `tests/test_vehicle_dynamics.gd` — deterministic model tests.
- **FILE-011**: `tests/test_runner.gd` — laboratory/open-world scene composition and integration assertions.
- **FILE-012**: `tests/capture_vehicle_lab.gd` — laboratory screenshot capture runner.
- **FILE-013**: `BRIEF.md` — playtest verdict and laboratory evidence.

## 6. Testing

- **TEST-001**: Run `tests/test_vehicle_dynamics.gd`; all existing and new deterministic model assertions must pass.
- **TEST-002**: Run `tests/test_open_world.gd`; all 29 baseline open-world assertions must remain green.
- **TEST-003**: Run `tests/test_runner.gd`; all integration assertions must pass. Verified 2026-12-14: 262 passed, 0 failed.
- **TEST-004**: Run the Godot script compile checker; every `.gd` file must compile without a broken script.
- **TEST-005**: Run `check_godot_project.py`; no resource-path error is allowed.
- **TEST-006**: Smoke-run the laboratory for 300 frames and scan the log for `SCRIPT ERROR` and `ERROR:` lines.
- **TEST-007**: Capture and visually inspect the laboratory screenshot for current camera, visible SUV, visible terrain, readable HUD, and no overlapping-terrain artifact.

## 7. Risks & Assumptions

- **RISK-001**: RPM-based shifting can oscillate near thresholds; hysteresis and the existing shift timer must prevent repeated shifts.
- **RISK-002**: Applying front/rear grip bias to Godot wheel friction can amplify instability if unclamped; bias must remain within explicit minimum and maximum limits.
- **RISK-003**: A laboratory HUD processing every frame can create avoidable allocations; update labels at a bounded telemetry interval.
- **RISK-004**: Existing tests assume `main.tscn` contains weather and open-world nodes; composition assertions must be updated without weakening those behaviors.
- **ASSUMPTION-001**: The existing backup at `ot-prototype_20261212-022535` is sufficient rollback protection for all changes in this package.
- **ASSUMPTION-002**: The laboratory uses deterministic sunny conditions and does not include `WeatherSystem`, so surface friction does not vary during baseline vehicle tuning.
- **ASSUMPTION-003**: Godot's built-in `VehicleBody3D` friction solver remains authoritative; the package only shapes commands and wheel friction inputs.

## 8. Related Specifications / Further Reading

- `BRIEF.md`
- `assets/mechanics-development.md`
- `assets/art-direction-brief.md`
- Godot 4.7 `VehicleBody3D` and `VehicleWheel3D` API reference
