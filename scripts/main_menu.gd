extends Node3D

const LAB_SCENE := "res://scenes/vehicle_lab.tscn"
const WORLD_SCENE := "res://main.tscn"

const MENU_DESCRIPTIONS := {
	"lab": "Fizik testi • telemetri • kontrollü parkur",
	"world": "Serbest keşif • dinamik hava • 4 km dünya",
	"help": "Kontroller ve oynanış bilgisi",
	"settings": "Ses ve kamera ayarları",
	"quit": "Oyundan çık",
}

var _dim: ColorRect
var _help_panel: PanelContainer
var _settings_panel: PanelContainer
var _volume_slider: HSlider
var _camera_slider: HSlider
var _volume_value: Label
var _camera_value: Label
var _first_button: Button
var _selection_bar: ColorRect
var _description_label: Label
var _focused_button: Button
var _time := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameSettings.load_settings()
	_build_ui()
	if _first_button != null:
		_first_button.grab_focus()

func _process(delta: float) -> void:
	_time += delta
	if _selection_bar == null:
		return
	if _focused_button != null and is_instance_valid(_focused_button) and _focused_button.visible:
		var rect := _focused_button.get_global_rect()
		_selection_bar.visible = true
		var target_y := rect.position.y
		_selection_bar.position.x = rect.position.x - 14.0
		_selection_bar.position.y = lerpf(_selection_bar.position.y, target_y, clampf(delta * 18.0, 0.0, 1.0))
	else:
		_selection_bar.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_hide_overlays()

func _build_ui() -> void:
	var layer := get_node_or_null("MenuUI") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "MenuUI"
		add_child(layer)

	var background := MenuBackground.new()
	layer.add_child(background)

	_dim = ColorRect.new()
	_dim.name = "MenuDim"
	_dim.color = Color(0.0, 0.0, 0.0, 0.42)
	_dim.size = Vector2(1280.0, 720.0)
	_dim.visible = false
	layer.add_child(_dim)

	# Logo bloğu (sol üst)
	var title_column := VBoxContainer.new()
	title_column.position = Vector2(56.0, 56.0)
	title_column.add_theme_constant_override("separation", 4)
	layer.add_child(title_column)
	var title := UiTheme.make_label(title_column, "OT", 88, UiTheme.COLOR_TEXT)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.35))
	var subtitle := UiTheme.make_label(title_column, "O F F - R O A D   P R O T O T İ P E", 15, UiTheme.COLOR_ACCENT)
	subtitle.add_theme_constant_override("outline_size", 6)
	subtitle.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.45))
	var accent_line := HSeparator.new()
	var line_style := StyleBoxLine.new()
	line_style.color = Color(1.0, 0.55, 0.15)
	line_style.thickness = 4
	accent_line.add_theme_stylebox_override("separator", line_style)
	accent_line.custom_minimum_size = Vector2(150.0, 0.0)
	accent_line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_column.add_child(accent_line)

	# Ana menü listesi (sol orta, metin satırları + seçim barı)
	var menu := VBoxContainer.new()
	menu.position = Vector2(64.0, 322.0)
	menu.add_theme_constant_override("separation", 4)
	layer.add_child(menu)
	_first_button = _make_menu_item(menu, "LABORATUVAR", "lab")
	_make_menu_item(menu, "AÇIK DÜNYA", "world")
	_make_menu_item(menu, "NASIL OYNANIR", "help")
	_make_menu_item(menu, "AYARLAR", "settings")
	_make_menu_item(menu, "ÇIKIŞ", "quit")

	_selection_bar = ColorRect.new()
	_selection_bar.name = "SelectionBar"
	_selection_bar.color = Color(1.0, 0.55, 0.15)
	_selection_bar.size = Vector2(5.0, 46.0)
	_selection_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection_bar.visible = false
	layer.add_child(_selection_bar)

	_description_label = UiTheme.make_label(layer, "", 13, Color(0.85, 0.87, 0.90, 0.8))
	_description_label.position = Vector2(64.0, 592.0)
	_description_label.add_theme_constant_override("outline_size", 5)
	_description_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.5))

	var version := UiTheme.make_label(layer, "", 11, UiTheme.COLOR_MUTED)
	version.text = "v0.1 PROTOTİP  •  GODOT 4.7"
	version.position = Vector2(64.0, 682.0)

	var hint := Label.new()
	hint.text = "ENTER  SEÇ   •   OK TUŞLARI  GEZİN"
	hint.position = Vector2(780.0, 682.0)
	hint.size = Vector2(436.0, 18.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(UiTheme.COLOR_MUTED, 0.8))
	layer.add_child(hint)

	_build_overlays(layer)
	_animate_menu_entry(menu)

func _animate_menu_entry(menu: VBoxContainer) -> void:
	var delay := 0.0
	for child in menu.get_children():
		if child is Button:
			child.modulate.a = 0.0
			var tween := create_tween()
			tween.tween_property(child, "modulate:a", 1.0, 0.35).set_delay(delay)
			delay += 0.07

func _make_menu_item(parent: Container, text: String, action: String) -> Button:
	var button := _make_button(parent, text, action)
	button.custom_minimum_size = Vector2(340.0, 46.0)
	button.add_theme_font_size_override("font_size", 23)
	button.add_theme_color_override("font_color", Color(0.85, 0.87, 0.90, 0.72))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _text_row_style(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0)))
	button.add_theme_stylebox_override("hover", _text_row_style(Color(0.04, 0.06, 0.09, 0.45), Color(1.0, 0.55, 0.15, 0.8)))
	button.add_theme_stylebox_override("focus", _text_row_style(Color(0.04, 0.06, 0.09, 0.62), Color(0.0, 0.0, 0.0, 0.0)))
	button.add_theme_stylebox_override("pressed", _text_row_style(Color(0.10, 0.24, 0.30, 0.9), Color(1.0, 0.55, 0.15)))
	button.set_meta("description", str(MENU_DESCRIPTIONS.get(action, "")))
	return button

