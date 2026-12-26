extends SceneTree

## Verifies the optional example UI (settings-panel.tscn): tab/section generation, reset
## buttons, keybind capture dialog, and the save-location/close signal delegation.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
const PANEL_SCENE: PackedScene = preload("res://addons/godeco-settings/examples/ui/settings-panel.tscn")
const DEMO_CONFIG: GodSettingsConfig = preload("res://addons/godeco-settings/examples/ui/demo-config.tres")
const SAVE_PATH: String = "user://god-settings-ui-probe.cfg"
const ACTIONS: Dictionary[StringName, Key] = {
	&"god_settings_demo_move_left": KEY_A,
	&"god_settings_demo_move_right": KEY_D,
	&"god_settings_demo_pause": KEY_ESCAPE,
}

var _failures: PackedStringArray = []
var _created_actions: Array[StringName] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_remove_save()
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = ACTIONS[action]
			InputMap.action_add_event(action, event)
			_created_actions.append(action)

	var config: GodSettingsConfig = DEMO_CONFIG.duplicate(true)
	config.save_path = SAVE_PATH
	config.auto_save = false
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)
	var panel: Control = PANEL_SCENE.instantiate()
	root.add_child(panel)
	panel.call("setup", controller)

	_check(panel.call("get_tab_count") == 4, "the practical menu builds one tab per section")
	var tabs: TabContainer = panel.find_child("SectionTabs", true, false) as TabContainer
	_check(tabs != null and tabs.get_tab_title(0) == "Gameplay" and tabs.get_tab_title(3) == "Controls", "section order and labels become tabs")
	_check(panel.find_child("difficulty", true, false) != null, "configured settings generate rows")
	for setting: GodSetting in controller.get_settings():
		if setting is GodOptionSetting:
			var option: GodOptionSetting = setting as GodOptionSetting
			_check(not option.choices.is_empty() and option.choices.all(func(choice: GodSettingChoice) -> bool: return choice != null and not choice.id.is_empty()), 'option "%s" has valid choices' % option.id)

	var screen_shake: GodSetting = controller.get_setting(&"screen_shake")
	var screen_shake_editor: CheckBox = panel.find_child("Editor_screen_shake", true, false) as CheckBox
	screen_shake.set_value(false)
	_check(screen_shake_editor != null and not screen_shake_editor.button_pressed, "external setting changes synchronize controls")
	(panel.find_child("Reset_screen_shake", true, false) as Button).pressed.emit()
	_check(screen_shake.get_value() == true, "per-setting reset buttons restore defaults")

	var difficulty: GodSetting = controller.get_setting(&"difficulty")
	difficulty.set_value(2)
	(panel.find_child("ResetSection_gameplay", true, false) as Button).pressed.emit()
	_check(difficulty.get_value() == 1, "section reset buttons restore their tab")
	screen_shake.set_value(false)
	(panel.find_child("ResetAllButton", true, false) as Button).pressed.emit()
	_check(screen_shake.get_value() == true, "reset all restores every section")

	var move_left: GodSetting = controller.get_setting(&"god_settings_demo_move_left")
	var capture_button: Button = panel.find_child("Editor_god_settings_demo_move_left", true, false) as Button
	var capture_dialog: ConfirmationDialog = panel.find_child("CaptureDialog", true, false) as ConfirmationDialog
	capture_button.pressed.emit()
	var captured_key: InputEventKey = InputEventKey.new()
	captured_key.keycode = KEY_B
	captured_key.physical_keycode = KEY_B
	captured_key.pressed = true
	capture_dialog.window_input.emit(captured_key)
	_check((move_left.get_value()[0] as InputEventKey).physical_keycode == KEY_B, "the capture dialog receives and applies keyboard input")
	capture_button.pressed.emit()
	var cancel_key: InputEventKey = InputEventKey.new()
	cancel_key.keycode = KEY_ESCAPE
	cancel_key.pressed = true
	capture_dialog.window_input.emit(cancel_key)
	_check((move_left.get_value()[0] as InputEventKey).physical_keycode == KEY_B, "Escape cancels capture without changing the binding")
	capture_button.pressed.emit()
	capture_dialog.custom_action.emit(&"clear")
	_check(move_left.get_value().is_empty(), "Clear removes the current binding")

	var save_location_state: Array[bool] = [false]
	panel.connect("save_location_requested", func() -> void: save_location_state[0] = true)
	(panel.find_child("ShowSaveLocationButton", true, false) as Button).pressed.emit()
	_check(save_location_state[0], "the saved-config button delegates file-manager behavior")

	var close_state: Array[bool] = [false]
	panel.connect("close_requested", func() -> void: close_state[0] = true)
	(panel.find_child("CloseButton", true, false) as Button).pressed.emit()
	_check(close_state[0], "the close button delegates navigation through close_requested")

	panel.free()
	controller.free()
	for action: StringName in _created_actions:
		InputMap.erase_action(action)
	_remove_save()
	if _failures.is_empty():
		print("God Settings UI example probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _remove_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)