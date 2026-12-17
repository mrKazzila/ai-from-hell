extends Node
class_name DeveloperPerception

const WORLD_AND_VISION_BLOCKER_MASK: int = House.WORLD_SOLID_MASK | House.VISION_BLOCKER_MASK

var difficulty_profile: DifficultyProfile

var target_visible: bool = false
var detection_confirmed: bool = false
var has_last_known_position: bool = false
var last_known_position: Vector2

var _detection_elapsed_seconds: float = 0.0


func observe_target(
	observer: CharacterBody2D, target: AIAgent, facing_direction: Vector2, delta: float
) -> bool:
	if difficulty_profile == null:
		forget_target()
		return false

	target_visible = can_see_target(observer, target, facing_direction)
	if not target_visible:
		_detection_elapsed_seconds = 0.0
		return detection_confirmed

	last_known_position = target.global_position
	has_last_known_position = true
	if detection_confirmed:
		return true

	_detection_elapsed_seconds += maxf(delta, 0.0)
	if _detection_elapsed_seconds >= difficulty_profile.detection_duration:
		detection_confirmed = true
	return detection_confirmed


func can_capture(observer: CharacterBody2D, target: AIAgent) -> bool:
	if difficulty_profile == null or target.location_state != AIAgent.LocationState.FREE:
		return false
	if observer.global_position.distance_to(target.global_position) > difficulty_profile.capture_distance:
		return false
	return _has_clear_line(observer, target.global_position)


func can_hear_noise(observer: Node2D, source_position: Vector2, hearing_radius: float) -> bool:
	if hearing_radius <= 0.0:
		return false
	return observer.global_position.distance_squared_to(source_position) <= hearing_radius * hearing_radius


func forget_target() -> void:
	target_visible = false
	detection_confirmed = false
	has_last_known_position = false
	_detection_elapsed_seconds = 0.0


func can_see_target(observer: CharacterBody2D, target: AIAgent, facing_direction: Vector2) -> bool:
	if difficulty_profile == null or target.location_state != AIAgent.LocationState.FREE:
		return false
	var vision_angle: float = difficulty_profile.vision_angle
	if observer.global_position.distance_to(target.global_position) <= difficulty_profile.close_vision_distance:
		vision_angle = maxf(vision_angle, difficulty_profile.close_vision_angle)
	return _can_see_position(observer, target.global_position, facing_direction, vision_angle)


func can_see_position(observer: CharacterBody2D, target_position: Vector2, facing_direction: Vector2) -> bool:
	if difficulty_profile == null:
		return false
	return _can_see_position(observer, target_position, facing_direction, difficulty_profile.vision_angle)


func _can_see_position(
	observer: CharacterBody2D, target_position: Vector2, facing_direction: Vector2, vision_angle: float
) -> bool:
	var offset: Vector2 = target_position - observer.global_position
	if offset.length() > difficulty_profile.vision_distance or offset.is_zero_approx():
		return false
	var facing: Vector2 = facing_direction.normalized()
	if facing.is_zero_approx():
		return false
	if facing.dot(offset.normalized()) < cos(deg_to_rad(vision_angle * 0.5)):
		return false
	return _has_clear_line(observer, target_position)


func _has_clear_line(observer: CharacterBody2D, target_position: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		observer.global_position,
		target_position,
		WORLD_AND_VISION_BLOCKER_MASK,
		[observer.get_rid()]
	)
	return observer.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
