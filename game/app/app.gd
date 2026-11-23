extends Node
class_name App

const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")

@onready var _screen_container: Node = $ScreenContainer

var _current_round: RoundController
var _restart_pending: bool = false


func _ready() -> void:
	_create_round()


func _create_round() -> void:
	_current_round = ROUND_SCENE.instantiate() as RoundController
	_current_round.restart_requested.connect(restart_round)
	_screen_container.add_child(_current_round)


func restart_round() -> void:
	if _current_round == null or _restart_pending:
		return
	_restart_pending = true
	call_deferred("_replace_round")


func _replace_round() -> void:
	if not _restart_pending:
		return
	_restart_pending = false
	if _current_round == null:
		return

	var old_round: RoundController = _current_round
	old_round.deactivate()
	get_tree().paused = false
	_screen_container.remove_child(old_round)
	old_round.queue_free()
	_current_round = null
	_create_round()