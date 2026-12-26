## Headless runtime registry for configured and provider-generated settings.
## This script is installed as the [code]GodSettings[/code] autoload by the editor plugin.
extends Node

## Emitted after a runtime setting has been initialized and added to its section.
signal setting_registered(setting: GodSetting)
## Emitted after configuration, providers, reconciliation, and the initial save attempt complete.
signal initialization_finished(diagnostics: Array[GodSettingsDiagnostic])

const CONFIG_PATH_SETTING: String = "god_settings/config_path"
const DEFAULT_CONFIG_PATH: String = "res://settings_config.tres"

var _settings_config: GodSettingsConfig
var _config_file: ConfigFile = ConfigFile.new()
var _settings: Dictionary[StringName, GodSetting] = {}
var _sections: Array[GodSettingsSection] = []
var _setting_id_claims: Dictionary[StringName, StringName] = {}
var _section_id_claims: Dictionary[StringName, StringName] = {}
var _dirty: bool = false
var _save_timer: Timer
var _diagnostics: Array[GodSettingsDiagnostic] = []
var _initialized: bool = false

func _ready() -> void:
	if _settings_config == null:
		var config_path: String = ProjectSettings.get_setting(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
		_settings_config = load(config_path) as GodSettingsConfig
		if _settings_config == null:
			_report_error(&"invalid_config", "GodSettings: '%s' does not reference a GodSettingsConfig: %s" % [CONFIG_PATH_SETTING, config_path])
			_finish_initialization()
			return
	_initialize()

## Supplies an isolated configuration before this node enters the SceneTree, primarily for tests.
func configure(settings_config: GodSettingsConfig) -> void:
	assert(not is_inside_tree(), "GodSettings: configure before adding the controller to the SceneTree.")
	_settings_config = settings_config

## Writes all pending values to the configured [member GodSettingsConfig.save_path].
## Returns the [enum Error] produced by [method ConfigFile.save].
func save() -> Error:
	if _settings_config == null:
		return ERR_UNCONFIGURED
	var error: Error = _config_file.save(_settings_config.save_path)
	if error != OK:
		_report_error(&"save_failed", "GodSettings: failed to save %s (error %d)." % [_settings_config.save_path, error])
	else:
		_dirty = false
	return error

## Immediately writes pending changes, or returns [constant OK] when nothing has changed.
func flush() -> Error:
	return save() if _dirty else OK

## Returns a snapshot of issues reported by this registry instance.
func get_diagnostics() -> Array[GodSettingsDiagnostic]:
	return _diagnostics.duplicate()

## Returns whether registry initialization has completed, including failed initialization.
func is_initialized() -> bool:
	return _initialized

## Returns whether a setting with [param id] is registered.
func has_setting(id: StringName) -> bool:
	return _settings.has(id)

## Returns the registered setting with [param id], or [code]null[/code] after reporting an error.
func get_setting(id: StringName) -> GodSetting:
	var setting: GodSetting = _settings.get(id)
	if setting == null:
		push_error('GodSettings: no registered setting "%s".' % id)
	return setting

## Returns settings from one section, or every setting in section order when [param section_id] is empty.
func get_settings(section_id: StringName = &"") -> Array[GodSetting]:
	if not section_id.is_empty():
		var section: GodSettingsSection = get_section(section_id)
		return section.settings.duplicate() if section != null else []
	var settings: Array[GodSetting] = []
	for section: GodSettingsSection in _sections:
		settings.append_array(section.settings)
	return settings

## Returns the registered section with [param id], or [code]null[/code] when it does not exist.
func get_section(id: StringName) -> GodSettingsSection:
	for section: GodSettingsSection in _sections:
		if section.id == id:
			return section
	return null

## Returns a shallow copy of the ordered runtime sections.
func get_sections() -> Array[GodSettingsSection]:
	return _sections.duplicate()

## Resets one registered setting to its default value.
func reset_value(id: StringName) -> void:
	var setting: GodSetting = get_setting(id)
	if setting != null:
		setting.reset()

## Resets every setting in the section with [param id].
func reset_section(id: StringName) -> void:
	for setting: GodSetting in get_settings(id):
		setting.reset()

## Resets every registered setting to its default value.
func reset_all() -> void:
	for setting: GodSetting in get_settings():
		setting.reset()

func _initialize() -> void:
	var load_error: Error = _config_file.load(_settings_config.save_path)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		_report_warning(&"unreadable_save", "GodSettings: config file was unreadable (error %d), starting fresh." % load_error)
		_config_file = ConfigFile.new()

	var needs_save: bool = false
	for definition: GodSettingsSection in _settings_config.sections:
		if not _is_valid_section(definition):
			continue
		var section: GodSettingsSection = GodSettingsSection.new()
		section.id = definition.id
		section.legacy_ids = definition.legacy_ids.duplicate()
		section.display_name = definition.display_name
		section.description = definition.description
		_sections.append(section)
		for setting_definition: GodSetting in definition.settings:
			needs_save = _register(setting_definition, section) or needs_save

	for provider: GodSettingsProvider in _settings_config.providers:
		needs_save = _register_provider(provider) or needs_save
	_dirty = needs_save
	if _dirty and _settings_config.auto_save:
		save()
	_finish_initialization()

func _register(definition: GodSetting, section: GodSettingsSection, provider_id: StringName = &"") -> bool:
	if definition == null:
		_report_error(&"null_setting", 'GodSettings: section "%s" contains a null setting.' % section.id, section.id, &"", provider_id)
		return false
	if definition.id.is_empty():
		_report_error(&"missing_setting_id", 'GodSettings: section "%s" contains a setting without an ID.' % section.id, section.id, &"", provider_id)
		return false
	var claimed_ids: Array[StringName] = _collect_ids(definition.id, definition.legacy_ids)
	for claimed_id: StringName in claimed_ids:
		if claimed_id.is_empty():
			_report_error(&"empty_setting_alias", 'GodSettings: setting "%s" contains an empty legacy ID.' % definition.id, section.id, definition.id, provider_id)
			return false
		if claimed_ids.count(claimed_id) > 1 or _setting_id_claims.has(claimed_id):
			_report_error(&"duplicate_setting_alias", 'GodSettings: setting "%s" claims duplicate ID or alias "%s".' % [definition.id, claimed_id], section.id, definition.id, provider_id)
			return false
	var registration_error: String = definition._get_registration_error()
	if not registration_error.is_empty():
		_report_error(&"invalid_definition", 'GodSettings: setting "%s" in section "%s" %s.' % [definition.id, section.id, registration_error], section.id, definition.id, provider_id)
		return false

	var setting: GodSetting = definition.duplicate(true) as GodSetting
	registration_error = setting._prepare_runtime()
	if not registration_error.is_empty():
		_report_error(&"runtime_preparation_failed", 'GodSettings: setting "%s" in section "%s" %s.' % [setting.id, section.id, registration_error], section.id, setting.id, provider_id)
		return false
	if not setting._is_valid(setting.get_default_value()):
		_report_error(&"invalid_default", 'GodSettings: setting "%s" in section "%s" has invalid default value %s.' % [setting.id, section.id, setting.get_default_value()], section.id, setting.id, provider_id)
		return false

	var stored_location: Dictionary = _find_stored_location(section, setting)
	var has_stored_value: bool = not stored_location.is_empty()
	var stored_section_id: StringName = stored_location.get("section_id", section.id)
	var stored_setting_id: StringName = stored_location.get("setting_id", setting.id)
	var stored_value: Variant = _config_file.get_value(stored_section_id, stored_setting_id) if has_stored_value else setting._encode_value(setting.get_default_value())
	var initial_value: Variant = setting._decode_value(stored_value)
	var valid_value: bool = setting._initialize_value(initial_value)
	setting._lock_identity()
	setting.storage_requested.connect(_store_setting.bind(section.id))
	section.settings.append(setting)
	_settings[setting.id] = setting
	for claimed_id: StringName in claimed_ids:
		_setting_id_claims[claimed_id] = setting.id
	setting_registered.emit(setting)

	var normalized_value: Variant = setting.get_value()
	var encoded_value: Variant = setting._encode_value(normalized_value)
	var used_legacy_key: bool = has_stored_value and (stored_section_id != section.id or stored_setting_id != setting.id)
	var was_normalized: bool = typeof(stored_value) != typeof(encoded_value) or stored_value != encoded_value
	if not setting._should_store_value(normalized_value):
		if has_stored_value:
			_config_file.erase_section_key(stored_section_id, stored_setting_id)
		return has_stored_value
	if not has_stored_value or not valid_value or was_normalized or used_legacy_key:
		if not valid_value:
			push_warning('GodSettings: invalid stored value for "%s"; restored its default.' % setting.id)
		_config_file.set_value(section.id, setting.id, encoded_value)
		if used_legacy_key:
			_config_file.erase_section_key(stored_section_id, stored_setting_id)
		return true
	return false

func _find_stored_location(section: GodSettingsSection, setting: GodSetting) -> Dictionary:
	var section_ids: Array[StringName] = [section.id]
	for legacy_id: String in section.legacy_ids:
		section_ids.append(StringName(legacy_id))
	var setting_ids: Array[StringName] = [setting.id]
	for legacy_id: String in setting.legacy_ids:
		setting_ids.append(StringName(legacy_id))
	for section_id: StringName in section_ids:
		for setting_id: StringName in setting_ids:
			if _config_file.has_section_key(section_id, setting_id):
				return {"section_id": section_id, "setting_id": setting_id}
	return {}

func _register_provider(provider: GodSettingsProvider) -> bool:
	if provider == null:
		_report_error(&"null_provider", "GodSettings: configuration contains a null provider.")
		return false
	if provider.section_id.is_empty():
		_report_error(&"missing_provider_section", 'GodSettings: provider "%s" has no section ID.' % provider.id, &"", &"", provider.id)
		return false
	var section: GodSettingsSection = _get_or_create_section(provider.section_id)
	var needs_save: bool = false
	for definition: GodSetting in provider.get_setting_definitions():
		if definition != null and _settings.has(definition.id):
			continue
		needs_save = _register(definition, section, provider.id) or needs_save
	return needs_save

func _get_or_create_section(id: StringName) -> GodSettingsSection:
	var section: GodSettingsSection = get_section(id)
	if section != null:
		return section
	section = GodSettingsSection.new()
	section.id = id
	_sections.append(section)
	_section_id_claims[id] = id
	return section

func _store_setting(setting: GodSetting, _is_reset: bool, section_id: StringName) -> void:
	var storage_changed: bool = false
	if not setting._should_store_value(setting.get_value()):
		if _config_file.has_section_key(section_id, setting.id):
			_config_file.erase_section_key(section_id, setting.id)
			storage_changed = true
	else:
		var encoded_value: Variant = setting._encode_value(setting.get_value())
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
	if _settings_config.auto_save:
		_schedule_save()

func _schedule_save() -> void:
	if _settings_config.auto_save_delay <= 0.0:
		save()
		return
	if _save_timer == null:
		_save_timer = Timer.new()
		_save_timer.one_shot = true
		_save_timer.timeout.connect(flush)
		add_child(_save_timer)
	_save_timer.start(_settings_config.auto_save_delay)

func _exit_tree() -> void:
	if _dirty:
		save()

func _is_valid_section(section: GodSettingsSection) -> bool:
	if section == null:
		_report_error(&"null_section", "GodSettings: configuration contains a null section.")
		return false
	if section.id.is_empty():
		_report_error(&"missing_section_id", "GodSettings: configured section has no ID.")
		return false
	var claimed_ids: Array[StringName] = _collect_ids(section.id, section.legacy_ids)
	for claimed_id: StringName in claimed_ids:
		if claimed_id.is_empty():
			_report_error(&"empty_section_alias", 'GodSettings: section "%s" contains an empty legacy ID.' % section.id, section.id)
			return false
		if claimed_ids.count(claimed_id) > 1 or _section_id_claims.has(claimed_id):
			_report_error(&"duplicate_section_alias", 'GodSettings: section "%s" claims duplicate ID or alias "%s".' % [section.id, claimed_id], section.id)
			return false
	for claimed_id: StringName in claimed_ids:
		_section_id_claims[claimed_id] = section.id
	return true

func _collect_ids(current_id: StringName, legacy_ids: PackedStringArray) -> Array[StringName]:
	var ids: Array[StringName] = [current_id]
	for legacy_id: String in legacy_ids:
		ids.append(StringName(legacy_id))
	return ids

func _report_error(code: StringName, message: String, section_id: StringName = &"", setting_id: StringName = &"", provider_id: StringName = &"") -> void:
	_diagnostics.append(GodSettingsDiagnostic.new(GodSettingsDiagnostic.Severity.ERROR, code, message, section_id, setting_id, provider_id))
	push_error(message)

func _report_warning(code: StringName, message: String, section_id: StringName = &"", setting_id: StringName = &"", provider_id: StringName = &"") -> void:
	_diagnostics.append(GodSettingsDiagnostic.new(GodSettingsDiagnostic.Severity.WARNING, code, message, section_id, setting_id, provider_id))
	push_warning(message)

func _finish_initialization() -> void:
	_initialized = true
	initialization_finished.emit(get_diagnostics())
