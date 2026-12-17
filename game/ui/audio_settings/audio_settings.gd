extends Control
class_name AudioSettingsPanel

signal close_requested
signal settings_changed(music_enabled: bool, sound_effects_enabled: bool)

@onready var _music_toggle: CheckButton = $CenterPanel/Contents/MusicToggle
@onready var _effects_toggle: CheckButton = $CenterPanel/Contents/EffectsToggle
@onready var _close_button: Button = $CenterPanel/Contents/CloseButton


func _ready() -> void:
	MicroTransition.install(self, $CenterPanel, false)
	for toggle: CheckButton in [_music_toggle, _effects_toggle]:
		# Keep focus feedback in the row outline without changing its content.
		toggle.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		toggle.draw.connect(_draw_toggle_outline.bind(toggle))
		toggle.focus_entered.connect(toggle.queue_redraw)
		toggle.focus_exited.connect(toggle.queue_redraw)
		toggle.mouse_entered.connect(toggle.queue_redraw)
		toggle.mouse_exited.connect(toggle.queue_redraw)
	_music_toggle.toggled.connect(_on_setting_toggled)
	_effects_toggle.toggled.connect(_on_setting_toggled)
	_close_button.pressed.connect(_on_close_pressed)


func set_settings(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	_music_toggle.set_pressed_no_signal(music_is_enabled)
	_effects_toggle.set_pressed_no_signal(effects_are_enabled)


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
	settings_changed.emit(_music_toggle.button_pressed, _effects_toggle.button_pressed)


func _on_close_pressed() -> void:
	close_requested.emit()

func _draw_toggle_outline(toggle: CheckButton) -> void:
	# CheckButton draws its icon and text, but does not keep the button row's
	# normal StyleBox visible. Draw a border independently of hover and focus.
	var outline: StyleBoxFlat = StyleBoxFlat.new()
	outline.bg_color = Color.TRANSPARENT
	outline.draw_center = false
	outline.border_color = Color("43d9ed") if toggle.has_focus() or toggle.is_hovered() else Color("2299b6")
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(18)
	toggle.draw_style_box(outline, Rect2(Vector2.ZERO, toggle.size))
