## Color setting with an exported default value.
class_name GodecoColorSetting
extends GodecoSetting

## Value restored by [method GodecoSetting.reset].
@export var default_value: Color = Color.WHITE

func get_default_value() -> Variant:
	return default_value