@tool
## Installs the GodecoSettings autoload and its project-configurable schema path.
extends EditorPlugin

const AUTOLOAD_NAME: String = "GodecoSettings"
const AUTOLOAD_PATH: String = "res://addons/godeco-settings/scripts/core/settings.gd"
const CONFIG_PATH_SETTING: String = "god_settings/config_path"
const DEFAULT_CONFIG_PATH: String = "res://settings_config.tres"

func _enter_tree() -> void:
	if not ProjectSettings.has_setting(CONFIG_PATH_SETTING):
		ProjectSettings.set_setting(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.set_initial_value(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.add_property_info({
		"name": CONFIG_PATH_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tres",
	})
	if not ProjectSettings.has_setting("autoload/%s" % AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)

func _exit_tree() -> void:
	var autoload_setting: String = "autoload/%s" % AUTOLOAD_NAME
	if ProjectSettings.has_setting(autoload_setting):
		var configured_value: Variant = ProjectSettings.get_setting(autoload_setting)
		if not configured_value is String:
			push_error("GodecoSettings: autoload/GodecoSettings must be a String.")
		elif configured_value.trim_prefix("*") == AUTOLOAD_PATH:
			remove_autoload_singleton(AUTOLOAD_NAME)