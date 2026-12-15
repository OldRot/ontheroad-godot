class_name UiTheme
extends RefCounted

const COLOR_BG := Color(0.045, 0.075, 0.095, 0.80)
const COLOR_BORDER := Color(0.32, 0.68, 0.80, 0.55)
const COLOR_TEXT := Color(0.93, 0.96, 0.98)
const COLOR_MUTED := Color(0.60, 0.69, 0.73)
const COLOR_ACCENT := Color(0.42, 0.88, 1.0)
const COLOR_WARN := Color(1.0, 0.78, 0.30)
const COLOR_GOOD := Color(0.45, 1.0, 0.62)
const COLOR_DANGER := Color(1.0, 0.46, 0.38)

static func panel_style(border_color: Color = COLOR_BORDER) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BG
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0.0, 2.0)
	return style

static func apply_panel(panel: PanelContainer, border_color: Color = COLOR_BORDER) -> void:
	panel.add_theme_stylebox_override("panel", panel_style(border_color))

static func panel_column(parent: Node, position: Vector2, width: float, border_color: Color = COLOR_BORDER) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = position
	panel.custom_minimum_size = Vector2(width, 0.0)
	apply_panel(panel, border_color)
	parent.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	margin.add_child(column)
	return column

static func make_label(parent: Node, text: String, font_size: int, color: Color = COLOR_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

static func vignette(parent: Node) -> TextureRect:
	# Kept light on purpose: the screen grade already adds a gentle vignette, so a
	# heavy overlay here would darken the corners twice.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.14),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(rect)
	return rect

static func separator(parent: Node, color: Color = COLOR_BORDER) -> HSeparator:
	var separator := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color(color, 0.45)
	line.thickness = 1
	separator.add_theme_stylebox_override("separator", line)
	parent.add_child(separator)
	return separator
