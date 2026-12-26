extends VBoxContainer

signal close_requested
signal save_location_requested

@export var menu_title: String = "Options"
@export var show_close_button: bool = true
@export var show_save_location_button: bool = true

var _controller: Node
var _capture_setting: GodSetting
var _capture_button: Button
var _capture_dialog: ConfirmationDialog
var _tabs: TabContainer
var _setting_connections: Array[Dictionary] = []

func _exit_tree() -> void:
	for connection: Dictionary in _setting_connections:
		var setting: GodSetting = connection.setting
		var callback: Callable = connection.callback
		if setting.value_changed.is_connected(callback):
			setting.value_changed.disconnect(callback)
	_setting_connections.clear()

func setup(controller: Node) -> void:
	assert(controller != null, "SettingsPanel requires a settings controller.")
	_controller = controller
	for child: Node in get_children():
		child.free()
	_build_interface()

func _build_interface() -> void:
	var header: HBoxContainer = HBoxContainer.new()
	add_child(header)
	var title: Label = Label.new()
	title.text = menu_title
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if show_close_button:
		var close: Button = Button.new()
		close.name = "CloseButton"
		close.text = "Close"
		close.pressed.connect(close_requested.emit)
		header.add_child(close)

	_tabs = TabContainer.new()
	_tabs.name = "SectionTabs"
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.use_hidden_tabs_for_min_size = true
	add_child(_tabs)
	for section: GodSettingsSection in _controller.get_sections():
		_tabs.add_child(_create_section(section))

	var footer: HBoxContainer = HBoxContainer.new()
	add_child(footer)
	var reset_all: Button = Button.new()
	reset_all.name = "ResetAllButton"
	reset_all.text = "Reset All"
	reset_all.pressed.connect(_controller.reset_all)
	footer.add_child(reset_all)
	if show_save_location_button:
		var spacer: Control = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(spacer)
		var show_save: Button = Button.new()
		show_save.name = "ShowSaveLocationButton"
		show_save.text = "Show Saved Config"
		show_save.pressed.connect(save_location_requested.emit)
		footer.add_child(show_save)

	_capture_dialog = ConfirmationDialog.new()
	_capture_dialog.name = "CaptureDialog"
	_capture_dialog.title = "Capture Input"
	_capture_dialog.dialog_text = "Press a keyboard key or mouse button."
	_capture_dialog.ok_button_text = "Cancel"
	_capture_dialog.add_button("Clear", true, "clear")
	_capture_dialog.canceled.connect(_stop_capture)
	_capture_dialog.confirmed.connect(_stop_capture)
	_capture_dialog.custom_action.connect(_on_capture_action)
	_capture_dialog.window_input.connect(_on_capture_input)
	add_child(_capture_dialog)

func _create_section(section: GodSettingsSection) -> Control:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = section.display_name
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(content)
	if not section.description.is_empty():
		var description: Label = Label.new()
		description.text = section.description
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.modulate = Color(0.72, 0.75, 0.77)
		content.add_child(description)
	for setting: GodSetting in section.settings:
		content.add_child(_create_setting_row(setting))
	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 4.0
	content.add_child(spacer)
	var reset_section: Button = Button.new()
	reset_section.name = "ResetSection_%s" % section.id
	reset_section.text = "Reset %s" % section.display_name
	reset_section.pressed.connect(_controller.reset_section.bind(section.id))
	content.add_child(reset_section)
	return scroll

func _create_setting_row(setting: GodSetting) -> Control:
	var row: VBoxContainer = VBoxContainer.new()
	row.name = String(setting.id)
	row.add_theme_constant_override("separation", 4)
	var label: Label = Label.new()
	label.text = setting.display_name
	label.tooltip_text = setting.description
	label.add_theme_font_size_override("font_size", 16)
	row.add_child(label)
	if not setting.description.is_empty():
		var description: Label = Label.new()
		description.text = setting.description
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.modulate = Color(0.68, 0.72, 0.74)
		row.add_child(description)
	var controls: HBoxContainer = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	row.add_child(controls)
	var editor: Control = _create_editor(setting)
	editor.name = "Editor_%s" % setting.id
	editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(editor)
	var reset: Button = Button.new()
	reset.name = "Reset_%s" % setting.id
	reset.text = "Reset"
	reset.pressed.connect(setting.reset)
	controls.add_child(reset)
	return row

func get_tab_count() -> int:
	return _tabs.get_tab_count() if _tabs != null else 0

func _create_editor(setting: GodSetting) -> Control:
	if setting is GodKeybindSetting:
		return _create_keybind_editor(setting)
	if setting is GodOptionSetting:
		return _create_option_editor(setting)
	if setting is GodSliderSetting:
		return _create_slider_editor(setting)
	if setting is GodBoolSetting:
		return _create_bool_editor(setting)
	if setting is GodColorSetting:
		return _create_color_editor(setting)
	if setting is GodIntSetting or setting is GodFloatSetting:
		return _create_number_editor(setting)
	var unsupported: Label = Label.new()
	unsupported.text = "Unsupported: %s" % type_string(typeof(setting.get_value()))
	return unsupported

