extends CharacterBody2D
class_name Developer

signal detection_changed(detected: bool)

@export var show_debug_state_labels: bool = false

const TARGET_POSITION_REFRESH_DISTANCE: float = 12.0
const WALK_FRAME_CYCLE_SECONDS: float = 0.3
const ALERT_FRAME_X: float = 96.0
const ALERT_WALK_FRAME_X: float = 160.0
const WALK_FRAME_X: float = 64.0
const IDLE_FRAME_X: float = 32.0
const REACTION_WINDOW_SECONDS: Dictionary = {
	DifficultyProfile.Tier.CALM: 1.2,
	DifficultyProfile.Tier.ANNOYED: 0.9,
	DifficultyProfile.Tier.SUSPICIOUS: 0.6,
	DifficultyProfile.Tier.FURIOUS: 0.35,
}

enum NavigationStatus { MOVING, REACHED, UNREACHABLE, UNAVAILABLE }

@onready var _navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var _perception: DeveloperPerception = $Perception
@onready var _body_sprite: Sprite2D = $Body
@onready var _direction_marker: Polygon2D = $Direction
@onready var _detection_indicator: Label = $DetectionIndicator
@onready var _emotions: DeveloperEmotions = $Emotions

var brain: DeveloperBrain = DeveloperBrain.new()
var facing_direction: Vector2 = Vector2.LEFT

var _navigation_ready: bool = false
var _has_navigation_target: bool = false
var _last_navigation_target: Vector2
var _empty_path_frame: int = -1
var _empty_path_retries: int = 0
var _captured_agent_offset: Vector2
var _inspection_device: Device
var _game_balance: GameBalance
var _devices_by_id: Dictionary[StringName, Device] = {}
var _pending_noise_events: Array[InvestigationEvent] = []
var _observed_damage_revisions: Dictionary[StringName, int] = {}
var _malfunction_noise_elapsed: Dictionary[StringName, float] = {}
var difficulty_profile: DifficultyProfile
var _visual_animation_elapsed_seconds: float = 0.0
var _reaction_encounter_active: bool = false
var _reaction_window_remaining_seconds: float = 0.0


func _ready() -> void:
	brain.ambient_finished.connect(_on_ambient_finished)
	_detection_indicator.modulate.a = 1.0 if show_debug_state_labels else 0.0


func _on_ambient_finished() -> void:
	_has_navigation_target = false
	_emotions.set_activity(DeveloperBrain.Activity.NONE)


func _nearby_ambient_devices() -> Dictionary[StringName, Vector2]:
	var points: Dictionary[StringName, Vector2] = {}
	for id: StringName in [&"coffee_machine", &"television", &"smart_speaker"]:
		var device: Device = _devices_by_id.get(id)
		if is_instance_valid(device) and not device.needs_repair():
			var point: Vector2 = device.get_inspection_position()
			if global_position.distance_to(point) <= 200.0:
				points[id] = point
	return points


func start_at(
	work_position: Vector2,
	patrol_points: Array[Marker2D],
	game_balance: GameBalance,
	devices: Array[Device]
) -> void:
	global_position = work_position
	_inspection_device = null
	_pending_noise_events.clear()
	_observed_damage_revisions.clear()
	_malfunction_noise_elapsed.clear()
	_emotions.reset()
	_reaction_encounter_active = false
	_reaction_window_remaining_seconds = 0.0
	_game_balance = game_balance
	brain.base_move_speed = game_balance.agent_speed
	_devices_by_id.clear()
	for device: Device in devices:
		_devices_by_id[device.target_id] = device
	difficulty_profile = _game_balance.get_difficulty_profile(0.0)
	var patrol_positions: Array[Vector2] = []
	for patrol_point: Marker2D in patrol_points:
		patrol_positions.append(patrol_point.global_position)
	brain.start(
		work_position, patrol_positions, difficulty_profile,
		_game_balance.initial_patrol_delay_seconds
	)
	_perception.difficulty_profile = difficulty_profile
	_emotions.set_tier(difficulty_profile.tier)
	if not patrol_points.is_empty():
		facing_direction = global_position.direction_to(patrol_points[0].global_position)
	_update_direction_marker()


func set_difficulty_profile(profile: DifficultyProfile) -> void:
	if profile == null or profile == difficulty_profile:
		return
	difficulty_profile = profile
	brain.set_profile(profile)
	_perception.difficulty_profile = profile
	_emotions.set_tier(profile.tier)
	if profile.is_berserk():
		_end_reaction_encounter()
	_has_navigation_target = false


