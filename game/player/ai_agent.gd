extends CharacterBody2D
class_name AIAgent

const MOVE_SPEED: float = 120.0

@onready var _player_input: PlayerInput = $PlayerInput


func _physics_process(_delta: float) -> void:
	velocity = _player_input.get_movement_vector() * MOVE_SPEED
	move_and_slide()