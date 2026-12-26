## Base resource for setting definitions and their duplicated runtime instances.
## Subclasses define defaults and may override validation, normalization, application, and storage hooks.
class_name GodSetting
extends Resource

## Emitted after a valid value is normalized and applied, including during a reset.
signal value_changed(value: Variant)
## Requests that the registry update persistent storage for this runtime setting.
signal storage_requested(setting: GodSetting, is_reset: bool)

## Globally unique identifier and ConfigFile key.
@export var id: StringName:
	set(value):
		if _identity_locked and value != id:
			push_error('GodSetting "%s": cannot change the ID of a registered runtime setting.' % id)
			return
		id = value

## Previous ConfigFile keys accepted and migrated to [member id] during initialization.
@export var legacy_ids: PackedStringArray = []

## Optional label override. Defaults to the capitalized ID when left blank.
@export var display_name: String:
	get:
		return display_name if not display_name.is_empty() else String(id).capitalize()

## Optional explanatory text for settings interfaces.
@export_multiline var description: String = ""

var _value: Variant
var _identity_locked: bool = false

## Returns the current normalized runtime value.
func get_value() -> Variant:
	return _value

## Validates, normalizes, and applies [param value]. Returns [code]false[/code] when validation fails.
func set_value(value: Variant) -> bool:
	if not _is_valid(value):
		push_warning('GodSetting "%s": rejected invalid value.' % id)
		return false
	var normalized_value: Variant = _normalize(value)
	if _values_equal(_value, normalized_value):
		return true
	_set_value(normalized_value, false)
	return true

## Restores and applies a normalized copy of the setting's default value.
func reset() -> void:
	_set_value(_normalize(get_default_value()), true)

## Returns this setting's default value. Typed subclasses must override this method.
func get_default_value() -> Variant:
	return null

## Override to validate definition metadata before duplication. Return an empty string when valid.
func _get_registration_error() -> String:
	return ""

## Override to initialize runtime-only state after duplication and before loading a stored value.
## Return an empty string on success or a user-facing registration error.
func _prepare_runtime() -> String:
	return ""

## Returns whether [param value] should have an explicit entry in persistent storage.
func _should_store_value(_value_to_store: Variant) -> bool:
	return true

## Compares normalized runtime values for unchanged-update suppression and sparse storage.
func _values_equal(first: Variant, second: Variant) -> bool:
	return typeof(first) == typeof(second) and first == second

## Returns display labels for index-based settings, or an empty array when choices do not apply.
func get_choices() -> PackedStringArray:
	return []

## Converts a runtime value into its canonical ConfigFile representation.
func _encode_value(value: Variant) -> Variant:
	return value

## Converts a ConfigFile value into the representation consumed by this setting.
func _decode_value(stored_value: Variant) -> Variant:
	return stored_value

## Override to apply a normalized value to an engine or game system.
func _apply(_value: Variant) -> void:
	pass

## Override to enforce type, range, or domain constraints before a value is accepted.
func _is_valid(value: Variant) -> bool:
	return typeof(value) == typeof(get_default_value())

## Override to convert an accepted value into its canonical runtime representation.
func _normalize(value: Variant) -> Variant:
	return value

func _initialize_value(value: Variant) -> bool:
	var is_valid: bool = _is_valid(value)
	_value = _normalize(value if is_valid else get_default_value())
	_apply(_value)
	return is_valid

func _lock_identity() -> void:
	_identity_locked = true

func _set_value(value: Variant, is_reset: bool) -> void:
	_value = value
	_apply(_value)
	value_changed.emit(_value)
	storage_requested.emit(self, is_reset)
