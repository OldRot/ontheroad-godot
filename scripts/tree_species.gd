class_name TreeSpecies
extends RefCounted

# Nine tree silhouettes built from primitives at load time. Every species is one
# ArrayMesh with baked vertex colours (brown bark, tinted foliage), so a whole
# forest draws with one material and one MultiMesh per species.

static func build_species() -> Array[Mesh]:
	return [
		_pine(),     # 0 cam
		_spruce(),   # 1 ladin
		_fir(),      # 2 koknar
		_birch(),    # 3 hus
		_oak(),      # 4 mese
		_willow(),   # 5 sogut
		_cypress(),  # 6 servi
		_palm(),     # 7 palmiye
		_dead(),     # 8 kuru agac
	]

static func _new_surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface

static func _tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.000001:
		return
	normal = normal.normalized()
	surface.set_normal(normal)
	surface.set_color(color)
	surface.add_vertex(a)
	surface.set_normal(normal)
	surface.set_color(color)
	surface.add_vertex(b)
	surface.set_normal(normal)
	surface.set_color(color)
	surface.add_vertex(c)

# Vertical tapered tube. offset_top bends the trunk.
static func _trunk_geometry(surface: SurfaceTool, bottom_radius: float, top_radius: float,
		height: float, offset_top: Vector3, bottom_color: Color, top_color: Color, segments := 7) -> void:
	for index in range(segments):
		var angle_a := TAU * float(index) / float(segments)
		var angle_b := TAU * float(index + 1) / float(segments)
		var dir_a := Vector3(cos(angle_a), 0.0, sin(angle_a))
		var dir_b := Vector3(cos(angle_b), 0.0, sin(angle_b))
		var low_a := dir_a * bottom_radius
		var low_b := dir_b * bottom_radius
		var high_a := dir_a * top_radius + offset_top + Vector3(0.0, height, 0.0)
		var high_b := dir_b * top_radius + offset_top + Vector3(0.0, height, 0.0)
		_tri(surface, low_a, high_a, high_b, bottom_color.lerp(top_color, 0.5))
		_tri(surface, low_a, high_b, low_b, bottom_color.lerp(top_color, 0.5))

# Cone with the point at the top. base_y is the bottom ring height.
static func _cone_geometry(surface: SurfaceTool, base_y: float, radius: float, height: float,
		color_base: Color, color_tip: Color, segments := 9) -> void:
	var apex := Vector3(0.0, base_y + height, 0.0)
	for index in range(segments):
		var angle_a := TAU * float(index) / float(segments)
		var angle_b := TAU * float(index + 1) / float(segments)
		var base_a := Vector3(cos(angle_a) * radius, base_y, sin(angle_a) * radius)
		var base_b := Vector3(cos(angle_b) * radius, base_y, sin(angle_b) * radius)
		var normal := (base_b - base_a).cross(apex - base_a).normalized()
		surface.set_normal(normal)
		surface.set_color(color_base)
		surface.add_vertex(base_a)
		surface.set_normal(normal)
		surface.set_color(color_base)
		surface.add_vertex(base_b)
		surface.set_normal(normal)
		surface.set_color(color_tip)
		surface.add_vertex(apex)

# Squashed low-poly sphere used for rounded crowns.
static func _blob_geometry(surface: SurfaceTool, center: Vector3, radius: float,
		color: Color, height_scale := 1.0, rings := 5, segments := 9) -> void:
	for ring in range(rings):
		var t0 := PI * float(ring) / float(rings)
		var t1 := PI * float(ring + 1) / float(rings)
		for segment in range(segments):
			var a0 := TAU * float(segment) / float(segments)
			var a1 := TAU * float(segment + 1) / float(segments)
			var p00 := center + Vector3(sin(t0) * cos(a0), cos(t0) * height_scale, sin(t0) * sin(a0)) * radius
			var p01 := center + Vector3(sin(t0) * cos(a1), cos(t0) * height_scale, sin(t0) * sin(a1)) * radius
			var p10 := center + Vector3(sin(t1) * cos(a0), cos(t1) * height_scale, sin(t1) * sin(a0)) * radius
			var p11 := center + Vector3(sin(t1) * cos(a1), cos(t1) * height_scale, sin(t1) * sin(a1)) * radius
			if ring > 0:
				_tri(surface, p00, p10, p11, color)
			if ring < rings - 1:
				_tri(surface, p00, p11, p01, color)

