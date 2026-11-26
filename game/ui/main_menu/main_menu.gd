extends Control
class_name MainMenu

signal play_requested
signal audio_settings_changed(music_enabled: bool, sound_effects_enabled: bool)

@onready var _menu_content: Control = $MenuContent
@onready var _play_button: Button = $MenuContent/PlayButton
@onready var _help_button: Button = $MenuContent/HelpButton
@onready var _credits_button: Button = $MenuContent/CreditsButton
@onready var _audio_button: Button = $MenuContent/AudioButton
@onready var _how_to_play: HowToPlay = $HowToPlay
@onready var _credits: CreditsScreen = $Credits
@onready var _audio_settings: AudioSettingsPanel = $AudioSettings


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_help_button.pressed.connect(_on_help_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	_audio_button.pressed.connect(_on_audio_pressed)
	_how_to_play.close_requested.connect(_on_how_to_play_closed)
	_credits.close_requested.connect(_on_credits_closed)
	_audio_settings.close_requested.connect(_on_audio_settings_closed)
	_audio_settings.settings_changed.connect(_on_audio_settings_changed)
	_style_menu_buttons()


func set_audio_settings(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	_audio_settings.set_settings(music_is_enabled, effects_are_enabled)


func _on_play_pressed() -> void:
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


func _open_modal(modal: Control) -> void:
	_menu_content.hide()
	modal.show()


func _on_how_to_play_closed() -> void:
	_close_modal(_how_to_play, _help_button)


func _on_credits_closed() -> void:
	_close_modal(_credits, _credits_button)


func _on_audio_settings_closed() -> void:
	_close_modal(_audio_settings, _audio_button)


func _close_modal(modal: Control, return_focus: Button) -> void:
	modal.hide()
	_menu_content.show()
	return_focus.grab_focus()


func _on_audio_settings_changed(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	audio_settings_changed.emit(music_is_enabled, effects_are_enabled)


func _style_menu_buttons() -> void:
	_style_button(
		_play_button,
		Color("4fe0ef"),
		Color("102b3c"),
		Color("d4ffff"),
		16,
		4
	)
	var secondary_fill: Color = Color("10253d")
	var secondary_text: Color = Color("e8f7ff")
	var secondary_accent: Color = Color("54e0f2")
	_style_button(_help_button, secondary_fill, secondary_text, secondary_accent, 14, 2)
	_style_button(_credits_button, secondary_fill, secondary_text, secondary_accent, 12, 2)
	_style_button(_audio_button, secondary_fill, secondary_text, secondary_accent, 14, 2)


func _style_button(
	button: Button,
	fill_color: Color,
	text_color: Color,
	accent_color: Color,
	corner_radius: int,
	border_width: int
) -> void:
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)
	button.add_theme_stylebox_override(
		"normal",
		_make_button_style(fill_color, accent_color, corner_radius, border_width)
	)
	button.add_theme_stylebox_override(
		"hover",
		_make_button_style(fill_color.lightened(0.16), Color.WHITE, corner_radius, border_width)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_make_button_style(fill_color.darkened(0.12), accent_color, corner_radius, border_width)
	)
	button.add_theme_stylebox_override(
		"focus",
		_make_button_style(fill_color, Color.WHITE, corner_radius, border_width + 1)
	)


func _make_button_style(
	fill_color: Color,
	accent_color: Color,
	corner_radius: int,
	border_width: int
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = accent_color
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = corner_radius
	style.corner_radius_top_right = corner_radius
	style.corner_radius_bottom_right = corner_radius
	style.corner_radius_bottom_left = corner_radius
	style.content_margin_left = 18.0
	style.content_margin_top = 8.0
	style.content_margin_right = 18.0
	style.content_margin_bottom = 8.0
	return style