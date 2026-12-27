extends SceneTree

## Verifies delayed autosave batching (writes land after auto_save_delay, not immediately)
## and that failed saves stay dirty so a later flush()/retry can succeed.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco_settings/scripts/core/settings.gd")
const SAVE_PATH: String = "user://god-settings-delay-probe.cfg"
const RETRY_PATH: String = "user://god-settings-retry-probe.cfg"
const RECOVERY_PATH: String = "user://god-settings-recovery-probe.cfg"
const FAILED_BACKUP_PATH: String = "user://god-settings-failed-backup-probe.cfg"
const INVALID_VALUE_PATH: String = "user://god-settings-invalid-value-probe.cfg"
const CORRUPT_CONTENT: String = "[invalid\n"

class GodecoBackupFailureSettings:
	extends "res://addons/godeco_settings/scripts/core/settings.gd"

	var fail_backup: bool = true

	func _backup_unreadable_save() -> Error:
		return ERR_CANT_CREATE if fail_backup else super()

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_remove_file()
	var setting: GodecoBoolSetting = GodecoBoolSetting.new()
	setting.id = &"enabled"
	var section: GodecoSettingsSection = GodecoSettingsSection.new()
	section.id = &"general"
	section.settings.append(setting)
	var config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	config.save_path = SAVE_PATH
	config.auto_save = true
	config.auto_save_delay = 0.05
	config.sections.append(section)
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)

	controller.get_setting(&"general.enabled").set_value(true)
	var before_delay: ConfigFile = ConfigFile.new()
	before_delay.load(SAVE_PATH)
	_check(before_delay.get_value("general", "enabled") == false, "delayed autosave does not write immediately")
	await create_timer(0.1).timeout
	var after_delay: ConfigFile = ConfigFile.new()
	after_delay.load(SAVE_PATH)
	_check(after_delay.get_value("general", "enabled") == true, "delayed autosave flushes the latest value")

	controller.get_setting(&"general.enabled").set_value(false)
	config.auto_save = false
	await create_timer(0.1).timeout
	var after_disabling: ConfigFile = ConfigFile.new()
	_check(after_disabling.load(SAVE_PATH) == OK and after_disabling.get_value("general", "enabled") == true, "disabling autosave cancels a pending write")
	controller.free()
	var after_exit: ConfigFile = ConfigFile.new()
	_check(after_exit.load(SAVE_PATH) == OK and after_exit.get_value("general", "enabled") == true, "shutdown does not save when autosave is disabled")
	config.auto_save = true

	var retry_config: GodecoSettingsConfig = config.duplicate(true)
	retry_config.auto_save = false
	retry_config.save_path = "user://missing-god-settings-directory/probe.cfg"
	var retry_controller: Node = SETTINGS_SCRIPT.new()
	var save_errors: Array[int] = []
	retry_controller.save_failed.connect(func(error: Error) -> void: save_errors.append(error))
	retry_controller.configure(retry_config)
	root.add_child(retry_controller)
	var save_error: Error = retry_controller.save()
	_check(save_error != OK, "save failures are returned to callers")
	_check(save_errors.size() == 1 and save_errors[0] == save_error, "save failures emit their error")
	retry_config.save_path = RETRY_PATH
	_check(retry_controller.flush() == OK and FileAccess.file_exists(RETRY_PATH), "failed saves remain dirty and can be retried")

	_check_recovery(config)
	_check_backup_failure(config)
	_check_invalid_value(config)

	retry_controller.free()
	_remove_file()
	if FileAccess.file_exists(RETRY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RETRY_PATH))
	if _failures.is_empty():
		print("Godeco Settings save delay probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _remove_file() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func _check_recovery(source_config: GodecoSettingsConfig) -> void:
	var path: String = RECOVERY_PATH.trim_suffix(".cfg") + "-%d.cfg" % OS.get_process_id()
	if not _paths_available(PackedStringArray([path, path + ".backup", path + ".backup.1"])):
		return
	if not _write_text(path, CORRUPT_CONTENT):
		return
	if not _write_text(path + ".backup", "existing backup"):
		_remove_path(path)
		return
	var config: GodecoSettingsConfig = source_config.duplicate(true)
	config.save_path = path
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)
	_check(controller.get_setting(&"general.enabled").get_value() == false, "an unreadable save uses defaults")
	_check(FileAccess.get_file_as_string(path + ".backup") == "existing backup", "recovery preserves an existing backup")
	_check(FileAccess.get_file_as_string(path + ".backup.1") == CORRUPT_CONTENT, "recovery backs up the original before saving")
	var recovered: ConfigFile = ConfigFile.new()
	_check(recovered.load(path) == OK and recovered.get_value("general", "enabled") == false, "recovery writes a valid default save")
	controller.free()
	_remove_path(path)
	_remove_path(path + ".backup")
	_remove_path(path + ".backup.1")

