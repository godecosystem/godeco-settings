## InputMap-backed setting that stores an array of events for one action.
## Original project events become the runtime default; only overrides are persisted.
class_name GodKeybindSetting
extends GodSetting

var _default_events: Array = []

func get_default_value() -> Variant:
	return _default_events.duplicate(true)

func _prepare_runtime() -> String:
	if not InputMap.has_action(id):
		return "does not reference an InputMap action"
	_default_events = InputMap.action_get_events(id).duplicate(true)
	return ""

func _should_store_value(value: Variant) -> bool:
	return not _values_equal(value, _default_events)

func _values_equal(first: Variant, second: Variant) -> bool:
	if typeof(first) != TYPE_ARRAY or typeof(second) != TYPE_ARRAY or first.size() != second.size():
		return false
	for index: int in first.size():
		var first_event: Variant = first[index]
		var second_event: Variant = second[index]
		if not first_event is InputEvent or not second_event is InputEvent:
			return false
		if not first_event.is_match(second_event, true):
			return false
	return true

func _is_valid(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY:
		return false
	for event: Variant in value:
		if not event is InputEvent:
			return false
	return true

func _apply(value: Variant) -> void:
	InputMap.action_erase_events(id)
	for event: InputEvent in value:
		InputMap.action_add_event(id, event)
