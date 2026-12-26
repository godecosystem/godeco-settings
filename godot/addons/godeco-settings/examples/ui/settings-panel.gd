extends VBoxContainer

signal close_requested
signal save_location_requested

@export var apply_immediately: bool = false

var _controller: GodecoSettingsSession
var _source: Node
var _capture_setting: GodecoSetting
var _capture_button: Button
var _capture_slot: int = 0
@onready var _capture_dialog: ConfirmationDialog = $CaptureDialog
@onready var _close_dialog: ConfirmationDialog = $CloseConfirmation
@onready var _message_dialog: AcceptDialog = $MessageDialog
@onready var _tabs: TabContainer = $SectionTabs
@onready var _reset_all_button: Button = $Footer/ResetAllButton
@onready var _undo_all_button: Button = $Footer/UndoAllButton
@onready var _apply_button: Button = $Footer/ApplyButton
@onready var _close_button: Button = $Header/CloseButton
@onready var _show_save_button: Button = $Footer/ShowSaveLocationButton
@onready var _clear_button: Button = $CaptureDialog/Content/ClearButton
@onready var _discard_button: Button = $CloseConfirmation/Content/DiscardButton
@onready var _close_description: Label = $CloseConfirmation/Content/Description
var _setting_connections: Array[Dictionary] = []
var _section_connections: Array[Dictionary] = []
var _controller_callback: Callable
var _conflict_callback: Callable
var _save_error_callback: Callable

func _ready() -> void:
	_close_button.pressed.connect(request_close)
	_reset_all_button.pressed.connect(func() -> void: _controller.reset_all())
	_undo_all_button.pressed.connect(func() -> void: _controller.undo_all())
	_apply_button.pressed.connect(_apply_changes)
	_show_save_button.pressed.connect(save_location_requested.emit)
	_capture_dialog.canceled.connect(_stop_capture)
	_capture_dialog.confirmed.connect(_stop_capture)
	_capture_dialog.window_input.connect(_on_capture_input)
	_clear_button.pressed.connect(_on_capture_action.bind(&"clear"))
	_close_dialog.confirmed.connect(_apply_and_close)
	_discard_button.pressed.connect(_on_close_action.bind(&"discard"))

func _exit_tree() -> void:
	_disconnect_observers()
	if _controller != null:
		_controller.close()

func _disconnect_observers() -> void:
	for connection: Dictionary in _setting_connections:
		var setting: GodecoSetting = connection.setting
		var callback: Callable = connection.callback
		if setting.value_changed.is_connected(callback):
			setting.value_changed.disconnect(callback)
	_setting_connections.clear()
	for connection: Dictionary in _section_connections:
		var section: GodecoSettingsSection = connection.section
		var callback: Callable = connection.callback
		if section.setting_changed.is_connected(callback):
			section.setting_changed.disconnect(callback)
	_section_connections.clear()
	if is_instance_valid(_controller) and _controller_callback.is_valid() and _controller.setting_changed.is_connected(_controller_callback):
		_controller.setting_changed.disconnect(_controller_callback)
	if is_instance_valid(_controller) and _conflict_callback.is_valid() and _controller.conflict_changed.is_connected(_conflict_callback):
		_controller.conflict_changed.disconnect(_conflict_callback)
	if is_instance_valid(_source) and _save_error_callback.is_valid() and _source.save_failed.is_connected(_save_error_callback):
		_source.save_failed.disconnect(_save_error_callback)
	_controller_callback = Callable()
	_conflict_callback = Callable()
	_save_error_callback = Callable()

func setup(controller: Node) -> bool:
	if controller == null:
		push_error("SettingsPanel requires a settings controller.")
		return false
	_disconnect_observers()
	if _controller != null:
		_controller.close()
	_source = controller
	_controller = GodecoSettingsSession.new()
	var error: Error = _controller.configure(controller, apply_immediately)
	_stop_capture()
	for child: Node in _tabs.get_children():
		child.free()
	if error != OK:
		_reset_all_button.disabled = true
		_undo_all_button.disabled = true
		_apply_button.disabled = true
		_show_message("Could not open settings (error %d)." % error)
		return false
	_build_interface()
	if apply_immediately:
		_save_error_callback = func(error: Error) -> void:
			_show_message("Could not save settings (error %d). Changes remain pending." % error)
		_source.save_failed.connect(_save_error_callback)
	return true

