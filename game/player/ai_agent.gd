extends CharacterBody2D
class_name AIAgent

const MOVE_SPEED: float = GameBalance.DEFAULT_AGENT_SPEED
const WORLD_SOLID_MASK: int = 1
const DEVELOPER_COLLISION_MASK: int = 4
const PLAYER_LAYER_INDEX: int = 2
const GLITCH_CYCLE_SECONDS: float = 0.6
const GLITCH_DURATION_SECONDS: float = 0.12

enum LocationState { FREE, IN_SANDBOX, POSSESSED, CAPTURED }
enum CurrentAction { NONE, SABOTAGING }

@onready var _player_input: PlayerInput = $PlayerInput
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _body_sprite: Sprite2D = $Body

var location_state: LocationState = LocationState.FREE
var move_speed: float = MOVE_SPEED
var sandbox_bounds: Rect2
var current_action: CurrentAction = CurrentAction.NONE
var current_mimic_device: Device
var current_sabotage_device: Device
var current_sabotage: SabotageAction
var _current_action_elapsed_seconds: float = 0.0
var _glitch_elapsed_seconds: float = 0.0


func advance_movement(delta: float, movement_vector: Vector2) -> void:
	_advance_glitch_animation(delta)
	if location_state == LocationState.POSSESSED or location_state == LocationState.CAPTURED:
		velocity = Vector2.ZERO
		return

	velocity = movement_vector * move_speed
	if location_state == LocationState.IN_SANDBOX:
		_constrain_sandbox_movement(delta)
	move_and_slide()


func _advance_glitch_animation(delta: float) -> void:
	_glitch_elapsed_seconds = fposmod(
		_glitch_elapsed_seconds + maxf(delta, 0.0), GLITCH_CYCLE_SECONDS
	)
	var frame_x: float = (
		128.0
		if _glitch_elapsed_seconds >= GLITCH_CYCLE_SECONDS - GLITCH_DURATION_SECONDS
		else 0.0
	)
	_body_sprite.region_rect = Rect2(Vector2(frame_x, 32.0), Vector2(32.0, 32.0))


func get_movement_vector() -> Vector2:
	return _player_input.get_movement_vector()


func get_interaction_intent() -> StringName:
	return _player_input.get_interaction_intent()


func is_interaction_held() -> bool:
	return _player_input.is_interaction_held()


func begin_sabotage(device: Device, sabotage: SabotageAction) -> bool:
	if current_action != CurrentAction.NONE or device == null or sabotage == null or sabotage.duration <= 0.0:
		return false

	current_sabotage_device = device
	current_sabotage = sabotage
	_current_action_elapsed_seconds = 0.0
	current_action = CurrentAction.SABOTAGING
	return true


func advance_current_action(delta: float) -> bool:
	if current_action != CurrentAction.SABOTAGING or current_sabotage == null:
		return false

	_current_action_elapsed_seconds += maxf(delta, 0.0)
	return _current_action_elapsed_seconds >= current_sabotage.duration


func get_current_action_progress() -> float:
	if current_action != CurrentAction.SABOTAGING or current_sabotage == null:
		return 0.0
	return clampf(_current_action_elapsed_seconds / current_sabotage.duration, 0.0, 1.0)


func cancel_current_action() -> void:
	_clear_current_action()


func finish_current_action() -> void:
	_clear_current_action()


func confine_to_sandbox(bounds: Rect2) -> void:
	location_state = LocationState.IN_SANDBOX
	sandbox_bounds = bounds
	set_collision_layer_value(PLAYER_LAYER_INDEX, false)
	velocity = Vector2.ZERO


func enter_sandbox(bounds: Rect2, spawn_position: Vector2) -> bool:
	if is_in_sandbox() or not can_occupy_position(spawn_position):
		return false

	global_position = spawn_position
	confine_to_sandbox(bounds)
	return true


func contain_in_sandbox(bounds: Rect2, spawn_position: Vector2) -> void:
	_release_mimic_occupancy()
	global_position = spawn_position
	visible = true
	confine_to_sandbox(bounds)


