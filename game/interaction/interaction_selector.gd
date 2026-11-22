extends RefCounted
class_name InteractionSelector

const INTERACTION_LAYER_INDEX: int = 4
const INTERACTION_COLLISION_MASK: int = 1 << (INTERACTION_LAYER_INDEX - 1)


static func find_nearest(
	targets: Array[InteractionTarget], agent: AIAgent, action: StringName
) -> InteractionTarget:
	var nearest_target: InteractionTarget
	var nearest_distance_squared: float = INF
	var overlapping_targets: Array[InteractionTarget] = _find_overlapping_targets(agent)

	for target: InteractionTarget in targets:
		if not target.is_action_available(action) or not overlapping_targets.has(target):
			continue

		var distance_squared: float = target.global_position.distance_squared_to(agent.global_position)
		if distance_squared < nearest_distance_squared and not is_equal_approx(distance_squared, nearest_distance_squared):
			nearest_target = target
			nearest_distance_squared = distance_squared
		elif is_equal_approx(distance_squared, nearest_distance_squared) and _has_preferred_id(target, nearest_target):
			nearest_target = target

	return nearest_target


static func _find_overlapping_targets(agent: AIAgent) -> Array[InteractionTarget]:
	var overlapping_targets: Array[InteractionTarget] = []
	var agent_shape: CollisionShape2D = agent.get_body_collision_shape()
	if agent_shape.shape == null:
		return overlapping_targets

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = agent_shape.shape
	query.transform = agent_shape.global_transform
	query.collision_mask = INTERACTION_COLLISION_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var overlaps: Array[Dictionary] = agent.get_world_2d().direct_space_state.intersect_shape(query)
	for overlap: Dictionary in overlaps:
		var collider: Object = overlap.get("collider")
		if collider is InteractionTarget:
			overlapping_targets.append(collider as InteractionTarget)

	return overlapping_targets


static func _has_preferred_id(candidate: InteractionTarget, current: InteractionTarget) -> bool:
	if current == null:
		return true
	return str(candidate.target_id) < str(current.target_id)