# Palm frond: a thin leaf shape pointing away from the trunk and drooping.
static func _frond_geometry(surface: SurfaceTool, yaw: float, length: float, width: float,
		base_y: float, droop: float, color: Color) -> void:
	var dir := Vector3(cos(yaw), 0.0, sin(yaw))
	var side := Vector3(-dir.z, 0.0, dir.x) * width
	var root := Vector3(0.0, base_y, 0.0)
	var tip := root + dir * length + Vector3(0.0, -droop, 0.0)
	var mid := root + dir * length * 0.45 + Vector3(0.0, droop * 0.25, 0.0)
	_tri(surface, root, mid + side * 0.5, tip, color)
	_tri(surface, root, tip, mid - side * 0.5, color)
	_tri(surface, root + side * 0.4, mid + side, tip, color.darkened(0.12))
	_tri(surface, root - side * 0.4, tip, mid - side, color.darkened(0.12))

static func _finish(surface: SurfaceTool) -> ArrayMesh:
	surface.index()
	return surface.commit()

static func _pine() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.26, 0.18, 0.11)
	_trunk_geometry(surface, 0.20, 0.10, 9.0, Vector3(0.0, 0.0, 0.0), bark, bark.lightened(0.10))
	var dark := Color(0.15, 0.33, 0.18)
	_cone_geometry(surface, 3.4, 2.30, 3.6, dark, dark.lightened(0.10), 10)
	_cone_geometry(surface, 5.6, 1.80, 3.0, dark.lightened(0.03), dark.lightened(0.14), 9)
	_cone_geometry(surface, 7.5, 1.20, 2.4, dark.lightened(0.06), dark.lightened(0.18), 8)
	return _finish(surface)

static func _spruce() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.22, 0.16, 0.11)
	_trunk_geometry(surface, 0.16, 0.07, 10.5, Vector3(0.0, 0.0, 0.0), bark, bark.lightened(0.08))
	var dark := Color(0.11, 0.26, 0.15)
	for layer in range(5):
		var base_y := 1.6 + float(layer) * 1.75
		var radius := 1.75 - float(layer) * 0.28
		_cone_geometry(surface, base_y, radius, 2.5, dark.lightened(0.03 * layer), dark.lightened(0.10 + 0.03 * layer), 9)
	return _finish(surface)

static func _fir() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.24, 0.17, 0.12)
	_trunk_geometry(surface, 0.18, 0.08, 8.0, Vector3(0.0, 0.0, 0.0), bark, bark.lightened(0.10))
	var blue_green := Color(0.17, 0.36, 0.28)
	_cone_geometry(surface, 2.2, 2.15, 3.4, blue_green, blue_green.lightened(0.14), 10)
	_cone_geometry(surface, 4.6, 1.70, 3.0, blue_green.lightened(0.02), blue_green.lightened(0.16), 9)
	_cone_geometry(surface, 6.8, 1.10, 2.2, blue_green.lightened(0.05), blue_green.lightened(0.20), 8)
	return _finish(surface)

static func _birch() -> ArrayMesh:
	var surface := _new_surface()
	var pale_bark := Color(0.78, 0.78, 0.72)
	_trunk_geometry(surface, 0.11, 0.06, 7.0, Vector3(0.06, 0.0, 0.03), pale_bark.darkened(0.15), pale_bark, 6)
	var leaf := Color(0.40, 0.58, 0.26)
	_blob_geometry(surface, Vector3(0.1, 6.6, 0.0), 1.75, leaf, 1.15, 4, 8)
	_blob_geometry(surface, Vector3(-0.7, 5.4, 0.5), 1.35, leaf.darkened(0.06), 1.05, 4, 8)
	_blob_geometry(surface, Vector3(0.8, 7.5, -0.4), 1.05, leaf.lightened(0.10), 1.05, 4, 7)
	return _finish(surface)

