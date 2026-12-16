extends Control
class_name CreditsScreen

signal close_requested

@onready var _close_button: Button = $CenterPanel/Contents/CloseButton
@onready var _scroll: ScrollContainer = $CenterPanel/Contents/Scroll


func _ready() -> void:
	MicroTransition.install(self, $CenterPanel, true)
	_close_button.pressed.connect(_on_close_pressed)


func grab_initial_focus() -> void:
	_close_button.grab_focus()
	# Reset after the containers have laid out the newly visible content.
	_scroll.set_deferred("scroll_vertical", 0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"pause"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	get_viewport().set_input_as_handled()
	close_requested.emit()


func _on_close_pressed() -> void:
	close_requested.emit()
