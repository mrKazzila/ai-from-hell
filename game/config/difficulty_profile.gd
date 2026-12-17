extends Resource
class_name DifficultyProfile

enum Tier { CALM, ANNOYED, SUSPICIOUS, FURIOUS, BERSERK }

@export_range(0.0, 115.0, 1.0) var anger_min: float
@export var tier: Tier = Tier.CALM
@export var move_speed_multiplier: float
@export var chase_speed_multiplier: float
@export var patrol_interval: float
@export var vision_distance: float
@export var vision_angle: float
@export_range(0.0, 240.0, 1.0) var close_vision_distance: float = 0.0
@export_range(0.0, 180.0, 1.0) var close_vision_angle: float = 0.0
@export var detection_duration: float
@export var capture_distance: float
@export var inspection_duration: float


func is_berserk() -> bool:
	return tier == Tier.BERSERK
