extends CharacterBody2D
class_name AIAgent

const MOVE_SPEED: float = 120.0
const WORLD_SOLID_MASK: int = 1

@onready var _player_input: PlayerInput = $PlayerInput
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _physics_process(_delta: float) -> void:
	velocity = _player_input.get_movement_vector() * MOVE_SPEED
	move_and_slide()


func can_occupy_position(world_position: Vector2) -> bool:
	if not is_inside_tree() or _collision_shape.shape == null:
		return false

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _collision_shape.shape
	query.transform = Transform2D(0.0, world_position)
	query.collision_mask = WORLD_SOLID_MASK
	query.collide_with_bodies = true
	var overlaps: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 1)
	return overlaps.is_empty()