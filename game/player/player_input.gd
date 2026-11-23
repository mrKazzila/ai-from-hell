extends Node
class_name PlayerInput

var _interact_latched: bool = false
var _mimic_latched: bool = false


func get_movement_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func is_interaction_held() -> bool:
	return Input.is_action_pressed(&"interact")


func get_interaction_intent() -> StringName:
	var interact_is_pressed: bool = Input.is_action_pressed(&"interact")
	var mimic_is_pressed: bool = Input.is_action_pressed(&"mimic")
	var interact_pressed: bool = interact_is_pressed and not _interact_latched
	var mimic_pressed: bool = mimic_is_pressed and not _mimic_latched
	_interact_latched = interact_is_pressed
	_mimic_latched = mimic_is_pressed
	if interact_pressed:
		return &"interact"
	if mimic_pressed:
		return &"mimic"
	return &""