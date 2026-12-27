## Headless runtime registry for configured and provider-generated settings.
## This script is installed as the [code]GodecoSettings[/code] autoload by the editor plugin.
extends Node

## Emitted after a runtime setting has been initialized and added to its section.
signal setting_registered(setting: GodecoSetting)
## Emitted after any registered setting changes.
signal setting_changed(setting: GodecoSetting)
## Emitted after configuration, providers, reconciliation, and the initial save attempt complete.
signal initialization_finished()
## Emitted when a manual or automatic save fails.
signal save_failed(error: Error)

const CONFIG_PATH_SETTING: String = "godecosystem/settings/config_path"
const DEFAULT_CONFIG_PATH: String = "res://godeco_settings.config.tres"
const FALLBACK_CONFIG_PATH: String = "res://addons/godeco_settings/default.config.tres"

var _settings_config: GodecoSettingsConfig
var _config_file: ConfigFile = ConfigFile.new()
var _settings: Dictionary[StringName, GodecoSetting] = {}
var _sections: Array[GodecoSettingsSection] = []
var _sections_by_path: Dictionary[StringName, GodecoSettingsSection] = {}
var _keybind_action_claims: Dictionary[StringName, StringName] = {}
var _dirty: bool = false
var _save_timer: Timer
var _initialized: bool = false
var _backup_required: bool = false
var _unreadable_save_path: String = ""
var _batch_depth: int = 0

