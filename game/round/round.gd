extends Node2D

@onready var _house: House = $House
@onready var _agent: AIAgent = $Actors/AIAgent


func _ready() -> void:
	_agent.global_position = _house.get_sandbox_exit_point().global_position