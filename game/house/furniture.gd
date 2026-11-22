@tool
extends StaticBody2D
class_name Furniture

const WORLD_SOLID_MASK: int = 1
const VISION_BLOCKER_MASK: int = 16

@export var footprint: Vector2 = Vector2(32.0, 32.0):
	set(value):
		footprint = value
		_update_geometry()
@export var surface_color: Color = Color("75654f"):
	set(value):
		surface_color = value
		_update_geometry()

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Polygon2D = $Visual


func _ready() -> void:
	collision_layer = WORLD_SOLID_MASK | VISION_BLOCKER_MASK
	collision_mask = 0
	_update_geometry()


func _update_geometry() -> void:
	if not is_node_ready():
		return

	var rectangle: RectangleShape2D = _collision_shape.shape as RectangleShape2D
	rectangle.size = footprint
	_visual.polygon = PackedVector2Array([
		Vector2(-footprint.x * 0.5, -footprint.y * 0.5),
		Vector2(footprint.x * 0.5, -footprint.y * 0.5),
		Vector2(footprint.x * 0.5, footprint.y * 0.5),
		Vector2(-footprint.x * 0.5, footprint.y * 0.5),
	])
	_visual.color = surface_color