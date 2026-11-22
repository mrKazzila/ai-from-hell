extends Area2D
class_name InteractionTarget

const INTERACT_ACTION: StringName = &"interact"
const MIMIC_ACTION: StringName = &"mimic"

signal action_requested(action: StringName)

@export var target_id: StringName
@export var display_name: String = "Object"
@export var interaction_prompt: String = "Interact"
@export var mimic_prompt: String = "Hide"
@export var highlight_radius: float = 18.0
@export var interact_available: bool = false
@export var mimic_available: bool = false

var _highlighted: bool = false


func is_action_available(action: StringName) -> bool:
	match action:
		INTERACT_ACTION:
			return interact_available
		MIMIC_ACTION:
			return mimic_available
		_:
			return false


func get_action_prompt(action: StringName) -> String:
	match action:
		INTERACT_ACTION:
			return interaction_prompt
		MIMIC_ACTION:
			return mimic_prompt
		_:
			return ""


func request_action(action: StringName) -> bool:
	if not is_action_available(action):
		return false

	action_requested.emit(action)
	return true


func set_highlighted(value: bool) -> void:
	if _highlighted == value:
		return

	_highlighted = value
	queue_redraw()


func _draw() -> void:
	if _highlighted:
		draw_arc(Vector2.ZERO, highlight_radius, 0.0, TAU, 32, Color("79e9ff"), 2.0)