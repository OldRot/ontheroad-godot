class_name PauseSettings
extends CanvasLayer

# In-game settings overlay. Opened with Esc during driving; pauses the tree
# while open. The chase camera runs with PROCESS_MODE_ALWAYS, so camera
# changes (e.g. FOV) are visible behind the panel without leaving pause.

var _sections: Array[VBoxContainer] = []
var _tab_buttons: Array[Button] = []
var _refreshers: Array[Callable] = []
var _fov_slider: HSlider


func _ready() -> void:
	name = "PauseSettings"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	add_to_group("pause_settings")
	_build_ui()
	visible = false


func is_open() -> bool:
	return visible


func get_fov_slider() -> HSlider:
	return _fov_slider


func toggle_settings() -> void:
	if visible:
		close_settings()
	else:
		open_settings()


func open_settings() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_settings()
	if _fov_slider != null:
		_fov_slider.grab_focus()


func close_settings() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE):
			toggle_settings()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var dim := ColorRect.new()
	dim.name = "PauseDim"
	dim.color = Color(0.0, 0.0, 0.0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	panel.position = Vector2(292.0, 86.0)
	panel.custom_minimum_size = Vector2(696.0, 0.0)
	UiTheme.apply_panel(panel, UiTheme.COLOR_ACCENT)
	root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	UiTheme.make_label(column, "AYARLAR", 21, UiTheme.COLOR_ACCENT)
	UiTheme.separator(column, UiTheme.COLOR_ACCENT)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	column.add_child(tabs)
	var tab_names := ["SES", "GRAFİK", "KAMERA"]
	for i in range(tab_names.size()):
		var tab := _make_button(tabs, tab_names[i], Vector2(120.0, 34.0), 14, true)
		_tab_buttons.append(tab)
		tab.pressed.connect(_select_tab.bind(i))

	var body := VBoxContainer.new()
	column.add_child(body)
	for i in range(tab_names.size()):
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 10)
		body.add_child(section)
		_sections.append(section)
	_sections[1].custom_minimum_size = Vector2(0.0, 282.0)
	_build_audio_settings(_sections[0])
	_build_graphics_settings(_sections[1])
	_build_camera_settings(_sections[2])

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	var reset := _make_button(footer, "VARSAYILANA DÖN", Vector2(220.0, 42.0), 15)
	reset.pressed.connect(_on_reset_settings)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close := _make_button(footer, "KAPAT", Vector2(160.0, 42.0), 15)
	close.pressed.connect(close_settings)

	_select_tab(2)


func _select_tab(index: int) -> void:
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].set_pressed_no_signal(i == index)
	for i in range(_sections.size()):
		_sections[i].visible = i == index
	_refresh_settings()


func _build_audio_settings(section: VBoxContainer) -> void:
	_add_slider_setting(section, "Ana ses seviyesi", 0.0, 1.0, 0.01, "VolumeSlider",
		func() -> float: return GameSettings.master_volume,
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0),
		func(v: float) -> void:
			GameSettings.master_volume = v
			GameSettings.save_settings())
	_note(section, "Tüm oyun seslerini tek bir yerden ayarlar.")


func _build_graphics_settings(section: VBoxContainer) -> void:
	_add_choice_setting(section, "Kalite ön ayarı", GameSettings.PRESET_NAMES,
		func() -> int: return GameSettings.quality_preset,
		func(index: int) -> void:
			GameSettings.apply_preset(index)
			_refresh_settings())
	_add_choice_setting(section, "Kenar yumuşatma", GameSettings.MSAA_NAMES,
		func() -> int: return GameSettings.msaa_index(),
		func(index: int) -> void:
			GameSettings.msaa = GameSettings.MSAA_OPTIONS[clampi(index, 0, GameSettings.MSAA_OPTIONS.size() - 1)]
			GameSettings.quality_preset = 3
			GameSettings.save_settings()
			_refresh_settings())
	_add_slider_setting(section, "Çözünürlük ölçeği", 0.6, 1.0, 0.05, "RenderScaleSlider",
		func() -> float: return GameSettings.render_scale,
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0),
		func(v: float) -> void:
			GameSettings.render_scale = v
			GameSettings.quality_preset = 3
			GameSettings.save_settings()
			_refresh_settings())
	_add_choice_setting(section, "Gölgeler", GameSettings.SHADOW_NAMES,
		func() -> int: return GameSettings.shadow_quality,
		func(index: int) -> void:
			GameSettings.shadow_quality = clampi(index, 0, 2)
			GameSettings.quality_preset = 3
			GameSettings.save_settings()
			_refresh_settings())
	_add_choice_setting(section, "Kare sınırı", GameSettings.FPS_NAMES,
		func() -> int: return GameSettings.fps_index(),
		func(index: int) -> void:
			GameSettings.max_fps = GameSettings.FPS_OPTIONS[clampi(index, 0, GameSettings.FPS_OPTIONS.size() - 1)]
			GameSettings.save_settings()
			_refresh_settings())
	_add_toggle_setting(section, "Tam ekran",
		func() -> bool: return GameSettings.fullscreen,
		func(enabled: bool) -> void:
			GameSettings.fullscreen = enabled
			GameSettings.save_settings())
	_add_toggle_setting(section, "Dikey eşitleme (VSync)",
		func() -> bool: return GameSettings.vsync,
		func(enabled: bool) -> void:
			GameSettings.vsync = enabled
			GameSettings.save_settings())


