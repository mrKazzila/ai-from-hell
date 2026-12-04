@tool
extends StaticBody2D
class_name Furniture

const WORLD_SOLID_MASK: int = 1
const VISION_BLOCKER_MASK: int = 16

@export var footprint: Vector2 = Vector2(32.0, 32.0):
	set(value):
		footprint = value
		_update_geometry()

@export var art_region: Rect2 = Rect2(0.0, 64.0, 96.0, 48.0):
	set(value):
		art_region = value
		_update_geometry()

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Sprite2D = $Visual


func _ready() -> void:
	collision_layer = WORLD_SOLID_MASK | VISION_BLOCKER_MASK
	collision_mask = 0
	_update_geometry()


func _update_geometry() -> void:
	if not is_node_ready():
		return

	var rectangle: RectangleShape2D = _collision_shape.shape as RectangleShape2D
	rectangle.size = footprint
	_visual.region_rect = art_region
	queue_redraw()


func _draw() -> void:
	# A short southeast contact shadow, behind the existing sprite and footprint.
	var base: Rect2 = Rect2(-footprint * 0.5 + Vector2(3, 5), footprint)
	draw_rect(base, Color(0.06, 0.07, 0.11, 0.25))
	draw_rect(Rect2(Vector2(base.position.x, footprint.y * 0.5 - 2), Vector2(footprint.x - 3, 4)), Color(0.06, 0.07, 0.11, 0.3))
