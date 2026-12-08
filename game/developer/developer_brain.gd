extends RefCounted
class_name DeveloperBrain

enum State { WORK, PATROL, INVESTIGATE, INSPECT, CHASE, CAPTURE, REPAIR, AMBIENT }
enum Activity { NONE, COFFEE_BREAK, TV_BREAK, THINKING }

signal ambient_finished

var activity: Activity = Activity.NONE
var ambient_device_id: StringName
var ambient_at_target: bool = false
var ambient_cooldown: float = 0.0
var ambient_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_activity: Activity = Activity.NONE
var _ambient_remaining: float = 0.0
var _next_patrol_target: Vector2

var state: State = State.WORK
var current_target_position: Vector2
var inspection_device_id: StringName
var base_move_speed: float = GameBalance.DEFAULT_AGENT_SPEED

var _difficulty_profile: DifficultyProfile
var _work_position: Vector2
var _patrol_points: Array[Vector2] = []
var _patrol_index: int = 0
var _patrol_random: RandomNumberGenerator = RandomNumberGenerator.new()
var _has_last_patrol_point: bool = false
var _last_patrol_point: Vector2
var _work_elapsed_seconds: float = 0.0
var _initial_patrol_delay_seconds: float = INF
var _returning_to_work: bool = false
var _current_event: InvestigationEvent
var _pending_events: Array[InvestigationEvent] = []
var _event_sequence: int = 0
var _has_suspended_behavior: bool = false
var _suspended_state: State = State.WORK
var _suspended_target_position: Vector2


func start(
	work_position: Vector2, patrol_points: Array[Vector2], difficulty_profile: DifficultyProfile,
	initial_patrol_delay_seconds: float = INF
) -> void:
	cancel_ambient()
	ambient_rng.randomize()
	ambient_cooldown = 0.0
	_last_activity = Activity.NONE
	_difficulty_profile = difficulty_profile
	_work_position = work_position
	_patrol_points.clear()
	for point: Vector2 in patrol_points:
		if not _patrol_points.has(point):
			_patrol_points.append(point)
	_patrol_index = 0
	_patrol_random.randomize()
	_has_last_patrol_point = false
	_work_elapsed_seconds = 0.0
	_initial_patrol_delay_seconds = maxf(initial_patrol_delay_seconds, 0.0)
	_returning_to_work = false
	inspection_device_id = &""
	_current_event = null
	_pending_events.clear()
	_event_sequence = 0
	_has_suspended_behavior = false
	state = State.WORK
	current_target_position = work_position


func set_profile(difficulty_profile: DifficultyProfile) -> void:
	_difficulty_profile = difficulty_profile
	if difficulty_profile != null and (difficulty_profile.tier >= DifficultyProfile.Tier.SUSPICIOUS
			or (activity == Activity.TV_BREAK and difficulty_profile.tier != DifficultyProfile.Tier.CALM)):
		cancel_ambient()
	if (
		_difficulty_profile != null
		and _difficulty_profile.is_berserk()
		and (state == State.WORK or (state == State.PATROL and _returning_to_work))
		and not _patrol_points.is_empty()
	):
		_start_patrol()


func observe(target_visible: bool, detection_confirmed: bool, last_known_position: Vector2) -> void:
	if not detection_confirmed or state == State.CAPTURE:
		return

	if state == State.CHASE:
		if target_visible:
			current_target_position = last_known_position
			return
		state = _suspended_state if _has_suspended_behavior else State.WORK
		submit_event(
			InvestigationEvent.Kind.LAST_KNOWN_POSITION,
			&"last_known_ai",
			last_known_position
		)
		return

	if state == State.INVESTIGATE or state == State.INSPECT:
		if not target_visible:
			return
		_enter_chase(last_known_position)
		return

	if target_visible:
		_enter_chase(last_known_position)


