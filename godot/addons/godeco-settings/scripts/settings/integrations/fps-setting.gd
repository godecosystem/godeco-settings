@tool
## Option setting that applies common frame-rate presets to [member Engine.max_fps].
class_name GodFPSSetting
extends GodOptionSetting

const PRESET_VALUES: PackedInt32Array = [30, 60, 90, 120, 144, 240, 0]

func _init() -> void:
	choices = [
		GodSettingChoice.new(&"30", "30"),
		GodSettingChoice.new(&"60", "60"),
		GodSettingChoice.new(&"90", "90"),
		GodSettingChoice.new(&"120", "120"),
		GodSettingChoice.new(&"144", "144"),
		GodSettingChoice.new(&"240", "240"),
		GodSettingChoice.new(&"no_limit", "No Limit"),
	]
	default_value = 1

func _uses_fixed_choices() -> bool:
	return true

func _decode_value(stored_value: Variant) -> Variant:
	if typeof(stored_value) == TYPE_INT:
		return PRESET_VALUES.find(stored_value)
	return super(stored_value)

func _apply(value: Variant) -> void:
	Engine.max_fps = PRESET_VALUES[value]