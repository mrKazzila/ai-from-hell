extends Node2D
class_name RoundController

const SANDBOX_EXIT_TARGET_ID: StringName = &"sandbox_exit"
const CAPTURE_RETURN_PRESENTATION_TIMEOUT_SECONDS: float = 10.0

signal anger_changed(value: int, tier: AngerMeter.Tier)
signal final_hunt_started(duration: float)
signal sabotage_completed(device_id: StringName, action_id: StringName)
signal detection_changed(detected: bool)
signal agent_location_changed(location_kind: AIAgent.LocationState, device_id: StringName)
signal round_finished(result: RoundResult)
signal restart_requested

enum Phase { READY, ACTIVE, FINAL_HUNT, RESOLVING, FINISHED }

@onready var _house: House = $House
@onready var _agent: AIAgent = $Actors/AIAgent
@onready var _developer: Developer = $Actors/Developer
@onready var _hud: RoundHUD = $Interface/HUD
@onready var _result_screen: ResultScreen = $Interface/ResultScreen

var phase: Phase = Phase.READY
var round_clock: RoundClock = RoundClock.new()
var anger_meter: AngerMeter = AngerMeter.new()
var round_rules: RoundRules = RoundRules.new()
var round_result: RoundResult
var _capture_return_elapsed_seconds: float = 0.0

func _ready() -> void:
	final_hunt_started.connect(_house.start_final_hunt_presentation)
	final_hunt_started.connect(_hud.present_final_hunt)
	round_finished.connect(_house.stop_final_hunt_presentation)
	round_finished.connect(_result_screen.present)
	_result_screen.restart_requested.connect(_on_result_restart_requested)
	_developer.detection_changed.connect(_on_developer_detection_changed)
	start_round()


func start_round() -> void:
	if phase != Phase.READY:
		return

	_agent.global_position = _house.get_sandbox_entry_point().global_position
	_agent.confine_to_sandbox(_house.get_sandbox_bounds())
	_developer.start_at(
		_house.get_developer_start_point().global_position,
		_house.get_patrol_points()
	)
	phase = Phase.ACTIVE
	round_clock.start_round()
	_sync_hud()


func deactivate() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_physics_process(false)
	round_clock.stop()


func _physics_process(delta: float) -> void:
	advance_gameplay(delta)


func _process(_delta: float) -> void:
	if phase == Phase.FINISHED and Input.is_action_just_pressed(&"restart"):
		restart_requested.emit()


func advance_gameplay(delta: float) -> void:
	if get_tree().paused:
		return
	if phase == Phase.RESOLVING:
		_advance_result_presentation(delta)
		return
	if not _is_gameplay_active():
		return

	round_clock.advance(delta)
	var interaction_intent: StringName = _agent.get_interaction_intent()
	var movement_vector: Vector2 = (
		_agent.get_movement_vector()
		if _agent.current_action == AIAgent.CurrentAction.NONE
		else Vector2.ZERO
	)
	_agent.advance_movement(delta, movement_vector)
	if _developer.advance_step(delta, _agent):
		notify_agent_captured()
		return

	if _agent.current_action == AIAgent.CurrentAction.SABOTAGING:
		if (
			interaction_intent == InteractionTarget.MIMIC_ACTION
			and _agent.location_state == AIAgent.LocationState.POSSESSED
		):
			request_mimic()
		else:
			_advance_sabotage(delta)
	elif interaction_intent == InteractionTarget.INTERACT_ACTION:
		if request_interaction() and _agent.current_action == AIAgent.CurrentAction.SABOTAGING:
			_advance_sabotage(delta)
	elif interaction_intent == InteractionTarget.MIMIC_ACTION:
		request_mimic()
	_sync_hud()


func request_interaction() -> bool:
	if not _is_gameplay_active() or get_tree().paused or _agent.current_action != AIAgent.CurrentAction.NONE:
		return false
	return _request_action(InteractionTarget.INTERACT_ACTION)


