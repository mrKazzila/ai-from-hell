extends RefCounted
class_name DeveloperBrain

enum State { WORK, PATROL, INVESTIGATE, INSPECT, CHASE, CAPTURE }

var state: State = State.WORK
var current_target_position: Vector2
var inspection_device_id: StringName

var _balance_profile: DeveloperProfile
var _work_position: Vector2
var _patrol_points: Array[Vector2] = []
var _patrol_index: int = 0
var _work_elapsed_seconds: float = 0.0
var _returning_to_work: bool = false
var _inspection_elapsed_seconds: float = 0.0


func start(
	work_position: Vector2, patrol_points: Array[Vector2], balance_profile: DeveloperProfile
) -> void:
	_balance_profile = balance_profile
	_work_position = work_position
	_patrol_points = patrol_points.duplicate()
	_patrol_index = 0
	_work_elapsed_seconds = 0.0
	_returning_to_work = false
	inspection_device_id = &""
	_inspection_elapsed_seconds = 0.0
	state = State.WORK
	current_target_position = work_position


func observe(target_visible: bool, detection_confirmed: bool, last_known_position: Vector2) -> void:
	if not detection_confirmed or state == State.CAPTURE:
		return
	if state == State.INVESTIGATE or state == State.INSPECT:
		if not target_visible:
			return
		inspection_device_id = &""
		_inspection_elapsed_seconds = 0.0
		state = State.CHASE
		current_target_position = last_known_position
		return

	if state == State.CHASE:
		if target_visible:
			current_target_position = last_known_position
		return

	state = State.CHASE
	current_target_position = last_known_position


func choose_task(delta: float) -> Vector2:
	if state == State.WORK and _balance_profile != null:
		_work_elapsed_seconds += maxf(delta, 0.0)
		if (
			_work_elapsed_seconds >= _balance_profile.patrol_interval_seconds
			and not _patrol_points.is_empty()
		):
			state = State.PATROL
			_patrol_index = 0
			current_target_position = _patrol_points[_patrol_index]

	return current_target_position


func reach_target() -> void:
	_complete_target(true)


func skip_unreachable_target() -> void:
	_complete_target(false)


func known_sandbox_entry() -> bool:
	if state != State.CHASE:
		return false
	_return_to_work()
	return true


func investigate_device(device_id: StringName, device_position: Vector2) -> bool:
	if device_id.is_empty() or state == State.CAPTURE:
		return false

	inspection_device_id = device_id
	_inspection_elapsed_seconds = 0.0
	_returning_to_work = false
	state = State.INVESTIGATE
	current_target_position = device_position
	return true


func advance_inspection(delta: float) -> bool:
	if state != State.INSPECT or inspection_device_id.is_empty() or _balance_profile == null:
		return false

	_inspection_elapsed_seconds += maxf(delta, 0.0)
	return _inspection_elapsed_seconds >= _balance_profile.inspection_duration_seconds


func resolve_inspection(device_occupied: bool) -> bool:
	if (
		state != State.INSPECT
		or inspection_device_id.is_empty()
		or _balance_profile == null
		or _inspection_elapsed_seconds < _balance_profile.inspection_duration_seconds
	):
		return false

	inspection_device_id = &""
	_inspection_elapsed_seconds = 0.0
	if device_occupied:
		state = State.CAPTURE
		return true

	_return_to_work()
	return false


func begin_capture_return(return_position: Vector2) -> void:
	state = State.CAPTURE
	_returning_to_work = false
	inspection_device_id = &""
	_inspection_elapsed_seconds = 0.0
	current_target_position = return_position


func get_move_speed() -> float:
	if _balance_profile == null:
		return 0.0
	var speed_multiplier: float = (
		_balance_profile.chase_speed_multiplier
		if state == State.CHASE
		else _balance_profile.movement_speed_multiplier
	)
	return AIAgent.MOVE_SPEED * speed_multiplier


func _complete_target(reached: bool) -> void:
	if state == State.INVESTIGATE:
		if reached:
			state = State.INSPECT
			_inspection_elapsed_seconds = 0.0
		else:
			inspection_device_id = &""
			_return_to_work()
	elif state == State.PATROL:
		if _returning_to_work:
			if reached:
				_returning_to_work = false
				state = State.WORK
				_work_elapsed_seconds = 0.0
			return

		_patrol_index += 1
		if _patrol_index < _patrol_points.size():
			current_target_position = _patrol_points[_patrol_index]
			return
		_return_to_work()
	elif state == State.CHASE:
		_return_to_work()


func _return_to_work() -> void:
	state = State.PATROL
	_returning_to_work = true
	_work_elapsed_seconds = 0.0
	inspection_device_id = &""
	_inspection_elapsed_seconds = 0.0
	current_target_position = _work_position