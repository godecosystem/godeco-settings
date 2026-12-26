## Floating-point setting with an exported default value.
class_name GodFloatSetting
extends GodSetting

## Value restored by [method GodSetting.reset].
@export var default_value: float = 0.0

func get_default_value() -> Variant:
	return default_value