func request_mimic() -> bool:
	if not _is_gameplay_active() or get_tree().paused:
		return false
	if _agent.location_state == AIAgent.LocationState.POSSESSED:
		_cancel_sabotage()
		return _leave_mimic()
	if _agent.current_action != AIAgent.CurrentAction.NONE:
		return false
	return _request_action(InteractionTarget.MIMIC_ACTION)


func _request_action(action: StringName) -> bool:
	var target: InteractionTarget = get_nearest_target(action)
	if target == null:
		return false

	if action == InteractionTarget.INTERACT_ACTION:
		if target.target_id == SANDBOX_EXIT_TARGET_ID:
			return _leave_sandbox() if _agent.is_in_sandbox() else _enter_sandbox()
		elif target is Device:
			return _begin_sabotage(target as Device)
		else:
			return false
	elif action == InteractionTarget.MIMIC_ACTION and target is Device:
		return _enter_mimic(target as Device)

	return target.request_action(action)


func get_nearest_target(action: StringName) -> InteractionTarget:
	if (
		action == InteractionTarget.MIMIC_ACTION
		and _agent.location_state == AIAgent.LocationState.POSSESSED
	):
		return _agent.current_mimic_device

	var available_targets: Array[InteractionTarget] = []
	for target: InteractionTarget in _house.get_interaction_targets():
		if _agent.is_in_sandbox() and target.target_id != SANDBOX_EXIT_TARGET_ID:
			continue
		available_targets.append(target)

	return InteractionSelector.find_nearest(available_targets, _agent, action)


func get_anger() -> int:
	return anger_meter.value


func get_sabotage_progress() -> float:
	return _agent.get_current_action_progress()


func notify_agent_captured() -> void:
	if not _is_gameplay_active() or get_tree().paused or _agent.is_in_sandbox():
		return
	var device_id: StringName = (
		_agent.current_mimic_device.target_id if _agent.current_mimic_device != null else &""
	)
	_agent.mark_captured()
	agent_location_changed.emit(_agent.location_state, device_id)
	_finish_round(
		round_rules.resolve_outcome(anger_meter.value, true, false, _get_completed_sabotage_count())
	)


func _begin_sabotage(device: Device) -> bool:
	var next_action: SabotageAction = device.get_next_sabotage()
	if next_action == null or next_action.duration <= 0.0:
		return false
	return _agent.begin_sabotage(device, next_action)


func _advance_sabotage(delta: float) -> void:
	var active_device: Device = _agent.current_sabotage_device
	var active_action: SabotageAction = _agent.current_sabotage
	if active_device == null or active_action == null:
		_cancel_sabotage()
		return
	if not _agent.is_interaction_held() or not _is_sabotage_available():
		_cancel_sabotage()
		return
	if not _agent.advance_current_action(delta):
		return

	if not active_device.complete_sabotage(active_action.action_id):
		_cancel_sabotage()
		return

	_agent.finish_current_action()
	var started_final_hunt: bool = anger_meter.add_anger(active_action.anger_gain)
	if started_final_hunt:
		phase = Phase.FINAL_HUNT
		final_hunt_started.emit(RoundClock.FINAL_HUNT_DURATION_SECONDS)
	anger_changed.emit(anger_meter.value, anger_meter.get_tier())
	sabotage_completed.emit(active_device.target_id, active_action.action_id)


func _is_sabotage_available() -> bool:
	if not is_instance_valid(_agent.current_sabotage_device):
		return false
	if get_nearest_target(InteractionTarget.INTERACT_ACTION) != _agent.current_sabotage_device:
		return false
	return _agent.current_sabotage_device.get_next_sabotage() == _agent.current_sabotage


func _cancel_sabotage() -> void:
	_agent.cancel_current_action()


func _enter_sandbox() -> bool:
	var entry_position: Vector2 = _house.get_sandbox_entry_point().global_position
	if not _agent.enter_sandbox(_house.get_sandbox_bounds(), entry_position):
		return false
	agent_location_changed.emit(_agent.location_state, &"")
	_developer.handle_known_sandbox_entry()
	var outcome: RoundResult.Outcome = round_rules.resolve_outcome(
		anger_meter.value,
		false,
		true,
		_get_completed_sabotage_count()
	)
	if outcome != RoundResult.Outcome.NONE:
		_finish_round(outcome)
	return true


