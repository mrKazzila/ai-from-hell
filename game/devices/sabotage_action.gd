extends Resource
class_name SabotageAction

enum Kind { ORDINARY, SECRET }

@export var kind: Kind = Kind.ORDINARY
@export var action_id: StringName
@export var display_name: String = "Sabotage"
@export_range(0, 115, 1) var anger_gain: int = 0
@export var noise_level: GameBalance.NoiseLevel = GameBalance.NoiseLevel.NONE
@export_range(0.1, 10.0, 0.1) var duration: float = 1.0
@export var effect_id: StringName