## Boolean setting with an exported default value.
class_name GodBoolSetting
extends GodSetting

## Value restored by [method GodSetting.reset].
@export var default_value: bool = false

func get_default_value() -> Variant:
	return default_value