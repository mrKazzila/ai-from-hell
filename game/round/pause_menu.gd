extends Control
class_name PauseMenu

signal resume_requested

@onready var _resume_button: Button = $CenterPanel/Contents/ResumeButton


func _ready() -> void:
	_resume_button.pressed.connect(_on_resume_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"pause"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return

	get_viewport().set_input_as_handled()
	resume_requested.emit()


func _on_resume_pressed() -> void:
	resume_requested.emit()