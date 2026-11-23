extends Node
class_name App

const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")

@onready var _screen_container: Node = $ScreenContainer

var _current_round: RoundController


func _ready() -> void:
	_create_round()


func _create_round() -> void:
	_current_round = ROUND_SCENE.instantiate() as RoundController
	_screen_container.add_child(_current_round)


func restart_round() -> void:
	if _current_round == null:
		return

	_screen_container.remove_child(_current_round)
	_current_round.queue_free()
	_create_round()