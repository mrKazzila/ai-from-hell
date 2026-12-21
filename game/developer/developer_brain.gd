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

const DECISION_HOLD_SECONDS: float = 1.5
const SWITCH_MARGIN: float = 18.0
const MAX_KNOWN_WAIT_SECONDS: float = 24.0
const SEARCH_HOLD_SECONDS: float = 0.8

var observer_position: Vector2
var _active_time: float = 0.0
var _decision_started: float = 0.0
var _patrol_rooms: Dictionary[Vector2, int] = {}
var _search_focus: Dictionary[Vector2, Vector2] = {}
var _search_points: Array[Vector2] = []
var _base_patrol_points: Array[Vector2] = []
var _previous_route: Array[Vector2] = []
var _search_cycle: int = 0
var search_remaining: float = 0.0
var search_at_target: bool = false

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
var _suspended_returning_to_work: bool = false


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
	_base_patrol_points = _patrol_points.duplicate()
	_previous_route.clear()
	_search_points.clear()
	_search_focus.clear()
	_patrol_rooms.clear()
	_search_cycle = 0
	search_at_target = false
	search_remaining = 0.0
	_active_time = 0.0
	observer_position = work_position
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
	_suspended_returning_to_work = false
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
	event_sequence: int = 0,
	notice_strength: float = 0.0, severity: float = 0.0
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
		event.discovered_at = _active_time
		event.discovery_sequence = assigned_sequence
		event.kind = kind
		event.source_id = source_id
		if _current_event == null and state != State.CHASE:
			_remember_behavior()
		_pending_events.append(event)
	event.notice_strength = maxf(event.notice_strength, notice_strength)
	event.severity = maxf(event.severity, severity)
	event.source_position = source_position
	event.last_updated_at = _active_time
	event.sequence = assigned_sequence
	if event == _current_event and state == State.INVESTIGATE:
		current_target_position = source_position

	if state == State.CHASE:
		if kind != InvestigationEvent.Kind.WITNESSED_MIMIC_ENTRY:
			return true
		state = _suspended_state if _has_suspended_behavior else State.WORK

	_reconsider_event()

	if _current_event == null:
		_activate_next_event()
	return true


func reserve_event_sequence() -> int:
	_event_sequence += 1
	return _event_sequence


func choose_task(delta: float) -> Vector2:
	_active_time += maxf(delta, 0.0)
	search_remaining = maxf(0.0, search_remaining - maxf(delta, 0.0))
	_reconsider_event()
	if _current_event == null and not _pending_events.is_empty():
		_activate_next_event()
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
	if search_remaining > 0.0 or state != State.PATROL or ambient_cooldown > 0.0 or _difficulty_profile == null:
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
	if state == State.PATROL and not _returning_to_work and _search_focus.has(current_target_position):
		if not search_at_target:
			search_at_target = true
			search_remaining = SEARCH_HOLD_SECONDS
		elif search_remaining <= 0.0:
			_complete_target(true)
		return
	_complete_target(true)



func is_searching() -> bool:
	return state == State.PATROL and not _returning_to_work and _search_focus.has(current_target_position)


func get_search_facing() -> Vector2:
	return observer_position.direction_to(_search_focus.get(current_target_position, current_target_position))


func configure_search_points(
	points: Array[Vector2], focus: Dictionary[Vector2, Vector2],
	rooms: Dictionary[Vector2, int] = {}
) -> void:
	_search_points = points.duplicate()
	_search_focus = focus.duplicate()
	_patrol_rooms = rooms.duplicate()


func skip_unreachable_target() -> void:
	if state == State.INVESTIGATE:
		if _current_event != null and _current_event.kind == InvestigationEvent.Kind.MALFUNCTION:
			_current_event.retry_after = _active_time + 5.0
			_pending_events.append(_current_event)
			_current_event = null
			inspection_device_id = &""
			_activate_next_event()
		else:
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

		search_at_target = false
		search_remaining = 0.0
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


func _event_score(event: InvestigationEvent) -> float:
	var tier: float = float(_difficulty_profile.tier) if _difficulty_profile != null else 0.0
	var age: float = maxf(0.0, _active_time - event.discovered_at)
	return event.notice_strength * (10.0 + tier) + event.severity * (0.5 + tier * 0.1) \
		+ age * 3.0 - observer_position.distance_to(event.source_position) * 0.05


func _outranks(first: InvestigationEvent, second: InvestigationEvent) -> bool:
	if first.get_priority() != second.get_priority():
		return first.get_priority() < second.get_priority()
	var first_overdue: bool = _active_time - first.discovered_at >= MAX_KNOWN_WAIT_SECONDS
	var second_overdue: bool = _active_time - second.discovered_at >= MAX_KNOWN_WAIT_SECONDS
	if first_overdue != second_overdue:
		return first_overdue
	if first_overdue:
		if first.discovered_at != second.discovered_at:
			return first.discovered_at < second.discovered_at
		return first.discovery_sequence < second.discovery_sequence
	if not is_equal_approx(_event_score(first), _event_score(second)):
		return _event_score(first) > _event_score(second)
	return first.discovery_sequence < second.discovery_sequence


func _reconsider_event() -> void:
	if state == State.CHASE or state == State.CAPTURE or _current_event == null:
		return
	var best: InvestigationEvent = _current_event
	for candidate: InvestigationEvent in _pending_events:
		if candidate.retry_after <= _active_time and _outranks(candidate, best):
			best = candidate
	if best == _current_event:
		return
	var urgent: bool = best.get_priority() < _current_event.get_priority()
	var overdue: bool = _active_time - best.discovered_at >= MAX_KNOWN_WAIT_SECONDS
	if not urgent:
		if _active_time - _decision_started < DECISION_HOLD_SECONDS:
			return
		# Finish a hands-on inspection/repair unless direct AI evidence interrupts it.
		if state == State.INSPECT or state == State.REPAIR:
			return
		if not overdue and _event_score(best) < _event_score(_current_event) + SWITCH_MARGIN:
			return
	_reset_repair_inspection()
	_pending_events.append(_current_event)
	_current_event = null
	inspection_device_id = &""
	_activate_next_event()


