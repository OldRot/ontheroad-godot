class_name OpenWorldMap
extends RefCounted

const WORLD_BOUNDS := Rect2(Vector2(-2000.0, -2000.0), Vector2(4000.0, 4000.0))

const LANDMARKS := [
	{"id": "sunken_tower", "name": "Batık Kule", "position": Vector3(-92.0, 0.0, -74.0), "discovery_radius": 18.0, "kind": "ruin", "reward": {"fuel": 18.0, "damage": 0.25}},
	{"id": "dizustu_kampi", "name": "Dizüstü Kampı", "position": Vector3(88.0, 0.0, -82.0), "discovery_radius": 16.0, "kind": "camp", "reward": {"fuel": 12.0, "damage": 0.30}},
	{"id": "mavi_ova", "name": "Mavi Ova", "position": Vector3(118.0, 0.0, 58.0), "discovery_radius": 22.0, "kind": "nature", "reward": {"fuel": 10.0, "damage": 0.10}},
	{"id": "kizil_kanyon", "name": "Kızıl Kanyon", "position": Vector3(-128.0, 0.0, 72.0), "discovery_radius": 20.0, "kind": "geology", "reward": {"fuel": 10.0, "damage": 0.15}},
	{"id": "eski_anten", "name": "Eski Anten", "position": Vector3(34.0, 0.0, 142.0), "discovery_radius": 14.0, "kind": "technology", "reward": {"fuel": 16.0, "damage": 0.20}},
	{"id": "orman_koyu", "name": "Orman Köyü", "position": Vector3(-58.0, 0.0, 152.0), "discovery_radius": 18.0, "kind": "village", "reward": {"fuel": 14.0, "damage": 0.20}},
	{"id": "kuru_nehir", "name": "Kuru Nehir Yatağı", "position": Vector3(162.0, 0.0, -12.0), "discovery_radius": 18.0, "kind": "nature", "reward": {"fuel": 10.0, "damage": 0.12}},
	{"id": "istasyon", "name": "Harita İstasyonu", "position": Vector3(-168.0, 0.0, -14.0), "discovery_radius": 15.0, "kind": "technology", "reward": {"fuel": 15.0, "damage": 0.25}},
]

func get_world_bounds() -> Rect2:
	return WORLD_BOUNDS

func get_landmarks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for landmark in LANDMARKS:
		result.append(landmark.duplicate(true))
	return result

func get_landmark(landmark_id: String) -> Dictionary:
	for landmark in LANDMARKS:
		if str(landmark.get("id", "")) == landmark_id:
			return landmark.duplicate(true)
	return {}
