## InputMap-backed setting that stores an array of events for one action.
## Original project events become the runtime default; only overrides are persisted.
class_name GodecoKeybindSetting
extends GodecoSetting

## InputMap action to edit. An empty value uses this setting's local ID.
@export var action_id: StringName:
	set(value):
		if _identity_locked and value != action_id:
			push_error('GodecoKeybindSetting "%s": cannot change the action of a registered setting.' % id)
			return
		action_id = value

var _default_events: Array[InputEvent] = []

func get_action_id() -> StringName:
	return action_id if not action_id.is_empty() else id

func get_default_value() -> Variant:
	return copy_value(_default_events)

func get_value() -> Variant:
	return copy_value(_value)

func prepare_runtime() -> String:
	var action: StringName = get_action_id()
	if not InputMap.has_action(action):
		return "does not reference an InputMap action"
	_default_events.assign(copy_value(InputMap.action_get_events(action)))
	return ""

func should_store_value(value: Variant) -> bool:
	return not values_equal(value, normalize_value(_default_events))

func values_equal(first: Variant, second: Variant) -> bool:
	if typeof(first) != TYPE_ARRAY or typeof(second) != TYPE_ARRAY or first.size() != second.size():
		return false
	for index: int in first.size():
		var first_event: Variant = first[index]
		var second_event: Variant = second[index]
		if first_event == null or second_event == null:
			if first_event != second_event:
				return false
			continue
		if not first_event is InputEvent or not second_event is InputEvent:
			return false
		if not first_event.is_match(second_event, true):
			return false
	return true

func is_valid_value(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY:
		return false
	for index: int in value.size():
		var event: Variant = value[index]
		if event == null and index < 2:
			continue
		if not event is InputEvent:
			return false
	return true

func normalize_value(value: Variant) -> Variant:
	var events: Array = copy_value(value)
	while events.size() < 2:
		events.append(null)
	return events

func copy_value(value: Variant) -> Variant:
	if not value is Array:
		return value
	var events: Array = []
	for event: Variant in value:
		events.append(event.duplicate(true) if event is InputEvent else event)
	return events

func copy_runtime_to(draft: GodecoSetting) -> void:
	var keybind: GodecoKeybindSetting = draft as GodecoKeybindSetting
	keybind._default_events.assign(copy_value(_default_events))

func apply_value(value: Variant) -> void:
	var action: StringName = get_action_id()
	InputMap.action_erase_events(action)
	for event: InputEvent in value:
		if event != null:
			InputMap.action_add_event(action, event)
