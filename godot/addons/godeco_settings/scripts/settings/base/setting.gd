## Base resource for setting definitions and their duplicated runtime instances.
## Subclasses define defaults and may override validation, normalization, application, and storage hooks.
class_name GodecoSetting
extends Resource

## Emitted after a valid value is normalized and applied, including during a reset.
signal value_changed(value: Variant)
## Requests that the registry update persistent storage for this runtime setting.
signal storage_requested(setting: GodecoSetting, is_reset: bool)

## Local ID, unique among settings in its section and used as the ConfigFile key.
@export var id: StringName:
	set(value):
		if _identity_locked and value != id:
			push_error('GodecoSetting "%s": cannot change the ID of a registered runtime setting.' % id)
			return
		id = value

## Optional label override. Defaults to the capitalized ID when left blank.
@export var display_name: String:
	get:
		return display_name if not display_name.is_empty() else String(id).capitalize()

## Optional explanatory text for settings interfaces.
@export_multiline var description: String = ""

## Full path assigned to a registered runtime setting.
var path: StringName:
	set(value):
		if _identity_locked and value != path:
			push_error('GodecoSetting "%s": cannot change the path of a registered runtime setting.' % id)
			return
		path = value

var _value: Variant
var _identity_locked: bool = false
var _parent_section_ref: WeakRef
var _session_baseline: Variant
var _has_session_baseline: bool = false
var _is_draft: bool = false
var _edits_blocked: bool = false

## Containing runtime section, or null for a definition or an orphaned setting.
var parent_section: GodecoSettingsSection:
	get:
		return _parent_section_ref.get_ref() as GodecoSettingsSection if _parent_section_ref != null else null

## Returns whether the current value matches the normalized developer default.
func is_default() -> bool:
	return values_equal(_value, normalize_value(get_default_value()))

## Returns whether this session setting differs from its session baseline.
func is_modified() -> bool:
	return _has_session_baseline and not values_equal(_value, _session_baseline)

## Restores the value captured when the session opened or was last applied.
func undo() -> void:
	if not _has_session_baseline:
		push_error('GodecoSetting "%s": undo requires a settings session.' % path)
		return
	set_value(copy_value(_session_baseline))

## Returns the current normalized runtime value.
func get_value() -> Variant:
	return _value

## Validates, normalizes, and applies [param value]. Returns [code]false[/code] when validation fails.
func set_value(value: Variant) -> bool:
	if _edits_blocked:
		push_warning('GodecoSetting "%s": session is closed or has conflicting external changes.' % path)
		return false
	if not is_valid_value(value):
		push_warning('GodecoSetting "%s": rejected invalid value.' % id)
		return false
	var normalized_value: Variant = normalize_value(value)
	if values_equal(_value, normalized_value):
		return true
	_set_value(normalized_value, false)
	return true

## Restores and applies a normalized copy of the setting's default value.
func reset() -> void:
	if _edits_blocked:
		push_warning('GodecoSetting "%s": session is closed or has conflicting external changes.' % path)
		return
	var default_value: Variant = normalize_value(get_default_value())
	if not values_equal(_value, default_value):
		_set_value(default_value, true)

## Returns this setting's default value. Typed subclasses must override this method.
func get_default_value() -> Variant:
	return null

## Override to validate definition metadata before duplication. Return an empty string when valid.
func get_registration_error() -> String:
	return ""

## Override to initialize runtime-only state after duplication and before loading a stored value.
## Return an empty string on success or a user-facing registration error.
func prepare_runtime() -> String:
	return ""

## Returns whether [param value] should have an explicit entry in persistent storage.
func should_store_value(_value_to_store: Variant) -> bool:
	return true

## Compares normalized runtime values for unchanged-update suppression and sparse storage.
func values_equal(first: Variant, second: Variant) -> bool:
	return typeof(first) == typeof(second) and first == second

## Returns display labels for index-based settings, or an empty array when choices do not apply.
func get_choices() -> PackedStringArray:
	return []

## Converts a runtime value into its canonical ConfigFile representation.
func encode_value(value: Variant) -> Variant:
	return value

## Converts a ConfigFile value into the representation consumed by this setting.
func decode_value(stored_value: Variant) -> Variant:
	return stored_value

## Override to apply a normalized value to an engine or game system.
func apply_value(_value: Variant) -> void:
	pass

## Override to enforce type, range, or domain constraints before a value is accepted.
func is_valid_value(value: Variant) -> bool:
	return typeof(value) == typeof(get_default_value())

## Override to convert an accepted value into its canonical runtime representation.
func normalize_value(value: Variant) -> Variant:
	return value

## Copies mutable values when creating a session snapshot.
func copy_value(value: Variant) -> Variant:
	if value is Array or value is Dictionary:
		return value.duplicate(true)
	return value

## Copies non-exported runtime data required by a session draft.
func copy_runtime_to(_draft: GodecoSetting) -> void:
	pass

func initialize_value(value: Variant) -> bool:
	if _identity_locked:
		push_error('GodecoSetting "%s": cannot reinitialize a registered setting.' % path)
		return false
	var is_valid: bool = is_valid_value(value)
	_value = normalize_value(value if is_valid else get_default_value())
	apply_value(_value)
	return is_valid

func lock_identity() -> void:
	_identity_locked = true

func set_parent_section(section: GodecoSettingsSection) -> void:
	if _identity_locked and section != parent_section:
		push_error('GodecoSetting "%s": cannot change the parent of a registered setting.' % path)
		return
	_parent_section_ref = weakref(section) if section != null else null

func set_session_baseline(value: Variant) -> void:
	if not _is_draft:
		push_error('GodecoSetting "%s": session baselines require a draft setting.' % path)
		return
	_session_baseline = copy_value(value)
	_has_session_baseline = true

func _set_value(value: Variant, is_reset: bool) -> void:
	_value = value
	if not _is_draft:
		apply_value(_value)
	value_changed.emit(_value)
	storage_requested.emit(self, is_reset)
