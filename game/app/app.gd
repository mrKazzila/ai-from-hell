extends Node

const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")

@onready var _screen_container: Node = $ScreenContainer


func _ready() -> void:
	_screen_container.add_child(ROUND_SCENE.instantiate())