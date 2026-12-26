@tool
## Option setting that applies windowed, fullscreen, or borderless mode through DisplayServer.
## Boolean values remain accepted for compatibility with settings saved by earlier versions.
class_name GodFullscreenSetting
extends GodOptionSetting

enum Mode {
	WINDOWED,
	FULLSCREEN,
	BORDERLESS,
}

func _init() -> void:
	choices = [
		GodSettingChoice.new(&"windowed", "Windowed"),
		GodSettingChoice.new(&"fullscreen", "Fullscreen"),
		GodSettingChoice.new(&"borderless", "Borderless"),
	]

func _uses_fixed_choices() -> bool:
	return true

func _is_valid(value: Variant) -> bool:
	return typeof(value) == TYPE_BOOL or super(value)

func _normalize(value: Variant) -> Variant:
	if typeof(value) == TYPE_BOOL:
		return Mode.FULLSCREEN if value else Mode.WINDOWED
	return value

func _apply(value: Variant) -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, value == Mode.BORDERLESS)
	match value:
		Mode.FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Mode.BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)