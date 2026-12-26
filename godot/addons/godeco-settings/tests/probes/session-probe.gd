extends SceneTree

const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_path: String = "user://godeco-settings-session-%d.cfg" % OS.get_process_id()
	var missing_directory: String = "user://missing-godeco-session-directory-%d" % OS.get_process_id()
	if FileAccess.file_exists(save_path) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(missing_directory)):
		push_error("Session probe fixture already exists: %s" % save_path)
		quit(1)
		return
	var enabled: GodecoBoolSetting = GodecoBoolSetting.new()
	enabled.id = &"enabled"
	var child: GodecoSettingsSection = GodecoSettingsSection.new()
	child.id = &"child"
	child.settings.append(enabled)
	var parent: GodecoSettingsSection = GodecoSettingsSection.new()
	parent.id = &"parent"
	parent.sections.append(child)
	var config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	config.sections.append(parent)
	config.auto_save = false
	config.save_path = save_path
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)
	var session: GodecoSettingsSession = GodecoSettingsSession.new()
	session.configure(controller)
	var draft: GodecoSetting = session.get_setting(&"parent.child.enabled")
	var active: GodecoSetting = controller.get_setting(&"parent.child.enabled")
	var discovered: Array[GodecoSetting] = session.get_settings(&"parent")
	_check(discovered.size() == 1 and discovered[0] == draft and discovered[0].parent_section == session.get_section(&"parent.child"), "session discovery returns settings and their parent sections")
	discovered.clear()
	_check(session.get_settings().size() == 1, "session discovery returns an independent array")
	var sections: Array[GodecoSettingsSection] = session.get_sections()
	sections.clear()
	_check(session.get_sections().size() == 1, "session section discovery returns an independent array")
	var parent_notifications: Array[GodecoSetting] = []
	session.get_section(&"parent").setting_changed.connect(func(changed: GodecoSetting) -> void: parent_notifications.append(changed))
	draft.set_value(true)
	_check(active.get_value() == false, "drafts do not apply before saving")
	_check(draft.is_modified() and not draft.is_default() and draft.parent_section.is_modified(), "setting and section track changes independently of defaults")
	_check(parent_notifications.size() == 1 and parent_notifications[0] == draft, "nested changes notify their ancestors")
	config.save_path = missing_directory + "/settings.cfg"
	_check(session.apply() != OK and active.get_value() == false and draft.is_modified(), "failed saves restore active values and preserve the draft")
	config.save_path = save_path
	_check(session.apply() == OK and active.get_value() == true and not session.is_modified(), "successful Apply persists and advances the baseline")
	draft.reset()
	_check(draft.is_modified() and draft.is_default(), "resetting to default is distinct from undoing changes")
	session.undo_section(&"parent")
	_check(not draft.is_modified() and draft.get_value() == true, "section undo restores the applied value")
	active.set_value(false)
	_check(session.has_conflicts() and session.apply() == ERR_BUSY, "external changes block Apply")
	session.close()

	config.auto_save = true
	var automatic: GodecoSettingsSession = GodecoSettingsSession.new()
	automatic.configure(controller, true)
	var automatic_draft: GodecoSetting = automatic.get_setting(&"parent.child.enabled")
	automatic_draft.set_value(true)
	_check(active.get_value() == true and automatic.is_modified(), "automatic sessions apply edits while retaining their baseline")
	automatic.undo_all()
	_check(active.get_value() == false and not automatic.is_modified(), "automatic undo restores the opening value")
	_check(controller.flush() == OK, "automatic changes can be flushed")
	automatic.close()
	controller.free()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if _failures.is_empty():
		print("Godeco Settings session probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