func release_from_sandbox(spawn_position: Vector2) -> bool:
	if location_state != LocationState.IN_SANDBOX or not can_occupy_position(spawn_position):
		return false

	global_position = spawn_position
	location_state = LocationState.FREE
	sandbox_bounds = Rect2()
	set_collision_layer_value(PLAYER_LAYER_INDEX, true)
	velocity = Vector2.ZERO
	return true


func mark_captured() -> void:
	if location_state != LocationState.FREE and location_state != LocationState.POSSESSED:
		return
	_release_mimic_occupancy()
	visible = true
	location_state = LocationState.CAPTURED
	set_collision_layer_value(PLAYER_LAYER_INDEX, false)
	velocity = Vector2.ZERO
	_clear_current_action()


func return_captured_to_sandbox(bounds: Rect2, spawn_position: Vector2) -> void:
	if location_state != LocationState.CAPTURED:
		return
	global_position = spawn_position
	confine_to_sandbox(bounds)


func is_in_sandbox() -> bool:
	return location_state == LocationState.IN_SANDBOX


func enter_mimic(device: Device) -> bool:
	if (
		location_state != LocationState.FREE
		or device == null
		or not can_occupy_position(device.global_position)
		or not device.has_safe_mimic_exit(self)
		or not device.enter_mimic()
	):
		return false

	_set_possessed(device)
	return true


func relocate_from_sandbox_to_mimic(device: Device) -> bool:
	if (
		location_state != LocationState.IN_SANDBOX
		or device == null
		or not device.has_safe_mimic_exit(self)
		or not device.enter_mimic()
	):
		return false

	sandbox_bounds = Rect2()
	_set_possessed(device)
	return true


func _set_possessed(device: Device) -> void:
	current_mimic_device = device
	location_state = LocationState.POSSESSED
	global_position = device.global_position
	visible = false
	set_collision_layer_value(PLAYER_LAYER_INDEX, false)
	velocity = Vector2.ZERO


func exit_mimic(exit_position: Vector2) -> bool:
	if location_state != LocationState.POSSESSED or current_mimic_device == null:
		return false
	if not can_occupy_position(exit_position):
		return false

	_release_mimic_occupancy()
	global_position = exit_position
	location_state = LocationState.FREE
	visible = true
	set_collision_layer_value(PLAYER_LAYER_INDEX, true)
	velocity = Vector2.ZERO
	return true


func _release_mimic_occupancy() -> void:
	if current_mimic_device != null:
		current_mimic_device.leave_mimic()
		current_mimic_device = null


func get_body_collision_shape() -> CollisionShape2D:
	return _collision_shape


func can_occupy_position(world_position: Vector2, collision_mask: int = WORLD_SOLID_MASK) -> bool:
	if not is_inside_tree() or _collision_shape.shape == null:
		return false

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _collision_shape.shape
	query.transform = Transform2D(0.0, world_position)
	query.collision_mask = collision_mask
	query.collide_with_bodies = true
	var overlaps: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 1)
	return overlaps.is_empty()


func can_reach_position(
	start_position: Vector2, target_position: Vector2, include_developer: bool = false
) -> bool:
	var collision_mask: int = WORLD_SOLID_MASK
	if include_developer:
		collision_mask |= DEVELOPER_COLLISION_MASK
	if not can_occupy_position(target_position, collision_mask):
		return false
	if start_position.is_equal_approx(target_position):
		return true

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _collision_shape.shape
	query.transform = Transform2D(0.0, start_position)
	query.motion = target_position - start_position
	query.collision_mask = collision_mask
	query.collide_with_bodies = true
	var motion_fractions: PackedFloat32Array = get_world_2d().direct_space_state.cast_motion(query)
	return motion_fractions[0] >= 1.0 and motion_fractions[1] >= 1.0


func _constrain_sandbox_movement(delta: float) -> void:
	var next_position: Vector2 = global_position + velocity * delta
	if not sandbox_bounds.has_point(Vector2(next_position.x, global_position.y)):
		velocity.x = 0.0
	if not sandbox_bounds.has_point(Vector2(global_position.x, next_position.y)):
		velocity.y = 0.0


func _clear_current_action() -> void:
	current_action = CurrentAction.NONE
	current_sabotage_device = null
	current_sabotage = null
	_current_action_elapsed_seconds = 0.0