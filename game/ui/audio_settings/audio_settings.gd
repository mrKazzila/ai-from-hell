extends Control
class_name AudioSettingsPanel

signal close_requested
signal settings_changed(music_enabled: bool, sound_effects_enabled: bool)

@onready var _music_toggle: CheckButton = $CenterPanel/Contents/MusicToggle
@onready var _effects_toggle: CheckButton = $CenterPanel/Contents/EffectsToggle
@onready var _close_button: Button = $CenterPanel/Contents/CloseButton


func _ready() -> void:
	MicroTransition.install(self, $CenterPanel, true)
	_music_toggle.toggled.connect(_on_setting_toggled)
	_effects_toggle.toggled.connect(_on_setting_toggled)
	_close_button.pressed.connect(_on_close_pressed)
	_update_labels()


func set_settings(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	_music_toggle.set_pressed_no_signal(music_is_enabled)
	_effects_toggle.set_pressed_no_signal(effects_are_enabled)
	_update_labels()


func grab_initial_focus() -> void:
	_music_toggle.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"pause"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	get_viewport().set_input_as_handled()
	close_requested.emit()


func _on_setting_toggled(_enabled: bool) -> void:
	_update_labels()
	settings_changed.emit(_music_toggle.button_pressed, _effects_toggle.button_pressed)


func _on_close_pressed() -> void:
	close_requested.emit()

func _update_labels() -> void:
	_music_toggle.text = "Music  %s" % ("ON" if _music_toggle.button_pressed else "OFF")
	_effects_toggle.text = "Sound Effects  %s" % ("ON" if _effects_toggle.button_pressed else "OFF")
