extends SceneTree

## Verifies the core GodecoSettings runtime: registration order, ConfigFile persistence,
## value validation/normalization, InputMap-generated keybinds, and per-controller isolation.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
const PLUGIN_SCRIPT: Script = preload("res://addons/godeco-settings/plugin.gd")
const ConfigPath = preload("res://addons/godeco-settings/scripts/core/settings-config-path.gd")
const CONFIG_PATH_SETTING: String = "godecosystem/settings/config_path"
const LEGACY_CONFIG_PATH_SETTING: String = "god_settings/config_path"
const AUTOLOAD_SETTING: String = "autoload/GodecoSettings"
const SAVE_PATH: String = "user://god-settings-probe.cfg"
const MANUAL_SAVE_PATH: String = "user://god-settings-manual-probe.cfg"
const ACTION: StringName = &"god_settings_probe_action"
const GENERATED_ACTION: StringName = &"god_settings_generated_probe_action"

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_remove_file(SAVE_PATH)
	_remove_file(MANUAL_SAVE_PATH)
	_prepare_input_action(ACTION, KEY_A)
	_prepare_input_action(GENERATED_ACTION, KEY_C)

	var enabled: GodecoBoolSetting = GodecoBoolSetting.new()
	enabled.id = &"enabled"
	var quality: GodecoOptionSetting = GodecoOptionSetting.new()
	quality.id = &"quality"
	quality.choices = [GodecoSettingChoice.new(&"low", "Low"), GodecoSettingChoice.new(&"high", "High")]
	quality.default_value = 1
	var intensity: GodecoSliderSetting = GodecoSliderSetting.new()
	intensity.id = &"intensity"
	intensity.step = 0.1
	var keybind: GodecoKeybindSetting = GodecoKeybindSetting.new()
	keybind.id = &"move"
	keybind.action_id = ACTION
	keybind.display_name = "Probe Action"
	keybind.description = "Tests explicit keybind metadata."

	var general: GodecoSettingsSection = GodecoSettingsSection.new()
	general.id = &"general"
	general.settings.assign([enabled, quality, intensity])
	var camera_enabled: GodecoBoolSetting = GodecoBoolSetting.new()
	camera_enabled.id = &"enabled"
	var camera: GodecoSettingsSection = GodecoSettingsSection.new()
	camera.id = &"camera"
	camera.settings.append(camera_enabled)
	var dotted: GodecoBoolSetting = GodecoBoolSetting.new()
	dotted.id = &"mouse.speed"
	camera.settings.append(dotted)
	var other_enabled: GodecoBoolSetting = GodecoBoolSetting.new()
	other_enabled.id = &"enabled"
	other_enabled.default_value = true
	var other: GodecoSettingsSection = GodecoSettingsSection.new()
	other.id = &"other"
	other.settings.append(other_enabled)
	general.sections.assign([camera, other])
	var controls: GodecoSettingsSection = GodecoSettingsSection.new()
	controls.id = &"controls"
	controls.settings.append(keybind)
	var keyboard: GodecoSettingsSection = GodecoSettingsSection.new()
	keyboard.id = &"keyboard"
	controls.sections.append(keyboard)
	var config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	config.save_path = SAVE_PATH
	config.auto_save = true
	config.auto_save_delay = 0.0
	config.sections.assign([general, controls])
	var input_provider: GodecoInputActionsProvider = GodecoInputActionsProvider.new()
	_check(input_provider.section_id.is_empty(), "InputMap provider does not impose a section ID")
	input_provider.section_id = &"controls.keyboard"
	var provider_definitions: Array[GodecoSetting] = input_provider.get_setting_definitions()
	var found_generated: bool = false
	for definition: GodecoSetting in provider_definitions:
		if definition.id == GENERATED_ACTION:
			found_generated = true
			break
	_check(found_generated, "provider definitions contain their own IDs")
	config.providers.assign([input_provider])
	_check_serialized_order(config)
	var legacy_save: ConfigFile = ConfigFile.new()
	legacy_save.set_value("general", "quality", 1)
	legacy_save.set_value("general", "enabled", true)
	legacy_save.set_value("old_general", "old_enabled", true)
	legacy_save.set_value("general", "legacy_camera_enabled", true)
	var old_binding: InputEventKey = InputEventKey.new()
	old_binding.physical_keycode = KEY_D
	legacy_save.set_value("controls", "move", [old_binding])
	legacy_save.set_value("extra", "keep", "preserved")
	legacy_save.save(SAVE_PATH)

	var registered: Array[StringName] = []
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.setting_registered.connect(func(setting: GodecoSetting) -> void: registered.append(setting.id))
	controller.configure(config)
	root.add_child(controller)

	var runtime_enabled: GodecoSetting = controller.get_setting(&"general.enabled")
	var runtime_quality: GodecoSetting = controller.get_setting(&"general.quality")
	var runtime_intensity: GodecoSetting = controller.get_setting(&"general.intensity")
	var runtime_keybind: GodecoSetting = controller.get_setting(&"controls.move")
	_check(runtime_enabled != enabled, "configured settings are duplicated for runtime use")
	_check(runtime_enabled.get_value() == true, "unchanged section and setting IDs load saved values")
	runtime_enabled.id = &"renamed_at_runtime"
	_check(runtime_enabled.id == &"enabled" and controller.has_setting(&"general.enabled"), "registered setting IDs cannot be changed")
	_check(not controller.has_setting(&"enabled"), "short IDs are not accepted as paths")
	_check(controller.get_setting(&"general.camera.enabled").get_value() == false, "a moved setting uses its default instead of an old path")
	_check(controller.get_setting(&"general.other.enabled").get_value() == true, "local IDs may be reused in different sections")
	_check(controller.has_setting(&"general.camera.mouse\\.speed"), "literal periods in local IDs are escaped in paths")
	_check(controller.get_section(&"general.camera").path == &"general.camera", "nested sections expose their full path")
	_check(controller.get_setting(&"general.camera.enabled").parent_section == controller.get_section(&"general.camera"), "settings expose their immediate parent")
	_check(controller.get_section(&"general.camera").parent_section == controller.get_section(&"general"), "nested sections expose their parent")
	_check(controller.get_section(&"general").parent_section == null, "top-level sections have no parent")
	_check(runtime_enabled.id == &"enabled" and runtime_enabled.path == &"general.enabled" and enabled.id == &"enabled", "runtime IDs and paths come from definitions without modifying them")
	_check(runtime_quality.get_value() == 1, "legacy integer option values retain their runtime meaning")
	_check(general.settings.size() == 3 and controls.settings.size() == 1, "source section resources remain unchanged")
	_check(runtime_enabled.display_name == "Enabled", "display_name falls back to id.capitalize()")
	_check(controller.get_section(&"general").display_name == "General", "section display_name falls back to id.capitalize()")
	_check(runtime_keybind.display_name == "Probe Action", "explicit display_name is retained")
	_check(runtime_keybind.description == "Tests explicit keybind metadata.", "keybind description is retained")
	_check((InputMap.action_get_events(ACTION)[0] as InputEventKey).physical_keycode == KEY_D, "keybind action IDs stay independent of setting paths")
	_check(controller.has_setting(&"controls.keyboard.god_settings_generated_probe_action"), "InputMap providers target nested sections")
	_check((controller.get_setting(&"controls.keyboard.god_settings_generated_probe_action").get_default_value()[0] as InputEventKey).physical_keycode == KEY_C, "generated keybind captures its InputMap default")
	var sections: Array[GodecoSettingsSection] = controller.get_sections()
	_check(sections.size() == 2 and sections[0].id == &"general" and sections[1].id == &"controls", "section order is retained")
	sections.clear()
	_check(controller.get_sections().size() == 2, "section discovery returns an independent array")
	var general_settings: Array[GodecoSetting] = controller.get_settings(&"general")
	_check(general_settings.size() == 6 and general_settings[0] == runtime_enabled and general_settings[3] == controller.get_setting(&"general.camera.enabled"), "section discovery returns ordered settings including descendants")
	_check(general_settings == controller.get_section(&"general").get_all_settings(), "section and registry discovery agree")
	general_settings.clear()
	_check(controller.get_settings(&"general").size() == 6, "setting discovery returns an independent array")
	_check(registered.size() >= 7 and registered.slice(0, 3) == [&"enabled", &"quality", &"intensity"] and registered[6] == &"move", "configured settings emit registration in order")
	_check(FileAccess.file_exists(SAVE_PATH), "auto_save batches initial defaults")
	var migrated_save: ConfigFile = ConfigFile.new()
	migrated_save.load(SAVE_PATH)
	_check(migrated_save.get_value("general", "quality") == "high", "legacy option values migrate to stable IDs")
	_check(migrated_save.get_value("general", "enabled") == true, "unchanged settings retain saved values")
	_check(migrated_save.has_section_key("general", "intensity"), "missing values are restored without losing existing settings")
	_check(migrated_save.get_value("extra", "keep") == "preserved", "restoring a missing value preserves unrelated saved data")
	_check(migrated_save.has_section_key("old_general", "old_enabled") and migrated_save.has_section_key("general", "legacy_camera_enabled"), "unrecognized old keys are preserved without migration")
	var nested_setting: GodecoSetting = controller.get_setting(&"general.camera.enabled")
	var parent_changes: Array[GodecoSetting] = []
	var global_changes: Array[GodecoSetting] = []
	controller.get_section(&"general").setting_changed.connect(func(changed: GodecoSetting) -> void: parent_changes.append(changed))
	controller.setting_changed.connect(func(changed: GodecoSetting) -> void: global_changes.append(changed))
	_check(nested_setting.is_default() and controller.get_section(&"general.camera").is_default(), "settings and sections initially report default values")
	nested_setting.set_value(true)
	_check(not nested_setting.is_default() and not controller.get_section(&"general.camera").is_default(), "non-default values update section state")
	_check(parent_changes.size() == 1 and parent_changes[0] == nested_setting and global_changes.size() == 1 and global_changes[0] == nested_setting, "nested changes notify parent sections and the registry")
	nested_setting.set_value(true)
	_check(parent_changes.size() == 1 and global_changes.size() == 1, "unchanged values do not emit change notifications")
	controller.reset_section(&"general.camera")
	_check(controller.get_setting(&"general.camera.enabled").get_value() == false and controller.get_setting(&"general.other.enabled").get_value() == true, "resetting a nested section leaves siblings unchanged")
	controller.get_setting(&"general.camera.enabled").set_value(true)
	controller.get_setting(&"general.other.enabled").set_value(false)
	controller.reset_section(&"general")
	_check(controller.get_setting(&"general.camera.enabled").get_value() == false and controller.get_setting(&"general.other.enabled").get_value() == true, "resetting a parent includes all descendants")

	_check(runtime_intensity.set_value(0.26), "valid slider values are accepted")
	_check(is_equal_approx(runtime_intensity.get_value(), 0.3), "slider values snap to step")
	var intensity_changes: int = 0
	runtime_intensity.value_changed.connect(func(_value: Variant) -> void: intensity_changes += 1)
	_check(runtime_intensity.set_value(0.31), "values normalizing to the current value remain valid")
	_check(intensity_changes == 0, "unchanged normalized values do not emit changes")
	_check(not runtime_quality.set_value(9), "invalid option values report rejection")
	_check(runtime_quality.get_value() == 1, "invalid option values preserve the current value")

	var replacement: InputEventKey = InputEventKey.new()
	replacement.physical_keycode = KEY_B
	runtime_keybind.set_value([replacement])
	_check((InputMap.action_get_events(ACTION)[0] as InputEventKey).physical_keycode == KEY_B, "keybind changes apply to InputMap")
	var overridden_save: ConfigFile = ConfigFile.new()
	overridden_save.load(SAVE_PATH)
	_check(overridden_save.has_section_key("controls", "move"), "custom keybinds are persisted")
	runtime_keybind.set_value(runtime_keybind.get_default_value())
	_check((InputMap.action_get_events(ACTION)[0] as InputEventKey).physical_keycode == KEY_A, "assigning captured defaults restores InputMap")
	var saved: ConfigFile = ConfigFile.new()
	saved.load(SAVE_PATH)
	_check(not saved.has_section_key("controls", "move"), "default-equivalent keybinds remain sparse in ConfigFile")
	var reload_controller: Node = SETTINGS_SCRIPT.new()
	reload_controller.configure(config)
	root.add_child(reload_controller)
	_check(is_equal_approx(reload_controller.get_setting(&"general.intensity").get_value(), 0.3), "saved values reload into a distinct runtime copy")
	_check(reload_controller.get_setting(&"general.enabled") != runtime_enabled, "controller instances do not share runtime settings")

	var manual_setting: GodecoBoolSetting = GodecoBoolSetting.new()
	manual_setting.id = &"manual"
	var manual_section: GodecoSettingsSection = GodecoSettingsSection.new()
	manual_section.id = &"manual"
	manual_section.settings.append(manual_setting)
	var manual_config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	manual_config.save_path = MANUAL_SAVE_PATH
	manual_config.auto_save = false
	manual_config.sections.append(manual_section)
	var manual_controller: Node = SETTINGS_SCRIPT.new()
	manual_controller.configure(manual_config)
	root.add_child(manual_controller)
	manual_controller.get_setting(&"manual.manual").set_value(true)
	_check(not manual_controller.has_setting(&"manual.god_settings_probe_action"), "omitting the InputMap provider prevents generated keybinds")
	_check(not FileAccess.file_exists(MANUAL_SAVE_PATH), "auto_save=false does not write automatically")
	manual_controller.free()
	_check(not FileAccess.file_exists(MANUAL_SAVE_PATH), "auto_save=false does not write on shutdown")
	manual_controller = SETTINGS_SCRIPT.new()
	manual_controller.configure(manual_config)
	root.add_child(manual_controller)
	manual_controller.get_setting(&"manual.manual").set_value(true)
	_check(manual_controller.save() == OK and FileAccess.file_exists(MANUAL_SAVE_PATH), "explicit save writes pending values")

	var duplicate_setting: GodecoBoolSetting = GodecoBoolSetting.new()
	duplicate_setting.id = &"manual"
	duplicate_setting.default_value = true
	manual_section.settings.append(duplicate_setting)
	var duplicate_section: GodecoSettingsSection = GodecoSettingsSection.new()
	duplicate_section.id = &"manual"
	manual_config.sections.append(duplicate_section)
	var duplicate_controller: Node = SETTINGS_SCRIPT.new()
	duplicate_controller.configure(manual_config)
	root.add_child(duplicate_controller)
	_check(duplicate_controller.get_section(&"manual").settings.size() == 1, "duplicate setting IDs are rejected")
	_check(duplicate_controller.get_sections().size() == 1, "duplicate section IDs are rejected")
	duplicate_controller.free()

	var cyclic_section: GodecoSettingsSection = GodecoSettingsSection.new()
	cyclic_section.id = &"cycle"
	cyclic_section.sections.append(cyclic_section)
	_check(cyclic_section.get_all_settings().is_empty(), "section discovery rejects cycles")
	var cyclic_config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	cyclic_config.save_path = MANUAL_SAVE_PATH
	cyclic_config.auto_save = false
	cyclic_config.sections.append(cyclic_section)
	var cyclic_controller: Node = SETTINGS_SCRIPT.new()
	cyclic_controller.configure(cyclic_config)
	root.add_child(cyclic_controller)
	_check(cyclic_controller.get_section(&"cycle") != null and cyclic_controller.get_section(&"cycle.cycle") == null, "cyclic child sections are rejected")
	cyclic_section.sections.clear()
	cyclic_controller.free()

	var original_config_path: Variant = ProjectSettings.get_setting(CONFIG_PATH_SETTING, null)
	var original_legacy_path: Variant = ProjectSettings.get_setting(LEGACY_CONFIG_PATH_SETTING, null)
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, null)
	ProjectSettings.set_setting(LEGACY_CONFIG_PATH_SETTING, "res://old-settings-config.tres")
	_check(ConfigPath.get_config_path() == "res://old-settings-config.tres", "the legacy schema path remains supported")
	ConfigPath.register_setting()
	_check(ProjectSettings.get_setting(CONFIG_PATH_SETTING) == "res://old-settings-config.tres", "registering the new setting preserves the legacy path")
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, "res://new-settings-config.tres")
	_check(ConfigPath.get_config_path() == "res://new-settings-config.tres", "the new schema path takes precedence")
	var config_fixture_path: String = "user://godeco-settings-config-path-%d.tres" % OS.get_process_id()
	var path_section: GodecoSettingsSection = GodecoSettingsSection.new()
	path_section.id = &"path"
	var path_setting: GodecoBoolSetting = GodecoBoolSetting.new()
	path_setting.id = &"enabled"
	path_section.settings.append(path_setting)
	var path_config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	path_config.sections.append(path_section)
	var config_save_error: Error = ResourceSaver.save(path_config, config_fixture_path)
	_check(config_save_error == OK, "the config-path fixture can be saved")
	if config_save_error == OK:
		for setting: String in [CONFIG_PATH_SETTING, LEGACY_CONFIG_PATH_SETTING]:
			ProjectSettings.set_setting(CONFIG_PATH_SETTING, null)
			ProjectSettings.set_setting(LEGACY_CONFIG_PATH_SETTING, null)
			ProjectSettings.set_setting(setting, config_fixture_path)
			var path_controller: Node = SETTINGS_SCRIPT.new()
			root.add_child(path_controller)
			_check(path_controller.has_setting(&"path.enabled"), "the controller loads the resource from %s" % setting)
			path_controller.free()
		_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(config_fixture_path)) == OK, "the config-path fixture is removed")
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, "res://missing-settings-config.tres")
	var fallback_controller: Node = SETTINGS_SCRIPT.new()
	root.add_child(fallback_controller)
	_check(fallback_controller.is_initialized() and fallback_controller.get_settings().is_empty(), "a missing config uses the bundled empty config")
	fallback_controller.free()
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, 42)
	var invalid_controller: Node = SETTINGS_SCRIPT.new()
	root.add_child(invalid_controller)
	_check(invalid_controller.is_initialized(), "invalid configuration completes initialization")
	_check(invalid_controller.get_settings().is_empty(), "invalid configuration does not register settings")
	invalid_controller.free()

	var original_autoload: Variant = ProjectSettings.get_setting(AUTOLOAD_SETTING, null)
	ProjectSettings.set_setting(AUTOLOAD_SETTING, null)
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, "res://custom-settings-config.tres")
	if Engine.is_editor_hint():
		var editor_plugin: EditorPlugin = PLUGIN_SCRIPT.new()
		editor_plugin._exit_tree()
		_check(ProjectSettings.get_setting(CONFIG_PATH_SETTING) == "res://custom-settings-config.tres", "disabling the plugin preserves the configured schema path")
		editor_plugin.free()
	ProjectSettings.set_setting(AUTOLOAD_SETTING, original_autoload)
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, original_config_path)
	ProjectSettings.set_setting(LEGACY_CONFIG_PATH_SETTING, original_legacy_path)

	_cleanup(controller, reload_controller, manual_controller)
	if _failures.is_empty():
		print("Godeco Settings probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _check_serialized_order(config: GodecoSettingsConfig) -> void:
	var path: String = "user://godeco-settings-order-%d.tres" % OS.get_process_id()
	if FileAccess.file_exists(path):
		_check(false, "order fixture already exists: %s" % path)
		return
	var error: Error = ResourceSaver.save(config, path)
	_check(error == OK, "ordered configuration can be saved")
	if error == OK:
		var loaded: GodecoSettingsConfig = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as GodecoSettingsConfig
		_check(loaded != null, "ordered configuration can be reloaded")
		if loaded != null:
			_check(loaded.sections.size() == 2 and loaded.sections[0].id == &"general" and loaded.sections[1].id == &"controls", "section order survives serialization")
			if not loaded.sections.is_empty():
				var settings: Array[GodecoSetting] = loaded.sections[0].settings
				_check(settings.size() == 3 and settings[0].id == &"enabled" and settings[1].id == &"quality" and settings[2].id == &"intensity", "setting order survives serialization")
				var children: Array[GodecoSettingsSection] = loaded.sections[0].sections
				_check(children.size() == 2 and children[0].id == &"camera" and children[1].id == &"other", "nested section order survives serialization")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _prepare_input_action(action: StringName, keycode: Key) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)
	ProjectSettings.set_setting("input/%s" % action, {"deadzone": 0.5, "events": [event]})

func _cleanup(controller: Node, reload_controller: Node, manual_controller: Node) -> void:
	controller.free()
	reload_controller.free()
	manual_controller.free()
	InputMap.erase_action(ACTION)
	InputMap.erase_action(GENERATED_ACTION)
	ProjectSettings.set_setting("input/%s" % ACTION, null)
	ProjectSettings.set_setting("input/%s" % GENERATED_ACTION, null)
	_remove_file(SAVE_PATH)
	_remove_file(MANUAL_SAVE_PATH)

func _remove_file(path: String) -> void:
	var absolute_path: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(absolute_path)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)