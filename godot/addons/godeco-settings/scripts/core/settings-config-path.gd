@tool
extends RefCounted

const CONFIG_PATH_SETTING: String = "godecosystem/settings/config_path"
const LEGACY_CONFIG_PATH_SETTING: String = "god_settings/config_path"
const DEFAULT_CONFIG_PATH: String = "res://godeco-settings.config.tres"
const FALLBACK_CONFIG_PATH: String = "res://addons/godeco-settings/default.config.tres"


static func get_config_path() -> Variant:
	if ProjectSettings.has_setting(CONFIG_PATH_SETTING):
		return ProjectSettings.get_setting(CONFIG_PATH_SETTING)
	return ProjectSettings.get_setting(LEGACY_CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)


static func register_setting() -> void:
	if not ProjectSettings.has_setting(CONFIG_PATH_SETTING):
		ProjectSettings.set_setting(CONFIG_PATH_SETTING, get_config_path())
	ProjectSettings.set_initial_value(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.add_property_info({
		"name": CONFIG_PATH_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tres,*.res",
	})