func _build_camera_settings(section: VBoxContainer) -> void:
	_add_slider_setting(section, "Kamera uzaklığı", 0.6, 1.6, 0.05, "DistanceSlider",
		func() -> float: return GameSettings.camera_distance_multiplier,
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0),
		func(v: float) -> void:
			GameSettings.camera_distance_multiplier = v
			GameSettings.save_settings())
	_fov_slider = _add_slider_setting(section, "Görüş açısı", 55.0, 90.0, 1.0, "FovSlider",
		func() -> float: return GameSettings.camera_fov,
		func(v: float) -> String: return "%d°" % roundi(v),
		func(v: float) -> void:
			GameSettings.camera_fov = v
			GameSettings.save_settings())
	_note(section, "Kamera ayarları araç sürüş kamerasını etkiler. Değişiklik anında uygulanır.")


func _note(parent: Container, text: String) -> void:
	var label := UiTheme.make_label(parent, text, 12, UiTheme.COLOR_MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _setting_row(parent: Container, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := UiTheme.make_label(row, title, 14, UiTheme.COLOR_TEXT)
	label.custom_minimum_size = Vector2(206.0, 0.0)
	return row


func _add_slider_setting(parent: Container, title: String, min_value: float, max_value: float, step: float, slider_name: String, read_value: Callable, format_value: Callable, on_change: Callable) -> HSlider:
	var row := _setting_row(parent, title)
	var slider := HSlider.new()
	slider.name = slider_name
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
	slider.value_changed.connect(func(new_value: float) -> void:
		value_label.text = str(format_value.call(new_value))
		on_change.call(new_value))
	_refreshers.append(func() -> void:
		var current := float(read_value.call())
		slider.set_value_no_signal(current)
		value_label.text = str(format_value.call(current)))
	return slider


func _add_choice_setting(parent: Container, title: String, options: Array, read_index: Callable, on_change: Callable) -> void:
	var row := _setting_row(parent, title)
	var index := clampi(int(read_index.call()), 0, options.size() - 1)
	var value_label := UiTheme.make_label(row, str(options[index]), 14, UiTheme.COLOR_ACCENT)
	value_label.custom_minimum_size = Vector2(150.0, 0.0)
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.set_meta("index", index)
	var prev := _make_button(row, "<", Vector2(32.0, 30.0), 15)
	prev.pressed.connect(func() -> void: _step_choice(-1, value_label, options, on_change))
	var next := _make_button(row, ">", Vector2(32.0, 30.0), 15)
	next.pressed.connect(func() -> void: _step_choice(1, value_label, options, on_change))
	_refreshers.append(func() -> void:
		var current := clampi(int(read_index.call()), 0, options.size() - 1)
		value_label.set_meta("index", current)
		value_label.text = str(options[current]))


func _step_choice(step: int, value_label: Label, options: Array, on_change: Callable) -> void:
	var index := clampi(int(value_label.get_meta("index", 0)) + step, 0, options.size() - 1)
	value_label.set_meta("index", index)
	value_label.text = str(options[index])
	on_change.call(index)


func _add_toggle_setting(parent: Container, title: String, read_value: Callable, on_change: Callable) -> void:
	var row := _setting_row(parent, title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var button := _make_button(row, "AÇIK" if bool(read_value.call()) else "KAPALI", Vector2(130.0, 32.0), 13, true)
	button.button_pressed = bool(read_value.call())
	button.toggled.connect(func(enabled: bool) -> void:
		button.text = "AÇIK" if enabled else "KAPALI"
		on_change.call(enabled))
	_refreshers.append(func() -> void:
		var enabled := bool(read_value.call())
		button.set_pressed_no_signal(enabled)
		button.text = "AÇIK" if enabled else "KAPALI")


func _refresh_settings() -> void:
	for refresher in _refreshers:
		refresher.call()


func _on_reset_settings() -> void:
	GameSettings.reset_to_defaults()
	_refresh_settings()


func _make_button(parent: Container, text: String, min_size: Vector2, font_size: int, toggle: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = toggle
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", UiTheme.COLOR_MUTED if toggle else UiTheme.COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", UiTheme.COLOR_TEXT if toggle else UiTheme.COLOR_ACCENT)
	button.add_theme_color_override("font_focus_color", UiTheme.COLOR_ACCENT)
	button.add_theme_stylebox_override("normal", _style(Color(0.03, 0.06, 0.08, 0.65), Color(0.0, 0.0, 0.0, 0.0)))
	button.add_theme_stylebox_override("hover", _style(Color(0.06, 0.12, 0.15, 0.85), Color(UiTheme.COLOR_BORDER, 0.55)))
	button.add_theme_stylebox_override("pressed", _style(Color(0.06, 0.20, 0.24, 0.95), UiTheme.COLOR_ACCENT))
	button.add_theme_stylebox_override("focus", _style(Color(0.0, 0.0, 0.0, 0.0), UiTheme.COLOR_ACCENT))
	parent.add_child(button)
	return button


func _style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	return style