func submit_event(
	kind: InvestigationEvent.Kind,
	source_id: StringName,
	source_position: Vector2,
	event_sequence: int = 0
) -> bool:
	if source_id.is_empty() or state == State.CAPTURE:
		return false

	cancel_ambient()
	var assigned_sequence: int = event_sequence
	if assigned_sequence <= 0:
		assigned_sequence = reserve_event_sequence()
	else:
		_event_sequence = maxi(_event_sequence, assigned_sequence)
	var event: InvestigationEvent = _find_event(kind, source_id)
	if event != null and event.sequence > assigned_sequence:
		return false
	if event == null:
		event = InvestigationEvent.new()
		event.kind = kind
		event.source_id = source_id
		if _current_event == null and state != State.CHASE:
			_remember_behavior()
		_pending_events.append(event)
	event.source_position = source_position
	event.sequence = assigned_sequence
	if event == _current_event and state == State.INVESTIGATE:
		current_target_position = source_position

	if state == State.CHASE:
		if kind != InvestigationEvent.Kind.WITNESSED_MIMIC_ENTRY:
			return true
		state = _suspended_state if _has_suspended_behavior else State.WORK

	if _current_event != null and _outranks(event, _current_event):
		_reset_repair_inspection()
		_pending_events.append(_current_event)
		_current_event = null
		inspection_device_id = &""

	if _current_event == null:
		_activate_next_event()
	return true


func reserve_event_sequence() -> int:
	_event_sequence += 1
	return _event_sequence


func choose_task(delta: float) -> Vector2:
	ambient_cooldown = maxf(0.0, ambient_cooldown - maxf(delta, 0.0))
	if state == State.AMBIENT and ambient_at_target:
		_ambient_remaining -= maxf(delta, 0.0)
		if _ambient_remaining <= 0.0:
			cancel_ambient()
	if state == State.WORK and _difficulty_profile != null:
		if _difficulty_profile.is_berserk() and not _patrol_points.is_empty():
			_start_patrol()
			return current_target_position
		_work_elapsed_seconds += maxf(delta, 0.0)
		if (
			_work_elapsed_seconds >= minf(
				_difficulty_profile.patrol_interval, _initial_patrol_delay_seconds
			)
			and not _patrol_points.is_empty()
		):
			_start_patrol()

	return current_target_position


# Called once after advancing past a successfully reached patrol waypoint.
func try_ambient(position: Vector2, device_points: Dictionary[StringName, Vector2]) -> void:
	if state != State.PATROL or ambient_cooldown > 0.0 or _difficulty_profile == null:
		return
	if _difficulty_profile.tier >= DifficultyProfile.Tier.SUSPICIOUS or ambient_rng.randf() >= 0.35:
		return
	var choices: Array[Activity] = [Activity.THINKING]
	if device_points.has(&"coffee_machine"):
		choices.append(Activity.COFFEE_BREAK)
	var media: Array[StringName] = []
	for id: StringName in [&"television", &"smart_speaker"]:
		if device_points.has(id):
			media.append(id)
	if not media.is_empty() and _difficulty_profile.tier == DifficultyProfile.Tier.CALM:
		choices.append(Activity.TV_BREAK)
	if choices.size() > 1:
		choices.erase(_last_activity)
	activity = choices[ambient_rng.randi_range(0, choices.size() - 1)]
	_last_activity = activity
	_next_patrol_target = current_target_position
	state = State.AMBIENT
	var minimum: float = 2.0
	match activity:
		Activity.COFFEE_BREAK:
			ambient_device_id = &"coffee_machine"
			minimum = 4.0
		Activity.TV_BREAK:
			ambient_device_id = media[ambient_rng.randi_range(0, media.size() - 1)]
			minimum = 3.0
	_ambient_remaining = ambient_rng.randf_range(minimum, minimum + 2.0)
	ambient_cooldown = ambient_rng.randf_range(25.0, 40.0)
	current_target_position = device_points.get(ambient_device_id, position)


func cancel_ambient() -> void:
	if state != State.AMBIENT:
		return
	state = State.PATROL
	current_target_position = _next_patrol_target
	activity = Activity.NONE
	ambient_device_id = &""
	ambient_at_target = false
	ambient_finished.emit()


func reach_target() -> void:
	_complete_target(true)


func skip_unreachable_target() -> void:
	if state == State.INVESTIGATE:
		_complete_active_event()
		if state == State.PATROL and _returning_to_work and not _patrol_points.is_empty():
			_start_patrol()
		return
	_complete_target(false)


