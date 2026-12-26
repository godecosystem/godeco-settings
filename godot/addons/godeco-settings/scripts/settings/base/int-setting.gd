## Integer setting with an exported default value.
class_name GodIntSetting
extends GodSetting

## Value restored by [method GodSetting.reset].
@export var default_value: int = 0

func get_default_value() -> Variant:
	return default_value