extends Control
class_name PauseMenu

signal main_menu_requested
signal resume_requested
signal audio_settings_closed
signal audio_settings_changed(music_enabled: bool, sound_effects_enabled: bool)

@onready var _audio_settings: AudioSettingsPanel = $AudioSettings
@onready var _panel: Control = $CenterPanel
@onready var _audio_button: Button = $CenterPanel/Contents/AudioButton

@onready var _resume_button: Button = $CenterPanel/Contents/ResumeButton


func _ready() -> void:
	MicroTransition.install(self, _panel, false)
	$CenterPanel/Contents/MainMenuButton.pressed.connect(func() -> void: main_menu_requested.emit())
	_resume_button.pressed.connect(_on_resume_pressed)
	_audio_button.pressed.connect(open_audio_settings)
	_audio_settings.close_requested.connect(_close_audio)
	_audio_settings.settings_changed.connect(_on_settings_changed)


func _input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"pause"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return

	get_viewport().set_input_as_handled()
	if _audio_settings.visible:
		_close_audio()
	else:
		resume_requested.emit()


func _on_resume_pressed() -> void:
	resume_requested.emit()


func set_audio_settings(music: bool, effects: bool) -> void:
	_audio_settings.set_settings(music, effects)


func grab_initial_focus() -> void:
	_resume_button.grab_focus()


func open_audio_settings() -> void:
	_panel.hide()
	_audio_settings.show()
	_audio_settings.grab_initial_focus()


func _close_audio() -> void:
	_audio_settings.hide()
	_panel.show()
	_audio_button.grab_focus()
	audio_settings_closed.emit()


func _on_settings_changed(music: bool, effects: bool) -> void:
	audio_settings_changed.emit(music, effects)
