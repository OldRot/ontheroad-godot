class_name ScreenGrade
extends CanvasLayer

# Full-screen colour grade for the 3D scenes. The layer sits below the HUD
# (layer -1), so the grade shapes the world and the interface stays crisp.
# It also feeds the sun's screen position to the shader for the light shafts.

const GRADE_SHADER := preload("res://shaders/post_grade.gdshader")

var _material: ShaderMaterial

func _ready() -> void:
	name = "ScreenGrade"
	layer = -1
	var rect := ColorRect.new()
	rect.name = "GradeRect"
	rect.color = Color(1.0, 1.0, 1.0, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = GRADE_SHADER
	rect.material = _material
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	if _material == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_material.set_shader_parameter("sun_visibility", 0.0)
		return
	var sun := get_tree().get_first_node_in_group("sun_light") as DirectionalLight3D
	if sun == null or sun.light_energy < 0.05:
		_material.set_shader_parameter("sun_visibility", 0.0)
		return
	var sun_point := camera.global_position - sun.global_transform.basis.z * 400.0
	if camera.is_position_behind(sun_point):
		_material.set_shader_parameter("sun_visibility", 0.0)
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var screen := camera.unproject_position(sun_point) / viewport_size
	# Rays also pour in when the sun is just outside the frame, which is the
	# common case for a chase camera. They only fade when the sun is far away
	# or behind the camera.
	var offset := (screen - Vector2(0.5, 0.5)).length()
	var visibility := clampf(1.0 - pow(offset / 1.5, 2.0), 0.0, 1.0)
	_material.set_shader_parameter("sun_screen", screen)
	_material.set_shader_parameter("sun_visibility", visibility)
