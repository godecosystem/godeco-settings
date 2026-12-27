## An isolated editing session over a configured GodecoSettings controller.
class_name GodecoSettingsSession
extends RefCounted

signal setting_changed(setting: GodecoSetting)
signal conflict_changed()

var _controller: Node
var _sections: Array[GodecoSettingsSection] = []
var _sections_by_path: Dictionary[StringName, GodecoSettingsSection] = {}
var _settings: Dictionary[StringName, GodecoSetting] = {}
var _expected: Dictionary[StringName, Variant] = {}
var _conflicts: Dictionary[StringName, bool] = {}
var _automatic: bool = false
var _writing: bool = false
var _configured: bool = false

## Capture an isolated snapshot. Automatic sessions apply each edit immediately.
func configure(controller: Node, automatic: bool = false) -> Error:
	if _configured or controller == null or not controller.is_initialized():
		push_error("GodecoSettingsSession: configure once with an initialized settings controller.")
		return ERR_UNCONFIGURED
	_configured = true
	_controller = controller
	_automatic = automatic
	var source_sections: Array[GodecoSettingsSection] = controller.get_sections()
	for source: GodecoSettingsSection in source_sections:
		var section: GodecoSettingsSection = _copy_section(source, null)
		if section == null:
			close()
			return ERR_CANT_CREATE
		_sections.append(section)
	_controller.setting_changed.connect(_on_controller_changed)
	return OK

func close() -> void:
	if is_instance_valid(_controller) and _controller.setting_changed.is_connected(_on_controller_changed):
		_controller.setting_changed.disconnect(_on_controller_changed)
	for setting: GodecoSetting in _settings.values():
		setting._edits_blocked = true
	_controller = null

## Returns a shallow copy of the ordered top-level session sections.
func get_sections() -> Array[GodecoSettingsSection]:
	return _sections.duplicate()

func get_section(path: StringName) -> GodecoSettingsSection:
	return _sections_by_path.get(path)

func get_setting(path: StringName) -> GodecoSetting:
	var setting: GodecoSetting = _settings.get(path)
	if setting == null:
		push_error('GodecoSettingsSession: no setting "%s".' % path)
	return setting

## Returns session settings in section order, including descendants.
func get_settings(section_path: StringName = &"") -> Array[GodecoSetting]:
	var result: Array[GodecoSetting] = []
	if not section_path.is_empty():
		var section: GodecoSettingsSection = get_section(section_path)
		if section == null:
			push_error('GodecoSettingsSession: no section "%s".' % section_path)
			return result
		return section.get_all_settings()
	for section: GodecoSettingsSection in _sections:
		result.append_array(section.get_all_settings())
	return result

func is_default() -> bool:
	for section: GodecoSettingsSection in _sections:
		if not section.is_default():
			return false
	return true

func is_modified() -> bool:
	for section: GodecoSettingsSection in _sections:
		if section.is_modified():
			return true
	return false

func has_conflicts() -> bool:
	return not _conflicts.is_empty()

func is_automatic() -> bool:
	return _automatic

func reset_value(path: StringName) -> void:
	var setting: GodecoSetting = get_setting(path)
	if setting != null:
		setting.reset()

func reset_section(path: StringName) -> void:
	for setting: GodecoSetting in get_settings(path):
		setting.reset()

func reset_all() -> void:
	for setting: GodecoSetting in _settings.values():
		setting.reset()

func undo_section(path: StringName) -> void:
	for setting: GodecoSetting in get_settings(path):
		setting.undo()

func undo_all() -> void:
	for setting: GodecoSetting in _settings.values():
		setting.undo()

