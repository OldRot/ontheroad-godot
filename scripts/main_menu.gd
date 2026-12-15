extends Node3D

const LAB_SCENE := "res://scenes/vehicle_lab.tscn"
const WORLD_SCENE := "res://main.tscn"
# Destek Ol: gercek bagis URL'i sabah buraya tek noktadan baglanacak (bosken "yakinda" paneli acilir).
const SUPPORT_URL := ""

const MENU_DESCRIPTIONS := {
	"lab": "Fizik testi • telemetri • kontrollü parkur",
	"world": "Serbest keşif • dinamik hava • 4 km dünya",
	"help": "Kontroller ve oynanış bilgisi",
	"settings": "Ses, grafik ve kamera ayarları",
	"support": "Destek sayfası — yakında burada açılacak",
	"quit": "Oyundan çık",
}

var _dim: ColorRect
var _help_panel: PanelContainer
var _settings_panel: PanelContainer
var _support_panel: PanelContainer
var _settings_sections: Array[VBoxContainer] = []
var _settings_tab_buttons: Array[Button] = []
var _settings_refreshers: Array[Callable] = []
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
	_make_menu_item(menu, "DESTEK OL", "support")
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
		"support":
			if SUPPORT_URL.is_empty():
				_show_overlay(_support_panel)
			else:
				OS.shell_open(SUPPORT_URL)
		"reset_settings":
			_on_reset_settings()
		"quit":
			get_tree().quit()
		"close":
			_hide_overlays()

func _show_overlay(panel: PanelContainer) -> void:
	_help_panel.visible = false
	_settings_panel.visible = false
	if _support_panel != null:
		_support_panel.visible = false
	_dim.visible = true
	_dim.move_to_front()
	panel.visible = true
	panel.move_to_front()
	_refresh_settings()

func _hide_overlays() -> void:
	if _help_panel != null:
		_help_panel.visible = false
	if _settings_panel != null:
		_settings_panel.visible = false
	if _support_panel != null:
		_support_panel.visible = false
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
	_build_support_overlay(layer)
	_build_settings_overlay(layer)

func _build_support_overlay(layer: CanvasLayer) -> void:
	var column := _overlay_panel(layer, "DESTEK OL")
	_support_panel = column.get_parent().get_parent() as PanelContainer
	UiTheme.make_label(column, "Destek sayfası yakında burada açılacak.\nGeliştirmeyi desteklemek istersen şimdilik GitHub üzerinden projeyi takip edebilirsin.\n(Bağış bağlantısı hazır olduğunda bu panelden açılacak.)", 14, UiTheme.COLOR_TEXT)
	_close_button(column)

# --- Ayarlar paneli -------------------------------------------------------

func _build_settings_overlay(layer: CanvasLayer) -> void:
	var column := _overlay_panel(layer, "AYARLAR")
	_settings_panel = column.get_parent().get_parent() as PanelContainer
	_settings_panel.position = Vector2(292.0, 86.0)
	_settings_panel.custom_minimum_size = Vector2(696.0, 0.0)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	column.add_child(tabs)
	var tab_names := ["SES", "GRAFİK", "KAMERA"]
	for i in range(tab_names.size()):
		_settings_tab_buttons.append(_make_tab_button(tabs, tab_names[i], i))

	var body := VBoxContainer.new()
	column.add_child(body)
	for i in range(tab_names.size()):
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 10)
		section.visible = i == 0
		body.add_child(section)
		_settings_sections.append(section)
	_build_audio_settings(_settings_sections[0])
	_settings_sections[1].custom_minimum_size = Vector2(0.0, 282.0)
	_build_graphics_settings(_settings_sections[1])
	_build_camera_settings(_settings_sections[2])

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	var reset := _make_button(footer, "VARSAYILANA DÖN", "reset_settings")
	reset.custom_minimum_size = Vector2(220.0, 42.0)
	reset.add_theme_font_size_override("font_size", 15)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close := _make_button(footer, "KAPAT", "close")
	close.custom_minimum_size = Vector2(160.0, 42.0)
	close.add_theme_font_size_override("font_size", 15)
	_select_tab(0)

