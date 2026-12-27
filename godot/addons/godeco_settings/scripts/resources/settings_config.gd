@tool
@icon("res://addons/godeco_settings/icons/settings.svg")
## Project-owned schema and persistence configuration consumed by the GodecoSettings autoload.
class_name GodecoSettingsConfig
extends Resource

## ConfigFile location used to persist setting values.
@export_file("*.cfg") var save_path: String = "user://settings.cfg"

## Automatically saves after settings change.
@export var auto_save: bool = false:
	set(value):
		auto_save = value
		notify_property_list_changed()

## Seconds to wait and coalesce changes before auto-saving. Use [code]0.0[/code] for immediate writes.
@export_range(0.0, 5.0, 0.05, "or_greater") var auto_save_delay: float = 0.2

## Ordered top-level section definitions.
@export var sections: Array[GodecoSettingsSection] = []

## Optional sources that generate settings after configured sections are registered.
@export var providers: Array[GodecoSettingsProvider] = []

func _validate_property(property: Dictionary) -> void:
	if property.name == "auto_save_delay" and not auto_save:
		property.usage = int(property.usage) & ~PROPERTY_USAGE_EDITOR