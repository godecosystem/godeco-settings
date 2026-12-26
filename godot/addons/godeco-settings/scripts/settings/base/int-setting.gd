## Integer setting with an exported default value.
class_name GodecoIntSetting
extends GodecoSetting

## Value restored by [method GodecoSetting.reset].
@export var default_value: int = 0

func get_default_value() -> Variant:
	return default_value