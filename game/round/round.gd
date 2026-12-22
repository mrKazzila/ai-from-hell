extends Node2D
class_name RoundController

const SANDBOX_EXIT_TARGET_ID: StringName = &"sandbox_exit"
const CAPTURE_RETURN_PRESENTATION_TIMEOUT_SECONDS: float = 10.0

signal anger_changed(value: int, tier: DifficultyProfile.Tier)
signal final_hunt_started(duration: float)
signal sabotage_completed(device_id: StringName, action_id: StringName)
signal detection_changed(detected: bool)
signal agent_location_changed(location_kind: AIAgent.LocationState, device_id: StringName)
signal outcome_recorded(result: RoundResult)
signal round_finished(result: RoundResult)
signal restart_requested
signal stop_secret_cue_requested
signal audio_cue_requested(cue: AudioController.Cue)
signal audio_settings_changed(music_enabled: bool, sound_effects_enabled: bool)
signal main_menu_requested

enum Phase { READY, ACTIVE, FINAL_HUNT, RESOLVING, FINISHED }

@export var tutorial_enabled: bool = true

@onready var _house: House = $House
@onready var _sandbox: Sandbox = $House/Sandbox
@onready var _sandbox_glow: SandboxGlow = $House/Sandbox/Glow
@onready var _agent: AIAgent = $Actors/AIAgent
@onready var _developer: Developer = $Actors/Developer
@onready var _hud: RoundHUD = $Interface/HUD
@onready var _pause_menu: PauseMenu = $Interface/PauseMenu
@onready var _result_screen: ResultScreen = $Interface/ResultScreen
@onready var _tutorial: Tutorial = $Interface/Tutorial
@onready var _camera: RoomCamera = $Camera2D
@onready var _thought: DeveloperThought = $Interface/DeveloperThought
@onready var _device_caption: DeviceCaption = $Interface/DeviceCaption

var phase: Phase = Phase.READY
var round_clock: RoundClock = RoundClock.new()
var anger_meter: AngerMeter = AngerMeter.new()
var round_rules: RoundRules = RoundRules.new()
var round_result: RoundResult
var sabotage_cooldown_remaining: float = 0.0
var sabotage_cooldown_duration: float = 0.0
var _secret_cue_remaining: float = 0.0
var _capture_return_elapsed_seconds: float = 0.0
var _owns_pause: bool = false
var _audio_settings_opened_from_hud: bool = false
var _detected: bool = false
var _highlighted_targets: Array[InteractionTarget] = []
var _round_initialized: bool = false
var _last_audio_reaction: DeveloperEmotions.Reaction = DeveloperEmotions.Reaction.NONE
var _used_mimic: bool = false
var _used_sandbox_shelter: bool = false

func _ready() -> void:
	_device_caption.camera = _camera
	_device_caption.agent = _agent
	_device_caption.developer = _developer
	_sandbox_glow.configure_agent(_agent)
	final_hunt_started.connect(_house.start_final_hunt_presentation)
	final_hunt_started.connect(_hud.present_final_hunt)
	round_finished.connect(_house.stop_final_hunt_presentation)
	round_finished.connect(_result_screen.present)
	_tutorial.configure(tutorial_enabled)
	_hud.pause_requested.connect(request_pause)
	_hud.audio_settings_requested.connect(_on_hud_audio_requested)
	_hud.fullscreen_requested.connect(_on_hud_fullscreen_requested)
	_pause_menu.audio_settings_changed.connect(_on_audio_settings_changed)
	_pause_menu.audio_settings_closed.connect(_on_pause_audio_settings_closed)
	_pause_menu.main_menu_requested.connect(_on_result_main_menu_requested)
	_pause_menu.resume_requested.connect(_on_pause_menu_resume_requested)
	_result_screen.restart_requested.connect(_on_result_restart_requested)
	_result_screen.main_menu_requested.connect(_on_result_main_menu_requested)
	_developer.detection_changed.connect(_on_developer_detection_changed)
	for device: Device in _house.get_devices():
		device.inspection_requested.connect(_on_device_inspection_requested.bind(device))
	start_round()
	_camera.configure(_agent)
	($Interface/CameraOverlay as CameraOverlay).configure(_camera, _developer)