## Apply the draft and save. On save failure, restore the previous active values.
func apply() -> Error:
	if not is_instance_valid(_controller):
		push_error("GodecoSettingsSession: the settings controller is no longer available.")
		return ERR_UNCONFIGURED
	if has_conflicts():
		push_error("GodecoSettingsSession: settings changed outside this session; reopen it before applying.")
		return ERR_BUSY
	for path: StringName in _settings:
		var active: GodecoSetting = _controller.get_setting(path)
		if not active.values_equal(active.get_value(), _expected[path]):
			_mark_conflict(path)
			push_error('GodecoSettingsSession: active setting "%s" changed outside this session.' % path)
			return ERR_BUSY
	var previous: Dictionary[StringName, Variant] = {}
	var written: Dictionary[StringName, Variant] = {}
	_writing = true
	_controller.begin_batch()
	for path: StringName in _settings:
		var draft: GodecoSetting = _settings[path]
		var active: GodecoSetting = _controller.get_setting(path)
		if not active.values_equal(active.get_value(), _expected[path]):
			_mark_conflict(path)
			_restore_active(previous, written)
			_controller.end_batch()
			_writing = false
			return ERR_BUSY
		previous[path] = active.copy_value(active.get_value())
		written[path] = draft.copy_value(draft.get_value())
		if not active.set_value(draft.copy_value(written[path])):
			written[path] = active.copy_value(active.get_value())
			_restore_active(previous, written)
			_controller.end_batch()
			_writing = false
			return ERR_INVALID_DATA
	for path: StringName in written:
		var active: GodecoSetting = _controller.get_setting(path)
		if not active.values_equal(active.get_value(), written[path]):
			_mark_conflict(path)
			_restore_active(previous, written)
			_controller.end_batch()
			_writing = false
			return ERR_BUSY
	var error: Error = _controller.save()
	if error != OK:
		_restore_active(previous, written)
		_controller.end_batch()
		_writing = false
		return error
	_controller.end_batch()
	_writing = false
	for setting: GodecoSetting in _settings.values():
		_expected[setting.path] = setting.copy_value(setting.get_value())
		setting.set_session_baseline(setting.get_value())
		_notify(setting)
	return OK

func _restore_active(values: Dictionary[StringName, Variant], written: Dictionary[StringName, Variant]) -> void:
	for path: StringName in values:
		var active: GodecoSetting = _controller.get_setting(path)
		if not active.values_equal(active.get_value(), written[path]):
			_mark_conflict(path)
		elif not active.set_value(active.copy_value(values[path])):
			push_error('GodecoSettingsSession: could not restore active setting "%s".' % path)
		_expected[path] = active.copy_value(active.get_value())

func _copy_section(source: GodecoSettingsSection, parent: GodecoSettingsSection) -> GodecoSettingsSection:
	var section: GodecoSettingsSection = GodecoSettingsSection.new()
	section.id = source.id
	section.path = source.path
	section.display_name = source.display_name
	section.description = source.description
	section.set_parent_section(parent)
	section.lock_identity()
	_sections_by_path[section.path] = section
	for active: GodecoSetting in source.settings:
		var draft: GodecoSetting = active.duplicate(true) as GodecoSetting
		if draft == null:
			push_error('GodecoSettingsSession: could not duplicate setting "%s".' % active.path)
			return null
		draft.id = active.id
		draft.path = active.path
		draft.set_parent_section(section)
		draft._is_draft = true
		active.copy_runtime_to(draft)
		draft._value = active.copy_value(active.get_value())
		draft.set_session_baseline(draft._value)
		draft.lock_identity()
		section.settings.append(draft)
		_settings[draft.path] = draft
		_expected[draft.path] = active.copy_value(active.get_value())
		draft.storage_requested.connect(_on_draft_changed)
	for child: GodecoSettingsSection in source.sections:
		var copy: GodecoSettingsSection = _copy_section(child, section)
		if copy == null:
			return null
		section.sections.append(copy)
	return section

func _on_draft_changed(setting: GodecoSetting, _is_reset: bool) -> void:
	if _automatic and has_conflicts():
		push_error("GodecoSettingsSession: automatic edit was not applied because the session has conflicts.")
	elif _automatic and is_instance_valid(_controller):
		var active: GodecoSetting = _controller.get_setting(setting.path)
		_writing = true
		if not active.set_value(setting.copy_value(setting.get_value())):
			push_error('GodecoSettingsSession: active setting "%s" rejected the draft value.' % setting.path)
		_expected[setting.path] = active.copy_value(active.get_value())
		_writing = false
	_notify(setting)

func _on_controller_changed(active: GodecoSetting) -> void:
	if _writing or not _expected.has(active.path):
		return
	var was_conflicted: bool = _conflicts.has(active.path)
	if active.values_equal(active.get_value(), _expected[active.path]):
		_conflicts.erase(active.path)
	else:
		_conflicts[active.path] = true
	if was_conflicted != _conflicts.has(active.path):
		if _automatic:
			for setting: GodecoSetting in _settings.values():
				setting._edits_blocked = has_conflicts()
		conflict_changed.emit()

func _mark_conflict(path: StringName) -> void:
	if _conflicts.has(path):
		return
	_conflicts[path] = true
	if _automatic:
		for setting: GodecoSetting in _settings.values():
			setting._edits_blocked = true
	conflict_changed.emit()

func _notify(setting: GodecoSetting) -> void:
	var section: GodecoSettingsSection = setting.parent_section
	if section != null:
		section.notify_setting_changed(setting)
	setting_changed.emit(setting)
