extends Node
class_name PlayerInput

const GAMEPLAY_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"interact", &"mimic",
]

var _interact_latched: bool = false
var _mimic_latched: bool = false
var _mimic_pending: bool = false


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		return
	_release_gameplay_actions()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"mimic"):
		_mimic_pending = true
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and (key_event.meta_pressed or key_event.keycode == KEY_META):
			_release_gameplay_actions()


func _release_gameplay_actions() -> void:
	for action: StringName in GAMEPLAY_ACTIONS:
		Input.action_release(action)
	_interact_latched = false
	_mimic_latched = false
	_mimic_pending = false


func get_movement_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func is_interaction_held() -> bool:
	return Input.is_action_pressed(&"interact")


func get_interaction_intent() -> StringName:
	var interact_is_pressed: bool = Input.is_action_pressed(&"interact")
	var mimic_is_pressed: bool = Input.is_action_pressed(&"mimic")
	var interact_pressed: bool = interact_is_pressed and not _interact_latched
	var mimic_pressed: bool = _mimic_pending or (mimic_is_pressed and not _mimic_latched)
	_interact_latched = interact_is_pressed
	_mimic_latched = mimic_is_pressed
	_mimic_pending = false
	if interact_pressed:
		return &"interact"
	if mimic_pressed:
		return &"mimic"
	return &""