func start_round() -> void:
	if phase != Phase.READY or _round_initialized:
		return

	_round_initialized = true
	_agent.move_speed = _house.balance.agent_speed
	anger_meter.balance = _house.balance
	round_rules.balance = _house.balance
	_agent.global_position = _house.get_sandbox_entry_point().global_position
	_agent.confine_to_sandbox(_house.get_sandbox_bounds())
	_developer.start_at(
		_house.get_developer_start_point().global_position,
		_house.get_patrol_points(),
		_house.balance,
		_house.get_devices()
	)
	_house.configure_developer_search(_developer.brain)
	round_clock.configure(_house.balance)
	_try_activate_round()


func deactivate() -> void:
	_clear_sabotage_cooldown()
	process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_physics_process(false)
	round_clock.stop()
	stop_secret_cue_requested.emit()
	for device: Device in _house.get_devices():
		device.secret_unlocked = false


func _physics_process(delta: float) -> void:
	if phase == Phase.READY and not _try_activate_round():
		return
	advance_gameplay(delta)


func _try_activate_round() -> bool:
	if phase != Phase.READY or not _developer.is_navigation_ready():
		return false

	phase = Phase.ACTIVE
	round_clock.start_round()
	_sync_hud()
	return true


func _process(delta: float) -> void:
	var mimic: Device = _agent.current_mimic_device
	var safe: bool = (
		phase == Phase.ACTIVE
		and not _detected
		and not _developer.is_reaction_encounter_active()
		and not _sandbox.is_warning_active()
	)
	if mimic != null and (mimic.is_mimic_warning_active() or mimic.is_suspicion_warning_active()):
		safe = false
	var reserved: Rect2 = _device_caption.get_rect() if _device_caption.visible else Rect2()
	_thought.advance(delta, _developer, _camera.config.world_frame, reserved, safe)
	var emotions: DeveloperEmotions = _developer.get_node("Emotions") as DeveloperEmotions
	emotions.set_screen_frame(_camera.config.world_frame)
	emotions.set_thought_visible(_thought.visible)
	emotions.set_enabled(phase == Phase.ACTIVE or phase == Phase.FINAL_HUNT)