func _build_interface() -> void:
	for section: GodecoSettingsSection in _controller.get_sections():
		_tabs.add_child(_create_section(section))
	_reset_all_button.disabled = _controller.is_default()
	_undo_all_button.disabled = not _controller.is_modified()
	_apply_button.visible = not apply_immediately
	_apply_button.disabled = not _controller.is_modified()
	_controller_callback = func(_setting: GodecoSetting) -> void:
		_reset_all_button.disabled = _controller.is_default()
		_undo_all_button.disabled = not _controller.is_modified()
		_apply_button.disabled = not _controller.is_modified() or _controller.has_conflicts()
	_controller.setting_changed.connect(_controller_callback)
	_conflict_callback = func() -> void:
		_apply_button.disabled = not _controller.is_modified() or _controller.has_conflicts()
		if _controller.has_conflicts():
			_show_message("Settings changed outside this menu. Close and reopen it before applying.")
	_controller.conflict_changed.connect(_conflict_callback)

func request_close() -> void:
	if _controller == null or not _controller.is_modified():
		close_requested.emit()
	elif apply_immediately:
		_close_description.text = "Settings changed outside this menu. Discard will close without undoing your edits." if _controller.has_conflicts() else "Keep your changes before closing?"
		_close_dialog.ok_button_text = "Keep"
		_close_dialog.popup_centered()
	else:
		_close_description.text = "Apply your changes before closing?"
		_close_dialog.ok_button_text = "Apply"
		_close_dialog.popup_centered()

func get_session() -> GodecoSettingsSession:
	return _controller

func _apply_and_close() -> void:
	if _apply_changes():
		close_requested.emit()

func _on_close_action(action: StringName) -> void:
	if action != &"discard":
		return
	if apply_immediately:
		if _controller.has_conflicts():
			_close_dialog.hide()
			close_requested.emit()
			return
		_controller.undo_all()
	_close_dialog.hide()
	close_requested.emit()

func _apply_changes() -> bool:
	var error: Error = _controller.apply()
	if error != OK:
		_show_message("Could not apply and save settings (error %d). Your edits are still available." % error)
		return false
	return true

func _show_message(message: String) -> void:
	_message_dialog.dialog_text = message
	_message_dialog.popup_centered()

func _create_section(section: GodecoSettingsSection) -> Control:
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
	_add_section_contents(content, section)
	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 4.0
	content.add_child(spacer)
	var reset_section: Button = Button.new()
	reset_section.name = "ResetSection_%s" % section.id
	reset_section.text = "Reset %s" % section.display_name
	reset_section.pressed.connect(_controller.reset_section.bind(section.path))
	_connect_section_default_button(section, reset_section)
	content.add_child(reset_section)
	content.add_child(_create_section_undo(section))
	return scroll

func _add_section_contents(content: VBoxContainer, section: GodecoSettingsSection) -> void:
	var has_keybinds: bool = false
	for setting: GodecoSetting in section.settings:
		if setting is GodecoKeybindSetting:
			has_keybinds = true
			break
	if has_keybinds:
		var headings: HBoxContainer = HBoxContainer.new()
		for heading: String in ["Action", "Primary", "Secondary", "", ""]:
			var label: Label = Label.new()
			label.text = heading
			if heading.is_empty():
				label.custom_minimum_size.x = 64.0
			else:
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			headings.add_child(label)
		content.add_child(headings)
	for setting: GodecoSetting in section.settings:
		content.add_child(_create_setting_row(setting))
	for child: GodecoSettingsSection in section.sections:
		var group: VBoxContainer = VBoxContainer.new()
		group.name = "Group_%s" % child.id
		group.add_theme_constant_override("separation", 8)
		content.add_child(group)
		var title: Label = Label.new()
		title.text = child.display_name
		title.add_theme_font_size_override("font_size", 20)
		group.add_child(title)
		if not child.description.is_empty():
			var description: Label = Label.new()
			description.text = child.description
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			group.add_child(description)
		_add_section_contents(group, child)
		var reset_child: Button = Button.new()
		reset_child.name = "ResetSection_%s" % child.id
		reset_child.text = "Reset %s" % child.display_name
		reset_child.pressed.connect(_controller.reset_section.bind(child.path))
		_connect_section_default_button(child, reset_child)
		group.add_child(reset_child)
		group.add_child(_create_section_undo(child))