func _activate_next_event() -> void:
	if state == State.CHASE or state == State.CAPTURE or _current_event != null:
		return
	if _pending_events.is_empty():
		_restore_behavior()
		return

	var best_index: int = -1
	for index: int in range(_pending_events.size()):
		if _pending_events[index].retry_after > _active_time:
			continue
		if best_index < 0 or _outranks(_pending_events[index], _pending_events[best_index]):
			best_index = index
	if best_index < 0:
		if _has_suspended_behavior or state == State.INVESTIGATE or state == State.INSPECT or state == State.REPAIR:
			_restore_behavior()
		return
	_remember_behavior()
	_decision_started = _active_time
	search_at_target = false
	search_remaining = 0.0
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
	_suspended_returning_to_work = _returning_to_work
	_has_suspended_behavior = true


func _restore_behavior() -> void:
	if not _has_suspended_behavior:
		if _difficulty_profile != null and _difficulty_profile.is_berserk() and not _patrol_points.is_empty():
			_start_patrol()
			return
		state = State.PATROL
		_returning_to_work = true
		current_target_position = _work_position
		return

	var resume_state: State = _suspended_state
	var resume_target: Vector2 = _suspended_target_position
	var resume_returning_to_work: bool = _suspended_returning_to_work
	_has_suspended_behavior = false
	_suspended_returning_to_work = false
	if _difficulty_profile != null and _difficulty_profile.is_berserk() and not _patrol_points.is_empty():
		if resume_state != State.PATROL or resume_returning_to_work:
			_start_patrol()
			return
		if _patrol_index < _patrol_points.size() and _patrol_points[_patrol_index] == resume_target:
			state = State.PATROL
			_returning_to_work = false
			current_target_position = resume_target
			return
		_start_patrol()
		return
	if resume_state == State.PATROL and resume_returning_to_work:
		state = State.PATROL
		_returning_to_work = true
		current_target_position = _work_position
		return
	if (
		resume_state == State.PATROL
		and _patrol_index < _patrol_points.size()
		and _patrol_points[_patrol_index] == resume_target
	):
		state = State.PATROL
		_returning_to_work = false
		current_target_position = resume_target
		return
	state = State.PATROL
	_returning_to_work = true
	current_target_position = _work_position


func _start_patrol() -> void:
	if _patrol_points.is_empty():
		return
	_initial_patrol_delay_seconds = INF
	_patrol_points = _base_patrol_points.duplicate()
	# One rotating view per room at low anger; two at Suspicious, three at Furious.
	var coverage: int = 1
	if _difficulty_profile != null:
		coverage += int(_difficulty_profile.tier >= DifficultyProfile.Tier.SUSPICIOUS)
		coverage += int(_difficulty_profile.tier >= DifficultyProfile.Tier.FURIOUS)
	var rooms: Array[int] = [0, 1, 2, 3]
	for index: int in range(3, 0, -1):
		var other: int = _patrol_random.randi_range(0, index)
		var room: int = rooms[index]
		rooms[index] = rooms[other]
		rooms[other] = room
	var route: Array[Vector2] = []
	for room: int in rooms:
		var local_points: Array[Vector2] = []
		for point: Vector2 in _patrol_points:
			if _room_for(point) == room:
				local_points.append(point)
		for offset: int in range(coverage):
			var candidates: Array[Vector2] = []
			for point: Vector2 in _search_points:
				if _room_for(point) == room:
					candidates.append(point)
			if not candidates.is_empty():
				var point: Vector2 = candidates[(_search_cycle + offset) % candidates.size()]
				if not local_points.has(point):
					local_points.append(point)
		for index: int in range(local_points.size() - 1, 0, -1):
			var other: int = _patrol_random.randi_range(0, index)
			var point: Vector2 = local_points[index]
			local_points[index] = local_points[other]
			local_points[other] = point
		route.append_array(local_points)
	# A short return visit occasionally checks a room after leaving it.
	if not _search_points.is_empty() and route.size() > 2 and _patrol_random.randf() < 0.3:
		route.append(route[0])
	_patrol_points = route
	if _patrol_points == _previous_route and _patrol_points.size() > 2:
		_patrol_points.reverse()
	_search_cycle += 1
	if _has_last_patrol_point and _patrol_points.size() > 1 and _patrol_points[0] == _last_patrol_point:
		var alternative_indices: Array[int] = []
		for index: int in range(1, _patrol_points.size()):
			if _patrol_points[index] != _last_patrol_point:
				alternative_indices.append(index)
		if not alternative_indices.is_empty():
			var swap_index: int = alternative_indices[
				_patrol_random.randi_range(0, alternative_indices.size() - 1)
			]
			var first_point: Vector2 = _patrol_points[0]
			_patrol_points[0] = _patrol_points[swap_index]
			_patrol_points[swap_index] = first_point
	if _patrol_points == _previous_route and _patrol_points.size() > 2:
		var point: Vector2 = _patrol_points[1]
		_patrol_points[1] = _patrol_points[2]
		_patrol_points[2] = point
	_previous_route = _patrol_points.duplicate()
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


func _room_for(point: Vector2) -> int:
	return _patrol_rooms.get(point, 0)
