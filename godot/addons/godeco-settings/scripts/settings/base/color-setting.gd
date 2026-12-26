## Color setting with an exported default value.
class_name GodColorSetting
extends GodSetting

## Value restored by [method GodSetting.reset].
@export var default_value: Color = Color.WHITE

func get_default_value() -> Variant:
	return default_value