func _leave_sandbox() -> bool:
	if not _agent.is_in_sandbox():
		return false

	var exit_position: Vector2 = _house.get_sandbox_exit_point().global_position
	if _agent.can_occupy_position(exit_position):
		return _release_agent_from_sandbox(exit_position)

	var fallback_position: Vector2 = _house.get_sandbox_fallback_exit_point().global_position
	if not _agent.can_occupy_position(fallback_position):
		return false
	return _release_agent_from_sandbox(fallback_position)


func _release_agent_from_sandbox(exit_position: Vector2) -> bool:
	if not _agent.release_from_sandbox(exit_position):
		return false
	agent_location_changed.emit(_agent.location_state, &"")
	return true


func _enter_mimic(device: Device) -> bool:
	if not device.is_action_available(InteractionTarget.MIMIC_ACTION):
		return false
	if not _agent.enter_mimic(device):
		return false

	agent_location_changed.emit(_agent.location_state, device.target_id)
	_developer.handle_known_mimic_entry(device)
	return true


func _leave_mimic() -> bool:
	var device: Device = _agent.current_mimic_device
	if device == null:
		return false
	if not _agent.exit_mimic(device.get_mimic_exit_position()):
		return false
	agent_location_changed.emit(_agent.location_state, device.target_id)
	return true


func _finish_round(outcome: RoundResult.Outcome) -> void:
	if round_result != null or outcome == RoundResult.Outcome.NONE:
		return

	phase = Phase.RESOLVING
	_cancel_sabotage()
	round_clock.stop()
	_agent.velocity = Vector2.ZERO
	round_result = RoundResult.new(
		outcome,
		anger_meter.value,
		_get_completed_sabotage_count(),
		round_clock.elapsed_seconds
	)
	if outcome == RoundResult.Outcome.AGENT_CAPTURED:
		_capture_return_elapsed_seconds = 0.0
		_developer.confirm_capture(_house.get_sandbox_exit_point().global_position, _agent)
		return
	_complete_result_presentation()


func _advance_result_presentation(delta: float) -> void:
	if round_result == null or round_result.outcome != RoundResult.Outcome.AGENT_CAPTURED:
		_complete_result_presentation()
		return

	_capture_return_elapsed_seconds += maxf(delta, 0.0)
	var return_complete: bool = _developer.advance_capture_return(_agent)
	if not return_complete and _capture_return_elapsed_seconds < CAPTURE_RETURN_PRESENTATION_TIMEOUT_SECONDS:
		return

	_agent.return_captured_to_sandbox(
		_house.get_sandbox_bounds(), _house.get_sandbox_entry_point().global_position
	)
	agent_location_changed.emit(_agent.location_state, &"")
	_complete_result_presentation()


func _complete_result_presentation() -> void:
	phase = Phase.FINISHED
	round_finished.emit(round_result)


func _on_developer_detection_changed(detected: bool) -> void:
	detection_changed.emit(detected)


func _on_result_restart_requested() -> void:
	restart_requested.emit()


func _get_completed_sabotage_count() -> int:
	var completed_count: int = 0
	for target: InteractionTarget in _house.get_interaction_targets():
		if target is Device:
			completed_count += (target as Device).get_completed_sabotage_count()
	return completed_count


func _is_gameplay_active() -> bool:
	return phase == Phase.ACTIVE or phase == Phase.FINAL_HUNT


func _sync_hud() -> void:
	if round_result != null:
		return
	var action_name: String = (
		""
		if _agent.current_sabotage == null
		else _agent.current_sabotage.display_name
	)
	_hud.present_state(
		_agent.is_in_sandbox(),
		get_nearest_target(InteractionTarget.INTERACT_ACTION),
		get_nearest_target(InteractionTarget.MIMIC_ACTION),
		anger_meter.value,
		action_name,
		get_sabotage_progress()
	)