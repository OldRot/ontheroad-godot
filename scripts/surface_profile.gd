class_name SurfaceProfile
extends RefCounted

const DEFAULT_SURFACE := "grass"

const PROFILES := {
    "road": {
        "grip": 1.10,
        "rolling_resistance": 0.012,
        "mud_rate": 0.0,
        "physics_friction": 1.0,
    },
    "grass": {
        "grip": 0.82,
        "rolling_resistance": 0.055,
        "mud_rate": 0.012,
        "physics_friction": 0.9,
    },
    "mud": {
        "grip": 0.48,
        "rolling_resistance": 0.105,
        "mud_rate": 0.18,
        "physics_friction": 0.22,
    },
    "rock": {
        "grip": 0.92,
        "rolling_resistance": 0.035,
        "mud_rate": 0.025,
        "physics_friction": 0.82,
    },
}

static func normalize(surface_name: String) -> String:
    return surface_name if PROFILES.has(surface_name) else DEFAULT_SURFACE

static func get_profile(surface_name: String) -> Dictionary:
    return PROFILES[normalize(surface_name)]

static func get_grip(surface_name: String) -> float:
    return float(get_profile(surface_name).get("grip", 0.8))

static func get_rolling_resistance(surface_name: String) -> float:
    return float(get_profile(surface_name).get("rolling_resistance", 0.05))

static func get_mud_rate(surface_name: String) -> float:
    return float(get_profile(surface_name).get("mud_rate", 0.0))

static func get_physics_friction(surface_name: String) -> float:
    return float(get_profile(surface_name).get("physics_friction", 0.8))
