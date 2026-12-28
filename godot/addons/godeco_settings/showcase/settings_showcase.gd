extends Control

const SETTINGS_SCRIPT: Script = preload("res://addons/godeco_settings/scripts/core/settings.gd")
const SHOWCASE_CONFIG: GodecoSettingsConfig = preload("res://addons/godeco_settings/examples/ui/showcase/showcase_config.tres")
const SHOWCASE_ACTION: StringName = &"god_settings_showcase_action"

var _created_action: bool = false
var _controller: Node

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	if not InputMap.has_action(SHOWCASE_ACTION):
		InputMap.add_action(SHOWCASE_ACTION)
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEY_SPACE
		InputMap.action_add_event(SHOWCASE_ACTION, event)
		_created_action = true
	_controller = SETTINGS_SCRIPT.new()
	_controller.configure(SHOWCASE_CONFIG.duplicate(true))
	add_child(_controller)
	if not %SettingsPanel.setup(_controller):
		push_error("Settings showcase could not open the settings panel.")
		return
	%SettingsPanel.close_requested.connect(get_tree().quit)
	%SettingsPanel.save_location_requested.connect(_show_save_location)

func _exit_tree() -> void:
	get_tree().set_auto_accept_quit(true)
	if _created_action:
		InputMap.erase_action(SHOWCASE_ACTION)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		%SettingsPanel.request_close()

func _show_save_location() -> void:
	if _controller.save() == OK:
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(SHOWCASE_CONFIG.save_path), false)
