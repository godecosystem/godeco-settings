## Boolean setting with an exported default value.
class_name GodecoBoolSetting
extends GodecoSetting

## Value restored by [method GodecoSetting.reset].
@export var default_value: bool = false

func get_default_value() -> Variant:
	return default_value