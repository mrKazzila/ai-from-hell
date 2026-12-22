extends Control
class_name MainMenu

signal play_requested
signal audio_settings_changed(music_enabled: bool, sound_effects_enabled: bool)

var hall: HallOfChaos
var _hall_dialog: HallDialog

@onready var _hall_button: Button = $MenuContent/HallButton
@onready var _hall_countdown: CountdownBadge = $MenuContent/HallCountdown
@onready var _menu_content: Control = $MenuContent
@onready var _play_button: Button = $MenuContent/PlayButton
@onready var _help_button: Button = $MenuContent/HelpButton
@onready var _credits_button: Button = $MenuContent/CreditsButton
@onready var _audio_button: Button = $MenuContent/AudioButton
@onready var _how_to_play: HowToPlay = $HowToPlay
@onready var _credits: CreditsScreen = $Credits
@onready var _audio_settings: AudioSettingsPanel = $AudioSettings


func _ready() -> void:
	MicroTransition.install(self, _menu_content, false)
	_hall_button.icon = HallDialog.TROPHY
	_hall_dialog = HallDialog.new()
	_hall_dialog.name = "HallDialog"
	add_child(_hall_dialog)
	_hall_button.pressed.connect(_on_hall_pressed)
	_hall_dialog.close_requested.connect(func() -> void: _close_modal(_hall_dialog, _hall_button))
	_play_button.pressed.connect(_on_play_pressed)
	_help_button.pressed.connect(_on_help_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	_audio_button.pressed.connect(_on_audio_pressed)
	_how_to_play.close_requested.connect(_on_how_to_play_closed)
	_credits.close_requested.connect(_on_credits_closed)
	_audio_settings.close_requested.connect(_on_audio_settings_closed)
	_audio_settings.settings_changed.connect(_on_audio_settings_changed)
	if hall != null:
		hall.leaderboard_changed.connect(_update_hall_countdown)
		hall.countdown_updated.connect(_update_hall_countdown)
	_update_hall_countdown()


func set_audio_settings(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	_audio_settings.set_settings(music_is_enabled, effects_are_enabled)


func _on_play_pressed() -> void:
	if not _play_button.disabled:
		play_requested.emit()


func _on_help_pressed() -> void:
	_open_modal(_how_to_play)
	_how_to_play.grab_initial_focus()


func _on_credits_pressed() -> void:
	_open_modal(_credits)
	_credits.grab_initial_focus()


func _on_audio_pressed() -> void:
	_open_modal(_audio_settings)
	_audio_settings.grab_initial_focus()


func _on_hall_pressed() -> void:
	if hall != null:
		hall.tick()
	_open_modal(_hall_dialog)
	_hall_dialog.show_hall(hall)


func _update_hall_countdown() -> void:
	if hall == null or not hall.has_active_period():
		_hall_countdown.hide()
		return
	_hall_countdown.set_countdown(hall.remaining_seconds())


func _open_modal(modal: Control) -> void:
	for button: Button in [_play_button, _help_button, _credits_button, _audio_button, _hall_button]:
		button.disabled = true
	modal.show()


func _on_how_to_play_closed() -> void:
	_close_modal(_how_to_play, _help_button)


func _on_credits_closed() -> void:
	_close_modal(_credits, _credits_button)


func _on_audio_settings_closed() -> void:
	_close_modal(_audio_settings, _audio_button)


func _close_modal(modal: Control, return_focus: Button) -> void:
	modal.hide()
	for button: Button in [_play_button, _help_button, _credits_button, _audio_button, _hall_button]:
		button.disabled = false
	return_focus.grab_focus()


func _on_audio_settings_changed(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	audio_settings_changed.emit(music_is_enabled, effects_are_enabled)