func _connect_section_default_button(section: GodecoSettingsSection, button: Button) -> void:
	button.disabled = section.is_default()
	var callback: Callable = func(_setting: GodecoSetting) -> void: button.disabled = section.is_default()
	section.setting_changed.connect(callback)
	_section_connections.append({"section": section, "callback": callback})

func _create_section_undo(section: GodecoSettingsSection) -> Button:
	var button: Button = Button.new()
	button.name = "UndoSection_%s" % section.id
	button.text = "Undo %s" % section.display_name
	button.disabled = not section.is_modified()
	button.pressed.connect(_controller.undo_section.bind(section.path))
	var callback: Callable = func(_setting: GodecoSetting) -> void: button.disabled = not section.is_modified()
	section.setting_changed.connect(callback)
	_section_connections.append({"section": section, "callback": callback})
	return button

func _create_setting_row(setting: GodecoSetting) -> Control:
	if setting is GodecoKeybindSetting:
		return _create_keybind_row(setting as GodecoKeybindSetting)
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
	reset.disabled = setting.is_default()
	_connect_setting(setting, func(_value: Variant) -> void: reset.disabled = setting.is_default())
	controls.add_child(reset)
	_add_setting_undo(controls, setting)
	return row

func _add_setting_undo(controls: HBoxContainer, setting: GodecoSetting) -> void:
	var undo: Button = Button.new()
	undo.name = "Undo_%s" % setting.id
	undo.text = "Undo"
	undo.custom_minimum_size.x = 64.0
	undo.disabled = not setting.is_modified()
	undo.pressed.connect(setting.undo)
	var section: GodecoSettingsSection = setting.parent_section
	var callback: Callable = func(changed: GodecoSetting) -> void:
		if changed == setting:
			undo.disabled = not setting.is_modified()
	section.setting_changed.connect(callback)
	_section_connections.append({"section": section, "callback": callback})
	controls.add_child(undo)

func get_tab_count() -> int:
	return _tabs.get_tab_count() if _tabs != null else 0

func _create_editor(setting: GodecoSetting) -> Control:
	if setting is GodecoOptionSetting:
		return _create_option_editor(setting)
	if setting is GodecoSliderSetting:
		return _create_slider_editor(setting)
	if setting is GodecoBoolSetting:
		return _create_bool_editor(setting)
	if setting is GodecoColorSetting:
		return _create_color_editor(setting)
	if setting is GodecoIntSetting or setting is GodecoFloatSetting:
		return _create_number_editor(setting)
	var unsupported: Label = Label.new()
	unsupported.text = "Unsupported: %s" % type_string(typeof(setting.get_value()))
	return unsupported

func _create_bool_editor(setting: GodecoSetting) -> Control:
	var editor: CheckBox = CheckBox.new()
	editor.button_pressed = setting.get_value()
	editor.toggled.connect(func(value: bool) -> void:
		if not setting.set_value(value):
			editor.set_pressed_no_signal(setting.get_value())
	)
	_connect_setting(setting, func(value: Variant) -> void: editor.set_pressed_no_signal(value))
	return editor

func _create_option_editor(setting: GodecoOptionSetting) -> Control:
	var editor: OptionButton = OptionButton.new()
	for index: int in setting.choices.size():
		var choice: GodecoSettingChoice = setting.get_choice(index)
		if choice.icon != null:
			editor.add_icon_item(choice.icon, choice.label)
		else:
			editor.add_item(choice.label)
		editor.set_item_tooltip(index, choice.description)
	editor.select(setting.get_value())
	editor.item_selected.connect(func(index: int) -> void:
		if not setting.set_value(index):
			editor.select(setting.get_value())
	)
	_connect_setting(setting, func(value: Variant) -> void: editor.select(value))
	return editor

func _create_slider_editor(setting: GodecoSliderSetting) -> Control:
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
		if not setting.set_value(value):
			editor.set_value_no_signal(setting.get_value())
		value_label.text = _format_number(setting.get_value())
	)
	_connect_setting(setting, func(value: Variant) -> void:
		editor.set_value_no_signal(value)
		value_label.text = _format_number(value)
	)
	return row

