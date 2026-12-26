extends SceneTree

## Verifies delayed autosave batching (writes land after auto_save_delay, not immediately)
## and that failed saves stay dirty so a later flush()/retry can succeed.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
const SAVE_PATH: String = "user://god-settings-delay-probe.cfg"
const RETRY_PATH: String = "user://god-settings-retry-probe.cfg"

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_remove_file()
	var setting: GodBoolSetting = GodBoolSetting.new()
	setting.id = &"enabled"
	var section: GodSettingsSection = GodSettingsSection.new()
	section.id = &"general"
	section.settings.assign([setting])
	var config: GodSettingsConfig = GodSettingsConfig.new()
	config.save_path = SAVE_PATH
	config.auto_save_delay = 0.05
	config.sections.assign([section])
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)

	controller.get_setting(&"enabled").set_value(true)
	var before_delay: ConfigFile = ConfigFile.new()
	before_delay.load(SAVE_PATH)
	_check(before_delay.get_value("general", "enabled") == false, "delayed autosave does not write immediately")
	await create_timer(0.1).timeout
	var after_delay: ConfigFile = ConfigFile.new()
	after_delay.load(SAVE_PATH)
	_check(after_delay.get_value("general", "enabled") == true, "delayed autosave flushes the latest value")

	var retry_config: GodSettingsConfig = config.duplicate(true)
	retry_config.auto_save = false
	retry_config.save_path = "user://missing-god-settings-directory/probe.cfg"
	var retry_controller: Node = SETTINGS_SCRIPT.new()
	retry_controller.configure(retry_config)
	root.add_child(retry_controller)
	_check(retry_controller.save() != OK, "save failures are returned to callers")
	_check(retry_controller.get_diagnostics().any(func(item: GodSettingsDiagnostic) -> bool: return item.code == &"save_failed"), "save failures produce structured diagnostics")
	retry_config.save_path = RETRY_PATH
	_check(retry_controller.flush() == OK and FileAccess.file_exists(RETRY_PATH), "failed saves remain dirty and can be retried")

	controller.free()
	retry_controller.free()
	_remove_file()
	if FileAccess.file_exists(RETRY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RETRY_PATH))
	if _failures.is_empty():
		print("God Settings save delay probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _remove_file() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)