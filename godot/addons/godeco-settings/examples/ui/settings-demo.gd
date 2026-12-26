extends Control

const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
const DEMO_CONFIG: GodSettingsConfig = preload("res://addons/godeco-settings/examples/ui/demo-config.tres")
const DEMO_ACTIONS: Dictionary[StringName, Key] = {
	&"god_settings_demo_move_left": KEY_A,
	&"god_settings_demo_move_right": KEY_D,
	&"god_settings_demo_pause": KEY_ESCAPE,
}

var _created_actions: Array[StringName] = []
var _controller: Node

func _ready() -> void:
	for action: StringName in DEMO_ACTIONS:
		_ensure_action(action, DEMO_ACTIONS[action])
	_controller = SETTINGS_SCRIPT.new()
	_controller.configure(DEMO_CONFIG.duplicate(true))
	add_child(_controller)
	%SettingsPanel.setup(_controller)
	%SettingsPanel.close_requested.connect(get_tree().quit)
	%SettingsPanel.save_location_requested.connect(_show_save_location)

func _exit_tree() -> void:
	if _controller != null:
		_controller.flush()
	for action: StringName in _created_actions:
		InputMap.erase_action(action)

func _ensure_action(action: StringName, physical_keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = physical_keycode
	InputMap.action_add_event(action, event)
	_created_actions.append(action)

func _show_save_location() -> void:
	if _controller.save() == OK:
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(DEMO_CONFIG.save_path), false)
