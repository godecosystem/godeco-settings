extends SceneTree

## Verifies stable option values, older FPS value formats, and invalid-definition rejection.
const SETTINGS_SCRIPT: Script = preload("res://addons/godeco_settings/scripts/core/settings.gd")
const SAVE_PATH: String = "user://god-settings-migration-probe.cfg"

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var stored: ConfigFile = ConfigFile.new()
	stored.set_value("video", "quality", "high")
	stored.set_value("video", "fps_limit", 144)
	stored.save(SAVE_PATH)

	var quality: GodecoOptionSetting = GodecoOptionSetting.new()
	quality.id = &"quality"
	var high_choice: GodecoSettingChoice = GodecoSettingChoice.new(&"high", "High")
	high_choice.description = "High fidelity"
	high_choice.metadata = {&"render_scale": 1.0}
	quality.choices = [high_choice, GodecoSettingChoice.new(&"low", "Low")]
	quality.default_value = 1
	var fps: GodecoFPSSetting = GodecoFPSSetting.new()
	fps.id = &"fps_limit"
	_check(_is_editor_property(quality, &"choices"), "custom options expose choices in the Inspector")
	_check(_is_editor_property(quality, &"id"), "setting IDs are editable in the Inspector")
	_check(not _is_editor_property(fps, &"choices"), "FPS presets hide their fixed choices in the Inspector")
	_check(not _is_editor_property(GodecoFullscreenSetting.new(), &"choices"), "fullscreen modes hide their fixed choices in the Inspector")
	var section: GodecoSettingsSection = GodecoSettingsSection.new()
	_check(_is_editor_property(section, &"id"), "section IDs are editable in the Inspector")
	section.id = &"video"
	section.settings.assign([quality, fps])
	var config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	_check(not config.auto_save, "automatic saving is disabled by default")
	_check(not _is_editor_property(config, &"auto_save_delay"), "the delay is hidden when autosave is disabled")
	config.save_path = SAVE_PATH
	config.auto_save = true
	_check(_is_editor_property(config, &"auto_save_delay"), "the delay is visible when autosave is enabled")
	config.auto_save = false
	_check(not _is_editor_property(config, &"auto_save_delay"), "the delay is hidden again when autosave is disabled")
	config.auto_save = true
	config.auto_save_delay = 0.0
	config.sections.append(section)
	var controller: Node = SETTINGS_SCRIPT.new()
	controller.configure(config)
	root.add_child(controller)

	_check(controller.get_setting(&"video.quality").get_value() == 0, "stable IDs survive choice reordering")
	var runtime_quality: GodecoOptionSetting = controller.get_setting(&"video.quality") as GodecoOptionSetting
	_check(runtime_quality.get_selected_choice().description == "High fidelity", "selected choice metadata is available at runtime")
	_check(runtime_quality.get_choice_by_id(&"high").metadata.get(&"render_scale") == 1.0, "custom choice metadata survives runtime duplication")
	_check(controller.get_setting(&"video.fps_limit").get_value() == 4 and Engine.max_fps == 144, "legacy raw FPS values migrate to presets and apply")
	var migrated: ConfigFile = ConfigFile.new()
	migrated.load(SAVE_PATH)
	_check(migrated.get_value("video", "quality") == "high", "stable choice IDs remain in their current location")
	_check(migrated.get_value("video", "fps_limit") == "144", "FPS presets persist stable IDs")
	controller.get_setting(&"video.fps_limit").set_value(6)
	_check(Engine.max_fps == 0, "the No Limit preset applies an unlimited frame rate")

	var invalid_option: GodecoOptionSetting = GodecoOptionSetting.new()
	invalid_option.id = &"invalid"
	invalid_option.choices = [GodecoSettingChoice.new()]
	var invalid_section: GodecoSettingsSection = GodecoSettingsSection.new()
	invalid_section.id = &"invalid"
	invalid_section.settings.append(invalid_option)
	var invalid_config: GodecoSettingsConfig = GodecoSettingsConfig.new()
	invalid_config.auto_save = false
	invalid_config.sections.append(invalid_section)
	var invalid_controller: Node = SETTINGS_SCRIPT.new()
	invalid_controller.configure(invalid_config)
	root.add_child(invalid_controller)
	_check(invalid_controller.is_initialized(), "failed definitions still complete initialization")
	_check(not invalid_controller.has_setting(&"invalid.invalid"), "invalid definitions are not registered")

	controller.free()
	invalid_controller.free()
	Engine.max_fps = 0
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _failures.is_empty():
		print("Godeco Settings migration probe passed.")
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