## Slider setting that applies linear volume to an AudioServer bus in decibels.
class_name GodecoAudioSetting
extends GodecoSliderSetting

## Audio bus controlled by this normalized linear volume.
@export var bus_name: StringName = &"Master"

func get_registration_error() -> String:
	var parent_error: String = super()
	if not parent_error.is_empty():
		return parent_error
	if min_value < 0.0 or max_value > 1.0:
		return "range must remain within linear volume bounds 0.0 to 1.0"
	return ""

func prepare_runtime() -> String:
	return 'references missing audio bus "%s"' % bus_name if AudioServer.get_bus_index(bus_name) == -1 else ""

func apply_value(value: Variant) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_warning('GodecoAudioSetting "%s": audio bus "%s" does not exist.' % [id, bus_name])
		return
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(clampf(value, 0.0, 1.0)))
