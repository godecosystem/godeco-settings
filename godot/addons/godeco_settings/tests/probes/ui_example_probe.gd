extends SceneTree

## Verifies the optional example UI: tab/section generation, reset
## buttons, keybind capture dialog, and the save-location/close signal delegation.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco_settings/scripts/core/settings.gd")
const DEMO_SCENE: PackedScene = preload("res://addons/godeco_settings/examples/ui/settings_demo.tscn")
const DEMO_CONFIG: GodecoSettingsConfig = preload("res://addons/godeco_settings/examples/ui/demo_config.tres")
const SHOWCASE_SCENE: PackedScene = preload("res://addons/godeco_settings/examples/ui/showcase/settings_showcase.tscn")
const SHOWCASE_CONFIG: GodecoSettingsConfig = preload("res://addons/godeco_settings/examples/ui/showcase/showcase_config.tres")
const DEMO_AUDIO_SCRIPT = preload("res://addons/godeco_settings/examples/ui/demo_audio.gd")
const SAVE_PATH: String = "user://god-settings-ui-probe.cfg"
const ACTIONS: Dictionary[StringName, Key] = {
	&"god_settings_demo_move_left": KEY_A,
	&"god_settings_demo_move_right": KEY_D,
	&"god_settings_demo_move_forward": KEY_W,
	&"god_settings_demo_move_back": KEY_S,
	&"god_settings_demo_jump": KEY_SPACE,
	&"god_settings_demo_interact": KEY_E,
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
	var extra_key: InputEventKey = InputEventKey.new()
	extra_key.physical_keycode = KEY_X
	InputMap.action_add_event(&"god_settings_demo_move_left", extra_key)
	var third_key: InputEventKey = InputEventKey.new()
	third_key.physical_keycode = KEY_Z
	InputMap.action_add_event(&"god_settings_demo_move_left", third_key)

	var config: GodecoSettingsConfig = DEMO_CONFIG.duplicate(true)
	config.save_path = SAVE_PATH
	config.auto_save = false
	var demo_audio: DEMO_AUDIO_SCRIPT = DEMO_AUDIO_SCRIPT.new()
	if not demo_audio.setup(config):
		push_error("Could not configure demo audio for the UI probe.")
		quit(1)
		return
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)
	var demo_shell: Control = DEMO_SCENE.instantiate()
	var panel: Control = demo_shell.get_node("Margin/SettingsPanel") as Control
	var scene_apply_button: Button = panel.get_node("Footer/ApplyButton") as Button
	_check(scene_apply_button != null and panel.get_node("Header/CloseButton") is Button, "fixed menu controls exist before the scene enters the tree")
	panel.get_parent().remove_child(panel)
	demo_shell.free()
	root.add_child(panel)
	panel.call("setup", controller)
	panel.call("setup", controller)
	_check(panel.get_node("Footer/ApplyButton") == scene_apply_button, "reconfiguration preserves scene-owned controls")
	var session: GodecoSettingsSession = panel.call("get_session")

	_check(panel.call("get_tab_count") == 4, "the practical menu builds one tab per section")
	var tabs: TabContainer = panel.find_child("SectionTabs", true, false) as TabContainer
	_check(tabs != null and tabs.get_tab_title(0) == "Gameplay" and tabs.get_tab_title(3) == "Controls", "serialized section order and labels become tabs")
	_check(panel.find_child("difficulty", true, false) != null, "configured settings generate rows")
	for path: StringName in [&"audio.master_volume", &"audio.gameplay_volume", &"audio.music_volume", &"audio.ui_volume", &"audio.dialogue_volume", &"gameplay.subtitles", &"gameplay.camera.field_of_view", &"display.brightness", &"display.ui_scale", &"controls.controller.deadzone", &"controls.keyboard.god_settings_demo_jump"]:
		_check(controller.has_setting(path), 'example setting "%s" is registered' % path)
	var music: GodecoAudioSetting = controller.get_setting(&"audio.music_volume") as GodecoAudioSetting
	var music_bus: StringName = music.bus_name
	var music_index: int = AudioServer.get_bus_index(music_bus)
	var original_music_volume: float = AudioServer.get_bus_volume_db(music_index)
	for setting: GodecoSetting in controller.get_settings():
		if setting is GodecoOptionSetting:
			var option: GodecoOptionSetting = setting as GodecoOptionSetting
			_check(not option.choices.is_empty() and option.choices.all(func(choice: GodecoSettingChoice) -> bool: return choice != null and not choice.id.is_empty()), 'option "%s" has valid choices' % option.id)

	var screen_shake: GodecoSetting = session.get_setting(&"gameplay.screen_shake.enabled")
	var screen_shake_editor: CheckBox = panel.find_child("Editor_enabled", true, false) as CheckBox
	var screen_shake_reset: Button = panel.find_child("Reset_enabled", true, false) as Button
	var section_undo: Button = panel.find_child("UndoSection_gameplay", true, false) as Button
	var undo_all: Button = panel.find_child("UndoAllButton", true, false) as Button
	_check(screen_shake_reset != null and screen_shake_reset.disabled, "default settings have disabled reset buttons")
	_check(section_undo.disabled and undo_all.disabled, "undo buttons are disabled at the opening baseline")
	screen_shake.set_value(false)
	_check(screen_shake_editor != null and not screen_shake_editor.button_pressed, "draft setting changes synchronize controls")
	_check(controller.get_setting(&"gameplay.screen_shake.enabled").get_value() == true, "draft changes do not affect active settings")
	_check(not screen_shake_reset.disabled, "changing a setting enables its reset button")
	_check(not section_undo.disabled and not undo_all.disabled, "nested changes enable ancestor and global undo")
	screen_shake_reset.pressed.emit()
	_check(screen_shake.get_value() == true, "per-setting reset buttons restore defaults")
	_check(screen_shake_reset.disabled, "restoring the default disables its reset button")
	_check(section_undo.disabled and undo_all.disabled, "returning to the baseline disables undo")

	var difficulty: GodecoSetting = session.get_setting(&"gameplay.difficulty")
	difficulty.set_value(2)
	(panel.find_child("ResetSection_gameplay", true, false) as Button).pressed.emit()
	_check(difficulty.get_value() == 1, "section reset buttons restore their tab")
	screen_shake.set_value(false)
	(panel.find_child("ResetAllButton", true, false) as Button).pressed.emit()
	_check(screen_shake.get_value() == true, "reset all restores every section")
	var music_draft: GodecoSetting = session.get_setting(&"audio.music_volume")
	music_draft.set_value(0.35)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(music_index), original_music_volume), "audio drafts do not update a bus before Apply")

	var move_left: GodecoSetting = session.get_setting(&"controls.keyboard.god_settings_demo_move_left")
	var capture_button: Button = panel.find_child("Editor_god_settings_demo_move_left_0", true, false) as Button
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
	var secondary_button: Button = panel.find_child("Editor_god_settings_demo_move_left_1", true, false) as Button
	secondary_button.pressed.emit()
	var secondary_key: InputEventKey = InputEventKey.new()
	secondary_key.keycode = KEY_C
	secondary_key.physical_keycode = KEY_C
	secondary_key.pressed = true
	capture_dialog.window_input.emit(secondary_key)
	_check((move_left.get_value()[0] as InputEventKey).physical_keycode == KEY_B and (move_left.get_value()[1] as InputEventKey).physical_keycode == KEY_C, "secondary capture preserves the primary binding")
	capture_button.pressed.emit()
	(capture_dialog.get_node("Content/ClearButton") as Button).pressed.emit()
	var cleared: Array = move_left.get_value()
	_check(cleared[0] == null and (cleared[1] as InputEventKey).physical_keycode == KEY_C and (cleared[2] as InputEventKey).physical_keycode == KEY_Z, "clearing primary preserves secondary and additional bindings")
	_check((InputMap.action_get_events(&"god_settings_demo_move_left")[0] as InputEventKey).physical_keycode == KEY_A, "draft bindings do not change InputMap before Apply")
	(panel.find_child("ApplyButton", true, false) as Button).pressed.emit()
	_check((InputMap.action_get_events(&"god_settings_demo_move_left")[0] as InputEventKey).physical_keycode == KEY_C, "Apply updates InputMap")
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(music_index)), 0.35), "Apply updates the intended audio bus")
	_check(not session.is_modified(), "Apply advances the session baseline")
	var saved: ConfigFile = ConfigFile.new()
	var saved_error: Error = saved.load(SAVE_PATH)
	var saved_events: Variant = saved.get_value("controls.keyboard", "god_settings_demo_move_left")
	_check(saved_error == OK and saved_events is Array and saved_events.size() >= 2 and saved_events[0] == null, "empty primary slots persist independently")

	var save_location_state: Array[bool] = [false]
	panel.connect("save_location_requested", func() -> void: save_location_state[0] = true)
	(panel.find_child("ShowSaveLocationButton", true, false) as Button).pressed.emit()
	_check(save_location_state[0], "the saved-config button delegates file-manager behavior")

	var close_state: Array[bool] = [false]
	panel.connect("close_requested", func() -> void: close_state[0] = true)
	difficulty.set_value(2)
	(panel.find_child("CloseButton", true, false) as Button).pressed.emit()
	_check(not close_state[0], "closing a modified session requests confirmation")
	var close_dialog: ConfirmationDialog = panel.find_child("CloseConfirmation", true, false) as ConfirmationDialog
	(close_dialog.get_node("Content/DiscardButton") as Button).pressed.emit()
	_check(close_state[0], "discard delegates navigation through close_requested")

	var demo_config: GodecoSettingsConfig = DEMO_CONFIG
	var original_demo_save_path: String = demo_config.save_path
	demo_config.save_path = SAVE_PATH
	var demo: Control = DEMO_SCENE.instantiate()
	root.add_child(demo)
	demo_config.save_path = original_demo_save_path
	var demo_panel: Control = demo.find_child("SettingsPanel", true, false) as Control
	var demo_session: GodecoSettingsSession = demo_panel.call("get_session")
	var demo_shake: GodecoSetting = demo_session.get_setting(&"gameplay.screen_shake.enabled")
	var intensity: GodecoSetting = demo_session.get_setting(&"gameplay.screen_shake.intensity")
	var group: Control = demo_panel.find_child("Group_screen_shake", true, false) as Control
	_check(group != null, "screen shake section is present")
	if group != null:
		var enabled_row: Control = group.get_node_or_null("enabled") as Control
		var intensity_row: Control = group.get_node_or_null("intensity") as Control
		_check(enabled_row != null and intensity_row != null, "screen shake settings have separate rows")
		if enabled_row != null and intensity_row != null:
			intensity.set_value(0.75)
			demo_shake.set_value(false)
			_check(group.visible and enabled_row.visible and not intensity_row.visible, "disabling screen shake keeps its checkbox visible and hides dependent settings")
			demo_shake.set_value(true)
			_check(enabled_row.visible and intensity_row.visible and intensity.get_value() == 0.75, "enabling screen shake restores dependent settings without changing their values")
	demo.free()

	var showcase_config: GodecoSettingsConfig = SHOWCASE_CONFIG
	var original_showcase_save_path: String = showcase_config.save_path
	showcase_config.save_path = SAVE_PATH
	var showcase: Control = SHOWCASE_SCENE.instantiate()
	root.add_child(showcase)
	showcase_config.save_path = original_showcase_save_path
	var showcase_panel: Control = showcase.find_child("SettingsPanel", true, false) as Control
	var showcase_title: Label = showcase_panel.get_node("Header/Title") as Label
	_check(showcase_title.text == "Settings Type Showcase" and showcase_panel.call("get_tab_count") == 3, "the showcase inherits the fixed demo layout and generates its own tabs")
	showcase.free()

	panel.free()
	controller.free()
	demo_audio.close()
	_check(AudioServer.get_bus_index(music_bus) == -1, "the demo removes its temporary audio buses")
	for action: StringName in _created_actions:
		InputMap.erase_action(action)
	_remove_save()
	if _failures.is_empty():
		print("Godeco Settings UI example probe passed.")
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