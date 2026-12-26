extends Control

const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
const DEMO_AUDIO_SCRIPT = preload("res://addons/godeco-settings/examples/ui/demo-audio.gd")
const DEMO_CONFIG: GodecoSettingsConfig = preload("res://addons/godeco-settings/examples/ui/demo-config.tres")
const DEMO_ACTIONS: Dictionary[StringName, Key] = {
	&"god_settings_demo_move_left": KEY_A,
	&"god_settings_demo_move_right": KEY_D,
	&"god_settings_demo_move_forward": KEY_W,
	&"god_settings_demo_move_back": KEY_S,
	&"god_settings_demo_jump": KEY_SPACE,
	&"god_settings_demo_interact": KEY_E,
	&"god_settings_demo_pause": KEY_ESCAPE,
}

var _created_actions: Array[StringName] = []
var _controller: Node
var _demo_audio: DEMO_AUDIO_SCRIPT
var _shake_dependent_controls: Array[Control] = []
@onready var _fps_label: Label = $FPSCounter

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	for action: StringName in DEMO_ACTIONS:
		_ensure_action(action, DEMO_ACTIONS[action])
	var config: GodecoSettingsConfig = DEMO_CONFIG.duplicate(true)
	_demo_audio = DEMO_AUDIO_SCRIPT.new()
	if not _demo_audio.setup(config):
		push_error("Settings demo could not create its audio buses.")
		return
	_controller = SETTINGS_SCRIPT.new()
	_controller.configure(config)
	add_child(_controller)
	if not %SettingsPanel.setup(_controller):
		push_error("Settings demo could not open the settings panel.")
		return
	%SettingsPanel.close_requested.connect(get_tree().quit)
	%SettingsPanel.save_location_requested.connect(_show_save_location)
	var session: GodecoSettingsSession = %SettingsPanel.get_session()
	_setup_screen_shake(session)
	var show_fps: GodecoSetting = _controller.get_setting(&"display.show_fps")
	show_fps.value_changed.connect(_on_show_fps_changed)
	_on_show_fps_changed(show_fps.get_value())

func _process(_delta: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		%SettingsPanel.request_close()

func _exit_tree() -> void:
	get_tree().set_auto_accept_quit(true)
	for action: StringName in _created_actions:
		InputMap.erase_action(action)
	if _demo_audio != null:
		_demo_audio.close()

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

func _setup_screen_shake(session: GodecoSettingsSession) -> void:
	var section: GodecoSettingsSection = session.get_section(&"gameplay.screen_shake")
	var shake: GodecoSetting = session.get_setting(&"gameplay.screen_shake.enabled")
	var group: Control = %SettingsPanel.find_child("Group_screen_shake", true, false) as Control
	if section == null or shake == null or group == null:
		push_error("Settings demo could not find the screen shake settings.")
		return
	for setting: GodecoSetting in section.settings:
		if setting == shake:
			continue
		var row: Control = group.get_node_or_null(NodePath(String(setting.id))) as Control
		if row == null:
			push_error('Settings demo could not find the screen shake setting row "%s".' % setting.id)
			return
		_shake_dependent_controls.append(row)
	for child: GodecoSettingsSection in section.sections:
		var child_group: Control = group.get_node_or_null(NodePath("Group_%s" % child.id)) as Control
		if child_group == null:
			push_error('Settings demo could not find the screen shake subsection "%s".' % child.id)
			return
		_shake_dependent_controls.append(child_group)
	shake.value_changed.connect(_on_screen_shake_changed)
	_on_screen_shake_changed(shake.get_value())

func _on_screen_shake_changed(value: Variant) -> void:
	if not value is bool:
		push_error("Settings demo expected a boolean screen shake value.")
		return
	for control: Control in _shake_dependent_controls:
		control.visible = value

func _on_show_fps_changed(value: Variant) -> void:
	if _fps_label != null and value is bool:
		_fps_label.visible = value