func known_sandbox_entry() -> bool:
	if state != State.CHASE:
		return false
	_leave_chase()
	return true


func is_investigating_last_known_position() -> bool:
	return (
		state == State.INVESTIGATE
		and _current_event != null
		and _current_event.kind == InvestigationEvent.Kind.LAST_KNOWN_POSITION
	)


func investigate_device(device_id: StringName, device_position: Vector2) -> bool:
	return submit_event(
		InvestigationEvent.Kind.WITNESSED_MIMIC_ENTRY, device_id, device_position
	)


func advance_inspection(delta: float) -> bool:
	if state != State.INSPECT or _current_event == null or _difficulty_profile == null:
		return false

	_current_event.inspection_elapsed_seconds += maxf(delta, 0.0)
	return _current_event.inspection_elapsed_seconds >= _difficulty_profile.inspection_duration


func resolve_inspection(device_occupied: bool, repair_required: bool = false) -> bool:
	if (
		state != State.INSPECT
		or inspection_device_id.is_empty()
		or _current_event == null
		or _difficulty_profile == null
		or _current_event.inspection_elapsed_seconds < _difficulty_profile.inspection_duration
	):
		return false

	if device_occupied:
		_clear_events()
		state = State.CAPTURE
		return true
	if repair_required:
		state = State.REPAIR
		return false

	_complete_active_event()
	return false


func has_device_task(device_id: StringName) -> bool:
	if _current_event != null and _current_event.source_id == device_id:
		return true
	for event: InvestigationEvent in _pending_events:
		if event.source_id == device_id:
			return true
	return false


func advance_repair(delta: float, duration: float, damage_revision: int) -> bool:
	if state != State.REPAIR or _current_event == null:
		return false
	if _current_event.repair_revision != damage_revision:
		_current_event.repair_revision = damage_revision
		_current_event.repair_elapsed_seconds = 0.0
	_current_event.repair_elapsed_seconds += maxf(delta, 0.0)
	return _current_event.repair_elapsed_seconds >= duration


func finish_repair() -> void:
	if state == State.REPAIR:
		_complete_active_event()


func begin_capture_return(return_position: Vector2) -> void:
	cancel_ambient()
	state = State.CAPTURE
	_returning_to_work = false
	_clear_events()
	current_target_position = return_position


func get_move_speed() -> float:
	if _difficulty_profile == null or state == State.WORK or state == State.INSPECT or state == State.REPAIR:
		return 0.0
	var speed_multiplier: float = (
		_difficulty_profile.chase_speed_multiplier
		if state == State.CHASE
		else _difficulty_profile.move_speed_multiplier
	)
	return base_move_speed * speed_multiplier


func _complete_target(reached: bool) -> void:
	if state == State.AMBIENT:
		if reached:
			ambient_at_target = true
		else:
			cancel_ambient()
	elif state == State.INVESTIGATE:
		if reached and _current_event != null and _current_event.requires_inspection():
			state = State.INSPECT
		else:
			_complete_active_event()
	elif state == State.PATROL:
		if _returning_to_work:
			if reached:
				_returning_to_work = false
				state = State.WORK
				_work_elapsed_seconds = 0.0
			elif not _patrol_points.is_empty():
				_start_patrol()
			return

		_last_patrol_point = _patrol_points[_patrol_index]
		_has_last_patrol_point = true
		_patrol_index += 1
		if _patrol_index < _patrol_points.size():
			current_target_position = _patrol_points[_patrol_index]
			return
		if _difficulty_profile != null and _difficulty_profile.is_berserk():
			_start_patrol()
			return
		_return_to_work()
	elif state == State.CHASE:
		_leave_chase()


func _leave_chase() -> void:
	state = _suspended_state if _has_suspended_behavior else State.WORK
	_activate_next_event()


func _enter_chase(target_position: Vector2) -> void:
	cancel_ambient()
	if state != State.CHASE:
		_discard_stale_search_events()
		if _current_event != null:
			_reset_repair_inspection()
			_pending_events.append(_current_event)
			_current_event = null
			inspection_device_id = &""
		else:
			_remember_behavior()
	state = State.CHASE
	current_target_position = target_position


