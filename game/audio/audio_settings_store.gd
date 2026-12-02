extends RefCounted
class_name AudioSettingsStore

var music_enabled: bool = true
var sfx_enabled: bool = true
var path: String


func _init(settings_path: String = "user://settings.cfg") -> void:
	path = settings_path


func load_settings() -> Error:
	music_enabled = true
	sfx_enabled = true
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(path)
	if error != OK:
		return error
	var music_value: Variant = config.get_value("audio", "music_enabled", true)
	var sfx_value: Variant = config.get_value("audio", "sfx_enabled", true)
	if music_value is bool:
		music_enabled = music_value
	if sfx_value is bool:
		sfx_enabled = sfx_value
	return OK


func set_settings(music: bool, effects: bool) -> Error:
	# Memory remains authoritative if persistent storage is unavailable.
	music_enabled = music
	sfx_enabled = effects
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "sfx_enabled", sfx_enabled)
	return config.save(path)
