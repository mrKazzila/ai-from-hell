extends Node
class_name PlayerInput

var _interact_latched: bool = false
var _mimic_latched: bool = false


func get_movement_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func get_interaction_intent() -> StringName:
	if not Input.is_action_pressed(&"interact"):
		_interact_latched = false
	if not Input.is_action_pressed(&"mimic"):
		_mimic_latched = false

	var interact_pressed: bool = not _interact_latched and Input.is_action_just_pressed(&"interact")
	var mimic_pressed: bool = not _mimic_latched and Input.is_action_just_pressed(&"mimic")
	_interact_latched = _interact_latched or interact_pressed
	_mimic_latched = _mimic_latched or mimic_pressed
	if interact_pressed:
		return &"interact"
	if mimic_pressed:
		return &"mimic"
	return &""