func _reset_repair_inspection() -> void:
	if state == State.REPAIR and _current_event != null:
		_current_event.inspection_elapsed_seconds = 0.0


func _discard_stale_search_events() -> void:
	if (
		_current_event != null
		and _current_event.kind == InvestigationEvent.Kind.LAST_KNOWN_POSITION
	):
		_current_event = null
		inspection_device_id = &""

	for index: int in range(_pending_events.size() - 1, -1, -1):
		if _pending_events[index].kind == InvestigationEvent.Kind.LAST_KNOWN_POSITION:
			_pending_events.remove_at(index)


func _find_event(kind: InvestigationEvent.Kind, source_id: StringName) -> InvestigationEvent:
	if _current_event != null and _current_event.kind == kind and _current_event.source_id == source_id:
		return _current_event
	for event: InvestigationEvent in _pending_events:
		if event.kind == kind and event.source_id == source_id:
			return event
	return null


func _outranks(first: InvestigationEvent, second: InvestigationEvent) -> bool:
	if first.get_priority() != second.get_priority():
		return first.get_priority() < second.get_priority()
	return first.sequence > second.sequence


func _activate_next_event() -> void:
	if state == State.CHASE or state == State.CAPTURE or _current_event != null:
		return
	if _pending_events.is_empty():
		_restore_behavior()
		return

	var best_index: int = 0
	for index: int in range(1, _pending_events.size()):
		if _outranks(_pending_events[index], _pending_events[best_index]):
			best_index = index
	_current_event = _pending_events.pop_at(best_index)
	inspection_device_id = (
		_current_event.source_id if _current_event.requires_inspection() else &""
	)
	state = State.INVESTIGATE
	current_target_position = _current_event.source_position


func _complete_active_event() -> void:
	_current_event = null
	inspection_device_id = &""
	_activate_next_event()


func _remember_behavior() -> void:
	if _has_suspended_behavior:
		return
	_suspended_state = state
	_suspended_target_position = current_target_position
	_has_suspended_behavior = true


func _restore_behavior() -> void:
	if not _has_suspended_behavior:
		state = State.WORK
		current_target_position = _work_position
		return

	var resume_state: State = _suspended_state
	var resume_target: Vector2 = _suspended_target_position
	_has_suspended_behavior = false
	if _difficulty_profile != null and _difficulty_profile.is_berserk() and not _patrol_points.is_empty():
		if resume_state != State.PATROL or _returning_to_work:
			_start_patrol()
			return
		state = State.PATROL
		_returning_to_work = false
		current_target_position = _patrol_points[_patrol_index]
		return
	if resume_state == State.PATROL:
		state = State.PATROL
		current_target_position = resume_target
		return
	state = State.PATROL
	_returning_to_work = true
	current_target_position = _work_position


func _start_patrol() -> void:
	if _patrol_points.is_empty():
		return
	_initial_patrol_delay_seconds = INF
	for index: int in range(_patrol_points.size() - 1, 0, -1):
		var swap_index: int = _patrol_random.randi_range(0, index)
		var point: Vector2 = _patrol_points[index]
		_patrol_points[index] = _patrol_points[swap_index]
		_patrol_points[swap_index] = point
	if _has_last_patrol_point and _patrol_points.size() > 1 and _patrol_points[0] == _last_patrol_point:
		var swap_index: int = _patrol_random.randi_range(1, _patrol_points.size() - 1)
		_patrol_points[0] = _patrol_points[swap_index]
		_patrol_points[swap_index] = _last_patrol_point
	state = State.PATROL
	_patrol_index = 0
	_returning_to_work = false
	current_target_position = _patrol_points[_patrol_index]


func _clear_events() -> void:
	_current_event = null
	_pending_events.clear()
	inspection_device_id = &""
	_has_suspended_behavior = false


func _return_to_work() -> void:
	state = State.PATROL
	_returning_to_work = true
	_work_elapsed_seconds = 0.0
	inspection_device_id = &""
	current_target_position = _work_position