func _check_backup_failure(source_config: GodecoSettingsConfig) -> void:
	var path: String = FAILED_BACKUP_PATH.trim_suffix(".cfg") + "-%d.cfg" % OS.get_process_id()
	if not _paths_available(PackedStringArray([path, path + ".backup"])):
		return
	if not _write_text(path, CORRUPT_CONTENT):
		return
	var config: GodecoSettingsConfig = source_config.duplicate(true)
	config.save_path = path
	var controller: Node = GodecoBackupFailureSettings.new()
	var save_errors: Array[int] = []
	controller.save_failed.connect(func(error: Error) -> void: save_errors.append(error))
	controller.configure(config)
	root.add_child(controller)
	_check(controller.get_setting(&"general.enabled").get_value() == false, "backup failure still permits defaults in memory")
	_check(save_errors.size() == 1 and save_errors[0] == ERR_CANT_CREATE, "automatic backup failure emits a save error")
	_check(FileAccess.get_file_as_string(path) == CORRUPT_CONTENT, "failed backup does not overwrite the original")
	_check(controller.save() == ERR_CANT_CREATE, "explicit saves remain blocked after backup failure")
	controller.free()
	_check(FileAccess.get_file_as_string(path) == CORRUPT_CONTENT, "shutdown does not overwrite a file whose backup failed")
	config.auto_save = false
	var retry_controller: GodecoBackupFailureSettings = GodecoBackupFailureSettings.new()
	retry_controller.configure(config)
	root.add_child(retry_controller)
	retry_controller.fail_backup = false
	_check(retry_controller.flush() == OK, "a failed backup can be retried")
	_check(FileAccess.get_file_as_string(path + ".backup") == CORRUPT_CONTENT, "a successful retry preserves the unreadable file")
	retry_controller.free()
	_remove_path(path)
	_remove_path(path + ".backup")

func _check_invalid_value(source_config: GodecoSettingsConfig) -> void:
	var path: String = INVALID_VALUE_PATH.trim_suffix(".cfg") + "-%d.cfg" % OS.get_process_id()
	if not _paths_available(PackedStringArray([path])):
		return
	var initial: ConfigFile = ConfigFile.new()
	initial.set_value("general", "enabled", "invalid")
	initial.set_value("extra", "keep", "preserved")
	if initial.save(path) != OK:
		_check(false, "could not write fixture %s" % path)
		return
	var config: GodecoSettingsConfig = source_config.duplicate(true)
	config.save_path = path
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)
	var recovered: ConfigFile = ConfigFile.new()
	_check(controller.get_setting(&"general.enabled").get_value() == false, "an invalid value falls back to its default")
	_check(recovered.load(path) == OK and recovered.get_value("general", "enabled") == false, "an invalid value is repaired")
	_check(recovered.get_value("extra", "keep") == "preserved", "repairing an invalid value preserves unrelated saved data")
	controller.free()
	_remove_path(path)

func _paths_available(paths: PackedStringArray) -> bool:
	for path: String in paths:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
			_check(false, "fixture path already exists: %s" % path)
			return false
	return true

func _write_text(path: String, contents: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "could not write fixture %s" % path)
		return false
	file.store_string(contents)
	return true

func _remove_path(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)