func report_noise(
	source_id: StringName, source_position: Vector2, noise_level: GameBalance.NoiseLevel
) -> bool:
	if _game_balance == null:
		return false
	var radius: float = _game_balance.get_noise_radius(noise_level)
	if not _perception.can_hear_noise(self, source_position, radius):
		return false
	if source_id.is_empty():
		return false
	var event: InvestigationEvent = InvestigationEvent.new()
	event.kind = InvestigationEvent.Kind.NOISE
	event.source_id = source_id
	event.source_position = source_position
	event.notice_strength = float(noise_level)
	event.sequence = brain.reserve_event_sequence()
	_pending_noise_events.append(event)
	return true


func advance_step(delta: float, target: AIAgent) -> bool:
	_advance_reaction_encounter(delta, target)
	brain.observer_position = global_position
	if brain.search_at_target and brain.is_searching():
		facing_direction = brain.get_search_facing()
		_update_direction_marker()
	_emotions.advance(delta)
	_advance_body_animation(delta)
	if brain.state == DeveloperBrain.State.CAPTURE:
		return false
	if _can_capture_target(target):
		return true

	var state_at_step_start: DeveloperBrain.State = brain.state
	_advance_malfunction_noise(delta)
	_apply_pending_noise_events()
	_observe_malfunctions()
	if brain.state == DeveloperBrain.State.REPAIR:
		var device: Device = _devices_by_id.get(brain.inspection_device_id) as Device
		if is_instance_valid(device):
			facing_direction = global_position.direction_to(device.global_position)
			_update_direction_marker()
	var was_detected: bool = _perception.detection_confirmed
	_perception.observe_target(self, target, facing_direction, delta)
	brain.observe(
		_perception.target_visible,
		_perception.detection_confirmed,
		_perception.last_known_position
	)
	if state_at_step_start == DeveloperBrain.State.CHASE and brain.is_investigating_last_known_position():
		_emotions.react(DeveloperEmotions.Reaction.LOST_AI)
	_sync_inspection_device()
	if was_detected != _perception.detection_confirmed:
		_present_detection(_perception.detection_confirmed)

	var ambient_device: Device = _devices_by_id.get(brain.ambient_device_id)
	if not brain.ambient_device_id.is_empty() and (not is_instance_valid(ambient_device) or ambient_device.needs_repair()):
		brain.cancel_ambient()
	var target_position: Vector2 = brain.choose_task(delta)
	var previous_state: DeveloperBrain.State = brain.state
	var task_changed: bool = state_at_step_start != brain.state
	var navigation_status: NavigationStatus = _advance_navigation(
		target_position, brain.get_move_speed(), task_changed
	)
	var investigating_last_known: bool = brain.is_investigating_last_known_position()
	if navigation_status == NavigationStatus.REACHED:
		brain.reach_target()
		if previous_state == DeveloperBrain.State.PATROL and brain.state == DeveloperBrain.State.PATROL and not _perception.target_visible:
			brain.try_ambient(global_position, _nearby_ambient_devices())
		elif brain.ambient_at_target:
			if is_instance_valid(ambient_device):
				facing_direction = global_position.direction_to(ambient_device.global_position)
				_update_direction_marker()
			_emotions.set_activity(brain.activity)
		if previous_state == DeveloperBrain.State.CHASE or investigating_last_known:
			_clear_detection()
	elif navigation_status == NavigationStatus.UNAVAILABLE and brain.state == DeveloperBrain.State.AMBIENT:
		brain.cancel_ambient()
	elif navigation_status == NavigationStatus.UNREACHABLE:
		brain.skip_unreachable_target()
		if previous_state == DeveloperBrain.State.CHASE or investigating_last_known:
			_clear_detection()
	_sync_inspection_device()
	if previous_state == DeveloperBrain.State.INSPECT and brain.advance_inspection(delta):
		var device_occupied: bool = (
			is_instance_valid(_inspection_device) and _inspection_device.is_mimic_occupied()
		)
		var repair_required: bool = is_instance_valid(_inspection_device) and _inspection_device.needs_repair()
		if brain.resolve_inspection(device_occupied, repair_required):
			return true
		if brain.state == DeveloperBrain.State.REPAIR:
			_emotions.react(DeveloperEmotions.Reaction.MALFUNCTION)
	if previous_state == DeveloperBrain.State.REPAIR:
		if not is_instance_valid(_inspection_device) or not _inspection_device.needs_repair():
			brain.finish_repair()
		elif brain.advance_repair(delta, _inspection_device.get_repair_duration(), _inspection_device.get_completed_sabotage_count()):
			_inspection_device.finish_repair()
			_malfunction_noise_elapsed.erase(_inspection_device.target_id)
			brain.finish_repair()
	_sync_inspection_device()
	_refresh_detection_indicator(_perception.detection_confirmed)
	_emotions.set_context(brain.state, brain.ambient_device_id)

	return _can_capture_target(target)


