extends SceneTree

## Verifies legacy-ID migration: stable option/FPS-preset values, section/setting alias
## migration, invalid-definition diagnostics, and duplicate-alias rejection.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco-settings/scripts/core/settings.gd")
const SAVE_PATH: String = "user://god-settings-migration-probe.cfg"

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var stored: ConfigFile = ConfigFile.new()
	stored.set_value("old_video", "old_quality", "high")
	stored.set_value("old_video", "old_fps", 144)
	stored.save(SAVE_PATH)

	var quality: GodOptionSetting = GodOptionSetting.new()
	quality.id = &"quality"
	quality.legacy_ids = ["old_quality"]
	var high_choice: GodSettingChoice = GodSettingChoice.new(&"high", "High")
	high_choice.description = "High fidelity"
	high_choice.metadata = {&"render_scale": 1.0}
	quality.choices = [high_choice, GodSettingChoice.new(&"low", "Low")]
	quality.default_value = 1
	var fps: GodFPSSetting = GodFPSSetting.new()
	fps.id = &"fps_limit"
	fps.legacy_ids = ["old_fps"]
	_check(_is_editor_property(quality, &"choices"), "custom options expose choices in the Inspector")
	_check(not _is_editor_property(fps, &"choices"), "FPS presets hide their fixed choices in the Inspector")
	_check(not _is_editor_property(GodFullscreenSetting.new(), &"choices"), "fullscreen modes hide their fixed choices in the Inspector")
	var section: GodSettingsSection = GodSettingsSection.new()
	section.id = &"video"
	section.legacy_ids = ["old_video"]
	section.settings.assign([quality, fps])
	var config: GodSettingsConfig = GodSettingsConfig.new()
	config.save_path = SAVE_PATH
	config.auto_save_delay = 0.0
	config.sections.assign([section])
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)

	_check(controller.get_setting(&"quality").get_value() == 0, "stable IDs survive choice reordering")
	var runtime_quality: GodOptionSetting = controller.get_setting(&"quality") as GodOptionSetting
	_check(runtime_quality.get_selected_choice().description == "High fidelity", "selected choice metadata is available at runtime")
	_check(runtime_quality.get_choice_by_id(&"high").metadata.get(&"render_scale") == 1.0, "custom choice metadata survives runtime duplication")
	_check(controller.get_setting(&"fps_limit").get_value() == 4 and Engine.max_fps == 144, "legacy raw FPS values migrate to presets and apply")
	var migrated: ConfigFile = ConfigFile.new()
	migrated.load(SAVE_PATH)
	_check(migrated.get_value("video", "quality") == "high", "aliases migrate to canonical keys")
	_check(migrated.get_value("video", "fps_limit") == "144", "FPS presets persist stable IDs")
	_check(not migrated.has_section_key("old_video", "old_quality"), "legacy keys are removed")
	controller.get_setting(&"fps_limit").set_value(6)
	_check(Engine.max_fps == 0, "the No Limit preset applies an unlimited frame rate")

	var invalid_option: GodOptionSetting = GodOptionSetting.new()
	invalid_option.id = &"invalid"
	invalid_option.choices = [GodSettingChoice.new()]
	var invalid_section: GodSettingsSection = GodSettingsSection.new()
	invalid_section.id = &"invalid"
	invalid_section.settings.assign([invalid_option])
	var invalid_config: GodSettingsConfig = GodSettingsConfig.new()
	invalid_config.auto_save = false
	invalid_config.sections.assign([invalid_section])
	var invalid_controller: Node = SETTINGS_SCRIPT.new()
	invalid_controller.configure(invalid_config)
	root.add_child(invalid_controller)
	_check(invalid_controller.is_initialized(), "failed definitions still complete initialization")
	_check(invalid_controller.get_diagnostics().any(func(item: GodSettingsDiagnostic) -> bool: return item.code == &"invalid_definition"), "invalid definitions produce structured diagnostics")

	var first: GodBoolSetting = GodBoolSetting.new()
	first.id = &"first"
	first.legacy_ids = ["shared"]
	var second: GodBoolSetting = GodBoolSetting.new()
	second.id = &"second"
	second.legacy_ids = ["shared"]
	var collision_section: GodSettingsSection = GodSettingsSection.new()
	collision_section.id = &"collisions"
	collision_section.settings.assign([first, second])
	var collision_config: GodSettingsConfig = GodSettingsConfig.new()
	collision_config.auto_save = false
	collision_config.sections.assign([collision_section])
	var collision_controller: Node = SETTINGS_SCRIPT.new()
	collision_controller.configure(collision_config)
	root.add_child(collision_controller)
	_check(collision_controller.get_setting(&"first") != null, "the first alias claimant remains registered")
	_check(not collision_controller.get_settings(&"collisions").any(func(item: GodSetting) -> bool: return item.id == &"second"), "a conflicting alias claimant is rejected")
	_check(collision_controller.get_diagnostics().any(func(item: GodSettingsDiagnostic) -> bool: return item.code == &"duplicate_setting_alias"), "alias collisions produce structured diagnostics")

	controller.free()
	invalid_controller.free()
	collision_controller.free()
	Engine.max_fps = 0
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _failures.is_empty():
		print("God Settings migration probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _is_editor_property(resource: Resource, property_name: StringName) -> bool:
	for property: Dictionary in resource.get_property_list():
		if property.name == property_name:
			return (int(property.usage) & PROPERTY_USAGE_EDITOR) != 0
	return false