func _ready() -> void:
	if _settings_config == null:
		var configured_path: Variant = ProjectSettings.get_setting(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
		if not configured_path is String or configured_path.is_empty():
			push_error("GodecoSettings: the configured schema path must be a non-empty resource path string.")
			_finish_initialization()
			return
		var config_path: String = configured_path
		if not ResourceLoader.exists(config_path):
			push_warning("GodecoSettings: configuration not found at '%s'; using '%s'." % [
				config_path, FALLBACK_CONFIG_PATH,
			])
			config_path = FALLBACK_CONFIG_PATH
		_settings_config = load(config_path) as GodecoSettingsConfig
		if _settings_config == null:
			push_error("GodecoSettings: configuration is not a GodecoSettingsConfig: %s" % config_path)
			_finish_initialization()
			return
	_initialize()

## Supplies an isolated configuration before this node enters the SceneTree, primarily for tests.
func configure(settings_config: GodecoSettingsConfig) -> void:
	assert(not is_inside_tree(), "GodecoSettings: configure before adding the controller to the SceneTree.")
	_settings_config = settings_config

## Writes all pending values to the configured [member GodecoSettingsConfig.save_path].
## Returns [constant OK] on success, or an [enum Error] if backup or saving fails.
func save() -> Error:
	if _settings_config == null:
		push_error("GodecoSettings: cannot save without a settings configuration.")
		save_failed.emit(ERR_UNCONFIGURED)
		return ERR_UNCONFIGURED
	if _backup_required:
		var backup_error: Error = _backup_unreadable_save()
		if backup_error != OK:
			push_error("GodecoSettings: could not back up %s (error %d); the original was not overwritten." % [_unreadable_save_path, backup_error])
			save_failed.emit(backup_error)
			return backup_error
		_backup_required = false
		_unreadable_save_path = ""
	var error: Error = _config_file.save(_settings_config.save_path)
	if error != OK:
		push_error("GodecoSettings: failed to save %s (error %d)." % [_settings_config.save_path, error])
		save_failed.emit(error)
	else:
		_dirty = false
	return error

## Immediately writes pending changes, or returns [constant OK] when nothing has changed.
func flush() -> Error:
	return save() if _dirty else OK

## Returns whether registry initialization has completed, including failed initialization.
func is_initialized() -> bool:
	return _initialized

## Returns whether a setting with the full [param path] is registered.
func has_setting(path: StringName) -> bool:
	return _settings.has(path)

## Returns the setting at the full [param path], or [code]null[/code] after reporting an error.
func get_setting(path: StringName) -> GodecoSetting:
	var setting: GodecoSetting = _settings.get(path)
	if setting == null:
		push_error('GodecoSettings: no registered setting "%s".' % path)
	return setting

## Returns settings in section order, including descendants of the selected section.
func get_settings(section_path: StringName = &"") -> Array[GodecoSetting]:
	var settings: Array[GodecoSetting] = []
	if not section_path.is_empty():
		var section: GodecoSettingsSection = get_section(section_path)
		if section == null:
			push_error('GodecoSettings: no section "%s".' % section_path)
			return settings
		return section.get_all_settings()
	for section: GodecoSettingsSection in _sections:
		settings.append_array(section.get_all_settings())
	return settings

## Returns the registered section at the full [param path], or [code]null[/code].
func get_section(path: StringName) -> GodecoSettingsSection:
	return _sections_by_path.get(path)

## Returns a shallow copy of the ordered top-level runtime sections.
func get_sections() -> Array[GodecoSettingsSection]:
	return _sections.duplicate()

## Returns whether every registered setting is at its default.
func is_default() -> bool:
	for section: GodecoSettingsSection in _sections:
		if not section.is_default():
			return false
	return true

## Resets one registered setting to its default value.
func reset_value(path: StringName) -> void:
	var setting: GodecoSetting = get_setting(path)
	if setting != null:
		setting.reset()

## Resets every setting in the section with [param path], including descendants.
func reset_section(path: StringName) -> void:
	for setting: GodecoSetting in get_settings(path):
		setting.reset()

## Resets every registered setting to its default value.
func reset_all() -> void:
	for setting: GodecoSetting in get_settings():
		setting.reset()

func _initialize() -> void:
	var load_error: Error = _config_file.load(_settings_config.save_path)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_warning("GodecoSettings: could not read %s (error %d); using defaults." % [_settings_config.save_path, load_error])
		_backup_required = true
		_unreadable_save_path = _settings_config.save_path
		_config_file = ConfigFile.new()

	var needs_save: bool = false
	var active_sections: Dictionary[int, bool] = {}
	for definition: GodecoSettingsSection in _settings_config.sections:
		needs_save = _register_section(definition, &"", active_sections) or needs_save

	for provider: GodecoSettingsProvider in _settings_config.providers:
		needs_save = _register_provider(provider) or needs_save
	_dirty = needs_save
	if _dirty and _settings_config.auto_save:
		save()
	_finish_initialization()

func _register_section(definition: GodecoSettingsSection, parent_path: StringName, active: Dictionary[int, bool]) -> bool:
	if definition == null:
		push_error('GodecoSettings: section under "%s" is null.' % parent_path)
		return false
	var id: StringName = definition.id
	var path: StringName = _join_path(parent_path, id)
	if active.has(definition.get_instance_id()):
		push_error('GodecoSettings: section "%s" contains a cycle.' % path)
		return false
	if id.is_empty():
		push_error("GodecoSettings: section IDs cannot be empty.")
		return false
	if _sections_by_path.has(path):
		push_error('GodecoSettings: duplicate section ID "%s" under "%s".' % [id, parent_path])
		return false
	active[definition.get_instance_id()] = true
	var section: GodecoSettingsSection = GodecoSettingsSection.new()
	section.id = id
	section.path = path
	if not parent_path.is_empty():
		section.set_parent_section(_sections_by_path[parent_path])
	section.display_name = definition.display_name
	section.description = definition.description
	section.lock_identity()
	if parent_path.is_empty():
		_sections.append(section)
	else:
		_sections_by_path[parent_path].sections.append(section)
	_sections_by_path[path] = section
	var needs_save: bool = false
	var seen_setting_ids: Dictionary[StringName, bool] = {}
	for setting: GodecoSetting in definition.settings:
		if setting == null:
			push_error('GodecoSettings: section "%s" contains a null setting.' % path)
			continue
		if seen_setting_ids.has(setting.id):
			push_error('GodecoSettings: duplicate setting ID "%s" in section "%s".' % [setting.id, path])
			continue
		seen_setting_ids[setting.id] = true
		needs_save = _register(setting, setting.id, section, path) or needs_save
	for child: GodecoSettingsSection in definition.sections:
		needs_save = _register_section(child, path, active) or needs_save
	active.erase(definition.get_instance_id())
	return needs_save

func _register(definition: GodecoSetting, id: StringName, section: GodecoSettingsSection, section_path: StringName) -> bool:
	if definition == null:
		push_error('GodecoSettings: section "%s" contains a null setting.' % section_path)
		return false
	if id.is_empty():
		push_error('GodecoSettings: section "%s" contains an empty setting ID.' % section_path)
		return false
	var setting_path: StringName = _join_path(section_path, id)
	if _settings.has(setting_path):
		push_error('GodecoSettings: duplicate setting ID "%s" in section "%s".' % [id, section_path])
		return false
	var setting: GodecoSetting = definition.duplicate(true) as GodecoSetting
	if setting == null:
		push_error('GodecoSettings: could not duplicate setting "%s".' % setting_path)
		return false
	setting.id = id
	setting.path = setting_path
	setting.set_parent_section(section)
	if setting is GodecoKeybindSetting:
		var keybind: GodecoKeybindSetting = setting as GodecoKeybindSetting
		if _keybind_action_claims.has(keybind.get_action_id()):
			push_error('GodecoSettings: InputMap action "%s" is already managed by "%s".' % [keybind.get_action_id(), _keybind_action_claims[keybind.get_action_id()]])
			return false
	var registration_error: String = setting.get_registration_error()
	if not registration_error.is_empty():
		push_error('GodecoSettings: setting "%s" %s.' % [setting_path, registration_error])
		return false
	registration_error = setting.prepare_runtime()
	if not registration_error.is_empty():
		push_error('GodecoSettings: setting "%s" in section "%s" %s.' % [setting.id, section.id, registration_error])
		return false
	if not setting.is_valid_value(setting.get_default_value()):
		push_error('GodecoSettings: setting "%s" in section "%s" has invalid default value %s.' % [setting.id, section.id, setting.get_default_value()])
		return false

	var has_stored_value: bool = _config_file.has_section_key(section_path, setting.id)
	var stored_value: Variant = _config_file.get_value(section_path, setting.id) if has_stored_value else setting.encode_value(setting.get_default_value())
	var initial_value: Variant = setting.decode_value(stored_value)
	var valid_value: bool = setting.initialize_value(initial_value)
	setting.lock_identity()
	setting.storage_requested.connect(_on_storage_requested.bind(section_path))
	section.settings.append(setting)
	_settings[setting_path] = setting
	if setting is GodecoKeybindSetting:
		var keybind: GodecoKeybindSetting = setting as GodecoKeybindSetting
		_keybind_action_claims[keybind.get_action_id()] = setting_path
	setting_registered.emit(setting)

	var normalized_value: Variant = setting.get_value()
	var encoded_value: Variant = setting.encode_value(normalized_value)
	var was_normalized: bool = typeof(stored_value) != typeof(encoded_value) or stored_value != encoded_value
	if setting is GodecoKeybindSetting:
		was_normalized = not setting.values_equal(stored_value, encoded_value)
	if not setting.should_store_value(normalized_value):
		if has_stored_value:
			_config_file.erase_section_key(section_path, setting.id)
		return has_stored_value
	if not has_stored_value or not valid_value or was_normalized:
		if not valid_value:
			push_warning('GodecoSettings: invalid stored value for "%s"; restored its default.' % setting.id)
		_config_file.set_value(section_path, setting.id, encoded_value)
		return true
	return false

func _register_provider(provider: GodecoSettingsProvider) -> bool:
	if provider == null:
		push_error("GodecoSettings: configuration contains a null provider.")
		return false
	if provider.section_id.is_empty():
		push_error('GodecoSettings: provider "%s" has no section ID.' % provider.id)
		return false
	var section: GodecoSettingsSection = _get_or_create_section(provider.section_id)
	if section == null:
		return false
	var needs_save: bool = false
	var definitions: Array[GodecoSetting] = provider.get_setting_definitions()
	var seen_ids: Dictionary[StringName, bool] = {}
	for definition: GodecoSetting in definitions:
		if definition == null:
			push_error('GodecoSettings: provider "%s" returned a null setting.' % provider.id)
			continue
		var id: StringName = definition.id
		if id.is_empty():
			push_error('GodecoSettings: provider "%s" returned a setting with an empty ID.' % provider.id)
			continue
		if seen_ids.has(id):
			push_error('GodecoSettings: provider "%s" returned duplicate setting ID "%s".' % [provider.id, id])
			continue
		seen_ids[id] = true
		if _settings.has(_join_path(provider.section_id, id)):
			continue
		if definition is GodecoKeybindSetting:
			var keybind: GodecoKeybindSetting = definition as GodecoKeybindSetting
			var action: StringName = keybind.action_id if not keybind.action_id.is_empty() else id
			if _keybind_action_claims.has(action):
				continue
		needs_save = _register(definition, id, section, provider.section_id) or needs_save
	return needs_save

func _get_or_create_section(id: StringName) -> GodecoSettingsSection:
	var section: GodecoSettingsSection = get_section(id)
	if section != null:
		return section
	if String(id).contains(".") or String(id).contains("\\"):
		push_error('GodecoSettings: provider section "%s" must already exist when it is nested or escaped.' % id)
		return null
	section = GodecoSettingsSection.new()
	section.id = id
	section.path = id
	section.lock_identity()
	_sections.append(section)
	_sections_by_path[id] = section
	return section

func _store_setting(setting: GodecoSetting, _is_reset: bool, section_id: StringName) -> void:
	var storage_changed: bool = false
	if not setting.should_store_value(setting.get_value()):
		if _config_file.has_section_key(section_id, setting.id):
			_config_file.erase_section_key(section_id, setting.id)
			storage_changed = true
	else:
		var encoded_value: Variant = setting.encode_value(setting.get_value())
		var has_stored_value: bool = _config_file.has_section_key(section_id, setting.id)
		if has_stored_value:
			var previous_value: Variant = _config_file.get_value(section_id, setting.id)
			storage_changed = typeof(previous_value) != typeof(encoded_value) or previous_value != encoded_value
		else:
			storage_changed = true
		if storage_changed:
			_config_file.set_value(section_id, setting.id, encoded_value)
	if not storage_changed:
		return
	_dirty = true
	if _settings_config.auto_save and _batch_depth == 0:
		_schedule_save()

func begin_batch() -> void:
	_batch_depth += 1
	if _save_timer != null:
		_save_timer.stop()

func end_batch() -> void:
	if _batch_depth <= 0:
		push_error("GodecoSettings: cannot end a batch that was not started.")
		return
	_batch_depth -= 1
	if _batch_depth == 0 and _dirty and _settings_config.auto_save:
		_schedule_save()

func _on_storage_requested(setting: GodecoSetting, is_reset: bool, section_path: StringName) -> void:
	_store_setting(setting, is_reset, section_path)
	var section: GodecoSettingsSection = setting.parent_section
	if section != null:
		section.notify_setting_changed(setting)
	setting_changed.emit(setting)

func _schedule_save() -> void:
	if _settings_config.auto_save_delay <= 0.0:
		save()
		return
	if _save_timer == null:
		_save_timer = Timer.new()
		_save_timer.one_shot = true
		_save_timer.timeout.connect(_on_save_timeout)
		add_child(_save_timer)
	_save_timer.start(_settings_config.auto_save_delay)

func _on_save_timeout() -> void:
	if _settings_config != null and _settings_config.auto_save:
		flush()

func _exit_tree() -> void:
	if _dirty and _settings_config != null and _settings_config.auto_save:
		save()

func _join_path(parent: StringName, id: StringName) -> StringName:
	var component: String = String(id).replace("\\", "\\\\").replace(".", "\\.")
	return StringName(component if parent.is_empty() else "%s.%s" % [parent, component])

func _backup_unreadable_save() -> Error:
	var original_path: String = ProjectSettings.globalize_path(_unreadable_save_path)
	var backup_path: String = original_path + ".backup"
	var suffix: int = 1
	while FileAccess.file_exists(backup_path) or DirAccess.dir_exists_absolute(backup_path):
		backup_path = "%s.backup.%d" % [original_path, suffix]
		suffix += 1
	var error: Error = DirAccess.copy_absolute(original_path, backup_path)
	if error == OK:
		push_warning("GodecoSettings: backed up unreadable settings to %s." % backup_path)
	return error

func _finish_initialization() -> void:
	_initialized = true
	initialization_finished.emit()
