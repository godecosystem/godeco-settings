## Floating-point setting with an exported default value.
class_name GodecoFloatSetting
extends GodecoSetting

## Value restored by [method GodecoSetting.reset].
@export var default_value: float = 0.0

func get_default_value() -> Variant:
	return default_value