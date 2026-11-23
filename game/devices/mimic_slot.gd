extends Node
class_name MimicSlot

var _occupied: bool = false


func can_enter() -> bool:
	return not _occupied


func enter() -> bool:
	if not can_enter():
		return false

	_occupied = true
	return true


func leave() -> void:
	_occupied = false


func is_occupied() -> bool:
	return _occupied