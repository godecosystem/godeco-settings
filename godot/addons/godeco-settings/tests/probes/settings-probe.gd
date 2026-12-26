extends SceneTree

## Verifies the core GodSettings runtime: registration order, legacy ConfigFile migration,
## value validation/normalization, InputMap-generated keybinds, and per-controller isolation.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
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

	var enabled: GodBoolSetting = GodBoolSetting.new()
	enabled.id = &"enabled"
	enabled.legacy_ids = ["old_enabled"]
	var quality: GodOptionSetting = GodOptionSetting.new()
	quality.id = &"quality"
	quality.choices = [GodSettingChoice.new(&"low", "Low"), GodSettingChoice.new(&"high", "High")]
	quality.default_value = 1
	var intensity: GodSliderSetting = GodSliderSetting.new()
	intensity.id = &"intensity"
	intensity.step = 0.1
	var keybind: GodKeybindSetting = GodKeybindSetting.new()
	keybind.id = ACTION
	keybind.display_name = "Probe Action"
	keybind.description = "Tests explicit keybind metadata."

	var general: GodSettingsSection = GodSettingsSection.new()
	general.id = &"general"
	general.legacy_ids = ["old_general"]
	general.settings.assign([enabled, quality, intensity])
	var controls: GodSettingsSection = GodSettingsSection.new()
	controls.id = &"controls"
	controls.settings.assign([keybind])
	var config: GodSettingsConfig = GodSettingsConfig.new()
	config.save_path = SAVE_PATH
	config.auto_save_delay = 0.0
	config.sections.assign([general, controls])
	var input_provider: GodInputActionsProvider = GodInputActionsProvider.new()
	_check(input_provider.section_id.is_empty(), "InputMap provider does not impose a section ID")
	input_provider.section_id = &"controls"
	config.providers.assign([input_provider])
	var legacy_save: ConfigFile = ConfigFile.new()
	legacy_save.set_value("general", "quality", 1)
	legacy_save.set_value("old_general", "old_enabled", true)
	legacy_save.save(SAVE_PATH)

	var registered: Array[StringName] = []
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.setting_registered.connect(func(setting: GodSetting) -> void: registered.append(setting.id))
	controller.configure(config)
	root.add_child(controller)

	var runtime_enabled: GodSetting = controller.get_setting(&"enabled")
	var runtime_quality: GodSetting = controller.get_setting(&"quality")
	var runtime_intensity: GodSetting = controller.get_setting(&"intensity")
	var runtime_keybind: GodSetting = controller.get_setting(ACTION)
	_check(runtime_enabled != enabled, "configured settings are duplicated for runtime use")
	_check(runtime_enabled.get_value() == true, "section and setting aliases load legacy values")
	runtime_enabled.id = &"renamed_at_runtime"
	_check(runtime_enabled.id == &"enabled" and controller.has_setting(&"enabled"), "registered setting IDs cannot be changed")
	_check(runtime_quality.get_value() == 1, "legacy integer option values retain their runtime meaning")
	_check(general.settings.size() == 3 and controls.settings.size() == 1, "source section resources remain unchanged")
	_check(runtime_enabled.display_name == "Enabled", "display_name falls back to id.capitalize()")
	_check(controller.get_section(&"general").display_name == "General", "section display_name falls back to id.capitalize()")
	_check(runtime_keybind.display_name == "Probe Action", "explicit display_name is retained")
	_check(runtime_keybind.description == "Tests explicit keybind metadata.", "keybind description is retained")
	_check(controller.has_setting(GENERATED_ACTION), "InputMap provider generates settings without explicit resources")
	_check((controller.get_setting(GENERATED_ACTION).get_default_value()[0] as InputEventKey).physical_keycode == KEY_C, "generated keybind captures its InputMap default")
	_check(controller.get_sections().map(func(section: GodSettingsSection) -> StringName: return section.id).slice(0, 2) == [&"general", &"controls"], "section order is retained")
	_check(controller.get_settings(&"general").size() == 3, "settings can be discovered by section")
	_check(registered.slice(0, 4) == [&"enabled", &"quality", &"intensity", ACTION], "configured settings emit registration in order")
	_check(FileAccess.file_exists(SAVE_PATH), "auto_save batches initial defaults")
	var migrated_save: ConfigFile = ConfigFile.new()
	migrated_save.load(SAVE_PATH)
	_check(migrated_save.get_value("general", "quality") == "high", "legacy option values migrate to stable IDs")
	_check(migrated_save.get_value("general", "enabled") == true, "legacy keys migrate to canonical section and setting IDs")
	_check(not migrated_save.has_section_key("old_general", "old_enabled"), "legacy ConfigFile keys are removed after migration")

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
	_check(overridden_save.has_section_key("controls", ACTION), "custom keybinds are persisted")
	runtime_keybind.set_value(runtime_keybind.get_default_value())
	_check((InputMap.action_get_events(ACTION)[0] as InputEventKey).physical_keycode == KEY_A, "assigning captured defaults restores InputMap")
	var saved: ConfigFile = ConfigFile.new()
	saved.load(SAVE_PATH)
	_check(not saved.has_section_key("controls", ACTION), "default-equivalent keybinds remain sparse in ConfigFile")
	var reload_controller: Node = SETTINGS_SCRIPT.new()
	reload_controller.configure(config)
	root.add_child(reload_controller)
	_check(is_equal_approx(reload_controller.get_setting(&"intensity").get_value(), 0.3), "saved values reload into a distinct runtime copy")
	_check(reload_controller.get_setting(&"enabled") != runtime_enabled, "controller instances do not share runtime settings")

	var manual_setting: GodBoolSetting = GodBoolSetting.new()
	manual_setting.id = &"manual"
	var manual_section: GodSettingsSection = GodSettingsSection.new()
	manual_section.id = &"manual"
	manual_section.settings.assign([manual_setting])
	var manual_config: GodSettingsConfig = GodSettingsConfig.new()
	manual_config.save_path = MANUAL_SAVE_PATH
	manual_config.auto_save = false
	manual_config.sections.assign([manual_section])
	var manual_controller: Node = SETTINGS_SCRIPT.new()
	manual_controller.configure(manual_config)
	root.add_child(manual_controller)
	manual_controller.get_setting(&"manual").set_value(true)
	_check(not manual_controller.has_setting(ACTION), "omitting the InputMap provider prevents generated keybinds")
	_check(not FileAccess.file_exists(MANUAL_SAVE_PATH), "auto_save=false does not write automatically")
	_check(manual_controller.save() == OK and FileAccess.file_exists(MANUAL_SAVE_PATH), "explicit save writes pending values")

	_cleanup(controller, reload_controller, manual_controller)
	if _failures.is_empty():
		print("God Settings probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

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