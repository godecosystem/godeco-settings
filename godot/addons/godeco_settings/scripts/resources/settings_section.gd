## Ordered category of setting definitions exposed by the discovery API.
class_name GodecoSettingsSection
extends Resource

## Emitted when a setting in this section or a descendant changes.
signal setting_changed(setting: GodecoSetting)

## Local ID, unique among sibling sections.
@export var id: StringName:
	set(value):
		if _identity_locked and value != id:
			push_error('GodecoSettingsSection "%s": cannot change the ID of a registered runtime section.' % id)
			return
		id = value

## Optional category label. Defaults to the capitalized ID when left blank.
@export var display_name: String:
	get:
		return display_name if not display_name.is_empty() else String(id).capitalize()

## Optional category description for settings interfaces.
@export_multiline var description: String = ""

## Settings displayed and registered in this section, in display order.
@export var settings: Array[GodecoSetting] = []

## Nested sections, in display order.
@export var sections: Array[GodecoSettingsSection] = []

## Full path assigned to a registered runtime section.
var path: StringName:
	set(value):
		if _identity_locked and value != path:
			push_error('GodecoSettingsSection "%s": cannot change the path of a registered runtime section.' % id)
			return
		path = value

var _identity_locked: bool = false
var _parent_section_ref: WeakRef

## Parent runtime section, or null for a top-level section.
var parent_section: GodecoSettingsSection:
	get:
		return _parent_section_ref.get_ref() as GodecoSettingsSection if _parent_section_ref != null else null

## Returns this section's settings and those in descendant sections, in display order.
func get_all_settings() -> Array[GodecoSetting]:
	var result: Array[GodecoSetting] = []
	var active: Dictionary[int, bool] = {}
	_collect_settings(self, result, active)
	return result

func _collect_settings(section: GodecoSettingsSection, result: Array[GodecoSetting], active: Dictionary[int, bool]) -> void:
	var instance_id: int = section.get_instance_id()
	if active.has(instance_id):
		push_error('GodecoSettingsSection "%s": cannot collect settings from a cyclic section.' % section.id)
		return
	active[instance_id] = true
	for setting: GodecoSetting in section.settings:
		if setting == null:
			push_error('GodecoSettingsSection "%s": cannot collect a null setting.' % section.id)
			continue
		result.append(setting)
	for child: GodecoSettingsSection in section.sections:
		if child == null:
			push_error('GodecoSettingsSection "%s": cannot collect settings from a null section.' % section.id)
			continue
		_collect_settings(child, result, active)
	active.erase(instance_id)

## Returns whether all settings in this section and its descendants are at their defaults.
func is_default() -> bool:
	for setting: GodecoSetting in settings:
		if not setting.is_default():
			return false
	for section: GodecoSettingsSection in sections:
		if not section.is_default():
			return false
	return true

## Returns whether any session setting in this subtree differs from its baseline.
func is_modified() -> bool:
	for setting: GodecoSetting in settings:
		if setting.is_modified():
			return true
	for section: GodecoSettingsSection in sections:
		if section.is_modified():
			return true
	return false

func set_parent_section(section: GodecoSettingsSection) -> void:
	if _identity_locked and section != parent_section:
		push_error('GodecoSettingsSection "%s": cannot change the parent of a registered section.' % path)
		return
	_parent_section_ref = weakref(section) if section != null else null

func notify_setting_changed(setting: GodecoSetting) -> void:
	setting_changed.emit(setting)
	var parent: GodecoSettingsSection = parent_section
	if parent != null:
		parent.notify_setting_changed(setting)

func lock_identity() -> void:
	_identity_locked = true
