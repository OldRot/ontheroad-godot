# OT Driving Prototype — Brief

QUESTION: Does a heavy, slightly sliding SUV with believable suspension, traction loss and terrain differences make exploration-oriented off-road driving satisfying?

CORE VERB: Drive a heavy SUV across a mixed test course and read how acceleration, weight, grip, suspension and obstacles affect it.

THROWAWAY: yes. This is a one-file-per-system greybox to validate vehicle feel before building the real game.

TIMEBOX: 60–90 minutes for the initial playable build and self-verification; further tuning follows player testing.

KEEP IF:
- The vehicle feels heavy without feeling unresponsive.
- Weight transfer and suspension movement are readable from the chase camera.
- Mud and rocks visibly change grip or stability.
- A fresh player can explore the course, recover from mistakes and voluntarily repeat the run.

KILL IF:
- Realistic behavior requires a full simulation stack or expert controls to be enjoyable.
- The vehicle feels unstable in a way that is not caused by readable terrain and speed.
- Visual polish is needed to make the driving itself worth testing.

KILL / FIX NOTES:
- The prototype intentionally has no procedural world, progression, economy, traffic, wildlife, cabins, multiplayer, damage model or final art.
- The first terrain is a controlled mixed course so vehicle parameters can be isolated.
- Surfaces use physical friction differences; rock collision size, slope and suspension behavior are the main tuning variables.
- Success is judged in the real player test; this brief is not a shipping-game roadmap.

EVIDENCE (2026-12-13):
- The main menu (`scenes/main_menu.tscn`) is the default scene, with a live 3D showcase background; the vehicle laboratory (`scenes/vehicle_lab.tscn`) launches from it and contains the controlled TestArena, SUV, chase camera and a dedicated telemetry HUD showing speed, gear, RPM, surface, per-wheel contact/grip/slip, load transfer, cornering cost and run timer.
- Headless verification on Godot 4.7.2: `tests/test_vehicle_dynamics.gd` 54/54, `tests/test_open_world.gd` 29/29, `tests/test_runner.gd` 262/262 assertions pass with exit code 0 (345 total).
- A daylight laboratory capture (`tests/vehicle_lab.png`) was visually inspected: SUV, single terrain system and HUD telemetry are visible with no overlapping-terrain artifact.
- Tester controls: WASD/arrows to drive, Space handbrake, R reset, X drive mode, L diff lock, T traction control, B ABS, G/H/F/Q/Z gearbox and service keys (see `assets/mechanics-development.md`).

RESULT: pending player playtest — the keep/kill/retune verdict must come from an uncoached driver session in the vehicle laboratory, not from automated tests. Run it with the short checklist in `plan/playtest-10.md` and write the verdict here.
