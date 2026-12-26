## Ordered category of setting definitions exposed by the discovery API.
class_name GodSettingsSection
extends Resource

## Unique ConfigFile section identifier.
@export var id: StringName

## Previous ConfigFile section names accepted and migrated to [member id].
@export var legacy_ids: PackedStringArray = []

## Optional category label. Defaults to the capitalized ID when left blank.
@export var display_name: String:
	get:
		return display_name if not display_name.is_empty() else String(id).capitalize()

## Optional category description for settings interfaces.
@export_multiline var description: String = ""

## Settings displayed and registered in this section, in order.
@export var settings: Array[GodSetting] = []
