extends CharacterBody2D
class_name AIAgent

const MOVE_SPEED: float = 120.0
const WORLD_SOLID_MASK: int = 1
const PLAYER_LAYER_INDEX: int = 2

enum LocationState { FREE, IN_SANDBOX }

@onready var _player_input: PlayerInput = $PlayerInput
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D

var location_state: LocationState = LocationState.FREE
var sandbox_bounds: Rect2


func _physics_process(delta: float) -> void:
	velocity = _player_input.get_movement_vector() * MOVE_SPEED
	if location_state == LocationState.IN_SANDBOX:
		_constrain_sandbox_movement(delta)
	move_and_slide()


func get_interaction_intent() -> StringName:
	return _player_input.get_interaction_intent()


func confine_to_sandbox(bounds: Rect2) -> void:
	location_state = LocationState.IN_SANDBOX
	sandbox_bounds = bounds
	set_collision_layer_value(PLAYER_LAYER_INDEX, false)
	velocity = Vector2.ZERO


func release_from_sandbox(spawn_position: Vector2) -> bool:
	if location_state != LocationState.IN_SANDBOX or not can_occupy_position(spawn_position):
		return false

	global_position = spawn_position
	location_state = LocationState.FREE
	sandbox_bounds = Rect2()
	set_collision_layer_value(PLAYER_LAYER_INDEX, true)
	velocity = Vector2.ZERO
	return true


func is_in_sandbox() -> bool:
	return location_state == LocationState.IN_SANDBOX


func get_body_collision_shape() -> CollisionShape2D:
	return _collision_shape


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


func _constrain_sandbox_movement(delta: float) -> void:
	var next_position: Vector2 = global_position + velocity * delta
	if not sandbox_bounds.has_point(Vector2(next_position.x, global_position.y)):
		velocity.x = 0.0
	if not sandbox_bounds.has_point(Vector2(global_position.x, next_position.y)):
		velocity.y = 0.0