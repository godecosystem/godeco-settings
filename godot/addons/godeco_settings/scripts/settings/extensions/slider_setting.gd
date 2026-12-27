## Floating-point setting constrained to a range and quantized to fixed increments.
class_name GodecoSliderSetting
extends GodecoFloatSetting

## Inclusive lower bound.
@export var min_value: float = 0.0
## Inclusive upper bound.
@export var max_value: float = 1.0
## Increment used to snap accepted values relative to [member min_value].
@export var step: float = 0.01

func get_registration_error() -> String:
	if min_value > max_value:
		return "minimum value cannot exceed maximum value"
	if step <= 0.0:
		return "step must be greater than zero"
	return ""

func normalize_value(value: Variant) -> Variant:
	if typeof(value) == TYPE_FLOAT and step > 0.0:
		return clampf(snappedf(value - min_value, step) + min_value, min_value, max_value)
	return value

func is_valid_value(value: Variant) -> bool:
	return super(value) and min_value <= max_value and step > 0.0 and value >= min_value and value <= max_value