static func _oak() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.25, 0.19, 0.13)
	_trunk_geometry(surface, 0.38, 0.24, 3.6, Vector3(0.0, 0.0, 0.0), bark.darkened(0.10), bark, 8)
	var leaf := Color(0.28, 0.46, 0.20)
	_blob_geometry(surface, Vector3(0.0, 5.0, 0.0), 2.85, leaf, 0.92, 5, 10)
	_blob_geometry(surface, Vector3(-1.9, 4.3, 0.9), 1.85, leaf.darkened(0.10), 0.92, 4, 8)
	_blob_geometry(surface, Vector3(1.9, 4.6, -0.8), 1.75, leaf.lightened(0.06), 0.92, 4, 8)
	_blob_geometry(surface, Vector3(0.4, 6.6, 1.2), 1.55, leaf.lightened(0.10), 0.92, 4, 8)
	return _finish(surface)

static func _willow() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.24, 0.18, 0.12)
	_trunk_geometry(surface, 0.32, 0.20, 3.0, Vector3(-0.2, 0.0, 0.1), bark.darkened(0.08), bark, 8)
	var leaf := Color(0.36, 0.50, 0.22)
	_blob_geometry(surface, Vector3(0.0, 4.6, 0.0), 2.6, leaf, 0.70, 5, 10)
	for index in range(12):
		var yaw := TAU * float(index) / 12.0
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var top := Vector3(dir.x * 1.7, 4.2, dir.z * 1.7)
		var bottom := top + dir * 0.7 + Vector3(0.0, -2.9, 0.0)
		_tri(surface, top, top + dir * 0.35, bottom, leaf.lightened(0.12))
		_tri(surface, top, bottom, top - dir * 0.25, leaf.darkened(0.06))
	return _finish(surface)

static func _cypress() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.23, 0.17, 0.12)
	_trunk_geometry(surface, 0.22, 0.16, 2.0, Vector3(0.0, 0.0, 0.0), bark, bark.lightened(0.06), 7)
	var leaf := Color(0.12, 0.28, 0.16)
	_blob_geometry(surface, Vector3(0.0, 5.6, 0.0), 1.25, leaf, 3.4, 6, 9)
	return _finish(surface)

static func _palm() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.38, 0.30, 0.20)
	_trunk_geometry(surface, 0.26, 0.20, 7.0, Vector3(0.9, 0.0, 0.35), bark.darkened(0.12), bark, 8)
	var leaf := Color(0.28, 0.50, 0.22)
	var crown := Vector3(0.9, 7.0, 0.35)
	for index in range(9):
		var yaw := TAU * float(index) / 9.0
		_frond_geometry(surface, yaw, 3.4, 0.85, crown.y, 1.5, leaf.lightened(0.05 * float(index % 3)))
	return _finish(surface)

static func _dead() -> ArrayMesh:
	var surface := _new_surface()
	var bark := Color(0.33, 0.29, 0.25)
	_trunk_geometry(surface, 0.28, 0.12, 5.2, Vector3(0.15, 0.0, -0.1), bark.darkened(0.12), bark, 7)
	for index in range(5):
		var yaw := TAU * float(index) / 5.0 + 0.4
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var start := Vector3(0.0, 3.0 + float(index) * 0.45, 0.0)
		var end := start + dir * 1.9 + Vector3(0.0, 1.5, 0.0)
		_tri(surface, start + dir.cross(Vector3.UP) * 0.10, end, start - dir.cross(Vector3.UP) * 0.10, bark.lightened(0.08))
		_tri(surface, start, start + dir * 0.12, end, bark.lightened(0.04))
	return _finish(surface)