func _create_bool_editor(setting: GodSetting) -> Control:
	var editor: CheckBox = CheckBox.new()
	editor.button_pressed = setting.get_value()
	editor.toggled.connect(setting.set_value)
	_connect_setting(setting, func(value: Variant) -> void: editor.set_pressed_no_signal(value))
	return editor

func _create_option_editor(setting: GodOptionSetting) -> Control:
	var editor: OptionButton = OptionButton.new()
	for index: int in setting.choices.size():
		var choice: GodSettingChoice = setting.get_choice(index)
		if choice.icon != null:
			editor.add_icon_item(choice.icon, choice.label)
		else:
			editor.add_item(choice.label)
		editor.set_item_tooltip(index, choice.description)
	editor.select(setting.get_value())
	editor.item_selected.connect(setting.set_value)
	_connect_setting(setting, func(value: Variant) -> void: editor.select(value))
	return editor

func _create_slider_editor(setting: GodSliderSetting) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.x = 220.0
	var editor: HSlider = HSlider.new()
	editor.min_value = setting.min_value
	editor.max_value = setting.max_value
	editor.step = setting.step
	editor.value = setting.get_value()
	editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(editor)
	var value_label: Label = Label.new()
	value_label.custom_minimum_size.x = 52.0
	value_label.text = _format_number(editor.value)
	row.add_child(value_label)
	editor.value_changed.connect(func(value: float) -> void:
		setting.set_value(value)
		value_label.text = _format_number(setting.get_value())
	)
	_connect_setting(setting, func(value: Variant) -> void:
		editor.set_value_no_signal(value)
		value_label.text = _format_number(value)
	)
	return row

func _create_color_editor(setting: GodSetting) -> Control:
	var editor: ColorPickerButton = ColorPickerButton.new()
	editor.color = setting.get_value()
	editor.custom_minimum_size.x = 120.0
	editor.color_changed.connect(setting.set_value)
	_connect_setting(setting, func(value: Variant) -> void: editor.color = value)
	return editor

func _create_number_editor(setting: GodSetting) -> Control:
	var editor: SpinBox = SpinBox.new()
	editor.allow_greater = true
	editor.allow_lesser = false
	editor.step = 1.0 if setting is GodIntSetting else 0.05
	editor.value = setting.get_value()
	editor.custom_minimum_size.x = 140.0
	editor.value_changed.connect(func(value: float) -> void:
		setting.set_value(int(value) if setting is GodIntSetting else value)
	)
	_connect_setting(setting, func(value: Variant) -> void: editor.set_value_no_signal(value))
	return editor

func _create_keybind_editor(setting: GodSetting) -> Control:
	var editor: Button = Button.new()
	editor.custom_minimum_size.x = 180.0
	editor.text = _format_events(setting.get_value())
	editor.pressed.connect(_begin_capture.bind(setting, editor))
	_connect_setting(setting, func(value: Variant) -> void: editor.text = _format_events(value))
	return editor

func _connect_setting(setting: GodSetting, callback: Callable) -> void:
	setting.value_changed.connect(callback)
	_setting_connections.append({"setting": setting, "callback": callback})

func _begin_capture(setting: GodSetting, button: Button) -> void:
	_capture_setting = setting
	_capture_button = button
	_capture_dialog.popup_centered(Vector2i(420, 150))

func _on_capture_input(event: InputEvent) -> void:
	if _capture_setting == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_stop_capture()
		else:
			var captured_key: InputEventKey = event.duplicate()
			captured_key.pressed = false
			_apply_captured_event(captured_key)
	elif event is InputEventMouseButton and event.pressed:
		if _capture_dialog.gui_get_hovered_control() is BaseButton:
			return
		var captured_button: InputEventMouseButton = event.duplicate()
		captured_button.pressed = false
		_apply_captured_event(captured_button)

func _apply_captured_event(event: InputEvent) -> void:
	_capture_setting.set_value([event])
	_capture_button.text = _format_events(_capture_setting.get_value())
	_stop_capture()
	_capture_dialog.set_input_as_handled()

func _on_capture_action(action: StringName) -> void:
	if action == &"clear" and _capture_setting != null:
		_capture_setting.set_value([])
	_stop_capture()

func _stop_capture() -> void:
	if _capture_dialog != null:
		_capture_dialog.hide()
	var previous_button: Button = _capture_button
	_capture_setting = null
	_capture_button = null
	if is_instance_valid(previous_button):
		previous_button.call_deferred("grab_focus")

func _format_events(events: Array) -> String:
	if events.is_empty():
		return "Unbound"
	var labels: PackedStringArray = []
	for event: InputEvent in events:
		labels.append(event.as_text().strip_edges())
	return ", ".join(labels)

func _format_number(value: float) -> String:
	return "%.2f" % value