func confirm_capture(return_position: Vector2, target: AIAgent) -> void:
	_captured_agent_offset = target.global_position - global_position
	brain.begin_capture_return(return_position)
	velocity = Vector2.ZERO
	_has_navigation_target = false
	_emotions.set_context(DeveloperBrain.State.CAPTURE, &"")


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


func can_witness_entry(target: AIAgent) -> bool:
	return _perception.can_see_target(self, target, facing_direction)


func handle_known_mimic_entry(device: Device) -> void:
	if not brain.investigate_device(device.target_id, device.get_inspection_position()):
		return

	_sync_inspection_device()
	_clear_detection()
	_has_navigation_target = false


func handle_anomaly(device: Device) -> void:
	if not brain.submit_event(
		InvestigationEvent.Kind.ANOMALY, device.target_id, device.get_inspection_position()
	):
		return
	_has_navigation_target = false
	_sync_inspection_device()


func get_currently_inspected_device_id() -> StringName:
	if brain.state != DeveloperBrain.State.INSPECT:
		return &""
	return brain.inspection_device_id


func is_reaction_encounter_active() -> bool:
	return _reaction_encounter_active


func _sync_inspection_device() -> void:
	var device_id: StringName = brain.inspection_device_id
	if device_id.is_empty():
		_inspection_device = null
		return
	if is_instance_valid(_inspection_device) and _inspection_device.target_id == device_id:
		return
	_inspection_device = _devices_by_id.get(device_id) as Device


func _advance_reaction_encounter(delta: float, target: AIAgent) -> void:
	if difficulty_profile == null or difficulty_profile.is_berserk():
		_end_reaction_encounter()
		return

	if _reaction_encounter_active and _can_end_reaction_encounter(target):
		_end_reaction_encounter()

	if not _reaction_encounter_active and (
		_perception.can_see_target(self, target, facing_direction)
		or _perception.can_capture(self, target)
	):
		_reaction_encounter_active = true
		_reaction_window_remaining_seconds = REACTION_WINDOW_SECONDS.get(
			difficulty_profile.tier, 0.0
		)
		_emotions.set_encounter_status(true, false)

	if _reaction_encounter_active and _reaction_window_remaining_seconds > 0.0:
		_reaction_window_remaining_seconds = maxf(
			0.0, _reaction_window_remaining_seconds - maxf(delta, 0.0)
		)
		if _reaction_window_remaining_seconds <= 0.0:
			_emotions.set_encounter_status(false, true)


func _can_end_reaction_encounter(target: AIAgent) -> bool:
	if target.location_state == AIAgent.LocationState.IN_SANDBOX:
		return true
	if target.location_state == AIAgent.LocationState.POSSESSED:
		return false
	if target.location_state != AIAgent.LocationState.FREE:
		return true
	if brain.state == DeveloperBrain.State.CHASE or brain.is_investigating_last_known_position() or brain.is_searching():
		return false
	return (
		global_position.distance_to(target.global_position) > difficulty_profile.vision_distance
		and not _perception.can_see_target(self, target, facing_direction)
	)


func _end_reaction_encounter() -> void:
	if not _reaction_encounter_active:
		return
	_reaction_encounter_active = false
	_reaction_window_remaining_seconds = 0.0
	_emotions.set_encounter_status(false, false)


func _can_capture_target(target: AIAgent) -> bool:
	if not _perception.can_capture(self, target):
		return false
	return (
		difficulty_profile == null
		or difficulty_profile.is_berserk()
		or not _reaction_encounter_active
		or _reaction_window_remaining_seconds <= 0.0
	)


func _apply_pending_noise_events() -> void:
	if _pending_noise_events.is_empty():
		return

	for event: InvestigationEvent in _pending_noise_events:
		var device: Device = _devices_by_id.get(event.source_id) as Device
		if is_instance_valid(device) and device.needs_repair():
			event.kind = InvestigationEvent.Kind.MALFUNCTION
			event.source_position = device.get_inspection_position()
			_observed_damage_revisions[device.target_id] = device.get_completed_sabotage_count()
			_emotions.react(DeveloperEmotions.Reaction.SABOTAGE)
		var severity: float = device.get_malfunction_severity() if is_instance_valid(device) and device.needs_repair() else 0.0
		brain.submit_event(event.kind, event.source_id, event.source_position, event.sequence, event.notice_strength, severity)
	_pending_noise_events.clear()
	_has_navigation_target = false


func _advance_malfunction_noise(delta: float) -> void:
	for device: Device in _devices_by_id.values():
		var noise_level: GameBalance.NoiseLevel = device.get_malfunction_noise_level()
		if noise_level == GameBalance.NoiseLevel.NONE:
			_malfunction_noise_elapsed.erase(device.target_id)
			continue
		var elapsed: float = _malfunction_noise_elapsed.get(device.target_id, 0.0) + maxf(delta, 0.0)
		var interval: float = _game_balance.malfunction_noise_interval_seconds
		if elapsed >= interval:
			elapsed = fmod(elapsed, interval)
			if not brain.has_device_task(device.target_id):
				report_noise(device.target_id, device.global_position, noise_level)
		_malfunction_noise_elapsed[device.target_id] = elapsed


