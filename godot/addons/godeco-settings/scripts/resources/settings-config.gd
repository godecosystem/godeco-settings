@icon("res://addons/godeco-settings/icons/settings.svg")
## Project-owned schema and persistence configuration consumed by the GodSettings autoload.
class_name GodSettingsConfig
extends Resource

## ConfigFile location used to persist setting values.
@export_file("*.cfg") var save_path: String = "user://settings.cfg"

## Saves immediately whenever a setting changes.
@export var auto_save: bool = true

## Seconds to wait and coalesce changes before auto-saving. Use [code]0.0[/code] for immediate writes.
@export_range(0.0, 5.0, 0.05, "or_greater") var auto_save_delay: float = 0.2

## Ordered groups exposed by the settings API.
@export var sections: Array[GodSettingsSection] = []

## Optional sources that generate settings after configured sections are registered.
@export var providers: Array[GodSettingsProvider] = []