@tool
## Option setting that applies common frame-rate presets to [member Engine.max_fps].
class_name GodecoFPSSetting
extends GodecoOptionSetting

const PRESET_VALUES: PackedInt32Array = [30, 60, 90, 120, 144, 240, 0]

func _init() -> void:
	choices = [
		GodecoSettingChoice.new(&"30", "30"),
		GodecoSettingChoice.new(&"60", "60"),
		GodecoSettingChoice.new(&"90", "90"),
		GodecoSettingChoice.new(&"120", "120"),
		GodecoSettingChoice.new(&"144", "144"),
		GodecoSettingChoice.new(&"240", "240"),
		GodecoSettingChoice.new(&"no_limit", "No Limit"),
	]
	default_value = 1

func _uses_fixed_choices() -> bool:
	return true

func decode_value(stored_value: Variant) -> Variant:
	if typeof(stored_value) == TYPE_INT:
		return PRESET_VALUES.find(stored_value)
	return super(stored_value)

func apply_value(value: Variant) -> void:
	Engine.max_fps = PRESET_VALUES[value]