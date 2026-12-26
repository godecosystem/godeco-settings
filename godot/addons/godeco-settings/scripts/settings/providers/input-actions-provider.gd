## Generates a [GodecoKeybindSetting] for each non-excluded project InputMap action.
## Set the inherited [member GodecoSettingsProvider.section_id] to choose the destination section.
class_name GodecoInputActionsProvider
extends GodecoSettingsProvider

## Input action prefixes excluded from automatic registration.
@export var excluded_prefixes: PackedStringArray = ["ui_"]

func _init() -> void:
	id = &"input_actions"

func get_setting_definitions() -> Array[GodecoSetting]:
	var definitions: Array[GodecoSetting] = []
	for action: StringName in InputMap.get_actions():
		if not ProjectSettings.has_setting("input/%s" % action) or _is_excluded(action):
			continue
		var definition: GodecoKeybindSetting = GodecoKeybindSetting.new()
		definition.id = action
		definition.action_id = action
		definitions.append(definition)
	return definitions

func _is_excluded(action: StringName) -> bool:
	var action_name: String = String(action)
	for prefix: String in excluded_prefixes:
		if action_name.begins_with(prefix):
			return true
	return false
