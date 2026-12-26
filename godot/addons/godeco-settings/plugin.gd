@tool
## Installs the GodecoSettings autoload and its project-configurable schema path.
extends EditorPlugin

const AUTOLOAD_NAME: String = "GodecoSettings"
const AUTOLOAD_PATH: String = "res://addons/godeco-settings/scripts/core/settings.gd"
const ConfigPath = preload("res://addons/godeco-settings/scripts/core/settings-config-path.gd")

func _enter_tree() -> void:
	ConfigPath.register_setting()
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