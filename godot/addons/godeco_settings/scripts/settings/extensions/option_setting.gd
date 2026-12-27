@tool
## Integer-backed setting whose value indexes an ordered list of extensible choice resources.
class_name GodecoOptionSetting
extends GodecoIntSetting

## Ordered option definitions. Their stable IDs are persisted instead of runtime indices.
@export var choices: Array[GodecoSettingChoice] = []

func _validate_property(property: Dictionary) -> void:
	if property.name == "choices" and _uses_fixed_choices():
		property.usage = PROPERTY_USAGE_NO_EDITOR

## Override when a subclass owns a fixed choice-to-behavior mapping.
func _uses_fixed_choices() -> bool:
	return false

## Returns the choice at [param index], or [code]null[/code] when the index is invalid.
func get_choice(index: int) -> GodecoSettingChoice:
	return choices[index] if index >= 0 and index < choices.size() else null

## Returns the choice with [param choice_id], or [code]null[/code] when it is not defined.
func get_choice_by_id(choice_id: StringName) -> GodecoSettingChoice:
	for choice: GodecoSettingChoice in choices:
		if choice != null and choice.id == choice_id:
			return choice
	return null

## Returns the currently selected choice, or [code]null[/code] before initialization.
func get_selected_choice() -> GodecoSettingChoice:
	return get_choice(get_value()) if typeof(get_value()) == TYPE_INT else null

func get_choices() -> PackedStringArray:
	var labels: PackedStringArray = []
	for choice: GodecoSettingChoice in choices:
		labels.append(choice.label if choice != null else "")
	return labels

func get_registration_error() -> String:
	if choices.is_empty():
		return "must define at least one choice"
	var unique_ids: Dictionary[StringName, bool] = {}
	for choice: GodecoSettingChoice in choices:
		if choice == null:
			return "contains a null choice"
		if choice.id.is_empty():
			return "contains a choice with an empty ID"
		if unique_ids.has(choice.id):
			return 'contains duplicate choice ID "%s"' % choice.id
		unique_ids[choice.id] = true
	return ""

func encode_value(value: Variant) -> Variant:
	if typeof(value) == TYPE_INT and value >= 0 and value < choices.size():
		return choices[value].id
	return value

func decode_value(stored_value: Variant) -> Variant:
	if typeof(stored_value) == TYPE_STRING or typeof(stored_value) == TYPE_STRING_NAME:
		for index: int in choices.size():
			if choices[index].id == StringName(stored_value):
				return index
		return -1
	return stored_value

func is_valid_value(value: Variant) -> bool:
	return super(value) and value >= 0 and value < choices.size()