func _text_row_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.border_width_left = 5
	style.set_corner_radius_all(4)
	style.content_margin_left = 18.0
	style.content_margin_right = 8.0
	return style

func _make_button(parent: Container, text: String, action: String) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(330.0, 52.0)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", UiTheme.COLOR_ACCENT)
	button.add_theme_color_override("font_focus_color", UiTheme.COLOR_ACCENT)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.07, 0.09, 0.55), Color(UiTheme.COLOR_BORDER, 0.45)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.08, 0.16, 0.20, 0.82), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.10, 0.24, 0.30, 0.95), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("focus", _button_style(Color(0.0, 0.0, 0.0, 0.0), UiTheme.COLOR_ACCENT))
	button.pressed.connect(Callable(self, "_on_menu_action").bind(action))
	button.focus_entered.connect(_on_button_focused.bind(button))
	button.mouse_entered.connect(button.grab_focus)
	parent.add_child(button)
	return button

func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(8)
	style.content_margin_left = 20.0
	style.content_margin_right = 12.0
	return style

func _on_button_focused(button: Button) -> void:
	_focused_button = button
	if _description_label != null:
		_description_label.text = str(button.get_meta("description", "")) if button.has_meta("description") else ""

func _on_menu_action(action: String) -> void:
	match action:
		"lab":
			get_tree().change_scene_to_file(LAB_SCENE)
		"world":
			get_tree().change_scene_to_file(WORLD_SCENE)
		"help":
			_show_overlay(_help_panel)
		"settings":
			_show_overlay(_settings_panel)
		"quit":
			get_tree().quit()
		"close":
			_hide_overlays()

func _show_overlay(panel: PanelContainer) -> void:
	_help_panel.visible = false
	_settings_panel.visible = false
	_dim.visible = true
	panel.visible = true

func _hide_overlays() -> void:
	if _help_panel != null:
		_help_panel.visible = false
	if _settings_panel != null:
		_settings_panel.visible = false
	if _dim != null:
		_dim.visible = false

func _overlay_panel(layer: CanvasLayer, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(390.0, 168.0)
	panel.custom_minimum_size = Vector2(500.0, 0.0)
	UiTheme.apply_panel(panel, UiTheme.COLOR_ACCENT)
	panel.visible = false
	layer.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	UiTheme.make_label(column, title, 21, UiTheme.COLOR_ACCENT)
	UiTheme.separator(column, UiTheme.COLOR_ACCENT)
	return column

func _close_button(parent: Container) -> void:
	var button := _make_button(parent, "KAPAT", "close")
	button.custom_minimum_size = Vector2(180.0, 42.0)

func _build_overlays(layer: CanvasLayer) -> void:
	var help_column := _overlay_panel(layer, "NASIL OYNANIR")
	_help_panel = help_column.get_parent().get_parent() as PanelContainer
	UiTheme.make_label(help_column, "W / S           İleri / Geri (fren)\nA / D              Direksiyon\nFare               Kamera\nC                     Kokpit kamerası\nE                     Araca bin / in, kapı aç\nSpace           El freni\nX                      4WD / 2WD\nL                       Diferansiyel kilidi\nT                       Çekiş kontrolü\nB                       ABS\nK                      Sabit hız\nJ                       Farlar\nG                       Otomatik / manuel vites\nQ / Z             Vites küçült / büyüt\nH                      Onarım     •     F Yakıt\nV                      Hava durumu     •     R Araç sıfırla", 14, UiTheme.COLOR_TEXT)
	_close_button(help_column)

	var settings_column := _overlay_panel(layer, "AYARLAR")
	_settings_panel = settings_column.get_parent().get_parent() as PanelContainer
	UiTheme.make_label(settings_column, "Ses seviyesi", 14, UiTheme.COLOR_TEXT)
	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.01
	_volume_slider.value = GameSettings.master_volume
	_volume_slider.custom_minimum_size = Vector2(0.0, 28.0)
	_volume_slider.value_changed.connect(_on_volume_changed)
	settings_column.add_child(_volume_slider)
	_volume_value = UiTheme.make_label(settings_column, "", 12, UiTheme.COLOR_MUTED)
	UiTheme.make_label(settings_column, "Kamera uzaklığı", 14, UiTheme.COLOR_TEXT)
	_camera_slider = HSlider.new()
	_camera_slider.min_value = 0.6
	_camera_slider.max_value = 1.6
	_camera_slider.step = 0.05
	_camera_slider.value = GameSettings.camera_distance_multiplier
	_camera_slider.custom_minimum_size = Vector2(0.0, 28.0)
	_camera_slider.value_changed.connect(_on_camera_distance_changed)
	settings_column.add_child(_camera_slider)
	_camera_value = UiTheme.make_label(settings_column, "", 12, UiTheme.COLOR_MUTED)
	_update_setting_values()
	_close_button(settings_column)

func _update_setting_values() -> void:
	if _volume_value != null:
		_volume_value.text = "Ses: %d%%" % roundi(GameSettings.master_volume * 100.0)
	if _camera_value != null:
		_camera_value.text = "Uzaklık: %d%%" % roundi(GameSettings.camera_distance_multiplier * 100.0)

func _on_volume_changed(value: float) -> void:
	GameSettings.master_volume = value
	GameSettings.save_settings()
	_update_setting_values()

func _on_camera_distance_changed(value: float) -> void:
	GameSettings.camera_distance_multiplier = value
	GameSettings.save_settings()
	_update_setting_values()