func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.FINISHED and not _result_screen.is_modal_open() and event.is_action_pressed(&"restart") and not event.is_echo():
		get_viewport().set_input_as_handled()
		restart_requested.emit()
		return
	if not _is_gameplay_active() or get_tree().paused or not event.is_action_pressed(&"pause"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return

	request_pause()
	get_viewport().set_input_as_handled()


func request_pause() -> bool:
	if not _is_gameplay_active() or get_tree().paused:
		return false
	_thought.dismiss()
	_pause_menu.show()
	get_tree().paused = true
	_owns_pause = true
	_pause_menu.grab_initial_focus()
	return true


func request_resume() -> bool:
	if not _is_gameplay_active() or not _owns_pause or not get_tree().paused:
		return false
	_pause_menu.hide()
	get_tree().paused = false
	_owns_pause = false
	_audio_settings_opened_from_hud = false
	return true


func _on_pause_menu_resume_requested() -> void:
	request_resume()


func advance_gameplay(delta: float) -> void:
	if get_tree().paused:
		return
	if phase == Phase.RESOLVING:
		_advance_result_presentation(delta)
		return
	if not _is_gameplay_active():
		return

	round_clock.advance(delta)
	var expired_deadline_outcome: RoundResult.Outcome = _get_expired_deadline_outcome()
	if expired_deadline_outcome != RoundResult.Outcome.NONE:
		_finish_round(expired_deadline_outcome)
		return

	_advance_secret_cue(delta)
	sabotage_cooldown_remaining = maxf(0.0, sabotage_cooldown_remaining - maxf(delta, 0.0))
	var sandbox_expired: bool = _sandbox.advance(delta)
	var mimic_expired: bool = false
	var berserk_active: bool = anger_meter.get_tier(_house.balance) == DifficultyProfile.Tier.BERSERK
	for device: Device in _house.get_devices():
		var device_expired: bool = device.advance_mimic(delta, berserk_active)
		if device == _agent.current_mimic_device:
			mimic_expired = device_expired
	var sandbox_transition_completed: bool = false
	if sandbox_expired:
		sandbox_transition_completed = _relocate_from_sandbox()
	var mimic_transition_completed: bool = mimic_expired and _force_mimic_exit()
	var transition_deadline_reached: bool = (
		(sandbox_expired and sandbox_transition_completed) or mimic_transition_completed
	)
	var interaction_intent: StringName = _agent.get_interaction_intent()
	if transition_deadline_reached:
		interaction_intent = &""
	var movement_vector: Vector2 = (
		_agent.get_movement_vector()
		if _agent.current_action == AIAgent.CurrentAction.NONE and not transition_deadline_reached
		else Vector2.ZERO
	)
	_agent.advance_movement(delta, movement_vector)
	if _developer.advance_step(delta, _agent):
		notify_agent_captured()
		return
	if transition_deadline_reached:
		_sync_hud()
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
	_present_developer_audio()
	_sync_hud()


func _present_developer_audio() -> void:
	var reaction: DeveloperEmotions.Reaction = _developer.get_emotion_reaction()
	var changed: bool = reaction != _last_audio_reaction
	_last_audio_reaction = reaction
	if phase != Phase.ACTIVE or _detected or _sandbox.is_warning_active():
		return
	# Shelter entry already preempts the voice; keep local warnings unobscured.
	if _agent.location_state != AIAgent.LocationState.FREE:
		return
	if not changed:
		return
	match reaction:
		DeveloperEmotions.Reaction.LOST_AI:
			audio_cue_requested.emit(AudioController.Cue.PUZZLED)
		DeveloperEmotions.Reaction.MALFUNCTION, DeveloperEmotions.Reaction.SABOTAGE, DeveloperEmotions.Reaction.TIER_UP:
			audio_cue_requested.emit(AudioController.Cue.GRUMBLE)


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
		if (
			target.target_id == SANDBOX_EXIT_TARGET_ID
			and not _agent.is_in_sandbox()
			and not _sandbox.can_enter(phase == Phase.FINAL_HUNT)
		):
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
	_finish_round(
		round_rules.resolve_outcome(
			anger_meter.value,
			true,
			false,
			anger_meter.secret_completed,
			round_clock.is_session_expired(),
			round_clock.is_final_hunt_expired()
		)
	)


func _begin_sabotage(device: Device) -> bool:
	var next_action: SabotageAction = device.get_next_sabotage()
	if next_action == null or next_action.duration <= 0.0:
		return false
	if next_action.kind == SabotageAction.Kind.ORDINARY and sabotage_cooldown_remaining > 0.0:
		if sabotage_cooldown_duration < 0.4:
			_hud.present_short_cooldown(sabotage_cooldown_remaining)
		return false
	if not _agent.begin_sabotage(device, next_action):
		return false
	audio_cue_requested.emit(AudioController.Cue.INTERACTION)
	return true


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
	var anger_before: int = anger_meter.value
	var started_final_hunt: bool = false
	if active_action.kind == SabotageAction.Kind.SECRET:
		anger_meter.add_secret_bonus(active_action.anger_gain)
		if active_device.target_id == &"router" and active_action.action_id == &"dial_up":
			_house.turn_off_lights()
			$Actors.modulate = House.BLACKOUT_TINT
		stop_secret_cue_requested.emit()
	else:
		sabotage_cooldown_duration = active_device.definition.sabotage_cooldown_seconds
		sabotage_cooldown_remaining = sabotage_cooldown_duration
		started_final_hunt = anger_meter.add_anger(active_action.anger_gain)
	_developer.set_difficulty_profile(_house.balance.get_difficulty_profile(anger_meter.value))
	_developer.report_noise(
		active_device.target_id, active_device.global_position, active_action.noise_level
	)
	if started_final_hunt and round_clock.start_final_hunt():
		phase = Phase.FINAL_HUNT
		for device: Device in _house.get_devices():
			device.secret_unlocked = true
		_advance_secret_cue(0.0)
		_apply_berserk_to_active_mimic()
		final_hunt_started.emit(round_clock.final_hunt_seconds_remaining)
		audio_cue_requested.emit(AudioController.Cue.BERSERK)
	anger_changed.emit(anger_meter.value, anger_meter.get_tier(_house.balance))
	_hud.present_sabotage(active_action.effect_id, anger_meter.value - anger_before)
	sabotage_completed.emit(active_device.target_id, active_action.action_id)
	audio_cue_requested.emit(AudioController.Cue.SABOTAGE)


func _is_sabotage_available() -> bool:
	if not is_instance_valid(_agent.current_sabotage_device):
		return false
	if get_nearest_target(InteractionTarget.INTERACT_ACTION) != _agent.current_sabotage_device:
		return false
	return _agent.current_sabotage_device.get_next_sabotage() == _agent.current_sabotage


func _cancel_sabotage() -> void:
	_agent.cancel_current_action()


func _clear_sabotage_cooldown() -> void:
	sabotage_cooldown_remaining = 0.0
	sabotage_cooldown_duration = 0.0


func _is_target_cooling_down(target: InteractionTarget) -> bool:
	if sabotage_cooldown_remaining <= 0.0 or not target is Device:
		return false
	var action: SabotageAction = (target as Device).get_next_sabotage()
	return action != null and action.kind == SabotageAction.Kind.ORDINARY


func _enter_sandbox() -> bool:
	var expired_deadline_outcome: RoundResult.Outcome = _get_expired_deadline_outcome()
	if expired_deadline_outcome != RoundResult.Outcome.NONE:
		_finish_round(expired_deadline_outcome)
		return false
	if not _sandbox.can_enter(phase == Phase.FINAL_HUNT):
		return false
	var entry_position: Vector2 = _house.get_sandbox_entry_point().global_position
	if not _agent.enter_sandbox(_house.get_sandbox_bounds(), entry_position):
		return false
	var outcome: RoundResult.Outcome = round_rules.resolve_outcome(
		anger_meter.value,
		false,
		true,
		anger_meter.secret_completed,
		round_clock.is_session_expired(),
		round_clock.is_final_hunt_expired(),
		_get_completed_sabotage_count()
	)
	if outcome == RoundResult.Outcome.NONE:
		_sandbox.begin_visit()
		_used_sandbox_shelter = true
		audio_cue_requested.emit(AudioController.Cue.INTERACTION)
		_developer.handle_known_sandbox_entry()
		agent_location_changed.emit(_agent.location_state, &"")
	else:
		_finish_round(outcome, true)
	return true


func _leave_sandbox() -> bool:
	if not _agent.is_in_sandbox():
		return false

	for exit_position: Vector2 in [
		_house.get_sandbox_exit_point().global_position,
		_house.get_sandbox_fallback_exit_point().global_position
	]:
		if _release_agent_from_sandbox(exit_position):
			return true
	return false


func _is_safe_sandbox_spawn(world_position: Vector2) -> bool:
	if not _agent.can_occupy_position(world_position):
		return false
	if world_position.distance_to(_developer.global_position) <= _developer.difficulty_profile.capture_distance:
		return false
	# Spawn clearance is separate from movement collision and perception rules.
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _agent.get_body_collision_shape().shape
	query.transform = Transform2D(0.0, world_position)
	query.collision_mask = _developer.collision_layer
	return _agent.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _release_agent_from_sandbox(exit_position: Vector2) -> bool:
	if not _is_safe_sandbox_spawn(exit_position) or not _agent.release_from_sandbox(exit_position):
		return false
	_sandbox.end_visit()
	agent_location_changed.emit(_agent.location_state, &"")
	audio_cue_requested.emit(AudioController.Cue.INTERACTION)
	return true


func _relocate_from_sandbox() -> bool:
	if not _agent.is_in_sandbox() or not _sandbox.is_visit_active():
		return false
	var target_device: Device = _house.find_relocation_target(
		_house.get_sandbox_entry_point().global_position,
		_developer.get_currently_inspected_device_id(),
		_agent
	)
	if target_device != null and _agent.relocate_from_sandbox_to_mimic(target_device):
		_sandbox.end_visit()
		agent_location_changed.emit(_agent.location_state, target_device.target_id)
		audio_cue_requested.emit(AudioController.Cue.MIMIC_ENTER)
		return true

	var exit_positions: Array[Vector2] = [
		_house.get_sandbox_exit_point().global_position,
		_house.get_sandbox_fallback_exit_point().global_position,
		_house.get_emergency_exit_point().global_position
	]
	for exit_position: Vector2 in exit_positions:
		if _release_agent_from_sandbox(exit_position):
			return true
	return false


func _enter_mimic(device: Device) -> bool:
	if not device.is_action_available(InteractionTarget.MIMIC_ACTION):
		return false
	var witnessed: bool = _developer.can_witness_entry(_agent)
	if not _agent.enter_mimic(device):
		return false
	_used_mimic = true

	if witnessed:
		_developer.handle_known_mimic_entry(device)
	agent_location_changed.emit(_agent.location_state, device.target_id)
	audio_cue_requested.emit(AudioController.Cue.MIMIC_ENTER)
	return true


func _leave_mimic() -> bool:
	return _exit_mimic_to_safe_position(true, true)


func _force_mimic_exit() -> bool:
	_cancel_sabotage()
	return _exit_mimic_to_safe_position(true)


func _exit_mimic_to_safe_position(
	include_local_fallback: bool = false, validate_path: bool = false
) -> bool:
	var device: Device = _agent.current_mimic_device
	if device == null:
		return false
	for exit_position: Vector2 in device.get_mimic_exit_positions(include_local_fallback):
		if validate_path and not _agent.can_reach_position(device.global_position, exit_position, true):
			continue
		if not _is_clear_of_developer(exit_position):
			continue
		if not _agent.exit_mimic(exit_position):
			continue
		agent_location_changed.emit(_agent.location_state, device.target_id)
		audio_cue_requested.emit(AudioController.Cue.MIMIC_EXIT)
		return true
	if validate_path:
		_hud.present_mimic_exit_blocked()
	return false


func _is_clear_of_developer(world_position: Vector2) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _agent.get_body_collision_shape().shape
	query.transform = Transform2D(0.0, world_position)
	query.collision_mask = _developer.collision_layer
	return _agent.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _finish_round(outcome: RoundResult.Outcome, notify_sandbox_entry: bool = false) -> void:
	if round_result != null or outcome == RoundResult.Outcome.NONE:
		return

	phase = Phase.RESOLVING
	_clear_sabotage_cooldown()
	_thought.dismiss()
	_developer.brain.cancel_ambient()
	_device_caption.present(null, "", "")
	_cancel_sabotage()
	round_clock.stop()
	stop_secret_cue_requested.emit()
	for device: Device in _house.get_devices():
		device.secret_unlocked = false
	_agent.velocity = Vector2.ZERO
	round_result = RoundResult.new(
		outcome,
		anger_meter.value,
		_get_completed_sabotage_count(),
		round_clock.elapsed_seconds,
		anger_meter.secret_completed
	)
	round_result.used_mimic = _used_mimic
	round_result.used_sandbox_shelter = _used_sandbox_shelter
	round_result.captured_in_mimic = (
		outcome == RoundResult.Outcome.AGENT_CAPTURED
		and _agent.current_mimic_device != null
	)
	for device: Device in _house.get_devices():
		if device.definition == null:
			continue
		for action: SabotageAction in device.definition.sabotages:
			if action.kind == SabotageAction.Kind.ORDINARY and not device.has_completed_sabotage(action.action_id):
				round_result.unfinished_sabotages.append({
					"device": device.definition.display_name,
					"action": action.display_name,
				})
	outcome_recorded.emit(round_result)
	_hud.hide()
	_tutorial.hide_hint()
	if outcome == RoundResult.Outcome.AGENT_CAPTURED:
		var device_id: StringName = (
			_agent.current_mimic_device.target_id if _agent.current_mimic_device != null else &""
		)
		_agent.mark_captured()
		_capture_return_elapsed_seconds = 0.0
		_developer.confirm_capture(_house.get_sandbox_exit_point().global_position, _agent)
		agent_location_changed.emit(_agent.location_state, device_id)
		return
	if outcome == RoundResult.Outcome.EMERGENCY_CONTAINMENT or outcome == RoundResult.Outcome.SESSION_EXPIRED:
		_agent.contain_in_sandbox(_house.get_sandbox_bounds(), _house.get_sandbox_entry_point().global_position)
		_sandbox.end_visit()
		agent_location_changed.emit(_agent.location_state, &"")
	elif notify_sandbox_entry:
		_developer.handle_known_sandbox_entry()
		agent_location_changed.emit(_agent.location_state, &"")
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
	if phase != Phase.RESOLVING:
		return
	phase = Phase.FINISHED
	round_finished.emit(round_result)
	var won: bool = round_result.outcome in [RoundResult.Outcome.AI_WINS, RoundResult.Outcome.PERFECT_WIN, RoundResult.Outcome.SECRET_WIN]
	audio_cue_requested.emit(AudioController.Cue.WIN if won else AudioController.Cue.LOSS)


func _on_developer_detection_changed(detected: bool) -> void:
	if detected and not _detected:
		audio_cue_requested.emit(AudioController.Cue.DETECTION)
	_detected = detected
	detection_changed.emit(detected)


func _on_device_inspection_requested(device_id: StringName, device: Device) -> void:
	if not _is_gameplay_active() or get_tree().paused or device_id != device.target_id:
		return
	_developer.handle_anomaly(device)


func _on_result_restart_requested() -> void:
	restart_requested.emit()


func _on_result_main_menu_requested() -> void:
	main_menu_requested.emit()


func _get_completed_sabotage_count() -> int:
	var completed_count: int = 0
	for target: InteractionTarget in _house.get_interaction_targets():
		if target is Device:
			completed_count += (target as Device).get_ordinary_sabotage_count(true)
	return completed_count


func _get_expired_deadline_outcome() -> RoundResult.Outcome:
	var session_expired: bool = round_clock.is_session_expired()
	var final_hunt_expired: bool = round_clock.is_final_hunt_expired()
	if not session_expired and not final_hunt_expired:
		return RoundResult.Outcome.NONE
	return round_rules.resolve_outcome(
		anger_meter.value, false, false, anger_meter.secret_completed, session_expired, final_hunt_expired
	)


func _apply_berserk_to_active_mimic() -> void:
	var active_mimic: Device = _agent.current_mimic_device
	if active_mimic == null:
		return
	if active_mimic.apply_mimic_stay_limit(true):
		_force_mimic_exit()


func _is_gameplay_active() -> bool:
	return phase == Phase.ACTIVE or phase == Phase.FINAL_HUNT


func _sync_hud() -> void:
	if round_result != null:
		return
	var anger_tier: DifficultyProfile.Tier = anger_meter.get_tier(_house.balance)
	var state: RoundHUDState = RoundHUDState.new()
	state.secret_completed = anger_meter.secret_completed
	state.completed_sabotages = _get_completed_sabotage_count()
	for device: Device in _house.get_devices():
		if device.definition != null:
			state.total_sabotages += device.get_ordinary_sabotage_count()
	state.developer_reaction = _developer.get_reaction_caption()
	state.emotion_reaction = _developer.get_emotion_reaction()
	for profile: DifficultyProfile in _house.balance.difficulty_profiles:
		if profile.anger_min > 0.0 and not profile.is_berserk():
			state.anger_thresholds.append(profile.anger_min)
	state.win_threshold = _house.balance.win_threshold
	state.max_anger = _house.balance.max_anger
	var interaction_target: InteractionTarget = get_nearest_target(InteractionTarget.INTERACT_ACTION)
	var mimic_target: InteractionTarget = get_nearest_target(InteractionTarget.MIMIC_ACTION)
	var mimic_device: Device = _agent.current_mimic_device
	if mimic_device == null and mimic_target is Device:
		mimic_device = mimic_target as Device
	state.is_in_sandbox = _agent.is_in_sandbox()
	state.interaction_prompt = _get_hud_prompt(
		interaction_target, InteractionTarget.INTERACT_ACTION
	)
	state.mimic_prompt = _get_hud_prompt(mimic_target, InteractionTarget.MIMIC_ACTION)
	if _is_target_cooling_down(interaction_target) and sabotage_cooldown_duration >= 0.4:
		state.sabotage_cooldown_remaining = sabotage_cooldown_remaining
		state.sabotage_cooldown_progress = sabotage_cooldown_remaining / sabotage_cooldown_duration
	state.anger = anger_meter.value
	state.anger_tier = anger_tier
	state.action_name = (
		""
		if _agent.current_sabotage == null
		else _agent.current_sabotage.display_name
	)
	state.action_progress = get_sabotage_progress()
	state.sandbox_seconds_remaining = _sandbox.get_remaining_seconds()
	state.sandbox_cooldown_seconds_remaining = _sandbox.get_cooldown_remaining_seconds()
	state.mimic_seconds_remaining = (
		mimic_device.get_mimic_remaining_seconds(anger_tier == DifficultyProfile.Tier.BERSERK)
		if mimic_device != null
		else -1.0
	)
	state.sandbox_warning_active = _sandbox.is_warning_active()
	state.mimic_warning_active = (
		mimic_device.is_mimic_warning_active() if mimic_device != null else false
	)
	state.final_hunt_seconds_remaining = (
		round_clock.final_hunt_seconds_remaining if phase == Phase.FINAL_HUNT else -1.0
	)
	state.detected = _detected
	if mimic_device != null:
		state.mimic_suspicion = mimic_device.get_mimic_suspicion()
		state.suspicion_warning_active = mimic_device.is_suspicion_warning_active()
		if _agent.current_mimic_device == mimic_device and mimic_device.definition != null:
			state.mimic_device_name = mimic_device.definition.display_name
			if _developer.get_currently_inspected_device_id() == mimic_device.target_id:
				state.inspected_device_name = state.mimic_device_name
	_update_interaction_highlights(interaction_target, mimic_target)
	_update_device_caption(interaction_target, mimic_target)
	_hud.present_state(state)
	_update_tutorial(state, interaction_target, mimic_target)


func _update_tutorial(
	state: RoundHUDState,
	interaction_target: InteractionTarget,
	mimic_target: InteractionTarget
) -> void:
	if not tutorial_enabled or state.final_hunt_seconds_remaining >= 0.0:
		_tutorial.hide_hint()
		return
	if state.is_in_sandbox:
		if state.sandbox_seconds_remaining >= 0.0:
			var visit_duration_seconds: int = roundi(_house.balance.sandbox_duration_seconds)
			_tutorial.present_hint(
				&"temporary_sandbox",
				"A temporary Sandbox visit lasts %d seconds. Watch the timer before you are moved."
				% visit_duration_seconds
			)
		else:
			_tutorial.present_hint(
				&"sandbox_controls",
				"WASD / ARROWS — MOVE\nE — LEAVE THE SANDBOX\nThe Sandbox is the only guaranteed safe place."
			)
		return
	if _agent.location_state == AIAgent.LocationState.POSSESSED:
		_tutorial.present_hint(
			&"mimic_exit_controls",
			"Press Space to leave the device before the Developer checks it."
		)
		return
	if interaction_target is Device:
		if state.sabotage_cooldown_remaining > 0.0:
			_tutorial.hide_hint()
			return
		var device_hint_id: StringName = &"device_actions"
		var device_hint: String = "Hold E to complete the highlighted sabotage."
		if mimic_target == interaction_target:
			device_hint += "\nPress Space to hide inside; suspicion rises while hidden."
			device_hint_id = &"device_mimic_actions"
		elif not state.mimic_prompt.is_empty():
			device_hint += "\nPress Space to enter the highlighted Mimic."
			device_hint_id = &"device_mimic_actions"
		_tutorial.present_hint(device_hint_id, device_hint)
	elif mimic_target != null:
		_tutorial.present_hint(
			&"mimic_entry_controls",
			"Press Space to hide in a highlighted device. Suspicion rises while hidden."
		)
	else:
		_tutorial.hide_hint()


func _update_device_caption(interaction_target: InteractionTarget, mimic_target: InteractionTarget) -> void:
	var selected: InteractionTarget = interaction_target
	if selected == null or _agent.current_mimic_device != null:
		selected = mimic_target
	elif mimic_target != null and mimic_target != selected:
		var interaction_distance: float = _agent.global_position.distance_squared_to(selected.global_position)
		var mimic_distance: float = _agent.global_position.distance_squared_to(mimic_target.global_position)
		if mimic_distance < interaction_distance:
			selected = mimic_target
	_device_caption.present(
		selected,
		_get_hud_prompt(selected, InteractionTarget.INTERACT_ACTION) if selected != null and selected == interaction_target and (sabotage_cooldown_duration < 0.4 or not _is_target_cooling_down(selected)) else "",
		_get_hud_prompt(selected, InteractionTarget.MIMIC_ACTION) if selected != null and selected == mimic_target else ""
	)


func _get_hud_prompt(target: InteractionTarget, action: StringName) -> String:
	if target == null:
		return ""
	if action == InteractionTarget.INTERACT_ACTION and _is_target_cooling_down(target) and sabotage_cooldown_duration >= 0.4:
		return RoundHUD.cooldown_text(sabotage_cooldown_remaining)
	if (
		action == InteractionTarget.INTERACT_ACTION
		and target.target_id == SANDBOX_EXIT_TARGET_ID
		and not _agent.is_in_sandbox()
	):
		return "[E]" if phase == Phase.FINAL_HUNT else "[E] Enter Sandbox"
	return target.get_action_prompt(action)


func _update_interaction_highlights(
	interaction_target: InteractionTarget, mimic_target: InteractionTarget
) -> void:
	for target: InteractionTarget in _highlighted_targets:
		if is_instance_valid(target):
			target.set_highlighted(false)
	_highlighted_targets.clear()
	if interaction_target != null:
		_highlighted_targets.append(interaction_target)
	if mimic_target != null and not _highlighted_targets.has(mimic_target):
		_highlighted_targets.append(mimic_target)
	for target: InteractionTarget in _highlighted_targets:
		target.set_highlighted(true)

func set_audio_settings(music_enabled: bool, effects_enabled: bool) -> void:
	_pause_menu.set_audio_settings(music_enabled, effects_enabled)


func _on_audio_settings_changed(music_enabled: bool, effects_enabled: bool) -> void:
	audio_settings_changed.emit(music_enabled, effects_enabled)


func _on_hud_audio_requested() -> void:
	if request_pause():
		_audio_settings_opened_from_hud = true
		_pause_menu.open_audio_settings()


func _on_pause_audio_settings_closed() -> void:
	if _audio_settings_opened_from_hud:
		request_resume()


func _on_hud_fullscreen_requested() -> void:
	var fullscreen: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func _advance_secret_cue(delta: float) -> void:
	if phase != Phase.FINAL_HUNT or anger_meter.secret_completed:
		return
	_secret_cue_remaining -= delta
	if _secret_cue_remaining > 0.0:
		return
	for device: Device in _house.get_devices():
		if device.is_secret_available():
			audio_cue_requested.emit(AudioController.Cue.SECRET)
			_secret_cue_remaining = device.definition.secret_cue_interval
			return