func _observe_malfunctions() -> void:
	for device: Device in _devices_by_id.values():
		if not device.needs_repair() or brain.has_device_task(device.target_id):
			continue
		var revision: int = device.get_completed_sabotage_count()
		if _observed_damage_revisions.get(device.target_id, 0) == revision:
			continue
		if not _perception.can_see_position(self, device.get_visual_position(), facing_direction):
			continue
		if brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, device.target_id, device.get_inspection_position(), 0, 1.0, device.get_malfunction_severity()):
			_observed_damage_revisions[device.target_id] = revision
			_emotions.react(DeveloperEmotions.Reaction.MALFUNCTION)
			_has_navigation_target = false


func _advance_navigation(
	target_position: Vector2, move_speed: float, force_target_refresh: bool = false
) -> NavigationStatus:
	if brain.state == DeveloperBrain.State.INSPECT or brain.state == DeveloperBrain.State.REPAIR:
		velocity = Vector2.ZERO
		return NavigationStatus.REACHED
	if global_position.distance_to(target_position) <= _navigation_agent.target_desired_distance:
		velocity = Vector2.ZERO
		_has_navigation_target = false
		return NavigationStatus.REACHED
	if not _is_navigation_ready():
		velocity = Vector2.ZERO
		return NavigationStatus.UNAVAILABLE

	_update_navigation_target(target_position, force_target_refresh)
	var next_path_position: Vector2 = _navigation_agent.get_next_path_position()
	if not _navigation_agent.is_target_reachable():
		# A newly registered map can briefly return no path. Retry across physics
		# frames before treating that response as an unreachable authored target.
		if _navigation_agent.get_current_navigation_path().is_empty():
			if _empty_path_frame != Engine.get_physics_frames():
				_empty_path_frame = Engine.get_physics_frames()
				_empty_path_retries += 1
			if _empty_path_retries <= 3:
				velocity = Vector2.ZERO
				return NavigationStatus.MOVING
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


func is_navigation_ready() -> bool:
	return _is_navigation_ready()


func _update_navigation_target(target_position: Vector2, force_refresh: bool = false) -> void:
	if (
		not force_refresh
		and _has_navigation_target
		and _last_navigation_target.distance_to(target_position) < TARGET_POSITION_REFRESH_DISTANCE
	):
		return

	_navigation_agent.target_position = target_position
	_empty_path_retries = 0
	_empty_path_frame = -1
	_last_navigation_target = target_position
	_has_navigation_target = true


func _present_detection(detected: bool) -> void:
	if detected:
		_emotions.react(DeveloperEmotions.Reaction.DETECTED)
	_refresh_detection_indicator(detected)
	detection_changed.emit(detected)


func _refresh_detection_indicator(detected: bool) -> void:
	var inspecting: bool = brain.state == DeveloperBrain.State.INSPECT
	var repairing: bool = brain.state == DeveloperBrain.State.REPAIR
	_detection_indicator.text = "INSPECTING" if inspecting else "REPAIRING" if repairing else "!"
	_detection_indicator.visible = detected or inspecting or repairing


func _update_direction_marker() -> void:
	_direction_marker.rotation = facing_direction.angle() + PI * 0.5


func _advance_body_animation(delta: float) -> void:
	_visual_animation_elapsed_seconds = fposmod(
		_visual_animation_elapsed_seconds + maxf(delta, 0.0), WALK_FRAME_CYCLE_SECONDS
	)
	var frame_x: float = IDLE_FRAME_X
	var is_alert_state: bool = (
		brain.state == DeveloperBrain.State.INVESTIGATE
		or brain.state == DeveloperBrain.State.INSPECT
		or brain.state == DeveloperBrain.State.REPAIR
		or brain.state == DeveloperBrain.State.CHASE
	)
	var is_walk_phase: bool = (
		not velocity.is_zero_approx()
		and _visual_animation_elapsed_seconds >= WALK_FRAME_CYCLE_SECONDS * 0.5
	)
	if is_alert_state:
		frame_x = ALERT_WALK_FRAME_X if is_walk_phase else ALERT_FRAME_X
	elif is_walk_phase:
		frame_x = (
			WALK_FRAME_X
		)
	_body_sprite.region_rect = Rect2(Vector2(frame_x, 32.0), Vector2(32.0, 32.0))


func get_reaction_caption() -> String:
	return _emotions.get_caption()


func get_emotion_reaction() -> DeveloperEmotions.Reaction:
	return _emotions.reaction
