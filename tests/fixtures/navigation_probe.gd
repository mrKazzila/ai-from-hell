extends CharacterBody2D

const MOVE_SPEED: float = 100.0

@onready var _navigation_agent: NavigationAgent2D = $NavigationAgent2D

var route_complete: bool = false
var target_unreachable: bool = false
var reached_waypoints: int = 0
var max_frame_displacement: float = 0.0
var had_world_collision: bool = false

var _navigation_ready: bool = false
var _has_pending_target: bool = false
var _target_active: bool = false
var _pending_target: Vector2
var _route_points: Array[Marker2D] = []
var _route_index: int = 0
var _route_active: bool = false


func start_route(waypoints: Array[Marker2D]) -> void:
	_route_points = waypoints.duplicate()
	_route_index = 1
	reached_waypoints = 0
	route_complete = false
	target_unreachable = false
	_route_active = _route_points.size() > 1
	if _route_active:
		_set_pending_target(_route_points[_route_index].global_position)
	else:
		route_complete = true


func set_target_position(target_position: Vector2) -> void:
	_route_points.clear()
	_route_active = false
	route_complete = false
	target_unreachable = false
	_set_pending_target(target_position)


func _physics_process(_delta: float) -> void:
	if not _navigation_ready:
		var navigation_map: RID = _navigation_agent.get_navigation_map()
		if not navigation_map.is_valid() or NavigationServer2D.map_get_iteration_id(navigation_map) == 0:
			return
		var region_rid: RID = NavigationServer2D.map_get_closest_point_owner(navigation_map, global_position)
		if not region_rid.is_valid() or NavigationServer2D.region_get_iteration_id(region_rid) == 0:
			return
		_navigation_ready = true
		_apply_pending_target()
		return

	if route_complete or target_unreachable or not _target_active:
		velocity = Vector2.ZERO
		return

	var next_path_position: Vector2 = _navigation_agent.get_next_path_position()
	if not _navigation_agent.is_target_reachable():
		target_unreachable = true
		velocity = Vector2.ZERO
		return

	if global_position.distance_to(_active_target_position()) <= _navigation_agent.target_desired_distance:
		_reach_active_target()
		velocity = Vector2.ZERO
		return

	velocity = global_position.direction_to(next_path_position) * MOVE_SPEED
	var previous_position: Vector2 = global_position
	move_and_slide()
	max_frame_displacement = maxf(max_frame_displacement, global_position.distance_to(previous_position))
	had_world_collision = had_world_collision or get_slide_collision_count() > 0


func _set_pending_target(target_position: Vector2) -> void:
	_pending_target = target_position
	_has_pending_target = true
	if _navigation_ready:
		_apply_pending_target()


func _apply_pending_target() -> void:
	if not _has_pending_target:
		return
	_navigation_agent.target_position = _pending_target
	_has_pending_target = false
	_target_active = true


func _active_target_position() -> Vector2:
	if _route_active and _route_index < _route_points.size():
		return _route_points[_route_index].global_position
	return _navigation_agent.target_position


func _reach_active_target() -> void:
	if not _route_active:
		route_complete = true
		_target_active = false
		return

	reached_waypoints += 1
	_route_index += 1
	if _route_index >= _route_points.size():
		_route_active = false
		route_complete = true
		_target_active = false
		return

	_set_pending_target(_route_points[_route_index].global_position)