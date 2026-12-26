## Structured issue reported while initializing or persisting God Settings.
class_name GodSettingsDiagnostic
extends RefCounted

enum Severity {
	WARNING,
	ERROR,
}

var severity: Severity
var code: StringName
var message: String
var section_id: StringName
var setting_id: StringName
var provider_id: StringName

func _init(
	diagnostic_severity: Severity,
	diagnostic_code: StringName,
	diagnostic_message: String,
	diagnostic_section_id: StringName = &"",
	diagnostic_setting_id: StringName = &"",
	diagnostic_provider_id: StringName = &"",
) -> void:
	severity = diagnostic_severity
	code = diagnostic_code
	message = diagnostic_message
	section_id = diagnostic_section_id
	setting_id = diagnostic_setting_id
	provider_id = diagnostic_provider_id