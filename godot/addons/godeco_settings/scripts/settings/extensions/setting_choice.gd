@tool
## One ordered option value with stable persistence identity and optional presentation metadata.
## Projects may subclass this resource to add typed fields for their own option UIs or game logic.
class_name GodecoSettingChoice
extends Resource

## Stable identifier written to ConfigFile.
@export var id: StringName

## User-facing label. Falls back to the capitalized ID when empty.
@export var label: String:
	get:
		return label if not label.is_empty() else String(id).capitalize()

## Optional explanatory text for option menus.
@export_multiline var description: String = ""

## Optional image displayed by interfaces that support choice icons.
@export var icon: Texture2D

## Free-form project data for choices that do not require a typed subclass.
@export var metadata: Dictionary[StringName, Variant] = {}

func _init(choice_id: StringName = &"", choice_label: String = "") -> void:
	id = choice_id
	label = choice_label