func _create_color_editor(setting: GodecoSetting) -> Control:
	var editor: ColorPickerButton = ColorPickerButton.new()
	editor.color = setting.get_value()
	editor.custom_minimum_size.x = 120.0
	editor.color_changed.connect(func(value: Color) -> void:
		if not setting.set_value(value):
			editor.color = setting.get_value()
	)
	_connect_setting(setting, func(value: Variant) -> void: editor.color = value)
	return editor

func _create_number_editor(setting: GodecoSetting) -> Control:
	var editor: SpinBox = SpinBox.new()
	editor.allow_greater = true
	editor.allow_lesser = false
	editor.step = 1.0 if setting is GodecoIntSetting else 0.05
	editor.value = setting.get_value()
	editor.custom_minimum_size.x = 140.0
	editor.value_changed.connect(func(value: float) -> void:
		if not setting.set_value(int(value) if setting is GodecoIntSetting else value):
			editor.set_value_no_signal(setting.get_value())
	)
	_connect_setting(setting, func(value: Variant) -> void: editor.set_value_no_signal(value))
	return editor

func _create_keybind_row(setting: GodecoKeybindSetting) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = String(setting.id)
	var label: Label = Label.new()
	label.text = setting.display_name
	label.tooltip_text = setting.description
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	for slot: int in 2:
		var button: Button = Button.new()
		button.name = "Editor_%s_%d" % [setting.id, slot]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = _format_slot(setting.get_value(), slot)
		button.pressed.connect(_begin_capture.bind(setting, button, slot))
		_connect_setting(setting, func(value: Variant) -> void: button.text = _format_slot(value, slot))
		row.add_child(button)
	var reset: Button = Button.new()
	reset.name = "Reset_%s" % setting.id
	reset.text = "Reset"
	reset.custom_minimum_size.x = 64.0
	reset.disabled = setting.is_default()
	reset.pressed.connect(setting.reset)
	_connect_setting(setting, func(_value: Variant) -> void: reset.disabled = setting.is_default())
	row.add_child(reset)
	_add_setting_undo(row, setting)
	return row

func _connect_setting(setting: GodecoSetting, callback: Callable) -> void:
	setting.value_changed.connect(callback)
	_setting_connections.append({"setting": setting, "callback": callback})

func _begin_capture(setting: GodecoSetting, button: Button, slot: int) -> void:
	_capture_setting = setting
	_capture_button = button
	_capture_slot = slot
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
	var has_conflict: bool = _has_binding_conflict(_capture_setting, _capture_slot, event)
	var events: Array = _capture_setting.get_value()
	events[_capture_slot] = event
	if not _capture_setting.set_value(events):
		_show_message("The input binding was rejected.")
	_stop_capture()
	_capture_dialog.set_input_as_handled()
	if has_conflict:
		_show_message("This input is also assigned to another binding.")

func _on_capture_action(action: StringName) -> void:
	if action == &"clear" and _capture_setting != null:
		var events: Array = _capture_setting.get_value()
		events[_capture_slot] = null
		if not _capture_setting.set_value(events):
			_show_message("The input binding could not be cleared.")
	_stop_capture()

func _stop_capture() -> void:
	if _capture_dialog != null:
		_capture_dialog.hide()
	var previous_button: Button = _capture_button
	_capture_setting = null
	_capture_button = null
	if is_instance_valid(previous_button):
		previous_button.call_deferred("grab_focus")

func _format_slot(events: Array, slot: int) -> String:
	if slot >= events.size() or events[slot] == null:
		return "Unbound"
	var event: InputEvent = events[slot]
	return event.as_text().strip_edges()

func _has_binding_conflict(current: GodecoSetting, slot: int, event: InputEvent) -> bool:
	for setting: GodecoSetting in _controller.get_settings():
		if not setting is GodecoKeybindSetting:
			continue
		var events: Array = setting.get_value()
		for index: int in events.size():
			if setting == current and index == slot:
				continue
			var other: InputEvent = events[index]
			if other != null and other.is_match(event, true):
				return true
	return false

func _format_number(value: float) -> String:
	return "%.2f" % value
