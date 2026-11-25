extends CharacterBody2D
class_name Developer

signal detection_changed(detected: bool)

const TARGET_POSITION_REFRESH_DISTANCE: float = 12.0

enum NavigationStatus { MOVING, REACHED, UNREACHABLE, UNAVAILABLE }

@export var balance_profile: DeveloperProfile

@onready var _navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var _perception: DeveloperPerception = $Perception
@onready var _direction_marker: Polygon2D = $Direction
@onready var _detection_indicator: Label = $DetectionIndicator

var brain: DeveloperBrain = DeveloperBrain.new()
var facing_direction: Vector2 = Vector2.LEFT

var _navigation_ready: bool = false
var _has_navigation_target: bool = false
var _last_navigation_target: Vector2
var _captured_agent_offset: Vector2
var _inspection_device: Device


func start_at(work_position: Vector2, patrol_points: Array[Marker2D]) -> void:
	global_position = work_position
	_inspection_device = null
	var patrol_positions: Array[Vector2] = []
	for patrol_point: Marker2D in patrol_points:
		patrol_positions.append(patrol_point.global_position)
	brain.start(work_position, patrol_positions, balance_profile)
	_perception.balance_profile = balance_profile
	if not patrol_points.is_empty():
		facing_direction = global_position.direction_to(patrol_points[0].global_position)
	_update_direction_marker()


func advance_step(delta: float, target: AIAgent) -> bool:
	if brain.state == DeveloperBrain.State.CAPTURE:
		return false

	var was_detected: bool = _perception.detection_confirmed
	_perception.observe_target(self, target, facing_direction, delta)
	brain.observe(
		_perception.target_visible,
		_perception.detection_confirmed,
		_perception.last_known_position
	)
	if brain.inspection_device_id.is_empty():
		_inspection_device = null
	if was_detected != _perception.detection_confirmed:
		_present_detection(_perception.detection_confirmed)

	var target_position: Vector2 = brain.choose_task(delta)
	var navigation_status: NavigationStatus = _advance_navigation(target_position, brain.get_move_speed())
	var previous_state: DeveloperBrain.State = brain.state
	if navigation_status == NavigationStatus.REACHED:
		brain.reach_target()
		if previous_state == DeveloperBrain.State.CHASE:
			_clear_detection()
	elif navigation_status == NavigationStatus.UNREACHABLE:
		brain.skip_unreachable_target()
		if previous_state == DeveloperBrain.State.CHASE:
			_clear_detection()
	if previous_state != brain.state and brain.state == DeveloperBrain.State.INSPECT:
		_refresh_detection_indicator(_perception.detection_confirmed)

	var was_inspecting: bool = brain.state == DeveloperBrain.State.INSPECT
	if brain.advance_inspection(delta):
		var device_occupied: bool = (
			is_instance_valid(_inspection_device) and _inspection_device.is_mimic_occupied()
		)
		_inspection_device = null
		if brain.resolve_inspection(device_occupied):
			return true
	if was_inspecting and brain.state != DeveloperBrain.State.INSPECT:
		_refresh_detection_indicator(_perception.detection_confirmed)

	return _perception.can_capture(self, target)


func confirm_capture(return_position: Vector2, target: AIAgent) -> void:
	_captured_agent_offset = target.global_position - global_position
	brain.begin_capture_return(return_position)
	velocity = Vector2.ZERO
	_has_navigation_target = false


func advance_capture_return(target: AIAgent) -> bool:
	if brain.state != DeveloperBrain.State.CAPTURE:
		return true

	var navigation_status: NavigationStatus = _advance_navigation(
		brain.current_target_position, brain.get_move_speed()
	)
	if navigation_status == NavigationStatus.MOVING:
		target.global_position = global_position + _captured_agent_offset
		return false
	return true


func handle_known_sandbox_entry() -> void:
	if not _perception.target_visible or not _perception.detection_confirmed:
		return
	if not brain.known_sandbox_entry():
		return
	_clear_detection()
	_has_navigation_target = false


func handle_known_mimic_entry(device: Device) -> void:
	if not _perception.has_witnessed_target():
		return
	if not brain.investigate_device(device.target_id, device.global_position):
		return

	_inspection_device = device
	_clear_detection()
	_has_navigation_target = false


func get_currently_inspected_device_id() -> StringName:
	if brain.state != DeveloperBrain.State.INSPECT:
		return &""
	return brain.inspection_device_id


func _advance_navigation(target_position: Vector2, move_speed: float) -> NavigationStatus:
	if global_position.distance_to(target_position) <= _navigation_agent.target_desired_distance:
		velocity = Vector2.ZERO
		_has_navigation_target = false
		return NavigationStatus.REACHED
	if not _is_navigation_ready():
		velocity = Vector2.ZERO
		return NavigationStatus.UNAVAILABLE

	_update_navigation_target(target_position)
	var next_path_position: Vector2 = _navigation_agent.get_next_path_position()
	if not _navigation_agent.is_target_reachable():
		velocity = Vector2.ZERO
		_has_navigation_target = false
		return NavigationStatus.UNREACHABLE

	velocity = global_position.direction_to(next_path_position) * move_speed
	if not velocity.is_zero_approx():
		facing_direction = velocity.normalized()
		_update_direction_marker()
	move_and_slide()
	return NavigationStatus.MOVING


func _clear_detection() -> void:
	var was_detected: bool = _perception.detection_confirmed
	_perception.forget_target()
	if was_detected:
		_present_detection(false)


func _is_navigation_ready() -> bool:
	if _navigation_ready:
		return true

	var navigation_map: RID = _navigation_agent.get_navigation_map()
	if not navigation_map.is_valid() or NavigationServer2D.map_get_iteration_id(navigation_map) == 0:
		return false
	var region_rid: RID = NavigationServer2D.map_get_closest_point_owner(navigation_map, global_position)
	if not region_rid.is_valid():
		return false

	_navigation_ready = true
	return true

func _update_navigation_target(target_position: Vector2) -> void:
	if (
		_has_navigation_target
		and _last_navigation_target.distance_to(target_position) < TARGET_POSITION_REFRESH_DISTANCE
	):
		return

	_navigation_agent.target_position = target_position
	_last_navigation_target = target_position
	_has_navigation_target = true


func _present_detection(detected: bool) -> void:
	_refresh_detection_indicator(detected)
	detection_changed.emit(detected)


func _refresh_detection_indicator(detected: bool) -> void:
	_detection_indicator.visible = detected or brain.state == DeveloperBrain.State.INSPECT


func _update_direction_marker() -> void:
	_direction_marker.rotation = facing_direction.angle() + PI * 0.5