func _make_tab_button(parent: Container, text: String, index: int) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(120.0, 34.0)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", UiTheme.COLOR_MUTED)
	button.add_theme_color_override("font_hover_color", UiTheme.COLOR_TEXT)
	button.add_theme_color_override("font_pressed_color", UiTheme.COLOR_ACCENT)
	button.add_theme_color_override("font_focus_color", UiTheme.COLOR_ACCENT)
	button.add_theme_stylebox_override("normal", _tab_style(Color(0.03, 0.06, 0.08, 0.65), Color(0.0, 0.0, 0.0, 0.0)))
	button.add_theme_stylebox_override("hover", _tab_style(Color(0.06, 0.12, 0.15, 0.85), Color(UiTheme.COLOR_BORDER, 0.55)))
	button.add_theme_stylebox_override("pressed", _tab_style(Color(0.06, 0.20, 0.24, 0.95), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("focus", _tab_style(Color(0.0, 0.0, 0.0, 0.0), UiTheme.COLOR_ACCENT))
	button.pressed.connect(_select_tab.bind(index))
	parent.add_child(button)
	return button

func _tab_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	return style

func _select_tab(index: int) -> void:
	for i in range(_settings_tab_buttons.size()):
		_settings_tab_buttons[i].set_pressed_no_signal(i == index)
	for i in range(_settings_sections.size()):
		_settings_sections[i].visible = i == index
	_refresh_settings()

func _build_audio_settings(section: VBoxContainer) -> void:
	_add_slider_setting(section, "Ana ses seviyesi", 0.0, 1.0, 0.01, _read_master_volume, _format_percent, _on_master_volume_changed)
	_note(section, "Tüm oyun seslerini tek bir yerden ayarlar.")

func _build_graphics_settings(section: VBoxContainer) -> void:
	_add_choice_setting(section, "Kalite ön ayarı", GameSettings.PRESET_NAMES, _read_quality_preset, _on_quality_preset_changed)
	_add_choice_setting(section, "Kenar yumuşatma", GameSettings.MSAA_NAMES, _read_msaa, _on_msaa_changed)
	_add_slider_setting(section, "Çözünürlük ölçeği", 0.6, 1.0, 0.05, _read_render_scale, _format_percent, _on_render_scale_changed)
	_add_choice_setting(section, "Gölgeler", GameSettings.SHADOW_NAMES, _read_shadow, _on_shadow_changed)
	_add_choice_setting(section, "Kare sınırı", GameSettings.FPS_NAMES, _read_fps, _on_max_fps_changed)
	_add_toggle_setting(section, "Tam ekran", _read_fullscreen, _on_fullscreen_changed)
	_add_toggle_setting(section, "Dikey eşitleme (VSync)", _read_vsync, _on_vsync_changed)

func _build_camera_settings(section: VBoxContainer) -> void:
	_add_slider_setting(section, "Kamera uzaklığı", 0.6, 1.6, 0.05, _read_camera_distance, _format_percent, _on_camera_distance_changed)
	_add_slider_setting(section, "Görüş açısı", 55.0, 90.0, 1.0, _read_camera_fov, _format_degrees, _on_camera_fov_changed)
	_note(section, "Kamera ayarları araç sürüş kamerasını etkiler.")

func _note(parent: Container, text: String) -> void:
	var label := UiTheme.make_label(parent, text, 12, UiTheme.COLOR_MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _setting_row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row

func _row_title(row: Container, text: String) -> void:
	var label := UiTheme.make_label(row, text, 14, UiTheme.COLOR_TEXT)
	label.custom_minimum_size = Vector2(206.0, 0.0)

func _add_slider_setting(parent: Container, title: String, min_value: float, max_value: float, step: float, read_value: Callable, format_value: Callable, on_change: Callable) -> void:
	var row := _setting_row(parent)
	_row_title(row, title)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.set_value_no_signal(float(read_value.call()))
	slider.custom_minimum_size = Vector2(0.0, 28.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var value_label := UiTheme.make_label(row, str(format_value.call(slider.value)), 13, UiTheme.COLOR_ACCENT)
	value_label.custom_minimum_size = Vector2(72.0, 0.0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(_on_slider_changed.bind(slider, value_label, format_value, on_change))
	_settings_refreshers.append(_refresh_slider.bind(slider, value_label, read_value, format_value))

func _on_slider_changed(new_value: float, _slider: HSlider, value_label: Label, format_value: Callable, on_change: Callable) -> void:
	value_label.text = str(format_value.call(new_value))
	on_change.call(new_value)

func _refresh_slider(slider: HSlider, value_label: Label, read_value: Callable, format_value: Callable) -> void:
	var current := float(read_value.call())
	slider.set_value_no_signal(current)
	value_label.text = str(format_value.call(current))

func _add_choice_setting(parent: Container, title: String, options: Array, read_index: Callable, on_change: Callable) -> void:
	var row := _setting_row(parent)
	_row_title(row, title)
	var index := clampi(int(read_index.call()), 0, options.size() - 1)
	var value_label := UiTheme.make_label(row, str(options[index]), 14, UiTheme.COLOR_ACCENT)
	value_label.custom_minimum_size = Vector2(150.0, 0.0)
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.set_meta("index", index)
	var prev := _arrow_button("<")
	prev.pressed.connect(_step_choice.bind(-1, value_label, options, on_change))
	var next := _arrow_button(">")
	next.pressed.connect(_step_choice.bind(1, value_label, options, on_change))
	row.add_child(prev)
	row.add_child(next)
	_settings_refreshers.append(_refresh_choice.bind(value_label, options, read_index))

func _arrow_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(32.0, 30.0)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", UiTheme.COLOR_ACCENT)
	button.add_theme_color_override("font_focus_color", UiTheme.COLOR_ACCENT)
	button.add_theme_stylebox_override("normal", _tab_style(Color(0.03, 0.06, 0.08, 0.7), Color(UiTheme.COLOR_BORDER, 0.5)))
	button.add_theme_stylebox_override("hover", _tab_style(Color(0.08, 0.16, 0.20, 0.9), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("pressed", _tab_style(Color(0.10, 0.24, 0.30, 0.95), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("focus", _tab_style(Color(0.0, 0.0, 0.0, 0.0), UiTheme.COLOR_ACCENT))
	return button

func _step_choice(step: int, value_label: Label, options: Array, on_change: Callable) -> void:
	var index := clampi(int(value_label.get_meta("index", 0)) + step, 0, options.size() - 1)
	value_label.set_meta("index", index)
	value_label.text = str(options[index])
	on_change.call(index)

func _refresh_choice(value_label: Label, options: Array, read_index: Callable) -> void:
	var index := clampi(int(read_index.call()), 0, options.size() - 1)
	value_label.set_meta("index", index)
	value_label.text = str(options[index])

func _add_toggle_setting(parent: Container, title: String, read_value: Callable, on_change: Callable) -> void:
	var row := _setting_row(parent)
	_row_title(row, title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var button := Button.new()
	button.toggle_mode = true
	button.button_pressed = bool(read_value.call())
	button.text = "AÇIK" if button.button_pressed else "KAPALI"
	button.custom_minimum_size = Vector2(130.0, 32.0)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", UiTheme.COLOR_MUTED)
	button.add_theme_color_override("font_hover_color", UiTheme.COLOR_TEXT)
	button.add_theme_color_override("font_focus_color", UiTheme.COLOR_ACCENT)
	button.add_theme_color_override("font_pressed_color", UiTheme.COLOR_ACCENT)
	button.add_theme_stylebox_override("normal", _tab_style(Color(0.03, 0.06, 0.08, 0.7), Color(UiTheme.COLOR_BORDER, 0.5)))
	button.add_theme_stylebox_override("hover", _tab_style(Color(0.06, 0.12, 0.15, 0.85), UiTheme.COLOR_BORDER))
	button.add_theme_stylebox_override("pressed", _tab_style(Color(0.06, 0.20, 0.24, 0.95), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("focus", _tab_style(Color(0.0, 0.0, 0.0, 0.0), UiTheme.COLOR_ACCENT))
	button.toggled.connect(_on_toggle_changed.bind(button, on_change))
	row.add_child(button)
	_settings_refreshers.append(_refresh_toggle.bind(button, read_value))

func _on_toggle_changed(enabled: bool, button: Button, on_change: Callable) -> void:
	button.text = "AÇIK" if enabled else "KAPALI"
	on_change.call(enabled)

func _refresh_toggle(button: Button, read_value: Callable) -> void:
	var enabled := bool(read_value.call())
	button.set_pressed_no_signal(enabled)
	button.text = "AÇIK" if enabled else "KAPALI"

func _refresh_settings() -> void:
	for refresher in _settings_refreshers:
		refresher.call()

func _on_reset_settings() -> void:
	GameSettings.reset_to_defaults()
	_refresh_settings()

func _read_master_volume() -> float:
	return GameSettings.master_volume

func _format_percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)

func _format_degrees(value: float) -> String:
	return "%d°" % roundi(value)

func _on_master_volume_changed(value: float) -> void:
	GameSettings.master_volume = value
	GameSettings.save_settings()

func _read_quality_preset() -> int:
	return GameSettings.quality_preset

func _on_quality_preset_changed(index: int) -> void:
	GameSettings.apply_preset(index)
	_refresh_settings()

func _read_msaa() -> int:
	return GameSettings.msaa_index()

func _on_msaa_changed(index: int) -> void:
	GameSettings.msaa = GameSettings.MSAA_OPTIONS[clampi(index, 0, GameSettings.MSAA_OPTIONS.size() - 1)]
	GameSettings.quality_preset = 3
	GameSettings.save_settings()
	_refresh_settings()

func _read_render_scale() -> float:
	return GameSettings.render_scale

func _on_render_scale_changed(value: float) -> void:
	GameSettings.render_scale = value
	GameSettings.quality_preset = 3
	GameSettings.save_settings()
	_refresh_settings()

func _read_shadow() -> int:
	return GameSettings.shadow_quality

func _on_shadow_changed(index: int) -> void:
	GameSettings.shadow_quality = clampi(index, 0, 2)
	GameSettings.quality_preset = 3
	GameSettings.save_settings()
	_refresh_settings()

func _read_fps() -> int:
	return GameSettings.fps_index()

func _on_max_fps_changed(index: int) -> void:
	GameSettings.max_fps = GameSettings.FPS_OPTIONS[clampi(index, 0, GameSettings.FPS_OPTIONS.size() - 1)]
	GameSettings.save_settings()
	_refresh_settings()

func _read_fullscreen() -> bool:
	return GameSettings.fullscreen

func _on_fullscreen_changed(enabled: bool) -> void:
	GameSettings.fullscreen = enabled
	GameSettings.save_settings()

func _read_vsync() -> bool:
	return GameSettings.vsync

func _on_vsync_changed(enabled: bool) -> void:
	GameSettings.vsync = enabled
	GameSettings.save_settings()

func _read_camera_distance() -> float:
	return GameSettings.camera_distance_multiplier

func _on_camera_distance_changed(value: float) -> void:
	GameSettings.camera_distance_multiplier = value
	GameSettings.save_settings()

func _read_camera_fov() -> float:
	return GameSettings.camera_fov

func _on_camera_fov_changed(value: float) -> void:
	GameSettings.camera_fov = value
	GameSettings.save_settings()
