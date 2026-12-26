## Generates a [GodKeybindSetting] for each non-excluded project InputMap action.
## Set the inherited [member GodSettingsProvider.section_id] to choose the destination section.
class_name GodInputActionsProvider
extends GodSettingsProvider

## Input action prefixes excluded from automatic registration.
@export var excluded_prefixes: PackedStringArray = ["ui_"]

func _init() -> void:
	id = &"input_actions"

func get_setting_definitions() -> Array[GodSetting]:
	var definitions: Array[GodSetting] = []
	for action: StringName in InputMap.get_actions():
		if not ProjectSettings.has_setting("input/%s" % action) or _is_excluded(action):
			continue
		var definition: GodKeybindSetting = GodKeybindSetting.new()
		definition.id = action
		definitions.append(definition)
	return definitions

func _is_excluded(action: StringName) -> bool:
	var action_name: String = String(action)
	for prefix: String in excluded_prefixes:
		if action_name.begins_with(prefix):
			return true
	return false
