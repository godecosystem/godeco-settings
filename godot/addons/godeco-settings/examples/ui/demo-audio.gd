extends RefCounted

const BUS_SETTING_IDS: Array[StringName] = [
	&"gameplay_volume",
	&"music_volume",
	&"ui_volume",
	&"dialogue_volume",
]

var _bus_names: Array[StringName] = []

func setup(config: GodecoSettingsConfig) -> bool:
	if not _bus_names.is_empty():
		push_error("Settings demo audio is already configured.")
		return false
	var audio_section: GodecoSettingsSection
	for section: GodecoSettingsSection in config.sections:
		if section != null and section.id == &"audio":
			audio_section = section
			break
	if audio_section == null:
		push_error("Settings demo is missing its audio section.")
		return false
	for id: StringName in BUS_SETTING_IDS:
		var audio: GodecoAudioSetting
		for setting: GodecoSetting in audio_section.settings:
			if setting != null and setting.id == id:
				audio = setting as GodecoAudioSetting
				break
		if audio == null:
			push_error('Settings demo is missing the audio setting "%s".' % id)
			close()
			return false
		var bus_name: StringName = StringName("GodecoDemo_%s_%d" % [id, get_instance_id()])
		if AudioServer.get_bus_index(bus_name) != -1:
			push_error('Settings demo audio bus "%s" already exists.' % bus_name)
			close()
			return false
		AudioServer.add_bus()
		var index: int = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(index, bus_name)
		if AudioServer.get_bus_name(index) != bus_name:
			push_error('Settings demo could not create audio bus "%s".' % bus_name)
			AudioServer.remove_bus(index)
			close()
			return false
		AudioServer.set_bus_send(index, &"Master")
		_bus_names.append(bus_name)
		audio.bus_name = bus_name
	return true

func close() -> void:
	for bus_name: StringName in _bus_names:
		var index: int = AudioServer.get_bus_index(bus_name)
		if index != -1:
			AudioServer.remove_bus(index)
	_bus_names.clear()
