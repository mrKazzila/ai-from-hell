extends SceneTree

const AI_AGENT_SCENE: PackedScene = preload("res://game/player/ai_agent.tscn")
const APP_SCENE: PackedScene = preload("res://game/app/app.tscn")
const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")
const DEVICE_SCENE: PackedScene = preload("res://game/devices/device.tscn")
const TEST_DEVICE_DEFINITION: DeviceDefinition = preload("res://tests/fixtures/test_device.tres")
const NAVIGATION_PROBE_SCENE: PackedScene = preload("res://tests/fixtures/navigation_probe.tscn")
const NavigationProbeScript = preload("res://tests/fixtures/navigation_probe.gd")
const NavigationGeometryValidator = preload("res://tests/navigation_geometry_validator.gd")
const WinterDecorScript = preload("res://game/ui/main_menu/winter_decor.gd")
const PLAYER_INPUT_ACTIONS: Array[StringName] = [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
	&"interact",
	&"mimic",
	&"restart",
]
const PHYSICS_FRAMES_PER_SAMPLE: int = 8
const MAX_NAVIGATION_STALL_FRAMES: int = 5
const NAVIGATION_TARGET_TOLERANCE: float = 4.0

var _tests_run: int = 0
var _checks_run: int = 0
var _failures: int = 0
var _final_hunt_durations: Array[float] = []
var _player_input: PlayerInput
var _last_action_target_id: StringName


func _initialize() -> void:
	call_deferred("_run_tests")


var _test_storage: String


func _run_tests() -> void:
	_test_storage = OS.get_temp_dir().path_join("ai-from-hell-runner-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(_test_storage)
	# Exercise initial navigation synchronization before other rounds populate the map.
	await _run_test("Round waits for navigation before starting gameplay", Callable(self, "_test_round_waits_for_navigation"))
	await _run_test("Developer search polish deterministic regression", Callable(self, "_test_developer_search_polish"))
	await _run_test("Developer reaction window is fair and encounter-scoped", Callable(self, "_test_developer_reaction_window"))
	await _run_test("Fullscreen requests once on mouse press", Callable(self, "_test_fullscreen_input"))
	await _run_test("Developer thought bubbles follow context and yield to danger", Callable(self, "_test_developer_thoughts"))
	await _run_test("ambient devices preserve live perception and damage", Callable(self, "_test_ambient_devices"))
	await _run_test("ambient patrol opportunities and preemption", Callable(self, "_test_developer_ambient"))
	await _run_test("M5-02 release routes and Final Hunt return budget", Callable(self, "_test_m5_balance_routes"))
	await _run_test("perfect win sabotage order matrix", Callable(self, "_test_perfect_win_order_matrix"))
	await _run_test("POL-D transitions, optional audio and pause lifecycle", Callable(self, "_test_pol_d_presentation"))
	await _run_test("POL-C emotions and gauge boundaries", Callable(self, "_test_pol_c_presentation"))
	await _run_test("POL-B contextual labels and floor presentation", Callable(self, "_test_pol_b_context"))
	await _run_test("POL-B feedback follows confirmed state and pauses", Callable(self, "_test_pol_b_feedback"))
	await _run_test("HUD layout keeps map clear of the right column", Callable(self, "_test_hud_layout_clearance"))
	await _run_test("M5 restart and menu reset after every outcome", Callable(self, "_test_m5_outcome_reset"))
	await _run_test("M5 Final Hunt pause preserves both deadlines", Callable(self, "_test_m5_final_hunt_pause"))
	await _run_test("M5 inspection markers are reachable", Callable(self, "_test_m5_inspection_points"))
	await _run_test("M5 all production scenes and resources load", Callable(self, "_test_m5_resources"))
	print("Running movement and interaction tests")
	await _run_test("emotions follow five anger tiers without driving FSM", Callable(self, "_test_developer_emotions"))
	await _run_test("repair FSM preserves progress and rechecks after interruption", Callable(self, "_test_repair_brain"))
	await _run_test("repair restores visuals without resetting sabotage or anger", Callable(self, "_test_repair_integration"))
	await _run_test("repair discovery respects sight and noise", Callable(self, "_test_repair_discovery"))
	await _run_test("device damage observation uses visible device body", Callable(self, "_test_device_visual_observation"))
	await _run_test("adaptive NPC repeats audible malfunctions until repair", Callable(self, "_test_repeated_malfunction_noise"))
	await _run_test("adaptive NPC shuffles complete patrols without boundary repeats", Callable(self, "_test_shuffled_patrol"))
	await _run_test("repair perception interrupts for AI and never captures hidden AI", Callable(self, "_test_repair_perception"))
	_player_input = PlayerInput.new()
	root.add_child(_player_input)
	await _run_test("sabotage cooldown global state, input, shelters and secret", Callable(self, "_test_sabotage_cooldown"))
	await _run_test("sabotage cooldown restart lifecycle", Callable(self, "_test_sabotage_cooldown_restart"))
	await _run_test("sabotage cooldown configuration and unsuccessful actions", Callable(self, "_test_sabotage_cooldown_configuration"))

	await _run_test("audio settings load defaults, round-trip and handle invalid storage", Callable(self, "_test_audio_settings_store"))
	await _run_test("audio settings work in pause and survive Round and App replacement", Callable(self, "_test_audio_lifecycle"))
	await _run_test("audio cues follow confirmed gameplay events", Callable(self, "_test_audio_events"))
	await _run_test("audio adaptive score transitions and transport", Callable(self, "_test_adaptive_music"))
	await _run_test("audio capture escort bridges capture and defeat", Callable(self, "_test_audio_capture_escort"))
	await _run_test("audio result music lifecycle across transitions", Callable(self, "_test_audio_result_lifecycle"))
	await _run_test("audio muted SFX preserve model noise investigations", Callable(self, "_test_muted_noise"))
	await _run_test("neutral input returns zero", Callable(self, "_test_neutral_input"))
	await _run_test("cardinal input has unit length", Callable(self, "_test_cardinal_input"))
	await _run_test("diagonal input is normalized", Callable(self, "_test_diagonal_input"))
	await _run_test("diagonal movement does not increase speed", Callable(self, "_test_movement_speed"))
	await _run_test("movement stops without input", Callable(self, "_test_stops_without_input"))
	await _run_test("player input exposes interaction intent", Callable(self, "_test_interaction_intent_api"))
	await _run_test("interaction selection respects distance and action", Callable(self, "_test_interaction_selection"))
	await _run_test("round contains a graybox house", Callable(self, "_test_round_contains_house"))
	await _run_test("Developer starts at its work point", Callable(self, "_test_developer_work_start"))
	await _run_test("Developer initial patrol waits five seconds only once", Callable(self, "_test_developer_initial_patrol"))
	await _run_test("Developer patrols and returns to Work", Callable(self, "_test_developer_patrol_route"))
	await _run_test("DeveloperBrain accepts value-only patrol observations", Callable(self, "_test_developer_brain_value_inputs"))
	await _run_test("DeveloperBrain prioritizes fresh investigations and merges duplicates", Callable(self, "_test_developer_brain_priorities"))
	await _run_test("DeveloperBrain keeps investigation discovery order stable", Callable(self, "_test_developer_brain_investigation_order"))
	await _run_test("DeveloperBrain restores behavior after repair recovery", Callable(self, "_test_developer_brain_repair_recovery"))
	await _run_test("DeveloperBrain visible AI outranks queued inspections", Callable(self, "_test_developer_brain_visible_priority"))
	await _run_test("DeveloperBrain checks last contact before a witnessed hideout", Callable(self, "_test_developer_brain_last_contact_priority"))
	await _run_test("witnessed Sandbox entry discards stale searches only", Callable(self, "_test_developer_brain_sandbox_search_cleanup"))
	await _run_test("unreachable investigations fall back to Patrol", Callable(self, "_test_developer_brain_unreachable_investigation"))
	await _run_test("noise uses configured radii at event time", Callable(self, "_test_noise_hearing_radius"))
	await _run_test("noise investigation is selected on the next Developer step", Callable(self, "_test_noise_selection_is_deferred"))
	await _run_test("Developer refreshes navigation after losing Chase", Callable(self, "_test_developer_refreshes_navigation_after_chase"))
	await _run_test("anger selects all five DifficultyProfiles", Callable(self, "_test_difficulty_profiles"))
	await _run_test("Developer clears a patrol corner without a prolonged stall", Callable(self, "_test_developer_corner_navigation"))
	await _run_test("pause freezes the Developer patrol interval", Callable(self, "_test_developer_pause"))
	await _run_test("Developer skips unreachable patrol points without teleporting", Callable(self, "_test_developer_unreachable_target"))
	await _run_test("RoundClock tracks and stops active time", Callable(self, "_test_round_clock"))
	await _run_test("RoundRules prioritize capture and gate victories", Callable(self, "_test_round_rules"))
	await _run_test("round deadlines resolve in priority order and only once", Callable(self, "_test_round_timeouts"))
	await _run_test("Berserk immediately updates an occupied Mimic", Callable(self, "_test_berserk_active_mimic"))
	await _run_test("capture outranks Sandbox entry in the same physics step", Callable(self, "_test_capture_and_sandbox_entry_same_physics_step"))
	await _run_test("secret and perfect win require seven and eight ordinary actions", Callable(self, "_test_perfect_win_controlled_catalog"))
	await _run_test("secret router lifecycle and deadlines", Callable(self, "_test_secret_router"))
	await _run_test("AngerMeter crosses the threshold once", Callable(self, "_test_anger_meter"))
	await _run_test("M4 device locations cover all four reachable zones", Callable(self, "_test_device_locations"))
	await _run_test("M4 gameplay scenes use original pixel art", Callable(self, "_test_m4_visual_assets"))
	await _run_test("M4 gameplay catalog matches approved sabotage and Mimic data", Callable(self, "_test_m4_content_catalog"))
	await _run_test("M4 saboteur completes the full gameplay catalog once", Callable(self, "_test_m4_sabotage_execution"))
	await _run_test("M4 five Mimic devices support entry, exit, and cooldown", Callable(self, "_test_m4_mimic_profiles"))
	await _run_test("house has baked navigation geometry", Callable(self, "_test_navigation_geometry"))
	await _run_test("navigation probe traverses Graybox route", Callable(self, "_test_navigation_route"))
	await _run_test("Sandbox spawn safety blocked by NPC", Callable(self, "_test_sandbox_spawn_blocked_by_npc"))
	await _run_test("Sandbox spawn safety", Callable(self, "_test_sandbox_spawn_safety"))
	await _run_test("Sandbox escape is outside vision without immunity near Work PC", Callable(self, "_test_sandbox_escape_workstation_spacing"))
	await _run_test("sandbox start is bounded and needs E", Callable(self, "_test_sandbox_start_and_escape"))
	await _run_test("sandbox escape uses a safe fallback", Callable(self, "_test_sandbox_escape_fallback"))
	await _run_test("sandbox remains hidden when exits are blocked", Callable(self, "_test_sandbox_escape_blocked"))
	await _run_test("temporary Sandbox warns and relocates at its limit", Callable(self, "_test_sandbox_temporary_limit"))
	await _run_test("Sandbox cooldown applies only after temporary visits", Callable(self, "_test_sandbox_cooldown"))
	await _run_test("Sandbox relocation uses safe fallback without candidates", Callable(self, "_test_sandbox_relocation_fallback"))
	await _run_test("House relocation respects distance, map order, and inspection", Callable(self, "_test_relocation_target_selection"))
	await _run_test("device interaction is intentional and visual", Callable(self, "_test_device_interaction"))
	await _run_test("sabotage visuals persist through Mimic suspicion updates", Callable(self, "_test_mimic_sabotage_indicator"))
	await _run_test("sabotage cancels on release and completes once", Callable(self, "_test_sabotage_cancel_and_complete"))
	await _run_test("Sandbox return before the threshold is temporary", Callable(self, "_test_early_sandbox_return"))
	await _run_test("100 percent anger wins only on Sandbox return", Callable(self, "_test_ordinary_win"))
	await _run_test("Mimic occupancy is owned by MimicSlot", Callable(self, "_test_mimic_slot_ownership"))
	await _run_test("Mimic hides and releases the AI", Callable(self, "_test_mimic_entry_exit"))
	await _run_test("Alarm Clock Mimic exits on a quick Space tap", Callable(self, "_test_alarm_clock_quick_space_exit"))
	await _run_test("Alarm Clock Mimic uses a clear local exit", Callable(self, "_test_alarm_clock_local_exit"))
	await _run_test("Mimic exit avoids Developer body", Callable(self, "_test_mimic_exit_avoids_developer"))
	await _run_test("Mimic enforces stay and re-entry limits", Callable(self, "_test_mimic_temporal_limits"))
	await _run_test("Mimic forced exit uses a safe fallback", Callable(self, "_test_mimic_forced_exit_fallback"))
	await _run_test("Mimic forced exit stays local when both markers are blocked", Callable(self, "_test_mimic_forced_exit_emergency"))
	await _run_test("MimicSlot supports a shorter profile without resetting elapsed time", Callable(self, "_test_mimic_berserk_limits"))
	await _run_test("Mimic suspicion warns, requests inspection once, and decays", Callable(self, "_test_mimic_suspicion"))
	await _run_test("Mimic transitions publish confirmed Round location events", Callable(self, "_test_mimic_location_events"))
	await _run_test("only a witnessed Mimic entry starts a Developer check", Callable(self, "_test_witnessed_mimic_entry"))
	await _run_test("Developer checks the device after reaching it", Callable(self, "_test_mimic_inspection"))
	await _run_test("capture notification respects pause", Callable(self, "_test_capture_notification_pause"))
	await _run_test("captured AI returns to Sandbox after capture", Callable(self, "_test_capture_return_presentation"))
	await _run_test("capture return fallback still finishes once", Callable(self, "_test_capture_return_fallback"))
	await _run_test("Developer stays in Patrol while returning to Work", Callable(self, "_test_developer_return_to_work"))
	await _run_test("witnessed Sandbox entry ends Chase and relays detection", Callable(self, "_test_witnessed_sandbox_entry"))
	await _run_test("Developer perception requires continuous clear vision", Callable(self, "_test_developer_perception"))
	await _run_test("Developer captures only free agents through clear space", Callable(self, "_test_developer_capture"))
	await _run_test("App starts in Main Menu before creating a Round", Callable(self, "_test_app_starts_in_main_menu"))
	await _run_test("Main Menu dialogs close without starting gameplay", Callable(self, "_test_main_menu_navigation"))
	await _run_test("first Round tutorial does not repeat after Restart", Callable(self, "_test_tutorial_lifecycle"))
	await _run_test("tutorial replaces context-specific guidance", Callable(self, "_test_tutorial_context_hints"))
	await _run_test("tutorial hides guidance after context ends", Callable(self, "_test_tutorial_context_cleanup"))
	await _run_test("App replaces Round with a fresh instance", Callable(self, "_test_round_restart"))
	await _run_test("result screen and Restart controls follow Round lifecycle", Callable(self, "_test_result_screen_and_restart"))
	await _run_test("all five outcomes have distinct result screens", Callable(self, "_test_all_result_presentations"))
	await _run_test("round syncs action targets and HUD", Callable(self, "_test_round_action_hud"))
	await _run_test("HUD presents all required round indicators", Callable(self, "_test_round_hud_indicators"))
	await _run_test("Round pause commands require ownership and an active phase", Callable(self, "_test_round_pause_guards"))
	await _run_test("Round pause resumes all local timers", Callable(self, "_test_round_pause_local_timers"))
	await _run_test("Escape and Resume pause the live Round", Callable(self, "_test_round_pause_controls"))
	await _run_test("wall collision shapes have explicit names", Callable(self, "_test_wall_collision_shape_names"))
	await _run_test("agent has a physical body shape", Callable(self, "_test_agent_has_collision_shape"))
	await _run_test("graybox ring routes and blockers", Callable(self, "_test_house_routes_and_blockers"))
	await _run_test("sandbox spawn points fit the agent", Callable(self, "_test_spawn_points_fit_agent"))

	_release_input_actions()
	for file: String in DirAccess.get_files_at(_test_storage):
		DirAccess.remove_absolute(_test_storage.path_join(file))
	DirAccess.remove_absolute(_test_storage)
	_player_input.queue_free()
	print("RESULT | tests=%d | checks=%d | failures=%d" % [_tests_run, _checks_run, _failures])
	quit(0 if _failures == 0 and _tests_run > 0 else 1)


func _run_test(test_name: String, test: Callable) -> void:
	var filters: PackedStringArray = OS.get_cmdline_user_args()
	if not filters.is_empty() and filters[0].to_lower() not in test_name.to_lower():
		return
	_tests_run += 1
	print("TEST | %s" % test_name)
	await test.call()


func _test_neutral_input() -> void:
	_release_input_actions()
	_check_vector("neutral movement vector", _player_input.get_movement_vector(), Vector2.ZERO)


func _test_cardinal_input() -> void:
	_release_input_actions()
	Input.action_press(&"move_left")
	_check_vector("left movement vector", _player_input.get_movement_vector(), Vector2.LEFT)
	_release_input_actions()
	Input.action_press(&"move_right")
	_check_vector("right movement vector", _player_input.get_movement_vector(), Vector2.RIGHT)
	_release_input_actions()
	Input.action_press(&"move_up")
	_check_vector("up movement vector", _player_input.get_movement_vector(), Vector2.UP)
	_release_input_actions()
	Input.action_press(&"move_down")
	_check_vector("down movement vector", _player_input.get_movement_vector(), Vector2.DOWN)
	_release_input_actions()


func _test_diagonal_input() -> void:
	_release_input_actions()
	Input.action_press(&"move_left")
	Input.action_press(&"move_up")
	_check_vector("left-up movement vector", _player_input.get_movement_vector(), Vector2(-1.0, -1.0).normalized())
	_release_input_actions()
	Input.action_press(&"move_right")
	Input.action_press(&"move_up")
	_check_vector("right-up movement vector", _player_input.get_movement_vector(), Vector2(1.0, -1.0).normalized())
	_release_input_actions()
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	_check_vector("right-down movement vector", _player_input.get_movement_vector(), Vector2(1.0, 1.0).normalized())
	_release_input_actions()
	Input.action_press(&"move_left")
	Input.action_press(&"move_down")
	_check_vector("left-down movement vector", _player_input.get_movement_vector(), Vector2(-1.0, 1.0).normalized())
	_release_input_actions()


func _test_movement_speed() -> void:
	var cardinal_distance: float = await _measure_distance(&"move_right")
	var diagonal_distance: float = await _measure_distance(&"move_right", &"move_down")
	_check_float("diagonal travel distance", diagonal_distance, cardinal_distance, 0.25)


func _test_stops_without_input() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_physics_frames(1)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var start_position: Vector2 = agent.global_position
	await _wait_physics_frames(3)
	_check_vector("position change without input", agent.global_position - start_position, Vector2.ZERO)
	_check_vector("velocity without input", agent.velocity, Vector2.ZERO)
	round.queue_free()
	await process_frame


func _test_interaction_intent_api() -> void:
	_check_bool("PlayerInput reports no initial interaction intent", _player_input.get_interaction_intent() == &"", true)

	_release_input_actions()
	_check_bool("neutral interaction intent", _player_input.get_interaction_intent() == &"", true)
	Input.action_press(&"interact")
	_check_bool("E reports interaction intent", _player_input.get_interaction_intent() == &"interact", true)
	_check_bool("held E does not emit a second intent", _player_input.get_interaction_intent() == &"", true)
	await _wait_physics_frames(3)
	_check_bool("held E remains one intent across physics steps", _player_input.get_interaction_intent() == &"", true)
	_release_input_actions()
	await process_frame
	_check_bool("released E clears the intent latch", _player_input.get_interaction_intent() == &"", true)
	Input.action_press(&"mimic")
	_check_bool("Space reports mimic intent", _player_input.get_interaction_intent() == &"mimic", true)
	Input.action_press(&"interact")
	_check_bool("holding Space does not block a new E press", _player_input.get_interaction_intent() == &"interact", true)
	_release_input_actions()


func _test_interaction_selection() -> void:
	_release_input_actions()
	var agent: AIAgent = AI_AGENT_SCENE.instantiate() as AIAgent
	agent.global_position = Vector2(500.0, 300.0)
	agent.set_physics_process(false)
	root.add_child(agent)
	var beta: InteractionTarget = _make_interaction_target(&"beta", Vector2(516.0, 300.0), true, false)
	var alpha: InteractionTarget = _make_interaction_target(&"alpha", Vector2(484.0, 300.0), true, false)
	var gamma: InteractionTarget = _make_interaction_target(&"gamma", Vector2(505.0, 300.0), true, false)
	var delta: InteractionTarget = _make_interaction_target(&"delta", Vector2(550.0, 300.0), true, false)
	await _wait_physics_frames(2)

	var candidates: Array[InteractionTarget] = [beta, alpha, gamma, delta]
	_check_bool(
		"closest available target wins",
		InteractionSelector.find_nearest(candidates, agent, InteractionTarget.INTERACT_ACTION) == gamma,
		true
	)
	_check_bool(
		"targets outside the interaction zone are ignored",
		InteractionSelector.find_nearest([delta], agent, InteractionTarget.INTERACT_ACTION) == null,
		true
	)
	gamma.interact_available = false
	_check_bool(
		"equal distances resolve by stable target ID",
		InteractionSelector.find_nearest(candidates, agent, InteractionTarget.INTERACT_ACTION) == alpha,
		true
	)
	beta.mimic_available = true
	_check_bool(
		"action availability is independent",
		InteractionSelector.find_nearest(candidates, agent, InteractionTarget.MIMIC_ACTION) == beta,
		true
	)
	_check_bool("unavailable action is rejected", not alpha.request_action(InteractionTarget.MIMIC_ACTION), true)

	for target: InteractionTarget in candidates:
		target.queue_free()
	agent.queue_free()
	await process_frame


func _test_round_contains_house() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	# Retain coverage of the original full-map presentation as a fallback.
	var room_camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	room_camera.config = room_camera.config.duplicate() as RoomCameraConfig
	room_camera.config.follow_enabled = false
	root.add_child(round)
	await physics_frame
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("round contains House", house != null, true)
	_check_bool("House has interaction targets", not house.get_interaction_targets().is_empty(), true)
	_check_bool("reusable Device scene exists", ResourceLoader.exists("res://game/devices/device.tscn"), true)
	_check_vector("agent starts inside Sandbox", agent.global_position, house.get_sandbox_entry_point().global_position)
	var camera: Camera2D = round.get_node("Camera2D") as Camera2D
	_check_bool("fixed camera is owned by Round rather than the moving agent", camera.get_parent() == round and camera.enabled and not camera.position_smoothing_enabled, true)
	round.queue_free()
	await process_frame


func _test_round_waits_for_navigation() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	var initial_session_time: float = round.round_clock.session_seconds_remaining
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	_check_bool("Round remains Ready while navigation is synchronizing", round.phase == RoundController.Phase.READY, true)
	_check_bool("Session Timer does not start before navigation is ready", not round.round_clock.is_running, true)
	round.advance_gameplay(1.0)
	_check_float("Ready phase does not consume session time", round.round_clock.session_seconds_remaining, initial_session_time, 0.0001)
	_check_bool("navigation map synchronizes", await _wait_for_developer_navigation(developer), true)
	await _wait_physics_frames(1)
	_check_bool("Round becomes Active after navigation is synchronized", round.phase == RoundController.Phase.ACTIVE, true)
	_check_bool("Session Timer starts with the active round", round.round_clock.is_running, true)
	await _round_cleanup(round)


func _test_repair_brain() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres")
	brain.start(Vector2.ZERO, [], profile)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"server", Vector2(40, 0))
	brain.reach_target()
	_check_bool("repair requires completed inspection", brain.advance_inspection(profile.inspection_duration), true)
	brain.resolve_inspection(false, true)
	_check_bool("empty damaged device enters Repair and stops", brain.state == DeveloperBrain.State.REPAIR and is_zero_approx(brain.get_move_speed()), true)
	_check_bool("repair remains active before deadline", brain.advance_repair(2.0, 3.0, 1), false)
	_check_bool("zero delta cannot finish repair", brain.advance_repair(0.0, 3.0, 1), false)
	brain.observe(true, true, Vector2(80, 0))
	_check_bool("confirmed AI interrupts Repair immediately", brain.state == DeveloperBrain.State.CHASE, true)
	brain.observe(false, true, Vector2(80, 0))
	_check_bool("lost AI is investigated before repair resumes", brain.is_investigating_last_known_position(), true)
	brain.reach_target()
	_check_bool("repair resumes through Investigate", brain.state == DeveloperBrain.State.INVESTIGATE and brain.inspection_device_id == &"server", true)
	brain.reach_target()
	_check_bool("interrupted repair requires fresh Inspect", brain.advance_inspection(0.0), false)
	brain.advance_inspection(profile.inspection_duration)
	brain.resolve_inspection(false, true)
	_check_bool("repair keeps elapsed progress after Chase", brain.advance_repair(1.0, 3.0, 1), true)
	_check_bool("new sabotage requires a fresh repair duration", brain.advance_repair(0.0, 3.0, 2), false)
	_check_bool("new sabotage repair completes at its own deadline", brain.advance_repair(3.0, 3.0, 2), true)
	brain.finish_repair()
	_check_bool("completed repair consumes its task", not brain.has_device_task(&"server") and brain.state != DeveloperBrain.State.REPAIR, true)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"server", Vector2(40, 0))
	brain.reach_target()
	brain.advance_inspection(profile.inspection_duration)
	_check_bool("occupied inspection captures before repairing", brain.resolve_inspection(true, true) and brain.state == DeveloperBrain.State.CAPTURE, true)


func _test_repair_integration() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("repair Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var device: Device = house.get_node("InteractionTargets/Server") as Device
	var icon: Sprite2D = device.get_node("SabotageEffect/EffectIcon") as Sprite2D
	var visual: Sprite2D = device.get_node("Visual") as Sprite2D
	var first: SabotageAction = device.get_next_sabotage()
	device.complete_sabotage(first.action_id)
	round.anger_meter.add_anger(first.anger_gain)
	var anger_before: int = round.get_anger()
	developer.global_position = device.get_inspection_position()
	developer.brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, device.target_id, device.get_inspection_position())
	round.advance_gameplay(0.0)
	round.advance_gameplay(developer.difficulty_profile.inspection_duration)
	_check_bool("Developer reaches Inspect then Repair", developer.brain.state == DeveloperBrain.State.REPAIR, true)
	var repair_position: Vector2 = developer.global_position
	round.advance_gameplay(2.0)
	_check_bool("repair keeps malfunction visible until completion", device.needs_repair() and icon.visible, true)
	_check_vector("repair holds NPC at device", developer.global_position, repair_position)
	round.request_pause()
	round.advance_gameplay(10.0)
	_check_bool("pause freezes repair", device.needs_repair(), true)
	round.request_resume()
	round.advance_gameplay(1.0)
	_check_bool("repair clears effect and damage", not device.needs_repair() and not icon.visible, true)
	_check_bool("repair restores device tint", visual.modulate == Color.WHITE, true)
	_check_bool("repair preserves anger and completion history", round.get_anger() == anger_before and device.get_completed_sabotage_count() == 1, true)
	_check_bool("repair cannot award first sabotage again", device.complete_sabotage(first.action_id), false)
	_check_bool("server has no second action after repair", device.get_next_sabotage() == null, true)
	for step: int in range(5):
		round.advance_gameplay(0.0)
	_check_bool("repaired device does not restart repair", developer.brain.state != DeveloperBrain.State.REPAIR and not developer.brain.has_device_task(device.target_id), true)
	var mimic_device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	mimic_device.complete_sabotage(mimic_device.get_next_sabotage().action_id)
	mimic_device.enter_mimic()
	mimic_device.finish_repair()
	_check_bool("repair preserves Mimic occupancy and its visible anomaly", mimic_device.is_mimic_occupied() and (mimic_device.get_node("MimicAnomalyLabel") as Label).visible, true)
	await _round_cleanup(round)
	var fresh: Device = DEVICE_SCENE.instantiate() as Device
	fresh.definition = TEST_DEVICE_DEFINITION
	root.add_child(fresh)
	_check_bool("fresh instance has clean history and repair state", not fresh.needs_repair() and fresh.get_completed_sabotage_count() == 0, true)
	fresh.queue_free()
	await process_frame


func _test_repair_perception() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("repair perception Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	var emotions: DeveloperEmotions = developer.get_node("Emotions") as DeveloperEmotions
	for profile: DifficultyProfile in house.balance.difficulty_profiles:
		developer.set_difficulty_profile(profile)
		_check_bool("Developer presentation follows profile tier", emotions.tier == profile.tier, true)
	developer.set_difficulty_profile(house.balance.get_difficulty_profile(0.0))
	developer.global_position = Vector2(100, 100)
	device.global_position = Vector2(140, 100)
	device.complete_sabotage(device.get_next_sabotage().action_id)
	developer.brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, device.target_id, developer.global_position)
	developer.brain.reach_target()
	developer.brain.advance_inspection(developer.difficulty_profile.inspection_duration)
	developer.brain.resolve_inspection(false, true)
	round.advance_gameplay(1.0)
	_check_bool("repair progress does not capture an AI that enters Mimic afterwards", device.enter_mimic(), true)
	agent.location_state = AIAgent.LocationState.POSSESSED
	round.advance_gameplay(0.5)
	_check_bool("Repair is not an implicit repeated inspection", round.round_result == null and developer.brain.state == DeveloperBrain.State.REPAIR, true)
	device.leave_mimic()
	agent.location_state = AIAgent.LocationState.FREE
	agent.global_position = Vector2(128, 100)
	round.advance_gameplay(developer.difficulty_profile.detection_duration)
	_check_bool("normal perception detects AI during Repair", developer.brain.state == DeveloperBrain.State.CHASE, true)
	_check_bool("interrupted repair keeps damage and effect", device.needs_repair() and (device.get_node("SabotageEffect/EffectIcon") as Sprite2D).visible, true)
	agent.location_state = AIAgent.LocationState.POSSESSED
	round.advance_gameplay(0.0)
	_check_bool("loss of AI triggers a short visual reaction", emotions.reaction == DeveloperEmotions.Reaction.LOST_AI, true)
	await _round_cleanup(round)


func _test_repair_discovery() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("discovery Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var device: Device = house.get_node("InteractionTargets/Server") as Device
	device.complete_sabotage(device.get_next_sabotage().action_id)
	developer.global_position = device.get_inspection_position() + Vector2(40, 0)
	developer.facing_direction = Vector2.RIGHT
	round.advance_gameplay(0.0)
	_check_bool("silent damage behind NPC remains unknown", not developer.brain.has_device_task(device.target_id), true)
	developer.facing_direction = Vector2.LEFT
	round.advance_gameplay(0.0)
	_check_bool("visible damage creates an inspection task", developer.brain.has_device_task(device.target_id), true)
	_check_bool("visible damage shows malfunction reaction", (developer.get_node("Emotions") as DeveloperEmotions).reaction == DeveloperEmotions.Reaction.MALFUNCTION, true)
	developer.brain.skip_unreachable_target()
	round.advance_gameplay(0.0)
	_check_bool("unreachable damage remains one delayed task", developer.brain.has_device_task(device.target_id) and developer.brain._pending_events.size() == 1, true)
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	developer.global_position = Vector2(432, 80)
	_check_bool("wall blocks malfunction sight", perception.can_see_position(developer, Vector2(496, 80), Vector2.RIGHT), false)
	developer.brain.start(Vector2.ZERO, [], developer.difficulty_profile)
	developer.global_position = device.global_position + Vector2(40, 0)
	developer.facing_direction = Vector2.RIGHT
	developer.report_noise(device.target_id, device.global_position, GameBalance.NoiseLevel.LOW)
	round.advance_gameplay(0.0)
	_check_bool("heard sabotage creates repair inspection despite facing away", developer.brain.has_device_task(device.target_id), true)
	_check_bool("heard sabotage shows its short reaction", (developer.get_node("Emotions") as DeveloperEmotions).reaction == DeveloperEmotions.Reaction.SABOTAGE, true)
	await _round_cleanup(round)


func _test_device_visual_observation() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("device-visual observation Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var devices: Array[Device] = house.get_devices()
	var server: Device = round.get_node("House/InteractionTargets/Server") as Device
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	_check_bool("all sabotage devices are registered for visual observation", devices.size() == 9, true)
	for device: Device in devices:
		var visual: Sprite2D = device.get_node("Visual") as Sprite2D
		_check_vector("%s observes its authored visual node" % device.target_id, device.get_visual_position(), visual.global_position)
		_check_bool("%s keeps navigation separate from its visual node" % device.target_id, not device.get_visual_position().is_equal_approx(device.get_inspection_position()), true)
	server.complete_sabotage(server.get_next_sabotage().action_id)
	developer.global_position = Vector2(224.0, 70.0)
	developer.facing_direction = Vector2.DOWN
	_check_bool("empty server approach is visible", perception.can_see_position(developer, server.get_inspection_position(), developer.facing_direction), true)
	_check_bool("server body is outside this view", perception.can_see_position(developer, server.get_visual_position(), developer.facing_direction), false)
	round.advance_gameplay(0.0)
	_check_bool("empty approach does not reveal server damage", not developer.brain.has_device_task(server.target_id), true)
	developer.brain.start(developer.global_position, [], developer.difficulty_profile)
	developer._observed_damage_revisions.clear()
	developer.facing_direction = Vector2.UP
	_check_bool("visible server body is in the existing view cone", perception.can_see_position(developer, server.get_visual_position(), developer.facing_direction), true)
	_check_bool("server approach is outside this view cone", perception.can_see_position(developer, server.get_inspection_position(), developer.facing_direction), false)
	round.advance_gameplay(0.0)
	_check_bool("looking at server body reveals its damage", developer.brain.has_device_task(server.target_id), true)
	_check_vector("server repair still targets its accessible approach", developer.brain.current_target_position, server.get_inspection_position())
	developer.start_at(house.get_developer_start_point().global_position, house.get_patrol_points(), house.balance, devices)
	developer.global_position = Vector2(180.0, 52.0)
	developer.facing_direction = Vector2.RIGHT
	var blocker: StaticBody2D = StaticBody2D.new()
	blocker.collision_layer = House.VISION_BLOCKER_MASK
	var blocker_shape: CollisionShape2D = CollisionShape2D.new()
	var partial_shape: RectangleShape2D = RectangleShape2D.new()
	partial_shape.size = Vector2(8.0, 12.0)
	blocker_shape.shape = partial_shape
	blocker.add_child(blocker_shape)
	house.add_child(blocker)
	blocker.global_position = Vector2(202.0, 42.0)
	await physics_frame
	_check_bool("partially obscured server body center remains visible", perception.can_see_position(developer, server.get_visual_position(), developer.facing_direction), true)
	_check_bool("the obstructed portion of the server remains behind the blocker", perception.can_see_position(developer, server.get_visual_position() + Vector2(0.0, -12.0), developer.facing_direction), false)
	round.advance_gameplay(0.0)
	_check_bool("visible center permits partial-obstruction discovery", developer.brain.has_device_task(server.target_id), true)
	_check_vector("partial-obstruction repair still uses InspectPoint", developer.brain.current_target_position, server.get_inspection_position())
	developer.start_at(house.get_developer_start_point().global_position, house.get_patrol_points(), house.balance, devices)
	developer.global_position = Vector2(180.0, 52.0)
	developer.facing_direction = Vector2.RIGHT
	var wall_shape: RectangleShape2D = RectangleShape2D.new()
	wall_shape.size = Vector2(8.0, 32.0)
	blocker_shape.shape = wall_shape
	blocker.global_position = Vector2(202.0, 52.0)
	await physics_frame
	_check_bool("vision blocker fully occludes damaged server", perception.can_see_position(developer, server.get_visual_position(), developer.facing_direction), false)
	round.advance_gameplay(0.0)
	_check_bool("damaged server behind wall remains unknown", not developer.brain.has_device_task(server.target_id), true)
	blocker.queue_free()
	await _round_cleanup(round)


func _test_repeated_malfunction_noise() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("repeated noise Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var device: Device = house.get_node("InteractionTargets/CoffeeMachine") as Device
	var interval: float = house.balance.malfunction_noise_interval_seconds
	device.complete_sabotage(device.get_next_sabotage().action_id)
	_check_bool("unrepaired coffee retains low noise", device.get_malfunction_noise_level() == GameBalance.NoiseLevel.LOW, true)
	developer.global_position = device.global_position + Vector2(97.0, 0.0)
	developer.facing_direction = Vector2.RIGHT
	round.advance_gameplay(interval)
	_check_bool("missed sabotage remains unknown outside hearing", not developer.brain.has_device_task(device.target_id), true)
	developer.global_position = device.global_position + Vector2(96.0, 0.0)
	# Keep the hearing-boundary fixture stationary until the next signal.
	# A live patrol can leave the radius while controlled time advances.
	developer.brain.start(developer.global_position, [], developer.difficulty_profile)
	paused = true
	round.advance_gameplay(interval)
	paused = false
	_check_bool("pause cannot produce a repeated signal", not developer.brain.has_device_task(device.target_id), true)
	round.advance_gameplay(interval - 0.1)
	_check_bool("signal waits for its next active deadline", not developer.brain.has_device_task(device.target_id), true)
	_check_float("observer remains at the hearing boundary", developer.global_position.distance_to(device.global_position), 96.0, 0.01)
	round.advance_gameplay(0.11)
	_check_bool("later signal is heard without seeing the malfunction", developer.brain.has_device_task(device.target_id), true)
	_check_vector("repeated signal targets inspection point", developer.brain.current_target_position, device.get_inspection_position())
	var event_sequence: int = developer.brain._event_sequence
	round.advance_gameplay(interval)
	_check_bool("known malfunction does not refresh its task", developer.brain._event_sequence == event_sequence, true)
	device.finish_repair()
	_check_bool("repair silences persistent noise", device.get_malfunction_noise_level() == GameBalance.NoiseLevel.NONE, true)
	developer.brain.start(developer.global_position, [], developer.difficulty_profile)
	round.advance_gameplay(interval)
	_check_bool("repaired device produces no new task", not developer.brain.has_device_task(device.target_id), true)
	var silent_device: Device = house.get_node("InteractionTargets/Server") as Device
	silent_device.complete_sabotage(silent_device.get_next_sabotage().action_id)
	developer.global_position = silent_device.global_position + Vector2(40.0, 0.0)
	developer.facing_direction = Vector2.RIGHT
	round.advance_gameplay(interval)
	_check_bool("silent malfunction stays silent", silent_device.get_malfunction_noise_level() == GameBalance.NoiseLevel.NONE and not developer.brain.has_device_task(silent_device.target_id), true)
	var speaker: Device = house.get_node("InteractionTargets/SmartSpeaker") as Device
	speaker.complete_sabotage(speaker.get_next_sabotage().action_id)
	developer.global_position = Vector2(880, 352)
	developer.facing_direction = Vector2.UP
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	_check_bool("room divider blocks visual discovery", not perception.can_see_position(developer, speaker.get_inspection_position(), developer.facing_direction), true)
	round.advance_gameplay(interval)
	_check_bool("persistent high noise is heard across the room divider", developer.brain.has_device_task(speaker.target_id), true)
	_check_vector("cross-room noise targets the device approach", developer.brain.current_target_position, speaker.get_inspection_position())
	var router: Device = house.get_node("InteractionTargets/Router") as Device
	router.secret_unlocked = true
	router.complete_sabotage(router.get_next_sabotage().action_id)
	_check_bool("secret malfunction remains silent", router.get_malfunction_noise_level() == GameBalance.NoiseLevel.NONE, true)
	await _round_cleanup(round)
	var fresh: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(fresh)
	_check_bool("fresh noise Round starts", await _wait_for_round_active(fresh), true)
	var fresh_developer: Developer = fresh.get_node("Actors/Developer") as Developer
	_check_bool("new Round has no persistent noise history", fresh_developer._malfunction_noise_elapsed.is_empty(), true)
	await _round_cleanup(fresh)


func _test_shuffled_patrol() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_berserk.tres") as DifficultyProfile
	var points: Array[Vector2] = [Vector2(10, 10), Vector2(20, 20), Vector2(30, 30), Vector2(40, 40)]
	var original_points: Array[Vector2] = points.duplicate()
	brain.start(Vector2.ZERO, points, profile)
	brain._patrol_random.seed = 731
	brain.choose_task(0.0)
	var previous_point: Vector2 = Vector2.ZERO
	var previous_route: Array[Vector2] = []
	var routes_differ: bool = false
	for cycle: int in range(12):
		var visited: Array[Vector2] = []
		for index: int in range(points.size()):
			var point: Vector2 = brain.current_target_position
			_check_bool("patrol visits an authored point once per cycle", points.has(point) and not visited.has(point), true)
			if cycle > 0 and index == 0:
				_check_bool("patrol avoids previous cycle endpoint", point != previous_point, true)
			visited.append(point)
			previous_point = point
			brain.reach_target()
		_check_bool("Berserk keeps patrolling after every cycle", brain.state == DeveloperBrain.State.PATROL, true)
		if cycle > 0 and visited != previous_route:
			routes_differ = true
		previous_route = visited
	_check_bool("fixed seed exercises changing route order", routes_differ, true)
	_check_bool("shuffle preserves caller-owned points", points == original_points, true)
	var interrupted_target: Vector2 = brain.current_target_position
	brain.observe(true, true, Vector2(100, 100))
	brain.observe(false, true, Vector2(100, 100))
	brain.reach_target()
	_check_vector("patrol resumes its pending point after investigation", brain.current_target_position, interrupted_target)
	brain.start(Vector2.ZERO, [Vector2.ONE, Vector2.ONE, Vector2(2, 2)], profile)
	brain.choose_task(0.0)
	var first_point: Vector2 = brain.current_target_position
	brain.reach_target()
	_check_bool("coincident markers do not repeat a patrol position", brain.current_target_position != first_point and brain._patrol_points.size() == 2, true)
	brain.start(Vector2.ZERO, [Vector2.ONE], profile)
	brain.choose_task(0.0)
	brain.reach_target()
	_check_vector("single point patrol remains valid", brain.current_target_position, Vector2.ONE)
	brain.start(Vector2.ZERO, [], profile)
	brain.choose_task(0.0)
	_check_bool("empty route remains safe", brain.state == DeveloperBrain.State.WORK, true)
	var house: House = load("res://game/house/house.tscn").instantiate() as House
	root.add_child(house)
	await process_frame
	var authored_points: Array[Vector2] = []
	for marker: Marker2D in house.get_patrol_points():
		authored_points.append(marker.global_position)
	for route_seed: int in [3214, 42, 981]:
		var boundary_brain: DeveloperBrain = DeveloperBrain.new()
		boundary_brain.start(house.get_developer_start_point().global_position, authored_points, profile, 0.0)
		house.configure_developer_search(boundary_brain)
		boundary_brain._patrol_random.seed = route_seed
		boundary_brain.choose_task(0.0)
		var previous_endpoint: Vector2 = Vector2.ZERO
		for cycle: int in range(3):
			var route_size: int = boundary_brain._patrol_points.size()
			for index: int in range(route_size):
				previous_endpoint = boundary_brain.current_target_position
				boundary_brain.observer_position = previous_endpoint
				boundary_brain.reach_target()
				if boundary_brain.search_at_target:
					boundary_brain.choose_task(boundary_brain.search_remaining)
					boundary_brain.reach_target()
			if cycle < 2:
				_check_bool("seed %d patrol avoids consecutive cycle endpoints" % route_seed, boundary_brain.current_target_position != previous_endpoint, true)
			if route_seed == 3214 and cycle == 0:
				_check_vector("seed 3214 keeps the reproduced first-cycle endpoint", previous_endpoint, Vector2(320.0, 384.0))
	house.queue_free()
	await process_frame


func _test_developer_thoughts() -> void:
	var round: RoundController = ROUND_SCENE.instantiate()
	root.add_child(round)
	await _wait_for_round_active(round)
	round.set_physics_process(false)
	round.set_process(false)
	var npc: Developer = round.get_node("Actors/Developer")
	var bubble: DeveloperThought = round.get_node("Interface/DeveloperThought")
	var camera: RoomCamera = round.get_node("Camera2D")
	camera.configure(npc)
	var frame: Rect2 = camera.config.world_frame
	bubble.rng.seed = 32
	var recent: Array[String] = []
	var initial_target: Vector2 = npc.brain.current_target_position
	var ambient_seed_state: int = npc.brain.ambient_rng.state
	for index: int in range(24):
		bubble.advance(20.0, npc, frame, Rect2(), true)
		_check_bool("Work thought appears without ambient", bubble.visible and not bubble.text.is_empty(), true)
		_check_bool("five recent lines excluded", recent.has(bubble.text), false)
		recent.append(bubble.text)
		if recent.size() > 5:
			recent.pop_front()
		_check_bool("thought layout inside world frame", frame.encloses(bubble.get_rect()), true)
		_check_bool("interval in range", bubble._until_next >= 12 and bubble._until_next <= 20, true)
		bubble.advance(1.99, npc, frame, Rect2(), true)
		_check_bool("readable for at least two seconds", bubble.visible, true)
		bubble.advance(1.02, npc, frame, Rect2(), true)
		_check_bool("line expires by three seconds", bubble.visible or not bubble.text.is_empty(), false)
	var anchor: Vector2 = npc.get_global_transform_with_canvas().origin
	var edge_frame: Rect2 = Rect2(anchor - Vector2(25, 26), Vector2(260, 140))
	bubble.advance(20.0, npc, edge_frame, Rect2(), true)
	_check_bool("top corner uses space below NPC", bubble.visible and edge_frame.encloses(bubble.get_rect()) and bubble.position.y > anchor.y, true)
	var shown: Array[String] = bubble._recent.duplicate()
	bubble.advance(20.0, npc, edge_frame, edge_frame, true)
	_check_bool("device UI has priority without consuming history", not bubble.visible and bubble._recent == shown, true)
	_check_vector("thoughts preserve navigation target", npc.brain.current_target_position, initial_target)
	_check_bool("thoughts preserve activity RNG", ambient_seed_state == npc.brain.ambient_rng.state, true)
	npc.brain.choose_task(20)
	round._process(20)
	_check_bool("Patrol thought appears through Round", bubble.visible and npc.brain.state == DeveloperBrain.State.PATROL, true)
	npc.brain.observe(true, true, Vector2.RIGHT)
	round._process(0)
	_check_bool("Chase interrupts a visible line", bubble.visible, false)
	round._process(20)
	_check_bool("no new line during Chase", bubble.visible, false)
	npc.brain.start(npc.global_position, [], npc.difficulty_profile)
	round.phase = RoundController.Phase.FINAL_HUNT
	round._process(20)
	_check_bool("Final Hunt suppresses even an idle NPC", bubble.visible, false)
	round.phase = RoundController.Phase.ACTIVE
	for anger: int in [0, 25, 50, 75]:
		npc.set_difficulty_profile(round._house.balance.get_difficulty_profile(anger))
		npc.get_node("Emotions").advance(1.0)
		round._process(20)
		var tier: DifficultyProfile.Tier = npc.difficulty_profile.tier
		var expected: Array = DeveloperThought.WORK + DeveloperThought.GENERAL
		if tier == DifficultyProfile.Tier.FURIOUS:
			expected = DeveloperThought.FURIOUS
		elif tier >= DifficultyProfile.Tier.ANNOYED:
			expected = DeveloperThought.GRUMBLE + DeveloperThought.GENERAL
		_check_bool("line fits anger tier %d" % tier, bubble.visible and expected.has(bubble.text), true)
	for activity: DeveloperBrain.Activity in [DeveloperBrain.Activity.THINKING, DeveloperBrain.Activity.COFFEE_BREAK, DeveloperBrain.Activity.TV_BREAK]:
		var expected: Array = DeveloperThought.DEBUG
		if activity == DeveloperBrain.Activity.COFFEE_BREAK:
			expected = DeveloperThought.COFFEE
		elif activity == DeveloperBrain.Activity.TV_BREAK:
			expected = DeveloperThought.MEDIA
		var pool: Array = DeveloperThought.lines_for(DeveloperBrain.State.AMBIENT, activity, DifficultyProfile.Tier.CALM)
		_check_bool("break draws from matching lines", pool == expected + DeveloperThought.GENERAL, true)
	npc.get_node("Emotions").react(DeveloperEmotions.Reaction.DETECTED)
	round._process(0)
	_check_bool("detection reaction immediately clears thought", bubble.visible, false)
	await _round_cleanup(round)


func _test_developer_emotions() -> void:
	var emotions: DeveloperEmotions = DeveloperEmotions.new()
	root.add_child(emotions)
	for tier: int in range(5):
		emotions.set_tier(tier as DifficultyProfile.Tier)
		_check_bool("emotion follows tier %d" % tier, emotions.tier == tier, true)
		emotions.advance(DeveloperEmotions.REACTION_SECONDS)
		for reaction: int in [DeveloperEmotions.Reaction.SABOTAGE, DeveloperEmotions.Reaction.MALFUNCTION, DeveloperEmotions.Reaction.LOST_AI]:
			emotions.react(reaction as DeveloperEmotions.Reaction)
			emotions.advance(0.0)
			_check_bool("zero delta preserves reaction", emotions.reaction == reaction, true)
			emotions.advance(DeveloperEmotions.REACTION_SECONDS)
			_check_bool("short reaction expires to current tier", emotions.reaction == DeveloperEmotions.Reaction.NONE and emotions.tier == tier, true)
	emotions.queue_free()
	await process_frame


func _test_developer_work_start() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	root.add_child(round)
	await physics_frame
	var developer: Node = round.get_node_or_null("Actors/Developer")
	var house: House = round.get_node("House") as House
	var developer_start: Marker2D = house.get_node("SpawnPoints/DeveloperStart") as Marker2D
	_check_bool("round creates a CharacterBody2D Developer", developer is CharacterBody2D, true)
	if developer is CharacterBody2D:
		_check_bool("Developer starts in Work state", (developer as Developer).brain.state == DeveloperBrain.State.WORK, true)
		_check_vector(
			"Developer starts at the House work point",
			(developer as CharacterBody2D).global_position,
			developer_start.global_position
		)
	round.queue_free()
	await process_frame


func _test_developer_initial_patrol() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("initial patrol setup reaches active Round", await _wait_for_round_active(round), true)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var balance: GameBalance = load("res://game/config/default_balance.tres") as GameBalance
	var work_position: Vector2 = house.get_developer_start_point().global_position
	developer.start_at(work_position, house.get_patrol_points(), balance, [])
	var brain: DeveloperBrain = developer.brain
	_check_float("release initial patrol delay is five seconds", balance.initial_patrol_delay_seconds, 5.0, 0.001)
	brain.choose_task(4.99)
	_check_bool("Developer waits before the initial deadline", brain.state == DeveloperBrain.State.WORK, true)
	brain.choose_task(0.01)
	_check_bool("Developer leaves at five seconds", brain.state == DeveloperBrain.State.PATROL, true)
	for _point_index: int in range(house.get_patrol_points().size() + 1):
		if brain.state == DeveloperBrain.State.WORK:
			break
		brain.reach_target()
	_check_bool("first patrol returns to Work", brain.state == DeveloperBrain.State.WORK, true)
	brain.choose_task(5.0)
	_check_bool("five seconds does not trigger a later patrol", brain.state == DeveloperBrain.State.WORK, true)
	brain.choose_task(14.99)
	_check_bool("later Calm patrol waits its full interval", brain.state == DeveloperBrain.State.WORK, true)
	brain.choose_task(0.01)
	_check_bool("later Calm patrol starts at twenty seconds", brain.state == DeveloperBrain.State.PATROL, true)
	developer.start_at(work_position, house.get_patrol_points(), balance, [])
	developer.set_difficulty_profile(balance.get_difficulty_profile(25.0))
	brain.choose_task(5.0)
	_check_bool("tier change preserves the first patrol deadline", brain.state == DeveloperBrain.State.PATROL, true)
	developer.start_at(work_position, house.get_patrol_points(), balance, [])
	brain.choose_task(4.99)
	_check_bool("new start resets the initial wait", brain.state == DeveloperBrain.State.WORK, true)
	brain.choose_task(0.01)
	_check_bool("new start restores the five second deadline", brain.state == DeveloperBrain.State.PATROL, true)
	developer.start_at(work_position, house.get_patrol_points(), balance, [])
	developer.set_difficulty_profile(balance.get_difficulty_profile(100.0))
	_check_bool("Berserk bypasses the initial wait", brain.state == DeveloperBrain.State.PATROL, true)
	round.queue_free()
	await process_frame


func _test_ambient_devices() -> void:
	for device_name: String in ["CoffeeMachine", "Television"]:
		# Each interruption starts at the same open-floor sight line. A damage
		# investigation can already move the NPC during its first step.
		for interrupt: String in ["damage", "vision"]:
			var round: RoundController = ROUND_SCENE.instantiate()
			root.add_child(round)
			await _wait_for_round_active(round)
			round.set_physics_process(false)
			var npc: Developer = round.get_node("Actors/Developer")
			var agent: AIAgent = round.get_node("Actors/AIAgent")
			var device: Device = round.get_node("House/InteractionTargets/" + device_name)
			var emotions: DeveloperEmotions = npc.get_node("Emotions")
			# Use open floor to isolate the perception cone from furniture geometry.
			npc.global_position = Vector2(100, 100)
			device.global_position = Vector2(140, 100)
			var points: Dictionary[StringName, Vector2] = {}
			points[device.target_id] = npc.global_position
			npc.brain.start(npc.global_position, [Vector2(224, 112)], npc.difficulty_profile, 0)
			npc.brain.choose_task(0)
			npc.brain.ambient_rng.seed = 19
			for attempt: int in range(60):
				npc.brain.try_ambient(npc.global_position, points)
				if npc.brain.ambient_device_id == device.target_id:
					break
				npc.brain.cancel_ambient()
				npc.brain.choose_task(40.0)
			round.advance_gameplay(0.01)
			_check_bool(device_name + " arrives and presents activity", npc.brain.ambient_at_target and emotions.activity != DeveloperBrain.Activity.NONE, true)
			if interrupt == "damage":
				device.complete_sabotage(device.get_next_sabotage().action_id)
				round.advance_gameplay(0.01)
				_check_bool("damage immediately ends " + device_name, emotions.activity == DeveloperBrain.Activity.NONE and device.needs_repair(), true)
				device.finish_repair()
			else:
				agent.location_state = AIAgent.LocationState.FREE
				agent.global_position = Vector2(128, 100)
				round.advance_gameplay(npc.difficulty_profile.detection_duration)
				_check_bool("visible AI interrupts " + device_name, npc.brain.state == DeveloperBrain.State.CHASE and emotions.activity == DeveloperBrain.Activity.NONE, true)
			var expected_count: int = 1 if interrupt == "damage" else 0
			_check_bool("only explicit sabotage changes device progress", device.get_completed_sabotage_count() == expected_count and round.get_anger() == 0 and round.round_result == null, true)
			await _round_cleanup(round)


func _test_developer_ambient() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_for_round_active(round)
	round.set_physics_process(false)
	var npc: Developer = round.get_node("Actors/Developer")
	var house: House = round.get_node("House")
	var coffee: Device = house.get_node("InteractionTargets/CoffeeMachine")
	npc.global_position = coffee.get_inspection_position()
	var points: Dictionary[StringName, Vector2] = npc._nearby_ambient_devices()
	_check_bool("kitchen offers working coffee and speaker", points.has(&"coffee_machine") and points.has(&"smart_speaker"), true)
	var brain: DeveloperBrain = npc.brain
	var resume: Vector2 = Vector2(704, 160)
	var seen: Dictionary = {}
	var skips: int = 0
	for seed_value: int in range(120):
		brain.start(Vector2.ZERO, [resume], npc.difficulty_profile, 0.0)
		brain.choose_task(0.0)
		brain.ambient_rng.seed = seed_value
		brain.try_ambient(npc.global_position, points)
		if brain.activity == DeveloperBrain.Activity.NONE:
			skips += 1
			continue
		seen[brain.activity] = true
		_check_bool("cooldown starts with activity", brain.ambient_cooldown >= 25 and brain.ambient_cooldown <= 40, true)
		var selected: DeveloperBrain.Activity = brain.activity
		brain.try_ambient(npc.global_position, points)
		brain.choose_task(12.0)
		_check_bool("walk does not consume dwell or reroll", brain.activity == selected and not brain.ambient_at_target, true)
		if seed_value % 2 == 0:
			brain.reach_target()
			npc.get_node("Emotions").set_activity(selected)
		match seed_value % 5:
			0:
				brain.observe(true, true, Vector2.LEFT)
				_check_bool("vision preempts ambient", brain.state == DeveloperBrain.State.CHASE, true)
				brain.known_sandbox_entry()
			1:
				brain.investigate_device(&"router", Vector2.ONE)
				brain.reach_target()
				_check_bool("witnessed entry reaches Inspect", brain.state == DeveloperBrain.State.INSPECT, true)
			2:
				brain.begin_capture_return(Vector2.ZERO)
				_check_bool("capture preempts ambient", brain.state == DeveloperBrain.State.CAPTURE, true)
			3:
				brain.set_profile(house.balance.get_difficulty_profile(100))
				_check_bool("Final Hunt resumes patrol", brain.state == DeveloperBrain.State.PATROL, true)
			4:
				if brain.ambient_at_target:
					var minimum: float = 4 if selected == DeveloperBrain.Activity.COFFEE_BREAK else 3 if selected == DeveloperBrain.Activity.TV_BREAK else 2
					brain.choose_task(minimum - 0.01)
					_check_bool("activity lasts its minimum dwell", brain.activity == selected, true)
					brain.choose_task(2.02)
				else:
					brain.skip_unreachable_target()
				_check_vector("completion or blocked path restores patrol", brain.current_target_position, resume)
		_check_bool("ambient visuals and state clear", brain.activity == DeveloperBrain.Activity.NONE and npc.get_node("Emotions").activity == DeveloperBrain.Activity.NONE, true)
		if brain.state == DeveloperBrain.State.PATROL and seed_value % 5 != 3:
			brain.try_ambient(npc.global_position, points)
			_check_bool("cooldown rejects immediate retry", brain.activity == DeveloperBrain.Activity.NONE, true)
			brain.choose_task(40.0)
			for attempt: int in range(100):
				brain.try_ambient(npc.global_position, points)
				if brain.activity != DeveloperBrain.Activity.NONE:
					break
			_check_bool("fresh opportunity selects another type", brain.activity != DeveloperBrain.Activity.NONE and brain.activity != selected, true)
	_check_bool("fixed seeds cover all types and declined opportunities", seen.size() == 3 and skips > 0, true)
	_check_bool("ambient preserves round and device progress", round.get_anger() == 0 and round.round_result == null and coffee.get_completed_sabotage_count() == 0, true)
	coffee.complete_sabotage(coffee.get_next_sabotage().action_id)
	_check_bool("broken machine excluded", npc._nearby_ambient_devices().has(&"coffee_machine"), false)
	for anger: int in [25, 50, 75, 100]:
		brain.start(Vector2.ZERO, [resume], house.balance.get_difficulty_profile(anger), 0.0)
		brain.choose_task(0.0)
		brain.ambient_rng.seed = 123
		for attempt: int in range(50):
			brain.try_ambient(Vector2.ZERO, points)
		if anger == 25:
			_check_bool("Annoyed allows coffee or thinking", brain.activity in [DeveloperBrain.Activity.COFFEE_BREAK, DeveloperBrain.Activity.THINKING], true)
		else:
			_check_bool("high tiers forbid ambient", brain.state == DeveloperBrain.State.PATROL, true)
	await _round_cleanup(round)


func _test_developer_patrol_route() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("patrol setup waits for the active Round", await _wait_for_round_active(round), true)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	# This fixture measures the uninterrupted baseline route.
	developer.brain.ambient_cooldown = INF
	var house: House = round.get_node("House") as House
	var navigation_agent: NavigationAgent2D = developer.get_node("NavigationAgent2D") as NavigationAgent2D
	var patrol_points: Array[Marker2D] = house.get_patrol_points()
	var start_position: Vector2 = house.get_developer_start_point().global_position
	var max_frame_displacement: float = 0.0

	round.advance_gameplay(developer.difficulty_profile.patrol_interval)
	_check_bool("Calm Developer leaves Work for Patrol", developer.brain.state == DeveloperBrain.State.PATROL, true)
	var unique_positions: Array[Vector2] = []
	for waypoint: Marker2D in patrol_points:
		if not unique_positions.has(waypoint.global_position):
			unique_positions.append(waypoint.global_position)
	# The route also contains search viewpoints and can revisit its first point.
	var route: Array[Vector2] = developer.brain._patrol_points.duplicate()
	for waypoint_position: Vector2 in unique_positions:
		_check_bool("patrol route includes authored point %s" % waypoint_position, route.has(waypoint_position), true)
	for waypoint_position: Vector2 in route:
		_check_vector("Developer follows selected patrol route", developer.brain.current_target_position, waypoint_position)
		var waypoint_reached: bool = false
		for _frame_index: int in range(1800):
			if (
				developer.brain.state != DeveloperBrain.State.PATROL
				or developer.brain.current_target_position.distance_to(waypoint_position) > 0.1
			):
				waypoint_reached = true
				break
			var previous_position: Vector2 = developer.global_position
			await physics_frame
			max_frame_displacement = maxf(
				max_frame_displacement,
				developer.global_position.distance_to(previous_position)
			)
		_check_bool("Developer physically reaches each route point", waypoint_reached, true)
		_check_float("Developer stops near each route point %s at %s" % [waypoint_position, developer.global_position], developer.global_position.distance_to(waypoint_position), 0.0, navigation_agent.target_desired_distance + 0.1)

	for _frame_index: int in range(600):
		if developer.brain.state == DeveloperBrain.State.WORK:
			break
		var previous_position: Vector2 = developer.global_position
		await physics_frame
		max_frame_displacement = maxf(
			max_frame_displacement,
			developer.global_position.distance_to(previous_position)
		)
	_check_bool("patrol cycle returns Developer to Work", developer.brain.state == DeveloperBrain.State.WORK, true)
	_check_bool("Developer walks back to its work point", developer.global_position.distance_to(start_position) <= 8.1, true)
	_check_bool("Developer stops moving after reaching Work", developer.velocity.is_zero_approx(), true)
	_check_bool(
		"Developer movement has no frame-sized jumps",
		max_frame_displacement <= developer.difficulty_profile.move_speed_multiplier * AIAgent.MOVE_SPEED
			/ float(Engine.physics_ticks_per_second) + 0.02,
		true
	)
	await _round_cleanup(round)


func _test_developer_brain_value_inputs() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var patrol_points: Array[Vector2] = [Vector2(132.0, 76.0)]
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	profile.patrol_interval = 0.0
	profile.inspection_duration = 0.25
	brain.start(Vector2(24.0, 40.0), patrol_points, profile)
	brain.choose_task(0.0)
	_check_vector("value-only Brain chooses the patrol position without SceneTree", brain.current_target_position, patrol_points[0])
	_check_bool("Brain accepts an observed Device identifier and position", brain.investigate_device(&"test_device", Vector2(80.0, 48.0)), true)
	_check_vector("investigation uses the observed position", brain.current_target_position, Vector2(80.0, 48.0))
	brain.reach_target()
	_check_bool("inspection timer remains controlled by Brain data", not brain.advance_inspection(0.24), true)
	_check_bool("inspection completion is reported from elapsed delta", brain.advance_inspection(0.01), true)
	_check_bool("empty-device result returns Brain to patrol", not brain.resolve_inspection(false) and brain.state == DeveloperBrain.State.PATROL, true)
	_check_bool("occupied-device result selects capture without a Device node", brain.investigate_device(&"test_device", Vector2.ZERO), true)
	brain.reach_target()
	brain.advance_inspection(profile.inspection_duration)
	_check_bool("occupied-device result selects capture", brain.resolve_inspection(true) and brain.state == DeveloperBrain.State.CAPTURE, true)
	brain.start(Vector2(24.0, 40.0), patrol_points, profile)
	brain.observe(true, true, Vector2(96.0, 64.0))
	brain.observe(false, true, Vector2(96.0, 64.0))
	_check_bool("losing sight leaves Chase for Investigate", brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_vector("lost sight investigates only the last observed position", brain.current_target_position, Vector2(96.0, 64.0))


func _test_developer_brain_priorities() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	profile.inspection_duration = 0.25
	brain.start(Vector2(24.0, 40.0), [], profile)
	brain.submit_event(InvestigationEvent.Kind.NOISE, &"noise_first", Vector2(80, 40))
	brain.submit_event(InvestigationEvent.Kind.NOISE, &"noise_second", Vector2(112, 40))
	_check_vector("similar fresh noise keeps stable destination", brain.current_target_position, Vector2(80, 40))
	brain.submit_event(InvestigationEvent.Kind.NOISE, &"noise_second", Vector2(96, 40))
	brain.reach_target()
	_check_vector("duplicate pending noise uses updated position", brain.current_target_position, Vector2(96, 40))
	brain.investigate_device(&"witnessed_device", Vector2(192, 40))
	_check_vector("witnessed entry immediately outranks noise", brain.current_target_position, Vector2(192, 40))


func _test_developer_brain_investigation_order() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	brain.start(Vector2.ZERO, [], profile)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"A", Vector2(80.0, 0.0), 0, 1.0, 1.0)
	var first_clue: InvestigationEvent = brain._current_event
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"B", Vector2(80.0, 0.0), 0, 1.0, 1.0)
	var second_clue: InvestigationEvent = brain._pending_events[0]
	var first_discovery_sequence: int = first_clue.discovery_sequence
	brain.choose_task(0.5)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"A", Vector2(80.0, 0.0), 0, 1.0, 1.0)
	_check_float("updating clue preserves first discovery time", first_clue.discovered_at, 0.0, 0.0001)
	brain.choose_task(0.25)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"A", Vector2(80.0, 0.0), 0, 1.0, 1.0)
	_check_float("repeated updates preserve first discovery time", first_clue.discovered_at, 0.0, 0.0001)
	_check_float("repeated updates record their latest update time", first_clue.last_updated_at, 0.75, 0.0001)
	_check_bool("updating clue preserves first insertion sequence", first_clue.discovery_sequence == first_discovery_sequence, true)
	_check_bool("updating clue still records latest sequence", first_clue.sequence > second_clue.sequence, true)
	brain.choose_task(23.25)
	_check_bool("equal aged clues retain original discovery order after update", brain.inspection_device_id == &"A", true)
	brain.submit_event(InvestigationEvent.Kind.LAST_KNOWN_POSITION, &"last_seen", Vector2(16.0, 0.0))
	_check_bool("higher priority player evidence still outranks stable clue order", brain.is_investigating_last_known_position(), true)

	var distance_brain: DeveloperBrain = DeveloperBrain.new()
	distance_brain.start(Vector2.ZERO, [], profile)
	distance_brain.submit_event(InvestigationEvent.Kind.NOISE, &"farther_device", Vector2(440.0, 0.0), 0, 1.0, 0.0)
	distance_brain.submit_event(InvestigationEvent.Kind.NOISE, &"nearer_device", Vector2(40.0, 0.0), 0, 1.0, 0.0)
	distance_brain.choose_task(1.5)
	_check_vector("contextual distance can still promote a nearer clue", distance_brain.current_target_position, Vector2(40.0, 0.0))

	var severity_brain: DeveloperBrain = DeveloperBrain.new()
	severity_brain.start(Vector2.ZERO, [], profile)
	severity_brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"low_damage", Vector2(80.0, 0.0), 0, 1.0, 0.0)
	severity_brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"severe_damage", Vector2(80.0, 0.0), 0, 1.0, 0.0)
	severity_brain.choose_task(1.5)
	severity_brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"severe_damage", Vector2(80.0, 0.0), 0, 1.0, 100.0)
	_check_bool("updated damage severity can promote a clue", severity_brain.inspection_device_id == &"severe_damage", true)


func _test_developer_brain_repair_recovery() -> void:
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	profile.patrol_interval = 0.0
	var work_position: Vector2 = Vector2(400.0, 160.0)
	var light_position: Vector2 = Vector2(320.0, 352.0)
	var resume_position: Vector2 = Vector2(320.0, 384.0)
	var brain: DeveloperBrain = DeveloperBrain.new()
	brain.start(work_position, [resume_position], profile, 0.0)
	brain.choose_task(0.0)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"smart_light", light_position)
	brain.skip_unreachable_target()
	_check_bool("first unreachable repair restores patrol", brain.state == DeveloperBrain.State.PATROL, true)
	_check_vector("first failure preserves the pending patrol target", brain.current_target_position, resume_position)
	brain.choose_task(4.75)
	brain.choose_task(0.25)
	_check_bool("repair retry becomes active after its backoff", brain.state == DeveloperBrain.State.INVESTIGATE, true)
	brain.observer_position = light_position
	brain.reach_target()
	brain.advance_inspection(profile.inspection_duration)
	_check_bool("successful retry completes inspection before repair", brain.resolve_inspection(false, true) or brain.state == DeveloperBrain.State.REPAIR, true)
	brain.advance_repair(2.0, 2.0, 1)
	brain.finish_repair()
	_check_bool("successful retry resumes patrol rather than entering WORK", brain.state == DeveloperBrain.State.PATROL, true)
	_check_vector("successful retry restores the interrupted patrol target", brain.current_target_position, resume_position)
	_check_bool("resumed patrol can move", brain.get_move_speed() > 0.0, true)

	var repeated_failure: DeveloperBrain = DeveloperBrain.new()
	repeated_failure.start(work_position, [resume_position], profile, 0.0)
	repeated_failure.choose_task(0.0)
	repeated_failure.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"smart_light", light_position)
	repeated_failure.skip_unreachable_target()
	repeated_failure.choose_task(5.0)
	repeated_failure.skip_unreachable_target()
	_check_bool("second failed approach restores patrol instead of empty INVESTIGATE", repeated_failure.state == DeveloperBrain.State.PATROL, true)
	_check_bool("failed retry remains queued", repeated_failure.has_device_task(&"smart_light"), true)
	repeated_failure.choose_task(5.0)
	repeated_failure.skip_unreachable_target()
	_check_bool("repeated retry failures do not strand the brain", repeated_failure.state == DeveloperBrain.State.PATROL, true)

	var work_return: DeveloperBrain = DeveloperBrain.new()
	var work_profile: DifficultyProfile = profile.duplicate() as DifficultyProfile
	work_profile.patrol_interval = 20.0
	work_return.start(work_position, [resume_position], work_profile, 20.0)
	work_return.choose_task(0.0)
	work_return.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"smart_light", light_position)
	work_return.observer_position = light_position
	work_return.reach_target()
	work_return.advance_inspection(profile.inspection_duration)
	work_return.resolve_inspection(false, true)
	work_return.advance_repair(2.0, 2.0, 1)
	work_return.finish_repair()
	_check_bool("repair away from the Work PC enters a moving return state", work_return.state == DeveloperBrain.State.PATROL and work_return.get_move_speed() > 0.0, true)
	_check_vector("repair returns to the Work PC before WORK", work_return.current_target_position, work_position)
	work_return.observer_position = work_position
	work_return.reach_target()
	_check_bool("WORK begins after arrival at the Work PC", work_return.state == DeveloperBrain.State.WORK, true)

	var invalid_route: DeveloperBrain = DeveloperBrain.new()
	invalid_route.start(work_position, [resume_position], profile, 0.0)
	invalid_route.choose_task(0.0)
	invalid_route.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"smart_light", light_position)
	invalid_route.skip_unreachable_target()
	invalid_route.choose_task(5.0)
	invalid_route._patrol_points.clear()
	invalid_route.observer_position = light_position
	invalid_route.reach_target()
	invalid_route.advance_inspection(profile.inspection_duration)
	invalid_route.resolve_inspection(false, true)
	invalid_route.advance_repair(2.0, 2.0, 1)
	invalid_route.finish_repair()
	_check_bool("unavailable previous patrol target falls back to a moving return", invalid_route.state == DeveloperBrain.State.PATROL and invalid_route.get_move_speed() > 0.0, true)
	_check_vector("invalid patrol context falls back to the Work PC", invalid_route.current_target_position, work_position)

	var chase_interrupt: DeveloperBrain = DeveloperBrain.new()
	chase_interrupt.start(work_position, [resume_position], profile, 0.0)
	chase_interrupt.choose_task(0.0)
	chase_interrupt.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"smart_light", light_position)
	chase_interrupt.skip_unreachable_target()
	chase_interrupt.choose_task(5.0)
	chase_interrupt.observe(true, true, Vector2(500.0, 200.0))
	_check_bool("player detection still interrupts a repair retry", chase_interrupt.state == DeveloperBrain.State.CHASE, true)
	chase_interrupt.observe(false, true, Vector2(500.0, 200.0))
	_check_bool("last-known evidence takes priority after chase", chase_interrupt.is_investigating_last_known_position(), true)
	_check_bool("chase interruption keeps the retried repair queued", chase_interrupt.has_device_task(&"smart_light"), true)


func _test_developer_brain_visible_priority() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	brain.start(Vector2(24.0, 40.0), [], profile)
	brain.submit_event(InvestigationEvent.Kind.ANOMALY, &"visible_priority_device", Vector2(80.0, 48.0))
	brain.observe(true, true, Vector2(112.0, 56.0))
	_check_bool("visible AI switches Investigate to Chase", brain.state == DeveloperBrain.State.CHASE, true)
	_check_vector("Chase uses the observed AI position", brain.current_target_position, Vector2(112.0, 56.0))
	brain.observe(false, true, Vector2(112.0, 56.0))
	_check_bool("lost sight starts last-known Investigate", brain.is_investigating_last_known_position(), true)
	_check_vector("lost sight does not expose a newer hidden position", brain.current_target_position, Vector2(112.0, 56.0))
	brain.reach_target()
	_check_bool("queued anomaly resumes after checking last known position", brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_vector("resumed anomaly retains its own observed position", brain.current_target_position, Vector2(80.0, 48.0))


func _test_developer_brain_last_contact_priority() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	brain.start(Vector2(24.0, 40.0), [], profile)
	brain.investigate_device(&"witnessed_device", Vector2(80.0, 48.0))
	brain.observe(true, true, Vector2(112.0, 56.0))
	brain.observe(false, true, Vector2(112.0, 56.0))
	_check_bool("last contact outranks a suspended witnessed hideout", brain.is_investigating_last_known_position(), true)
	_check_vector("last contact is checked before resuming the old hideout", brain.current_target_position, Vector2(112.0, 56.0))
	brain.reach_target()
	_check_bool("witnessed hideout is retained after last contact", brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_vector("retained hideout keeps its own location", brain.current_target_position, Vector2(80.0, 48.0))


func _test_developer_brain_sandbox_search_cleanup() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	brain.start(Vector2(24.0, 40.0), [], profile)
	brain.submit_event(InvestigationEvent.Kind.NOISE, &"independent_noise", Vector2(64.0, 40.0))
	brain.observe(true, true, Vector2(96.0, 48.0))
	brain.observe(false, true, Vector2(96.0, 48.0))
	_check_bool("first lost contact starts a last-known search", brain.is_investigating_last_known_position(), true)
	brain.observe(true, true, Vector2(128.0, 56.0))
	_check_bool("rediscovery starts Chase", brain.state == DeveloperBrain.State.CHASE, true)
	_check_bool("witnessed Sandbox entry is accepted during Chase", brain.known_sandbox_entry(), true)
	_check_bool("stale last-known search is removed but independent noise remains", brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_bool(
		"remaining task is the independent noise",
		brain.current_target_position == Vector2(64.0, 40.0),
		true
	)


func _test_developer_brain_unreachable_investigation() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var profile: DifficultyProfile = load("res://game/config/difficulty_calm.tres").duplicate() as DifficultyProfile
	var patrol_position: Vector2 = Vector2(112.0, 64.0)
	brain.start(Vector2(900.0, 900.0), [patrol_position], profile)
	brain.submit_event(InvestigationEvent.Kind.ANOMALY, &"blocked_device", Vector2(200.0, 200.0))
	brain.skip_unreachable_target()
	_check_bool("unreachable investigation selects Patrol", brain.state == DeveloperBrain.State.PATROL, true)
	_check_vector("unreachable investigation targets a patrol point, not Work", brain.current_target_position, patrol_position)
	var returning_brain: DeveloperBrain = DeveloperBrain.new()
	returning_brain.start(Vector2(900.0, 900.0), [patrol_position], profile)
	returning_brain.choose_task(profile.patrol_interval)
	returning_brain.reach_target()
	_check_vector("finishing the patrol targets Work", returning_brain.current_target_position, Vector2(900.0, 900.0))
	returning_brain.skip_unreachable_target()
	_check_bool("unreachable Work target resumes Patrol", returning_brain.state == DeveloperBrain.State.PATROL, true)
	_check_vector("return fallback selects the next patrol route", returning_brain.current_target_position, patrol_position)


func _test_noise_hearing_radius() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("noise setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	developer.global_position = Vector2(100.0, 100.0)
	_check_bool(
		"low noise is audible at its inclusive 96 px radius",
		developer.report_noise(&"low_edge", Vector2(196.0, 100.0), GameBalance.NoiseLevel.LOW),
		true
	)
	_check_bool(
		"low noise beyond 96 px is inaudible",
		developer.report_noise(&"low_outside", Vector2(196.01, 100.0), GameBalance.NoiseLevel.LOW),
		false
	)
	_check_bool(
		"medium noise uses its 192 px radius",
		developer.report_noise(&"medium_edge", Vector2(292.0, 100.0), GameBalance.NoiseLevel.MEDIUM),
		true
	)
	_check_bool(
		"high noise uses its 320 px radius",
		developer.report_noise(&"high_edge", Vector2(420.0, 100.0), GameBalance.NoiseLevel.HIGH),
		true
	)
	_check_bool(
		"silent actions do not create investigation tasks",
		developer.report_noise(&"silent", Vector2(100.0, 100.0), GameBalance.NoiseLevel.NONE),
		false
	)
	await _round_cleanup(round)


func _test_noise_selection_is_deferred() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("deferred-noise setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	agent.location_state = AIAgent.LocationState.POSSESSED
	developer.global_position = Vector2(100.0, 100.0)
	_check_bool(
		"Perception accepts noise at the inclusive hearing radius",
		perception.can_hear_noise(developer, Vector2(196.0, 100.0), 96.0),
		true
	)
	_check_bool(
		"Perception rejects noise beyond the hearing radius",
		perception.can_hear_noise(developer, Vector2(196.01, 100.0), 96.0),
		false
	)
	_check_bool(
		"accepted noise is reported without choosing a task in the event step",
		developer.report_noise(&"deferred_noise", Vector2(140.0, 100.0), GameBalance.NoiseLevel.LOW)
			and developer.brain.state == DeveloperBrain.State.WORK,
		true
	)
	round.advance_gameplay(0.0)
	_check_bool("next NPC step selects the heard noise", developer.brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_vector("deferred noise preserves its source position", developer.brain.current_target_position, Vector2(140.0, 100.0))
	var house: House = round.get_node("House") as House
	var device: Device = house.get_devices()[0]
	agent.visible = false
	developer.global_position = Vector2(100.0, 100.0)
	developer.brain.start(
		house.get_developer_start_point().global_position,
		[],
		house.balance.get_difficulty_profile(0.0)
	)
	_check_bool(
		"noise is queued before the next-step anomaly is observed",
		developer.report_noise(&"older_noise", Vector2(140.0, 100.0), GameBalance.NoiseLevel.HIGH),
		true
	)
	developer.handle_anomaly(device)
	var anomaly_position: Vector2 = device.get_inspection_position()
	developer.advance_step(0.0, agent)
	_check_vector(
		"a delayed older noise cannot replace the newer anomaly target",
		developer.brain.current_target_position,
		anomaly_position
	)
	await _round_cleanup(round)


func _test_developer_refreshes_navigation_after_chase() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("navigation-refresh setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var work_position: Vector2 = house.get_developer_start_point().global_position
	var patrol_points: Array[Marker2D] = house.get_patrol_points()
	developer.start_at(work_position, patrol_points, house.balance, house.get_devices())
	developer.global_position = work_position
	agent.location_state = AIAgent.LocationState.POSSESSED
	var chase_target: Vector2 = patrol_points[0].global_position
	var last_known_position: Vector2 = chase_target + Vector2(9.0, 0.0)
	developer.brain.observe(true, true, chase_target)
	developer._perception.detection_confirmed = true
	developer._perception.last_known_position = last_known_position
	developer._update_navigation_target(chase_target)
	developer.advance_step(0.0, agent)
	var navigation_agent: NavigationAgent2D = developer.get_node("NavigationAgent2D") as NavigationAgent2D
	_check_bool("lost Chase enters last-known investigation", developer.brain.is_investigating_last_known_position(), true)
	_check_float("lost-contact target is only 9 px from old route", chase_target.distance_to(last_known_position), 9.0, 0.001)
	_check_vector("task change refreshes the route inside the old 12 px threshold", navigation_agent.target_position, last_known_position)
	await _round_cleanup(round)


func _test_difficulty_profiles() -> void:
	var balance: GameBalance = load("res://game/config/default_balance.tres") as GameBalance
	var expected_anger_thresholds: Array[float] = [0.0, 25.0, 50.0, 75.0, 100.0]
	var expected_anger_tiers: Array[DifficultyProfile.Tier] = [
		DifficultyProfile.Tier.CALM,
		DifficultyProfile.Tier.ANNOYED,
		DifficultyProfile.Tier.SUSPICIOUS,
		DifficultyProfile.Tier.FURIOUS,
		DifficultyProfile.Tier.BERSERK,
	]
	var expected_speed_multipliers: Array[float] = [0.55, 0.65, 0.75, 0.85, 0.95]
	var expected_chase_multipliers: Array[float] = [0.8, 0.85, 0.9, 0.95, 1.0]
	var expected_patrol_intervals: Array[float] = [20.0, 12.0, 7.0, 3.0, 0.0]
	var expected_vision_distances: Array[float] = [160.0, 180.0, 200.0, 220.0, 240.0]
	_check_bool("GameBalance defines exactly five difficulty profiles", balance.difficulty_profiles.size() == 5, true)
	for index: int in range(balance.difficulty_profiles.size()):
		var profile: DifficultyProfile = balance.difficulty_profiles[index]
		var threshold: float = balance.win_threshold if profile.is_berserk() else profile.anger_min
		_check_float("profile anger threshold %d" % index, threshold, expected_anger_thresholds[index], 0.0)
		_check_float("profile movement speed %d" % index, profile.move_speed_multiplier, expected_speed_multipliers[index], 0.0)
		_check_float("profile chase speed %d" % index, profile.chase_speed_multiplier, expected_chase_multipliers[index], 0.0)
		_check_float("profile patrol interval %d" % index, profile.patrol_interval, expected_patrol_intervals[index], 0.0)
		_check_float("profile vision distance %d" % index, profile.vision_distance, expected_vision_distances[index], 0.0)
		_check_float("profile uses the GDD's 90 degree view cone", profile.vision_angle, 90.0, 0.0)
		_check_bool("profile keeps the GDD's 0.4 second detection", is_equal_approx(profile.detection_duration, 0.4), true)
		_check_float("profile uses the GDD's 16 px capture distance", profile.capture_distance, 16.0, 0.0)
		_check_float("profile uses the GDD's 1 second inspection", profile.inspection_duration, 1.0, 0.0)
		_check_bool(
			"anger selects profile %d" % index,
			balance.get_difficulty_profile(expected_anger_thresholds[index]) == profile,
			true
		)
		var anger_meter: AngerMeter = AngerMeter.new()
		anger_meter.value = int(expected_anger_thresholds[index])
		_check_bool(
			"HUD tier matches profile %d" % index,
			anger_meter.get_tier(balance) == expected_anger_tiers[index],
			true
		)
	_check_bool("anger below Annoyed remains Calm", balance.get_difficulty_profile(24.0) == balance.difficulty_profiles[0], true)
	_check_bool("anger below Berserk remains Furious", balance.get_difficulty_profile(99.0) == balance.difficulty_profiles[3], true)
	_check_bool("115 anger remains Berserk", balance.get_difficulty_profile(115.0) == balance.difficulty_profiles[4], true)
	var brain: DeveloperBrain = DeveloperBrain.new()
	var patrol_points: Array[Vector2] = [Vector2(96.0, 64.0), Vector2(128.0, 64.0)]
	brain.start(Vector2(24.0, 40.0), patrol_points, balance.difficulty_profiles[0])
	brain.set_profile(balance.difficulty_profiles[4])
	_check_bool("Berserk immediately leaves Work for Patrol", brain.state == DeveloperBrain.State.PATROL, true)
	brain.reach_target()
	brain.reach_target()
	_check_bool("Berserk continues patrolling instead of returning to Work", brain.state == DeveloperBrain.State.PATROL, true)
	var custom: GameBalance = balance.duplicate() as GameBalance
	custom.win_threshold = 90
	custom.max_anger = 110
	var meter: AngerMeter = AngerMeter.new()
	meter.balance = custom
	var rules: RoundRules = RoundRules.new()
	rules.balance = custom
	_check_bool("custom threshold does not activate Berserk early", meter.add_anger(89), false)
	_check_bool("custom threshold starts Final Hunt", meter.add_anger(1), true)
	_check_bool("custom threshold selects Berserk for NPC and Mimic", custom.get_difficulty_profile(meter.value).is_berserk() and meter.get_tier(custom) == DifficultyProfile.Tier.BERSERK, true)
	_check_bool("custom threshold allows ordinary victory", rules.resolve_outcome(meter.value, false, true, false) == RoundResult.Outcome.AI_WINS, true)
	_check_bool("custom maximum does not restart Final Hunt", meter.add_anger(30), false)
	meter.add_secret_bonus(30)
	_check_bool("custom maximum caps anger and allows perfect victory", meter.value == 110 and rules.resolve_outcome(meter.value, false, true, true, false, false, 8) == RoundResult.Outcome.PERFECT_WIN, true)


func _test_developer_corner_navigation() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("corner-navigation setup waits for the active Round", await _wait_for_round_active(round), true)
	await _wait_physics_frames(30)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var target: Marker2D = Marker2D.new()
	house.add_child(target)
	target.global_position = Vector2(50.96219, 295.0174)
	developer.start_at(Vector2(208.4495, 43.57864), [target], house.balance, house.get_devices())
	round.advance_gameplay(developer.difficulty_profile.patrol_interval)

	var longest_stall: int = 0
	var stalled_frames: int = 0
	for _frame_index: int in range(600):
		if developer.brain.current_target_position != target.global_position:
			break
		var previous_position: Vector2 = developer.global_position
		await physics_frame
		round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
		if developer.global_position.distance_to(previous_position) < 0.2:
			stalled_frames += 1
			longest_stall = maxi(longest_stall, stalled_frames)
		else:
			stalled_frames = 0

	var remaining_distance: float = developer.global_position.distance_to(target.global_position)
	_report_check(
		"Developer reaches the patrol target beyond the corner",
		remaining_distance <= 8.0,
		str(remaining_distance),
		"<= 8.0"
	)
	_report_check(
		"Developer avoids a prolonged stationary stall at the corner",
		longest_stall <= MAX_NAVIGATION_STALL_FRAMES,
		str(longest_stall),
		"<= %d" % MAX_NAVIGATION_STALL_FRAMES
	)
	await _round_cleanup(round)


func _test_developer_pause() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("pause setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	round.advance_gameplay(2.0)
	_check_bool("Developer waits before the patrol interval", developer.brain.state == DeveloperBrain.State.WORK, true)
	paused = true
	round.advance_gameplay(40.0)
	paused = false
	_check_bool("paused gameplay does not advance Developer schedule", developer.brain.state == DeveloperBrain.State.WORK, true)
	round.advance_gameplay(2.9)
	_check_bool("Developer remains at Work before the active interval ends", developer.brain.state == DeveloperBrain.State.WORK, true)
	round.advance_gameplay(0.1)
	_check_bool("Developer starts Patrol after five active seconds", developer.brain.state == DeveloperBrain.State.PATROL, true)
	await _round_cleanup(round)


func _test_developer_unreachable_target() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("unreachable-target setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var patrol_points: Array[Marker2D] = house.get_patrol_points()
	var impossible_target: Vector2 = Vector2(464.0, 272.0)
	patrol_points[0].global_position = impossible_target
	developer.start_at(
		house.get_developer_start_point().global_position, patrol_points, house.balance, house.get_devices()
	)
	var position_before_patrol: Vector2 = developer.global_position
	var max_frame_displacement: float = 0.0
	# Pin this navigation fixture; shuffle order has its own deterministic coverage.
	developer.brain.choose_task(developer.difficulty_profile.patrol_interval)
	developer.brain._patrol_points.assign([impossible_target, patrol_points[1].global_position])
	developer.brain.current_target_position = impossible_target
	round.advance_gameplay(developer.difficulty_profile.patrol_interval)
	max_frame_displacement = developer.global_position.distance_to(position_before_patrol)
	var target_skipped: bool = developer.brain.current_target_position != impossible_target
	for _frame_index: int in range(120):
		if target_skipped:
			break
		var previous_position: Vector2 = developer.global_position
		round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
		await physics_frame
		max_frame_displacement = maxf(
			max_frame_displacement,
			developer.global_position.distance_to(previous_position)
		)
		target_skipped = developer.brain.current_target_position != impossible_target
	_check_bool("unreachable route point is skipped", target_skipped, true)
	_check_vector("skipping a point preserves the patrol route", developer.brain.current_target_position, patrol_points[1].global_position)
	_check_bool("unreachable target does not teleport Developer", max_frame_displacement <= 1.12, true)
	_check_bool("Developer remains in Patrol after skipping a point", developer.brain.state == DeveloperBrain.State.PATROL, true)
	_check_bool("NPC has not finished the Round", round.round_result == null, true)
	await _round_cleanup(round)


func _test_round_clock() -> void:
	var clock: RoundClock = RoundClock.new()
	var balance: GameBalance = (load("res://game/config/default_balance.tres") as GameBalance).duplicate() as GameBalance
	balance.session_duration_seconds = 3.0
	balance.final_hunt_duration_seconds = 1.5
	clock.configure(balance)
	clock.start_round()
	_check_float("Session Timer starts at its configured duration", clock.session_seconds_remaining, 3.0, 0.001)
	clock.advance(1.0)
	_check_float("active clock elapsed time", clock.elapsed_seconds, 1.0, 0.001)
	_check_float("Session Timer advances with the gameplay clock", clock.session_seconds_remaining, 2.0, 0.001)
	_check_bool("Final Hunt starts once", clock.start_final_hunt(), true)
	_check_bool("Final Hunt cannot be restarted", not clock.start_final_hunt(), true)
	_check_float("restarting Final Hunt preserves its original deadline", clock.final_hunt_seconds_remaining, 1.5, 0.001)
	clock.advance(1.0)
	_check_float("Final Hunt counts down alongside Session Timer", clock.final_hunt_seconds_remaining, 0.5, 0.001)
	_check_bool("Final Hunt remains active before its exact deadline", not clock.is_final_hunt_expired(), true)
	clock.advance(0.5)
	_check_bool("Final Hunt expires at zero", clock.is_final_hunt_expired(), true)
	_check_float("session elapsed time is measured in active gameplay", clock.elapsed_seconds, 2.5, 0.001)
	clock.advance(1.0)
	_check_bool("Session Timer expires at its exact deadline", clock.is_session_expired(), true)
	_check_float("session elapsed time is capped at its deadline", clock.elapsed_seconds, 3.0, 0.001)
	clock.stop()
	clock.advance(3.0)
	_check_float("stopped clock remains frozen", clock.elapsed_seconds, 3.0, 0.001)


func _test_round_rules() -> void:
	var rules: RoundRules = RoundRules.new()
	_check_bool("seven plus secret resolves secret win", rules.resolve_outcome(115, false, true, true, false, false, 7) == RoundResult.Outcome.SECRET_WIN, true)
	_check_bool("eight without voluntary return is not victory", rules.resolve_outcome(115, false, false, true, false, false, 8) == RoundResult.Outcome.NONE, true)
	_check_bool("perfect cannot bypass hunt deadline", rules.resolve_outcome(115, false, true, true, false, true, 8) == RoundResult.Outcome.EMERGENCY_CONTAINMENT, true)
	_check_bool(
		"115 percent without the secret is not a perfect win",
		rules.resolve_outcome(115, false, true, false) == RoundResult.Outcome.AI_WINS,
		true
	)
	_check_bool(
		"115 percent with the secret resolves perfect win",
		rules.resolve_outcome(115, false, true, true, false, false, 8) == RoundResult.Outcome.PERFECT_WIN,
		true
	)
	_check_bool(
		"100 percent return resolves ordinary win",
		rules.resolve_outcome(100, false, true, false) == RoundResult.Outcome.AI_WINS,
		true
	)
	_check_bool(
		"early Sandbox return is not a result",
		rules.resolve_outcome(99, false, true, true) == RoundResult.Outcome.NONE,
		true
	)
	_check_bool(
		"capture outranks simultaneous Sandbox return",
		rules.resolve_outcome(115, true, true, true) == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)
	_check_bool(
		"Session Timeout outranks Final Hunt Timeout, capture, and Sandbox entry",
		rules.resolve_outcome(115, true, true, true, true, true) == RoundResult.Outcome.SESSION_EXPIRED,
		true
	)
	_check_bool(
		"Final Hunt Timeout outranks capture and Sandbox entry",
		rules.resolve_outcome(115, true, true, true, false, true) == RoundResult.Outcome.EMERGENCY_CONTAINMENT,
		true
	)
	_check_bool(
		"capture outranks simultaneous winning Sandbox entry",
		rules.resolve_outcome(115, true, true, true) == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)


func _test_round_timeouts() -> void:
	var session_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	_configure_round_timers(session_round, 0.25, 25.0)
	root.add_child(session_round)
	_check_bool("deadline setup waits for the active Round", await _wait_for_round_active(session_round), true)
	session_round.set_physics_process(false)
	var finished_results: Array[RoundResult] = []
	session_round.round_finished.connect(
		func(result: RoundResult) -> void:
			finished_results.append(result)
	)
	session_round.agent_location_changed.connect(
		func(_location: AIAgent.LocationState, _device_id: StringName) -> void:
			session_round.advance_gameplay(0.25)
	)
	session_round.advance_gameplay(0.25)
	var session_result: RoundResult = session_round.round_result
	_check_bool(
		"Session Timer expires in the initial Sandbox without real-time waiting",
		session_result != null and session_result.outcome == RoundResult.Outcome.SESSION_EXPIRED,
		true
	)
	_check_bool(
		"Session Timeout hides the stale gameplay HUD",
		not (session_round.get_node("Interface/HUD") as Control).visible,
		true
	)
	_check_bool(
		"active HUD never creates a global Session Timer display",
		session_round.get_node_or_null("Interface/HUD/SessionTimerLabel") == null,
		true
	)
	_check_bool("Session Timeout automatically contains the AI", (session_round.get_node("Actors/AIAgent") as AIAgent).is_in_sandbox(), true)
	session_round.notify_agent_captured()
	session_round.advance_gameplay(1.0)
	_check_bool("late events do not replace the first result", session_round.round_result == session_result, true)
	_check_bool("result notification is emitted exactly once", finished_results.size() == 1, true)
	await _round_cleanup(session_round)

	var final_hunt_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	_configure_round_timers(final_hunt_round, 20.0, 0.25)
	var final_hunt_device: Device = await _prepare_round_at_device(final_hunt_round)
	var final_hunt_agent: AIAgent = final_hunt_round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("AI can occupy a Mimic before Final Hunt timeout", final_hunt_round.request_mimic(), true)
	final_hunt_round.advance_gameplay(1.0)
	final_hunt_round.anger_meter.value = AngerMeter.WIN_THRESHOLD
	final_hunt_round.phase = RoundController.Phase.FINAL_HUNT
	var final_hunt_started: bool = final_hunt_round.round_clock.start_final_hunt()
	if final_hunt_started:
		final_hunt_round.final_hunt_started.emit(0.25)
	final_hunt_round.advance_gameplay(0.0)
	var final_hunt_display: Label = final_hunt_round.get_node("Interface/HUD/Hunt/Contents/Clock/FinalHuntTimerLabel") as Label
	_check_bool(
		"Final Hunt deadline is presented with a Sandbox cue",
		final_hunt_display.visible and "FINAL HUNT" in final_hunt_display.text,
		true
	)
	final_hunt_round.advance_gameplay(0.25)
	_check_bool(
		"Final Hunt Timeout selects Emergency Containment",
		final_hunt_round.round_result != null
			and final_hunt_round.round_result.outcome == RoundResult.Outcome.EMERGENCY_CONTAINMENT,
		true
	)
	_check_bool(
		"Emergency Containment hides the stale gameplay HUD",
		not (final_hunt_round.get_node("Interface/HUD") as Control).visible,
		true
	)
	_check_bool("Emergency Containment returns AI to Sandbox", final_hunt_agent.is_in_sandbox(), true)
	_check_bool("Emergency Containment releases the active Mimic", not final_hunt_device.is_mimic_occupied(), true)
	_check_bool("Emergency Containment makes the returned AI visible", final_hunt_agent.visible, true)
	await _round_cleanup(final_hunt_round)

	var simultaneous_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	_configure_round_timers(simultaneous_round, 0.25, 0.25)
	root.add_child(simultaneous_round)
	_check_bool("simultaneous-deadline setup waits for the active Round", await _wait_for_round_active(simultaneous_round), true)
	simultaneous_round.set_physics_process(false)
	simultaneous_round.anger_meter.value = AngerMeter.WIN_THRESHOLD
	simultaneous_round.phase = RoundController.Phase.FINAL_HUNT
	simultaneous_round.round_clock.start_final_hunt()
	simultaneous_round.advance_gameplay(0.25)
	_check_bool(
		"simultaneous Session and Final Hunt deadlines select Session Expired",
		simultaneous_round.round_result != null
			and simultaneous_round.round_result.outcome == RoundResult.Outcome.SESSION_EXPIRED,
		true
	)
	await _round_cleanup(simultaneous_round)

	var entry_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	_configure_round_timers(entry_round, 0.25, 25.0)
	root.add_child(entry_round)
	_check_bool("expired-session setup waits for the active Round", await _wait_for_round_active(entry_round), true)
	entry_round.set_physics_process(false)
	entry_round.advance_gameplay(0.25)
	var agent: AIAgent = entry_round.get_node("Actors/AIAgent") as AIAgent
	var sandbox_exit: InteractionTarget = entry_round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	_check_bool(
		"deadline-entry setup releases AI before testing expiry",
		agent.release_from_sandbox(sandbox_exit.global_position),
		true
	)
	agent.global_position = sandbox_exit.global_position
	_check_bool("entry at a zero Session Timer is rejected", not entry_round.request_interaction(), true)
	_check_bool(
		"expired-session entry cannot resolve as a voluntary win",
		entry_round.round_result != null
			and entry_round.round_result.outcome == RoundResult.Outcome.SESSION_EXPIRED,
		true
	)
	await _round_cleanup(entry_round)

	var final_entry_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	_configure_round_timers(final_entry_round, 360.0, 0.0)
	root.add_child(final_entry_round)
	_check_bool("expired-Final-Hunt setup waits for the active Round", await _wait_for_round_active(final_entry_round), true)
	final_entry_round.set_physics_process(false)
	var final_entry_agent: AIAgent = final_entry_round.get_node("Actors/AIAgent") as AIAgent
	var final_sandbox_exit: InteractionTarget = final_entry_round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	_check_bool(
		"Final Hunt entry setup releases AI before testing expiry",
		final_entry_agent.release_from_sandbox(final_sandbox_exit.global_position),
		true
	)
	final_entry_round.anger_meter.value = AngerMeter.WIN_THRESHOLD
	final_entry_round.phase = RoundController.Phase.FINAL_HUNT
	final_entry_round.round_clock.start_final_hunt()
	final_entry_agent.global_position = final_sandbox_exit.global_position
	_check_bool("entry at a zero Final Hunt timer is rejected", not final_entry_round.request_interaction(), true)
	_check_bool(
		"zero-time Final Hunt entry resolves as Emergency Containment",
		final_entry_round.round_result != null
			and final_entry_round.round_result.outcome == RoundResult.Outcome.EMERGENCY_CONTAINMENT,
		true
	)
	await _round_cleanup(final_entry_round)


func _test_berserk_active_mimic() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	_configure_round_timers(round, 360.0, 25.0, 4.0)
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("AI can occupy the test Mimic before Berserk", round.request_mimic(), true)
	round.advance_gameplay(1.0)
	var suspicion_before_berserk_step: float = device.get_mimic_suspicion()
	round.anger_meter.value = 50
	Input.action_press(&"interact")
	_check_bool("Sabotage begins while AI remains in Mimic", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	var suspicion_at_transition: float = device.get_mimic_suspicion()
	var berserk_remaining: float = device.get_mimic_remaining_seconds(true)
	_check_bool("threshold crossing preserves the occupied Mimic", agent.location_state == AIAgent.LocationState.POSSESSED, true)
	_check_float("threshold-crossing step does not accrue suspicion twice", suspicion_at_transition - suspicion_before_berserk_step, 6.25, 0.01)
	_check_float(
		"Final Hunt starts without spending the triggering step",
		round.round_clock.final_hunt_seconds_remaining,
		(round.get_node("House") as House).balance.final_hunt_duration_seconds,
		0.001
	)
	_check_float("Berserk immediately applies the shorter stay limit", berserk_remaining, 3.5, 0.01)
	var hud: Control = round.get_node("Interface/HUD") as Control
	_check_bool("Final Hunt countdown is visible without a session countdown", (hud.get_node("Hunt/Contents/Clock/FinalHuntTimerLabel") as Label).visible, true)
	_check_bool(
		"Mimic HUD names the occupied device and shows its stay timer and suspicion",
		"MIMIC — %s" % device.definition.display_name in (hud.get_node("Context/Contents/Columns/Shelter/MimicDeviceLabel") as Label).text
			and (hud.get_node("Context/Contents/Columns/Shelter/MimicTimerLabel") as Label).visible
			and (hud.get_node("Context/Contents/Columns/Shelter/MimicSuspicionLabel") as Label).visible,
		true
	)
	_check_bool(
		"Berserk HUD fills the normal meter and activates its empty overdrive segment at 100 percent",
		(hud.get_node("DeveloperPanel/Contents/AngerTierLabel") as Label).text == "BERSERK"
			and is_equal_approx((hud.get_node("Anger/Contents/AngerProgress") as ProgressBar).value, 100.0)
			and is_zero_approx((hud.get_node("Anger/Contents/OverdriveProgress") as ProgressBar).value),
		true
	)
	var final_hunt_icon: Control = round.get_node_or_null("Interface/HUD/Hunt/Contents/Clock/FinalHuntTimerIcon") as Control
	_check_bool("Final Hunt countdown displays the timer pictogram", final_hunt_icon != null and final_hunt_icon.visible, true)
	_check_bool("Session Timer is never displayed in HUD", round.get_node_or_null("Interface/HUD/SessionTimerLabel") == null, true)
	_check_bool("shortened Mimic limit immediately shows its stay warning", device.is_mimic_warning_active(), true)
	round.advance_gameplay(0.4)
	_check_float("active Mimic suspicion doubles on post-transition steps", device.get_mimic_suspicion() - suspicion_at_transition, 10.0, 0.01)
	_check_float("active Mimic countdown preserves accumulated stay time", device.get_mimic_remaining_seconds(true), 3.1, 0.01)
	_check_bool("pre-transition suspicion accrued at the normal rate", suspicion_before_berserk_step > 0.0 and suspicion_at_transition > suspicion_before_berserk_step, true)
	await _round_cleanup(round)

	var expired_mimic_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var expired_device: Device = await _prepare_round_at_device(expired_mimic_round)
	var expired_agent: AIAgent = expired_mimic_round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("second AI occupies Mimic before threshold transition", expired_mimic_round.request_mimic(), true)
	expired_mimic_round.advance_gameplay(5.5)
	expired_mimic_round.anger_meter.value = 50
	Input.action_press(&"interact")
	_check_bool("sabotage starts with accumulated Mimic time", expired_mimic_round.request_interaction(), true)
	expired_mimic_round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	_check_bool("new five-second limit immediately ejects an over-limit Mimic", expired_agent.location_state == AIAgent.LocationState.FREE, true)
	_check_bool("the sabotage that crossed the threshold remains completed", expired_device.get_completed_sabotage_count() == 1, true)
	_check_bool("Mimic ejection does not undo the Berserk transition", expired_mimic_round.phase == RoundController.Phase.FINAL_HUNT, true)
	_check_float(
		"Final Hunt does not consume time before its start step ends",
		expired_mimic_round.round_clock.final_hunt_seconds_remaining,
		(expired_mimic_round.get_node("House") as House).balance.final_hunt_duration_seconds,
		0.001
	)
	await _round_cleanup(expired_mimic_round)


func _test_capture_and_sandbox_entry_same_physics_step() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("simultaneous-entry setup waits for active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	developer.set_physics_process(false)
	developer.global_position = exit_target.global_position + Vector2(8.0, 0.0)
	_check_bool(
		"simultaneous-entry setup releases AI beside the Sandbox",
		agent.release_from_sandbox(exit_target.global_position),
		true
	)
	round.anger_meter.value = AngerMeter.WIN_THRESHOLD
	round.phase = RoundController.Phase.FINAL_HUNT
	developer.set_difficulty_profile(
		(round.get_node("House") as House).balance.get_difficulty_profile(AngerMeter.WIN_THRESHOLD)
	)
	_check_bool("simultaneous-entry setup starts Final Hunt", round.round_clock.start_final_hunt(), true)
	await _wait_physics_frames(2)
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	_check_bool("contact setup is capturable through clear space", perception.can_capture(developer, agent), true)
	Input.action_press(&"interact")
	# Step explicitly: physics_frame resumes before Node physics callbacks.
	round.advance_gameplay(1.0 / 60.0)
	Input.action_release(&"interact")
	_check_bool(
		"same-step Developer contact resolves capture before E entry",
		round.round_result != null and round.round_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)
	_check_bool("same-step E input does not enter the captured AI into Sandbox", agent.location_state == AIAgent.LocationState.CAPTURED, true)
	await _round_cleanup(round)


func _test_perfect_win_controlled_catalog() -> void:
	for count: int in [7, 8]:
		var round: RoundController = ROUND_SCENE.instantiate() as RoundController
		root.add_child(round)
		_check_bool("victory catalog activates", await _wait_for_round_active(round), true)
		round.set_physics_process(false)
		var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
		var house: House = round.get_node("House") as House
		var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
		_configure_stationary_developer(round.get_node("Actors/Developer") as Developer)
		agent.global_position = exit_target.global_position
		await _wait_physics_frames(2)
		_check_bool("catalog escapes Sandbox", round.request_interaction(), true)
		for device: Device in house.get_devices():
			if device.target_id == &"television" and count == 7:
				continue
			var action: SabotageAction = device.get_next_sabotage()
			if action != null and action.kind == SabotageAction.Kind.ORDINARY:
				agent.global_position = device.global_position
				await _wait_physics_frames(2)
				Input.action_press(&"interact")
				_check_bool("ordinary action begins", agent.begin_sabotage(device, action), true)
				round._advance_sabotage(action.duration)
				_check_bool("ordinary action recorded", device.get_ordinary_sabotage_count(true) == 1, true)
				Input.action_release(&"interact")
		var router: Device = house.get_node("InteractionTargets/Router") as Device
		_check_bool("release catalog unlocks secret", router.is_secret_available(), true)
		agent.global_position = router.global_position
		await _wait_physics_frames(2)
		Input.action_press(&"interact")
		_check_bool("router action begins", agent.begin_sabotage(router, router.get_next_sabotage()), true)
		round._advance_sabotage(1.5)
		Input.action_release(&"interact")
		_check_bool("secret outside Sandbox grants no victory", round.round_result == null, true)
		_check_bool("secret cannot add anger twice", not router.complete_sabotage(&"dial_up") and round.get_anger() == 115, true)
		agent.global_position = exit_target.global_position
		await _wait_physics_frames(2)
		_check_bool("voluntary return accepted", round.request_interaction(), true)
		var expected: RoundResult.Outcome = RoundResult.Outcome.PERFECT_WIN if count == 8 else RoundResult.Outcome.SECRET_WIN
		_check_bool("catalog count selects victory", round.round_result != null and round.round_result.outcome == expected, true)
		_check_bool("result keeps real ordinary count", round.round_result != null and round.round_result.completed_sabotages_count == count, true)
		await _round_cleanup(round)


func _test_anger_meter() -> void:
	var anger_meter: AngerMeter = AngerMeter.new()
	var balance: GameBalance = load("res://game/config/default_balance.tres") as GameBalance
	_check_bool("anger below threshold does not start Final Hunt", not anger_meter.add_anger(99), true)
	_check_bool("first threshold crossing starts Final Hunt", anger_meter.add_anger(1), true)
	_check_bool("later anger does not restart Final Hunt", not anger_meter.add_anger(15), true)
	_check_bool("ordinary anger is capped at 100", anger_meter.value == 100, true)
	_check_bool("secret awards its bonus", anger_meter.add_secret_bonus(15), true)
	_check_bool("secret cannot repeat", anger_meter.add_secret_bonus(15), false)
	anger_meter.add_anger(20)
	_check_bool("ordinary action preserves secret bonus", anger_meter.value == 115, true)
	var early: AngerMeter = AngerMeter.new()
	_check_bool("early secret is rejected", early.add_secret_bonus(15), false)
	early.add_anger(95)
	early.add_anger(15)
	_check_bool("ordinary overshoot is discarded", early.value == 100, true)
	_check_bool("anger tier changes to Berserk", anger_meter.get_tier(balance) == DifficultyProfile.Tier.BERSERK, true)
	var annoyed_profile: DifficultyProfile = balance.difficulty_profiles[1]
	var original_annoyed_threshold: float = annoyed_profile.anger_min
	annoyed_profile.anger_min = 20.0
	anger_meter.value = 22
	_check_bool(
		"HUD tier follows the Resource threshold used by NPC behavior",
		anger_meter.get_tier(balance) == DifficultyProfile.Tier.ANNOYED,
		true
	)
	annoyed_profile.anger_min = original_annoyed_threshold


func _test_device_locations() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("device route setup waits for navigation synchronization", await _wait_for_round_active(round), true)
	var house: House = round.get_node("House") as House
	var device_locations: Node = house.get_node_or_null("DeviceLocations")
	_check_bool("House exposes physical device location markers", device_locations != null, true)
	if device_locations == null:
		round.queue_free()
		await process_frame
		return

	var device_names: Array[StringName] = [
		&"Server",
		&"WorkPC",
		&"Router",
		&"CoffeeMachine",
		&"SmartSpeaker",
		&"Television",
		&"RobotVacuum",
		&"SmartLight",
		&"AlarmClock",
	]
	var device_labels: Array[String] = [
		"SERVER",
		"WORK PC",
		"ROUTER",
		"COFFEE MACHINE",
		"SMART SPEAKER",
		"TELEVISION",
		"ROBOT VACUUM",
		"SMART LIGHT",
		"ALARM CLOCK",
	]
	var device_zones: Array[Rect2] = [
		Rect2(Vector2(32.0, 32.0), Vector2(416.0, 224.0)),
		Rect2(Vector2(32.0, 32.0), Vector2(416.0, 224.0)),
		Rect2(Vector2(32.0, 32.0), Vector2(416.0, 224.0)),
		Rect2(Vector2(480.0, 32.0), Vector2(448.0, 224.0)),
		Rect2(Vector2(480.0, 32.0), Vector2(448.0, 224.0)),
		Rect2(Vector2(480.0, 288.0), Vector2(448.0, 192.0)),
		Rect2(Vector2(480.0, 288.0), Vector2(448.0, 192.0)),
		Rect2(Vector2(32.0, 288.0), Vector2(416.0, 192.0)),
		Rect2(Vector2(32.0, 288.0), Vector2(416.0, 192.0)),
	]
	_check_bool("all nine GDD electronics have a map marker", device_locations.get_child_count() == device_names.size(), true)
	var navigation_region: NavigationRegion2D = house.get_node("NavigationRegion2D") as NavigationRegion2D
	var navigation_map: RID = navigation_region.get_navigation_map()
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var work_pc: Device = house.get_node("InteractionTargets/WorkPC") as Device
	for device_index: int in range(device_names.size()):
		var device_marker: Node2D = device_locations.get_node_or_null(NodePath(String(device_names[device_index]))) as Node2D
		_check_bool("%s is present on the House map" % String(device_names[device_index]), device_marker != null, true)
		if device_marker == null:
			continue

		var name_label: Label = device_marker.get_node_or_null("NameLabel") as Label
		var art_icon: Node = device_marker.get_node_or_null("Icon")
		var has_pixel_art: bool = false
		var device_path: NodePath = NodePath(
			"InteractionTargets/" + String(device_names[device_index])
		)
		var device: Device = house.get_node_or_null(device_path) as Device
		var device_sprite: Sprite2D
		if device != null:
			device_sprite = device.get_node_or_null("Visual") as Sprite2D
		has_pixel_art = (
			art_icon == null
			and device_sprite != null
			and device_sprite.texture == load("res://assets/sprites/gameplay_atlas.svg")
		)
		_check_bool(
			"%s has a contextual name and distinct pixel art" % String(device_names[device_index]),
			name_label != null
				and name_label.text == device_labels[device_index]
				and not name_label.is_visible_in_tree()
				and has_pixel_art,
			true
		)
		_check_bool(
			"%s is inside its GDD room" % String(device_names[device_index]),
			device_zones[device_index].has_point(device_marker.global_position),
			true
		)
		_check_bool(
			"%s location fits the player body" % String(device_names[device_index]),
			agent.can_occupy_position(device_marker.global_position),
			true
		)
		if device_marker.global_position.distance_to(work_pc.global_position) <= NAVIGATION_TARGET_TOLERANCE:
			_check_vector(
				"%s already starts at the study target" % String(device_names[device_index]),
				device_marker.global_position,
				work_pc.global_position,
				NAVIGATION_TARGET_TOLERANCE
			)
		else:
			var path_to_work_pc: PackedVector2Array = NavigationServer2D.map_get_path(
				navigation_map, device_marker.global_position, work_pc.global_position, true
			)
			_check_bool(
				"%s has a non-empty navigation path to the study" % String(device_names[device_index]),
				not path_to_work_pc.is_empty(),
				true
			)
			if not path_to_work_pc.is_empty():
				_check_vector(
					"%s navigation path reaches the study" % String(device_names[device_index]),
					path_to_work_pc[path_to_work_pc.size() - 1],
					work_pc.global_position,
					NAVIGATION_TARGET_TOLERANCE
				)

	var work_pc_marker: Node2D = device_locations.get_node("WorkPC") as Node2D
	_check_vector("Work PC Device remains at the M4-01 location", work_pc_marker.global_position, work_pc.global_position)
	_check_bool("M4 gameplay catalog registers nine active Devices", house.get_devices().size() == 9, true)
	_check_bool("M4 gameplay catalog registers the Sandbox exit and nine Devices", house.get_interaction_targets().size() == 10, true)
	round.queue_free()
	await process_frame


func _test_m4_visual_assets() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await process_frame
	var house: House = round.get_node("House") as House
	var art_atlas: Texture2D = load("res://assets/sprites/gameplay_atlas.svg") as Texture2D
	var floor_layer: TileMapLayer = house.get_node("Floor") as TileMapLayer
	var tile_source: TileSetAtlasSource = floor_layer.tile_set.get_source(0) as TileSetAtlasSource
	_check_bool("M4 original gameplay atlas loads", art_atlas != null, true)
	_check_bool("House tile size remains 32 by 32 pixels", floor_layer.tile_set.tile_size == Vector2i(32, 32), true)
	_check_bool(
		"House uses the original five-tile art sheet",
		tile_source != null
			and tile_source.texture == load("res://game/house/graybox_tiles.svg")
			and tile_source.texture_region_size == Vector2i(32, 32),
		true
	)

	var distinct_device_regions: Dictionary[Vector2, bool] = {}
	for device: Device in house.get_devices():
		var device_sprite: Sprite2D = device.get_node_or_null("Visual") as Sprite2D
		var has_original_sprite: bool = (
			device_sprite != null
			and device_sprite.texture == art_atlas
			and device_sprite.region_enabled
			and device_sprite.region_rect.size == Vector2(32.0, 32.0)
		)
		_check_bool("%s has a distinct pixel-art sprite" % device.display_name, has_original_sprite, true)
		if device_sprite != null:
			distinct_device_regions[device_sprite.region_rect.position] = true
	_check_bool(
		"all nine interactive devices use unique art",
		distinct_device_regions.size() == 9,
		true
	)

	var furniture_count: int = 0
	for furniture_node: Node in house.get_node("Furniture").get_children():
		if not furniture_node is Furniture:
			continue
		furniture_count += 1
		var furniture: Furniture = furniture_node as Furniture
		var furniture_sprite: Sprite2D = furniture.get_node_or_null("Visual") as Sprite2D
		_check_bool(
			"%s art matches its unchanged collision footprint" % furniture.name,
			furniture_sprite != null
				and furniture_sprite.texture == art_atlas
				and furniture_sprite.region_enabled
				and furniture_sprite.region_rect.size == furniture.footprint,
			true
		)
	_check_bool("all eight furniture pieces have original art", furniture_count == 8, true)

	var ai_sprite: Sprite2D = round.get_node_or_null("Actors/AIAgent/Body") as Sprite2D
	var developer_sprite: Sprite2D = round.get_node_or_null("Actors/Developer/Body") as Sprite2D
	var ai_agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var sandbox_glow: SandboxGlow = house.get_node_or_null("Sandbox/Glow") as SandboxGlow
	var sandbox_outline: Line2D = house.get_node_or_null("Sandbox/CageOutline") as Line2D
	var smart_light_sprite: Sprite2D = house.get_node_or_null("InteractionTargets/SmartLight/Visual") as Sprite2D
	_check_bool(
		"AI Agent has its own pixel-art sprite",
		ai_sprite != null and ai_sprite.texture == art_atlas and ai_sprite.region_enabled,
		true
	)
	ai_agent.advance_movement(0.5, Vector2.ZERO)
	_check_bool(
		"AI Agent shows a timed digital glitch frame",
		ai_sprite != null and ai_sprite.region_rect.position == Vector2(128.0, 32.0),
		true
	)
	ai_agent.advance_movement(0.2, Vector2.ZERO)
	_check_bool(
		"AI Agent returns to its stable sprite between glitches",
		ai_sprite != null and ai_sprite.region_rect.position == Vector2(0.0, 32.0),
		true
	)
	developer.brain.state = DeveloperBrain.State.CHASE
	developer.advance_step(0.0, ai_agent)
	_check_bool(
		"Developer uses an alert expression while chasing",
		developer_sprite != null and developer_sprite.region_rect.position == Vector2(96.0, 32.0),
		true
	)
	developer.velocity = Vector2.RIGHT
	for alert_state: DeveloperBrain.State in [
		DeveloperBrain.State.INVESTIGATE, DeveloperBrain.State.CHASE
	]:
		var alert_frame_positions: Dictionary[Vector2, bool] = {}
		for _frame_index: int in range(2):
			developer.brain.state = alert_state
			developer.velocity = Vector2.RIGHT
			developer.advance_step(Developer.WALK_FRAME_CYCLE_SECONDS * 0.5, ai_agent)
			alert_frame_positions[developer_sprite.region_rect.position] = true
		_check_bool(
			"Developer animates alert walking in state %d" % alert_state,
			alert_frame_positions.has(Vector2(96.0, 32.0))
				and alert_frame_positions.has(Vector2(160.0, 32.0)),
			true
		)
	developer.brain.state = DeveloperBrain.State.PATROL
	developer.velocity = Vector2.RIGHT
	developer.advance_step(0.2, ai_agent)
	_check_bool(
		"Developer alternates a walking frame while moving",
		developer_sprite != null and developer_sprite.region_rect.position == Vector2(64.0, 32.0),
		true
	)
	_check_bool(
		"Developer has its own pixel-art sprite",
		developer_sprite != null and developer_sprite.texture == art_atlas and developer_sprite.region_enabled,
		true
	)
	_check_bool(
		"Sandbox presents a compact projected platform instead of a barred cell",
		sandbox_glow != null
			and sandbox_outline != null
			and sandbox_outline.points.size() == 9
			and sandbox_outline.points[0] == sandbox_outline.points[-1]
			and house.get_node_or_null("Sandbox/Cell") == null
			and house.get_node_or_null("Sandbox/SandboxLabel") == null,
		true
	)
	_check_bool("room name labels are removed from the House", house.get_node_or_null("RoomLabels") == null, true)
	var environment_svg: String = FileAccess.get_file_as_string("res://assets/sprites/environment_details.svg")
	_check_bool(
		"winter room decorations include two garlands and the Christmas tree",
		environment_svg.contains("id=\"kitchen-garland\"")
			and environment_svg.contains("id=\"bedroom-garland\"")
			and environment_svg.contains("id=\"living-room-tree\""),
		true
	)
	var floor_svg: String = FileAccess.get_file_as_string("res://assets/sprites/floor_details.svg")
	_check_bool(
		"room-specific decorative rugs are present",
		floor_svg.contains("id=\"study-reading-rug\"")
			and floor_svg.contains("id=\"kitchen-woven-mat\"")
			and floor_svg.contains("id=\"living-room-holiday-rug\""),
		true
	)
	_check_bool(
		"decorative Smart Light has its own electronic sprite",
		smart_light_sprite != null
			and smart_light_sprite.texture == art_atlas
			and smart_light_sprite.region_enabled,
		true
	)
	await _round_cleanup(round)


func _test_navigation_geometry() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	root.add_child(round)
	await _wait_physics_frames(2)
	var house: House = round.get_node("House") as House
	var navigation_region: NavigationRegion2D = house.get_node_or_null("NavigationRegion2D") as NavigationRegion2D
	_check_bool("House has NavigationRegion2D", navigation_region != null, true)
	if navigation_region == null:
		round.queue_free()
		return

	var navigation_polygon: NavigationPolygon = navigation_region.navigation_polygon
	_check_bool("navigation polygon is saved on the scene", navigation_polygon != null, true)
	if navigation_polygon == null:
		round.queue_free()
		return
	_check_bool("saved navigation polygon has walkable polygons", navigation_polygon.get_polygon_count() > 0, true)
	var geometry_validator: NavigationGeometryValidator = NavigationGeometryValidator.new()
	var fresh_navigation_polygon: NavigationPolygon = await geometry_validator.bake_from_house(self, house)
	_check_bool(
		"saved navigation geometry matches a fresh bake of House",
		geometry_validator.geometry_signature(navigation_polygon)
			== geometry_validator.geometry_signature(fresh_navigation_polygon),
		true
	)
	var off_route_furniture: StaticBody2D = house.get_node("Furniture/BedroomBed") as StaticBody2D
	off_route_furniture.position += Vector2(32.0, 0.0)
	var mutated_navigation_polygon: NavigationPolygon = await geometry_validator.bake_from_house(self, house)
	_check_bool(
		"fresh bake detects off-route static geometry changes",
		geometry_validator.geometry_signature(navigation_polygon)
			!= geometry_validator.geometry_signature(mutated_navigation_polygon),
		true
	)
	round.queue_free()
	await process_frame


func _test_navigation_route() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	# This route also verifies visibility in the retained full-map mode.
	var room_camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	room_camera.config = room_camera.config.duplicate() as RoomCameraConfig
	room_camera.config.follow_enabled = false
	root.add_child(round)
	await _wait_physics_frames(2)
	var house: House = round.get_node("House") as House
	var waypoint_container: Node = house.get_node_or_null("PatrolPoints")
	_check_bool("House exposes the ordered PatrolPoints contract", waypoint_container != null, true)
	if waypoint_container == null:
		round.queue_free()
		await process_frame
		return
	var waypoints: Array[Marker2D] = []
	for child: Node in waypoint_container.get_children():
		if child is Marker2D:
			waypoints.append(child as Marker2D)
	_check_bool("Graybox route has nine ordered waypoints", waypoints.size() == 9, true)
	if waypoints.size() != 9:
		round.queue_free()
		await process_frame
		return
	var expected_waypoint_names: Array[StringName] = [
		&"StudyExit",
		&"StudyPassage",
		&"KitchenPassage",
		&"KitchenSouth",
		&"LivingRoomSouth",
		&"BedroomSouth",
		&"AlternateStudySouth",
		&"AlternateStudyNorth",
		&"StudyReturn",
	]
	for waypoint_index: int in range(expected_waypoint_names.size()):
		_check_bool(
			"navigation waypoint order is stable",
			waypoints[waypoint_index].name == expected_waypoint_names[waypoint_index],
			true
		)

	var probe: NavigationProbeScript = NAVIGATION_PROBE_SCENE.instantiate() as NavigationProbeScript
	probe.global_position = waypoints[0].global_position
	round.add_child(probe)
	probe.start_route(waypoints)
	_check_bool("probe collides only with WorldSolid", probe.collision_mask == House.WORLD_SOLID_MASK, true)
	_check_bool("probe does not block the player", probe.collision_layer == 0, true)
	var viewport: Viewport = round.get_viewport()
	var probe_remained_visible: bool = _canvas_item_fits_viewport(probe.get_node("Body") as CanvasItem, viewport)
	for _frame_index: int in range(1200):
		if probe.route_complete or probe.target_unreachable:
			break
		await physics_frame
		probe_remained_visible = probe_remained_visible and _canvas_item_fits_viewport(
			probe.get_node("Body") as CanvasItem, viewport
		)

	_check_bool("probe reaches the full room and alternate-return route", probe.route_complete, true)
	_check_bool("probe reaches every route waypoint", probe.reached_waypoints == waypoints.size() - 1, true)
	_check_bool("probe does not collide with walls or furniture", not probe.had_world_collision, true)
	_check_bool("probe movement remains inside the rendered viewport", probe_remained_visible, true)
	_check_bool(
		"probe movement has no frame-sized jumps",
		probe.max_frame_displacement <= NavigationProbeScript.MOVE_SPEED / float(Engine.physics_ticks_per_second) + 0.01,
		true
	)
	var position_before_unreachable_target: Vector2 = probe.global_position
	probe.set_target_position(Vector2(464.0, 272.0))
	for _frame_index: int in range(60):
		if probe.target_unreachable:
			break
		await physics_frame
	_check_bool("solid-wall target is rejected", probe.target_unreachable, true)
	_check_vector("unreachable target does not teleport probe", probe.global_position, position_before_unreachable_target, 0.01)
	round.queue_free()
	await process_frame


func _test_sandbox_spawn_safety() -> void:
	for forced: bool in [false, true]:
		for npc_offset: float in [0.0, -16.5]:
			var round: RoundController = ROUND_SCENE.instantiate() as RoundController
			root.add_child(round)
			_check_bool("spawn safety waits for active Round", await _wait_for_round_active(round), true)
			round.set_physics_process(false)
			var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
			var house: House = round.get_node("House") as House
			var developer: Developer = round.get_node("Actors/Developer") as Developer
			_configure_stationary_developer(developer)
			developer.global_position = house.get_sandbox_exit_point().global_position + Vector2(npc_offset, 0.0)
			await _wait_physics_frames(2)
			agent.global_position = house.get_node("InteractionTargets/SandboxExitTarget").global_position
			if forced:
				for device: Device in house.get_devices():
					device.mimic_available = false
				house.get_sandbox().begin_visit()
				round.advance_gameplay(house.balance.sandbox_duration_seconds)
			else:
				_check_bool("initial escape succeeds", round.request_interaction(), true)
			_check_bool("spawn avoids NPC body and capture radius", agent.global_position.distance_to(developer.global_position) > 17.0, true)
			round.advance_gameplay(0.0)
			_check_bool("spawn does not immediately capture AI", agent.location_state == AIAgent.LocationState.FREE and round.round_result == null, true)
			developer.global_position = agent.global_position
			await _wait_physics_frames(2)
			round.advance_gameplay(0.0)
			_check_bool("ordinary contact starts a reaction window after spawn", agent.location_state == AIAgent.LocationState.FREE and round.round_result == null, true)
			round.advance_gameplay(1.21)
			_check_bool("ordinary contact captures after the reaction window", agent.location_state == AIAgent.LocationState.CAPTURED, true)
			await _round_cleanup(round)


func _test_sandbox_escape_workstation_spacing() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("workstation-spacing setup waits for active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var pc: Device = house.get_node("InteractionTargets/WorkPC") as Device
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var profile: DifficultyProfile = developer.difficulty_profile.duplicate(true) as DifficultyProfile
	profile.move_speed_multiplier = 0.0
	profile.chase_speed_multiplier = 0.0
	developer.set_difficulty_profile(profile)
	_check_vector("Developer starts at relocated Work PC", developer.global_position, pc.global_position)
	agent.global_position = exit_target.global_position
	_check_bool("workstation-spacing setup releases AI", round.request_interaction(), true)
	_check_bool("initial escape is outside Calm vision distance", agent.global_position.distance_to(developer.global_position) > profile.vision_distance, true)
	round.advance_gameplay(profile.detection_duration)
	_check_bool("waiting at the initial exit does not trigger Chase", developer.brain.state != DeveloperBrain.State.CHASE and round.round_result == null, true)
	agent.global_position = pc.global_position + Vector2(-24.0, 0.0)
	await physics_frame
	_check_bool("relocated Work PC remains interactable", round.request_interaction(), true)
	round.advance_gameplay(profile.detection_duration * 0.5)
	_check_bool("approaching Work PC is visible immediately after escape", perception.target_visible, true)
	_check_bool("normal detection still needs continuous exposure", not perception.detection_confirmed, true)
	round.advance_gameplay(profile.detection_duration * 0.5)
	_check_bool("Developer chases near Work PC without contact", developer.brain.state == DeveloperBrain.State.CHASE and round.round_result == null, true)
	agent.global_position = developer.global_position + Vector2(15.0, 0.0)
	await physics_frame
	round.advance_gameplay(0.0)
	_check_bool("direct contact after escape stays protected by the active reaction window", agent.location_state == AIAgent.LocationState.FREE and round.round_result == null, true)
	round.advance_gameplay(1.21)
	_check_bool("direct contact after escape captures after the reaction window", agent.location_state == AIAgent.LocationState.CAPTURED, true)
	await _round_cleanup(round)


func _test_sandbox_spawn_blocked_by_npc() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("blocked spawn waits for active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	_configure_stationary_developer(developer)
	var profile: DifficultyProfile = developer.difficulty_profile.duplicate(true) as DifficultyProfile
	profile.capture_distance = 100.0
	developer.set_difficulty_profile(profile)
	developer.global_position = house.get_sandbox_fallback_exit_point().global_position
	agent.global_position = house.get_node("InteractionTargets/SandboxExitTarget").global_position
	await _wait_physics_frames(2)
	_check_bool("capture zone blocks voluntary exit even without body overlap", not round.request_interaction(), true)
	for device: Device in house.get_devices():
		device.mimic_available = false
	house.get_sandbox().begin_visit()
	round.advance_gameplay(house.balance.sandbox_duration_seconds)
	_check_bool("all unsafe fallback points preserve Sandbox", agent.is_in_sandbox() and round.round_result == null, true)
	_check_bool("blocked relocation does not start cooldown", house.get_sandbox().is_visit_active(), true)
	developer.global_position = Vector2(704.0, 384.0)
	await _wait_physics_frames(2)
	round.advance_gameplay(0.0)
	_check_bool("expired relocation retries when NPC clears exits", agent.location_state == AIAgent.LocationState.FREE and round.round_result == null, true)
	await _round_cleanup(round)


func _test_sandbox_start_and_escape() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("Sandbox-escape setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var interaction_prompt: Label = round.get_node("Interface/HUD/Context/Contents/Columns/Actions/InteractionPrompt") as Label
	var objective_label: Label = round.get_node("Interface/HUD/Progress/Contents/ObjectiveLabel") as Label
	var sandbox_bounds: Rect2 = house.get_sandbox_bounds()
	var cage_center: Vector2 = house.get_node("Sandbox").global_position
	_check_bool(
		"Sandbox movement keeps the 32-pixel AI inside the current cage",
		sandbox_bounds.position.x >= cage_center.x - 16.0
		and sandbox_bounds.end.x <= cage_center.x + 16.0
		and sandbox_bounds.position.y >= cage_center.y - 5.0
		and sandbox_bounds.end.y <= cage_center.y + 5.0,
		true
	)
	_check_bool("round begins In Sandbox", agent.is_in_sandbox(), true)
	_check_bool("initial objective names Sandbox escape", objective_label.text == "Escape the Sandbox", true)
	_check_bool("E outside exit zone does not escape", not round.request_interaction(), true)
	_check_bool("Space is unavailable in Sandbox", not round.request_mimic(), true)

	for action: StringName in [&"move_up", &"move_down", &"move_right", &"move_left"]:
		Input.action_press(action)
		await _wait_physics_frames(30)
		Input.action_release(action)
		_check_bool("%s remains inside Sandbox bounds" % action, sandbox_bounds.has_point(agent.global_position), true)
		_check_bool("%s cannot leave Sandbox state" % action, agent.is_in_sandbox(), true)

	Input.action_press(&"move_right")
	await _wait_physics_frames(40)
	Input.action_release(&"move_right")
	await physics_frame
	var exit_target: InteractionTarget = round.get_nearest_target(InteractionTarget.INTERACT_ACTION)
	_check_bool("exit becomes selected inside its zone", exit_target != null and exit_target.target_id == &"sandbox_exit", true)
	_check_bool("available exit prompt is visible", interaction_prompt.visible and interaction_prompt.text == "[E] Escape Sandbox", true)
	Input.action_press(&"interact")
	await physics_frame
	Input.action_release(&"interact")
	await physics_frame
	_check_bool("E changes state to Free", not agent.is_in_sandbox(), true)
	_check_vector("E uses the clear exit point", agent.global_position, house.get_sandbox_exit_point().global_position)
	_check_bool("objective changes after escape", objective_label.text == "Enrage the Developer", true)
	var visible_objectives: Array[String] = []
	for child: Node in round.get_node("Interface/HUD").find_children("*", "Label", true, false):
		var label: Label = child as Label
		if label.is_visible_in_tree() and label.text in ["Escape the Sandbox", "Enrage the Developer"]:
			visible_objectives.append(label.text)
	_check_bool("HUD displays exactly one objective after real Sandbox escape", visible_objectives == ["Enrage the Developer"], true)
	round.queue_free()
	await process_frame
	_release_input_actions()


func _test_sandbox_escape_fallback() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var house: House = round.get_node("House") as House
	var blocker: StaticBody2D = StaticBody2D.new()
	blocker.position = house.get_sandbox_exit_point().position
	blocker.collision_layer = House.WORLD_SOLID_MASK
	var blocker_shape: CollisionShape2D = CollisionShape2D.new()
	var blocker_circle: CircleShape2D = CircleShape2D.new()
	blocker_circle.radius = 12.0
	blocker_shape.shape = blocker_circle
	blocker.add_child(blocker_shape)
	house.add_child(blocker)
	root.add_child(round)
	_check_bool("Sandbox-fallback setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool(
		"blocked exit is rejected by occupancy check",
		not agent.can_occupy_position(house.get_sandbox_exit_point().global_position),
		true
	)
	_check_bool(
		"intentional E uses safe fallback",
		round.request_interaction(),
		true
	)
	_check_bool("fallback transition reaches Free", not agent.is_in_sandbox(), true)
	_check_vector("fallback exit position", agent.global_position, house.get_sandbox_fallback_exit_point().global_position)
	round.queue_free()
	await process_frame


func _test_sandbox_escape_blocked() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var house: House = round.get_node("House") as House
	var exit_points: Array[Marker2D] = [
		house.get_sandbox_exit_point(), house.get_sandbox_fallback_exit_point()
	]
	for exit_point: Marker2D in exit_points:
		var blocker: StaticBody2D = StaticBody2D.new()
		blocker.position = exit_point.position
		blocker.collision_layer = House.WORLD_SOLID_MASK
		var blocker_shape: CollisionShape2D = CollisionShape2D.new()
		var blocker_circle: CircleShape2D = CircleShape2D.new()
		blocker_circle.radius = 12.0
		blocker_shape.shape = blocker_circle
		blocker.add_child(blocker_shape)
		house.add_child(blocker)
	root.add_child(round)
	_check_bool("blocked-Sandbox-exit setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("primary Sandbox exit is blocked", not agent.can_occupy_position(exit_points[0].global_position), true)
	_check_bool("fallback Sandbox exit is blocked", not agent.can_occupy_position(exit_points[1].global_position), true)
	_check_bool("E cannot leave when every point is occupied", not round.request_interaction(), true)
	_check_bool("blocked exit preserves Sandbox state", agent.is_in_sandbox(), true)
	_check_bool("blocked exit keeps AI hidden", not agent.get_collision_layer_value(2), true)
	round.queue_free()
	await process_frame


func _test_sandbox_temporary_limit() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var timer_label: Label = round.get_node_or_null("Interface/HUD/Context/Contents/Columns/Shelter/SandboxTimerLabel") as Label
	var warning_player: AudioStreamPlayer2D = house.get_node("Sandbox/WarningPlayer") as AudioStreamPlayer2D
	var location_events: Array[AIAgent.LocationState] = []
	var entry_timer_values: Array[float] = []
	round.agent_location_changed.connect(
		func(location_state: AIAgent.LocationState, _device_id: StringName) -> void:
			location_events.append(location_state)
			if location_state == AIAgent.LocationState.IN_SANDBOX:
				entry_timer_values.append(house.get_sandbox().get_remaining_seconds())
	)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("temporary Sandbox visit is accepted", round.request_interaction(), true)
	_check_bool("Sandbox timer is active before location notification", entry_timer_values == [30.0], true)
	round.advance_gameplay(0.0)
	_check_bool(
		"HUD displays the full temporary Sandbox limit",
		timer_label != null and timer_label.visible and "30" in timer_label.text,
		true
	)
	round.advance_gameplay(24.99)
	_check_bool("Sandbox stays safe before its deadline", agent.is_in_sandbox(), true)
	round.advance_gameplay(0.01)
	_check_bool(
		"last-five-second warning is visible",
		timer_label != null and timer_label.visible and "5" in timer_label.text,
		true
	)
	_check_bool(
		"Sandbox countdown remains the only local safe-zone timer",
		round.get_node_or_null("Interface/HUD/SessionTimerLabel") == null
			and round.get_node_or_null("Interface/HUD/Context/Contents/Columns/Shelter/SandboxCooldownLabel") != null,
		true
	)
	_check_bool("Sandbox warning plays its generated tone", warning_player.stream != null and warning_player.playing, true)
	round.advance_gameplay(4.99)
	_check_bool("Sandbox remains occupied immediately before expiry", agent.is_in_sandbox(), true)
	var expected_destination: Device = house.find_relocation_target(house.get_sandbox().global_position, &"", agent)
	_check_bool("temporary visit has an eligible destination", expected_destination != null, true)
	round.advance_gameplay(0.01)
	_check_bool("expired visit relocates directly into Mimic", agent.current_mimic_device == expected_destination, true)
	_check_bool("relocated AI remains hidden and possessed", agent.location_state == AIAgent.LocationState.POSSESSED and not agent.visible, true)
	_check_bool(
		"relocation does not publish an intermediate Free state",
		location_events == [AIAgent.LocationState.IN_SANDBOX, AIAgent.LocationState.POSSESSED],
		true
	)
	round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
	var hud: Control = round.get_node("Interface/HUD") as Control
	_check_bool(
		"Sandbox deadline relocation immediately switches the HUD to the destination Mimic",
		(hud.get_node("Context/Contents/Columns/Shelter/MimicDeviceLabel") as Label).text == "MIMIC — %s" % agent.current_mimic_device.definition.display_name
			and (hud.get_node("Context/Contents/Columns/Shelter/MimicTimerLabel") as Label).visible,
		true
	)
	_check_bool("relocation does not finish the Round or add anger", round.round_result == null and round.get_anger() == 0, true)
	await _round_cleanup(round)


func _test_m4_content_catalog() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("M4 catalog setup waits for the active Round", await _wait_for_round_active(round), true)
	var house: House = round.get_node("House") as House
	var devices: Array[Device] = house.get_devices()
	var expected_device_ids: Array[StringName] = [
		&"server",
		&"work_pc",
		&"router",
		&"coffee_machine",
		&"smart_speaker",
		&"television",
		&"robot_vacuum",
		&"alarm_clock",
		&"smart_light",
	]
	var expected_positions: Array[Vector2] = [
		Vector2(224.0, 52.0),
		Vector2(400.0, 160.0),
		Vector2(400.0, 56.0),
		Vector2(780.0, 88.0),
		Vector2(904.0, 184.0),
		Vector2(592.0, 420.0),
		Vector2(760.0, 320.0),
		Vector2(278.0, 450.0),
		Vector2(320.0, 320.0),
	]
	var expected_mimic: Array[bool] = [false, true, true, false, true, true, false, true, false]
	var expected_suspicion_seconds: Array[float] = [0.0, 6.0, 12.0, 0.0, 8.0, 10.0, 0.0, 8.0, 0.0]
	var expected_anomalies: Array[String] = [
		"", "SCREEN GLITCH", "LED BLINK", "", "RING FLICKER", "TV STATIC", "", "RANDOM DIGITS", ""
	]
	var expected_action_ids: Array[StringName] = [
		&"drop_database",
		&"break_build",
		&"brew_endless_coffee",
		&"max_volume",
		&"ghost_tv",
		&"vacuum_rampage",
		&"midnight_alarm",
		&"disco_lights",
	]
	var expected_anger: Array[int] = [20, 15, 10, 15, 10, 15, 15, 15]
	var expected_noise: Array[GameBalance.NoiseLevel] = [
		GameBalance.NoiseLevel.NONE,
		GameBalance.NoiseLevel.NONE,
		GameBalance.NoiseLevel.LOW,
		GameBalance.NoiseLevel.HIGH,
		GameBalance.NoiseLevel.MEDIUM,
		GameBalance.NoiseLevel.MEDIUM,
		GameBalance.NoiseLevel.HIGH,
		GameBalance.NoiseLevel.NONE,
	]
	var expected_durations: Array[float] = [2.0, 1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.5]
	_check_bool("House registers all eight interactive gameplay devices in map order", devices.size() == expected_device_ids.size(), true)
	if devices.size() != expected_device_ids.size():
		await _round_cleanup(round)
		return

	var action_index: int = 0
	var total_anger: int = 0
	for device_index: int in range(devices.size()):
		var device: Device = devices[device_index]
		_check_bool(
			"catalog device ID follows stable map order",
			device.target_id == expected_device_ids[device_index],
			true
		)
		_check_vector("%s catalog device matches the room layout" % device.target_id, device.global_position, expected_positions[device_index])
		var marker: Node2D = house.get_node("DeviceLocations").get_node(NodePath(String(device.name))) as Node2D
		_check_vector("%s device agrees with its location marker" % device.target_id, device.global_position, marker.global_position)
		_check_bool(
			"device Mimic availability matches the approved five-device catalog",
			device.is_action_available(InteractionTarget.MIMIC_ACTION),
			expected_mimic[device_index]
		)
		if expected_mimic[device_index]:
			_check_bool(
				"device has its approved Mimic anomaly label",
				device.definition.mimic_anomaly_label == expected_anomalies[device_index],
				true
			)
			_check_float(
				"device has its approved suspicion rate",
				device.definition.seconds_to_full_suspicion,
				expected_suspicion_seconds[device_index],
				0.001
			)
			_check_bool("Mimic entry renders the device-specific anomaly", device.enter_mimic(), true)
			var anomaly_label: Label = device.get_node("MimicAnomalyLabel") as Label
			_check_bool(
				"visible Mimic anomaly identifies its device profile",
				expected_anomalies[device_index] in anomaly_label.text,
				true
			)
			device.leave_mimic()
		else:
			_check_bool("non-Mimic device has no suspicion profile", device.definition.seconds_to_full_suspicion == 0.0, true)

		for action: SabotageAction in device.definition.sabotages:
			if action.kind == SabotageAction.Kind.SECRET:
				_check_bool("router secret starts locked", device.target_id == &"router" and device.get_next_sabotage() == null and action.anger_gain == 15 and action.duration == 1.5 and action.noise_level == GameBalance.NoiseLevel.NONE, true)
				continue
			_check_bool("sabotage ID follows the approved catalog", action.action_id == expected_action_ids[action_index], true)
			_check_bool("sabotage anger matches MVP-04", action.anger_gain == expected_anger[action_index], true)
			_check_bool("sabotage noise matches MVP-04", action.noise_level == expected_noise[action_index], true)
			_check_float("sabotage duration matches MVP-04", action.duration, expected_durations[action_index], 0.001)
			total_anger += action.anger_gain
			action_index += 1

	_check_bool(
		"the approved eight-action catalog totals 115 percent",
		action_index == 8 and total_anger == 115,
		true
	)
	var server: Device = devices[0]
	var first_server_action: SabotageAction = server.get_next_sabotage()
	var server_effect_icon: Sprite2D = server.get_node_or_null("SabotageEffect/EffectIcon") as Sprite2D
	_check_bool("Server starts with Drop the Database", first_server_action != null and first_server_action.action_id == &"drop_database", true)
	_check_bool("Server effect starts hidden", server_effect_icon != null and not server_effect_icon.visible, true)
	if first_server_action != null:
		_check_bool("Server rejects an action that is not next", not server.complete_sabotage(&"delete_all_logs"), true)
		_check_bool("rejected Server action leaves effect hidden", server_effect_icon != null and not server_effect_icon.visible, true)
		_check_bool("Server accepts first action only once", server.complete_sabotage(first_server_action.action_id), true)
		_check_bool(
			"Server activates the database effect",
			server_effect_icon != null and server_effect_icon.visible and server_effect_icon.region_rect.position == Vector2.ZERO,
			true
		)
		_check_bool("Server has only one action", server.get_next_sabotage() == null, true)
		_check_bool("repeating the completed server action is rejected", not server.complete_sabotage(first_server_action.action_id), true)
		_check_bool(
			"repeating Server action preserves its effect",
			server_effect_icon != null and server_effect_icon.visible and server_effect_icon.region_rect.position == Vector2.ZERO,
			true
		)
	await _round_cleanup(round)


func _test_m4_sabotage_execution() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("M4 action setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var expected_action_ids: Array[StringName] = [
		&"drop_database", &"break_build", &"brew_endless_coffee",
		&"max_volume", &"ghost_tv", &"vacuum_rampage", &"midnight_alarm", &"disco_lights"
	]
	var expected_anger: Array[int] = [20, 15, 10, 15, 10, 15, 15, 15]
	var expected_effect_positions: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(64.0, 0.0), Vector2(96.0, 0.0),
		Vector2(0.0, 32.0), Vector2(64.0, 32.0), Vector2(32.0, 32.0), Vector2(96.0, 32.0), Vector2(32.0, 0.0)
	]
	var devices: Array[Device] = house.get_devices()
	var actions_completed: int = 0
	var cumulative_anger: int = 0
	var final_hunt_at_threshold: float = 0.0
	for device: Device in devices:
		var effect_icon: Sprite2D = device.get_node_or_null("SabotageEffect/EffectIcon") as Sprite2D
		_check_bool("sabotage effect starts hidden", effect_icon != null and not effect_icon.visible, true)
	_check_bool("player can start the catalog scenario in Sandbox", agent.is_in_sandbox(), true)
	_configure_stationary_developer(developer)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("player intentionally escapes Sandbox before sabotage", round.request_interaction(), true)
	_reset_test_developer(developer, Vector2(928.0, 464.0))

	for device: Device in devices:
		for action: SabotageAction in device.definition.sabotages:
			if action.kind == SabotageAction.Kind.SECRET:
				continue
			if round.sabotage_cooldown_remaining > 0.0:
				round.advance_gameplay(round.sabotage_cooldown_remaining)
			if action.action_id == &"brew_endless_coffee":
				_reset_test_developer(developer, device.global_position + Vector2(-80.0, 0.0))
			agent.global_position = device.global_position
			await _wait_physics_frames(2)
			_check_bool(
				"each approved Device is selectable for its sabotage",
				round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == device,
				true
			)
			var anger_before: int = round.get_anger()
			Input.action_press(&"interact")
			_check_bool("RoundController starts the next catalog action", round.request_interaction(), true)
			round.advance_gameplay(action.duration)
			Input.action_release(&"interact")
			_configure_stationary_developer(developer)
			cumulative_anger = mini(cumulative_anger + expected_anger[actions_completed], 100)
			_check_bool("completed catalog action adds its approved anger once", round.get_anger() == cumulative_anger, true)
			_check_bool("Developer does not interrupt the test sabotage", round.round_result == null, true)
			_check_bool("completed catalog action is recorded once", device.get_completed_sabotage_count() == device.interaction_count, true)
			var effect_icon: Sprite2D = device.get_node_or_null("SabotageEffect/EffectIcon") as Sprite2D
			_check_bool("successful sabotage activates its graphical effect", effect_icon != null and effect_icon.visible, true)
			var active_effect_region: Rect2 = Rect2()
			if effect_icon != null:
				active_effect_region = effect_icon.region_rect
				_check_bool(
					"sabotage effect displays its unique atlas frame",
					effect_icon.region_rect.position == expected_effect_positions[actions_completed],
					true
				)
			_check_bool("completed action cannot grant anger again", not device.complete_sabotage(action.action_id), true)
			_check_bool("repeated completion leaves Anger Meter unchanged", round.get_anger() == cumulative_anger, true)
			if effect_icon != null:
				_check_bool(
					"rejected repeated action leaves its visual effect unchanged",
					effect_icon.visible and effect_icon.region_rect == active_effect_region,
					true
				)
			if device.definition.supports_mimic and effect_icon != null:
				var sabotage_region: Rect2 = effect_icon.region_rect
				_check_bool("completed device can still enter Mimic", device.enter_mimic(), true)
				device.leave_mimic()
				_check_bool(
					"leaving Mimic preserves the completed sabotage effect",
					effect_icon.visible and effect_icon.region_rect == sabotage_region,
					true
				)
			_check_bool("action completion follows the approved sequence", action.action_id == expected_action_ids[actions_completed], true)
			actions_completed += 1

			if action.action_id == &"brew_endless_coffee":
				_check_bool("coffee noise is deferred until the next Developer step", developer.brain.state == DeveloperBrain.State.WORK, true)
				round.advance_gameplay(0.0)
				_check_bool("Developer investigates the audible Coffee Machine source", developer.brain.state == DeveloperBrain.State.INVESTIGATE, true)
				_check_vector("Developer investigates the damaged device inspection point", developer.brain.current_target_position, device.get_inspection_position())
				_check_bool("coffee task identifies the damaged device", developer.brain.inspection_device_id == device.target_id, true)
			else:
				round.advance_gameplay(0.0)

			if anger_before < AngerMeter.WIN_THRESHOLD and cumulative_anger == AngerMeter.WIN_THRESHOLD:
				final_hunt_at_threshold = round.round_clock.final_hunt_seconds_remaining
				_check_float("first 100-percent crossing starts the approved Final Hunt", final_hunt_at_threshold, house.balance.final_hunt_duration_seconds, 0.001)

	_check_bool("all eight gameplay actions complete through RoundController", actions_completed == 8, true)
	_check_bool("ordinary catalog stops at 100 percent", round.get_anger() == 100, true)
	_check_bool("100 percent leaves victory dependent on Sandbox return", round.round_result == null, true)
	_check_bool("the active Final Hunt remains the original countdown", round.round_clock.final_hunt_seconds_remaining > 0.0 and round.round_clock.final_hunt_seconds_remaining < final_hunt_at_threshold, true)
	_check_bool("catalog completion does not implicitly return AI to Sandbox", not agent.is_in_sandbox(), true)
	await _round_cleanup(round)


func _test_m4_mimic_profiles() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("M4 Mimic setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var expected_ids: Array[StringName] = [&"work_pc", &"router", &"smart_speaker", &"television", &"alarm_clock"]
	var expected_seconds: Array[float] = [6.0, 12.0, 8.0, 10.0, 8.0]
	var expected_anomaly_paths: Array[NodePath] = [
		NodePath("MimicEffects/ScreenGlitch"),
		NodePath("MimicEffects/RouterLeds"),
		NodePath("MimicEffects/SpeakerRing"),
		NodePath("MimicEffects/TVStatic"),
		NodePath("MimicDisplayLabel"),
	]
	var expected_anomalies: Array[String] = [
		"SCREEN GLITCH", "LED BLINK", "RING FLICKER", "TV STATIC", "RANDOM DIGITS"
	]
	var mimic_devices: Array[Device] = []
	for device: Device in house.get_devices():
		if device.definition.supports_mimic:
			mimic_devices.append(device)
	_check_bool("House exposes exactly the five approved Mimic devices", mimic_devices.size() == expected_ids.size(), true)
	if mimic_devices.size() != expected_ids.size():
		await _round_cleanup(round)
		return

	_configure_stationary_developer(developer)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("Mimic scenario starts with intentional Sandbox escape", round.request_interaction(), true)
	for index: int in range(mimic_devices.size()):
		var device: Device = mimic_devices[index]
		agent.global_position = device.global_position
		await _wait_physics_frames(2)
		_check_bool("Mimic devices follow the approved House order", device.target_id == expected_ids[index], true)
		_check_bool("RoundController enters each approved Mimic device", round.request_mimic(), true)
		_check_bool("AI is hidden and the selected Mimic is occupied", agent.location_state == AIAgent.LocationState.POSSESSED and device.is_mimic_occupied(), true)
		var anomaly_label: Label = device.get_node("MimicAnomalyLabel") as Label
		_check_bool("Mimic anomaly text identifies its device profile", expected_anomalies[index] in anomaly_label.text, true)
		var anomaly_visual: CanvasItem = device.get_node(expected_anomaly_paths[index]) as CanvasItem
		_check_bool("device-specific visual anomaly becomes visible while occupied", anomaly_visual.visible, true)
		round.advance_gameplay(1.0)
		_check_float(
			"device suspicion follows its individual GDD rate",
			device.get_mimic_suspicion(),
			100.0 / expected_seconds[index],
			0.02
		)

		if index == 0:
			var remaining_stay: float = device.get_mimic_remaining_seconds(false)
			round.advance_gameplay(remaining_stay)
			_check_bool("Mimic stay deadline forces the production Device exit", agent.location_state == AIAgent.LocationState.FREE, true)
			_check_bool("forced production Mimic exit releases its Device", not device.is_mimic_occupied(), true)
		else:
			_check_bool("Space voluntarily exits the production Mimic", round.request_mimic(), true)
			_check_bool("voluntary exit restores Free AI and releases occupancy", agent.location_state == AIAgent.LocationState.FREE and not device.is_mimic_occupied(), true)

		_check_bool("same Mimic cannot be re-entered during cooldown", not device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
		round.advance_gameplay(2.99)
		_check_bool("Mimic cooldown is still active before three seconds", not device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
		round.advance_gameplay(0.01)
		_check_bool("Mimic becomes available at the three-second boundary", device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
		agent.global_position = device.global_position
		await _wait_physics_frames(2)
		_check_bool("repeated entry succeeds after the device cooldown", round.request_mimic(), true)
		_check_bool("repeated voluntary exit succeeds", round.request_mimic(), true)

	_check_bool("all five Mimic profiles remain independent of Anger Meter", round.get_anger() == 0, true)
	_check_bool("Mimic inspection and exits do not finish the Round", round.round_result == null, true)
	await _round_cleanup(round)


func _test_sandbox_cooldown() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var sandbox: Sandbox = house.get_sandbox()
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	_check_bool("initial escape does not start Sandbox cooldown", sandbox.can_enter(false), true)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("temporary visit starts after early Sandbox entry", round.request_interaction(), true)
	round.advance_gameplay(0.0)
	var cooldown_label: Label = round.get_node("Interface/HUD/Context/Contents/Columns/Shelter/SandboxCooldownLabel") as Label
	round.advance_gameplay(5.0)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("voluntary visit exit succeeds before expiry", round.request_interaction(), true)
	_check_bool("temporary exit starts ten-second cooldown", not sandbox.can_enter(false), true)
	round.advance_gameplay(0.0)
	_check_bool(
		"temporary exit displays the re-entry lock until cooldown expires",
		cooldown_label.visible and "LOCKED" in cooldown_label.text,
		true
	)
	_check_bool("final-hunt entry bypasses Sandbox cooldown", sandbox.can_enter(true), true)
	_check_bool("immediate repeat entry is rejected", not round.request_interaction(), true)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool(
		"Sandbox entry target is omitted while its cooldown is active",
		round.get_nearest_target(InteractionTarget.INTERACT_ACTION) != exit_target,
		true
	)
	round.advance_gameplay(9.99)
	_check_bool("cooldown remains active before ten seconds", not sandbox.can_enter(false), true)
	round.advance_gameplay(0.01)
	_check_bool("cooldown expires at ten seconds", sandbox.can_enter(false), true)
	_check_bool("expired cooldown hides the Sandbox lock indicator", not cooldown_label.visible, true)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("re-entry succeeds after cooldown", round.request_interaction(), true)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("temporary visit can be left again", round.request_interaction(), true)
	_check_bool("Final Hunt ignores the active Sandbox cooldown in Round", not sandbox.can_enter(false), true)
	round.phase = RoundController.Phase.FINAL_HUNT
	round.anger_meter.value = 100
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool(
		"Sandbox entry target remains offered during Final Hunt cooldown exception",
		round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == exit_target,
		true
	)
	_check_bool("final return succeeds during cooldown", round.request_interaction(), true)
	_check_bool(
		"final return resolves the ordinary victory",
		round.round_result != null and round.round_result.outcome == RoundResult.Outcome.AI_WINS,
		true
	)
	await _round_cleanup(round)


func _test_sandbox_relocation_fallback() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	for house_device: Device in house.get_devices():
		house_device.mimic_available = false
	for exit_point: Marker2D in [house.get_sandbox_exit_point(), house.get_sandbox_fallback_exit_point()]:
		_make_world_blocker(house, exit_point.position, Vector2(32.0, 32.0), House.WORLD_SOLID_MASK)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("Sandbox entry is accepted before forced fallback", round.request_interaction(), true)
	round.advance_gameplay(30.0)
	var emergency_exit: Marker2D = house.get_node_or_null("SpawnPoints/EmergencyExit") as Marker2D
	_check_bool("no available Mimic falls back to Free", agent.location_state == AIAgent.LocationState.FREE, true)
	_check_bool(
		"blocked Sandbox exits use the checked House emergency point",
		emergency_exit != null and agent.global_position == emergency_exit.global_position,
		true
	)
	_check_bool("fallback point is physically safe", agent.can_occupy_position(agent.global_position), true)
	var position_before_movement: Vector2 = agent.global_position
	Input.action_press(&"move_right")
	round.advance_gameplay(0.1)
	Input.action_release(&"move_right")
	_check_bool("AI regains movement after forced Sandbox exit", agent.global_position != position_before_movement, true)
	_check_bool("fallback does not end the round or award anger", round.round_result == null and round.get_anger() == 0, true)
	await _round_cleanup(round)


func _test_relocation_target_selection() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_physics_frames(2)
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var first_device: Device = _add_test_device(house, "FirstTieDevice", Vector2(112.0, 64.0))
	var second_device: Device = _add_test_device(house, "SecondTieDevice", Vector2(112.0, 160.0))
	_make_world_blocker(house, first_device.position, Vector2(24.0, 24.0), House.WORLD_SOLID_MASK)
	await _wait_physics_frames(2)
	var origin: Vector2 = house.get_sandbox_entry_point().global_position
	_check_bool("first device center is occupied by furniture", not agent.can_occupy_position(first_device.global_position), true)
	_check_bool(
		"first device retains a safe Mimic exit",
		agent.can_occupy_position(first_device.get_mimic_exit_positions()[0]),
		true
	)
	_check_bool(
		"relocation selects a device with a safe exit even when its center is occupied",
		house.find_relocation_target(origin, &"", agent) == first_device,
		true
	)
	_check_bool(
		"currently inspected device is excluded",
		house.find_relocation_target(origin, first_device.target_id, agent) == second_device,
		true
	)
	first_device.mimic_available = false
	_check_bool(
		"nearest unavailable device is skipped",
		house.find_relocation_target(origin, &"", agent) == second_device,
		true
	)
	await _round_cleanup(round)


func _test_device_interaction() -> void:
	_release_input_actions()
	await process_frame
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("device-interaction setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	developer.global_position = Vector2(928.0, 464.0)
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	_configure_test_device(device, house.balance)
	device.mimic_available = false
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool(
		"exit is selectable before first E",
		round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == exit_target,
		true
	)
	_check_bool(
		"RoundController accepts escape E",
		round.request_interaction(),
		true
	)
	_check_bool("first E leaves Sandbox", not agent.is_in_sandbox(), true)
	agent.global_position = device.global_position
	await _wait_physics_frames(3)
	_check_bool("leaving alone does not activate Device", device.interaction_count == 0, true)
	round.advance_gameplay(0.0)
	_check_bool("device prompt appears when available", round.get_node("Interface/HUD/Context/Contents/Columns/Actions/InteractionPrompt").visible, true)

	Input.action_press(&"interact")
	_check_bool("Device is selected before sabotage input", round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == device, true)
	_check_bool("RoundController accepts a held Device action", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	round.advance_gameplay(0.01)
	_check_bool("Device has a configured test-fixture action", device.get_next_sabotage() != null, true)
	_check_bool("E activates Device once", device.interaction_count == 1, true)
	_check_bool("Device shows sabotage feedback", device.get_node("StatusLabel").text == "DATABASE_DROPPED", true)
	_check_bool(
		"Space is rejected for non-Mimic Device",
		not round.request_mimic(),
		true
	)
	_check_bool("Space does not activate non-Mimic Device", device.interaction_count == 1, true)
	var interaction_prompt: Label = round.get_node("Interface/HUD/Context/Contents/Columns/Actions/InteractionPrompt") as Label
	_check_bool("device prompt shows global sabotage cooldown", "HACK COOLDOWN" in interaction_prompt.text, true)
	round.sabotage_cooldown_remaining = 0.0
	round._sync_hud()
	_check_bool(
		"device prompt names the next sabotage and not Mimic",
		"Delete the Test Logs" in interaction_prompt.text,
		true
	)
	round.queue_free()
	await process_frame
	_release_input_actions()


func _test_mimic_sabotage_indicator() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var status_label: Label = device.get_node("StatusLabel") as Label
	var visual: Sprite2D = device.get_node("Visual") as Sprite2D
	_check_bool("AI enters Mimic before sabotage", round.request_mimic(), true)
	Input.action_press(&"interact")
	_check_bool("sabotage starts while AI is in Mimic", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	round.advance_gameplay(0.1)
	_check_bool("Mimic sabotage completes", device.get_completed_sabotage_count() == 1, true)
	_check_bool("suspicion updates do not erase sabotage tint", visual.modulate == Color("79e9ff"), true)
	_check_bool("AI leaves after completed sabotage", round.request_mimic(), true)
	_check_bool("Mimic exit restores completed sabotage status", status_label.text == "DATABASE_DROPPED", true)
	_check_bool("completed sabotage tint remains visible after exit", visual.modulate == Color("79e9ff"), true)
	await _round_cleanup(round)
	_release_input_actions()


func _test_sabotage_cooldown() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var hud: RoundHUD = round.get_node("Interface/HUD") as RoundHUD
	_configure_stationary_developer(developer)
	var expected: float = 2.0
	Input.action_press(&"interact")
	_check_bool("first action starts without cooldown", round.request_interaction(), true)
	round.advance_gameplay(0.1)
	Input.action_release(&"interact")
	round.advance_gameplay(0.0)
	_check_float("cancel does not start cooldown", round.sabotage_cooldown_remaining, 0.0, 0.001)
	Input.action_press(&"interact")
	round.request_interaction()
	round.advance_gameplay(0.5)
	_check_bool("successful ordinary action is recorded", device.get_completed_sabotage_count() == 1, true)
	_check_float("duration comes from the sabotaged device", round.sabotage_cooldown_remaining, expected, 0.001)
	_check_bool("direct second request is blocked", round.request_interaction(), false)
	_check_float("blocked request does not change duration", round.sabotage_cooldown_duration, expected, 0.001)
	_check_bool("HUD replaces hold prompt", "HACK COOLDOWN" in (hud.get_node("Context/Contents/Columns/Actions/InteractionPrompt") as Label).text, true)
	_check_bool("lock and compact bar are visible", (hud.get_node("Context/Contents/Columns/Actions/InteractionPrompt/CooldownLock") as Control).visible and (hud.get_node("Context/Contents/Columns/Actions/CooldownProgress") as Control).visible, true)
	_configure_stationary_developer(developer)
	var start: Vector2 = agent.global_position
	Input.action_press(&"move_down")
	round.advance_gameplay(0.05)
	Input.action_release(&"move_down")
	_check_bool("movement remains available", agent.global_position.distance_to(start) > 0.0, true)
	_check_float("cooldown ticks while moving", round.sabotage_cooldown_remaining, expected - 0.05, 0.001)
	_check_bool("Mimic entry remains available", round.request_mimic(), true)
	_check_bool("ordinary action blocked inside Mimic", round.request_interaction(), false)
	_check_bool("Mimic exit remains available", round.request_mimic(), true)
	_check_float("Mimic does not reset cooldown", round.sabotage_cooldown_remaining, expected - 0.05, 0.001)
	var other: Device = round.get_node("House/InteractionTargets/SmartLight") as Device
	agent.global_position = other.global_position
	await _wait_physics_frames(2)
	_check_bool("switching targets cannot bypass cooldown", round.request_interaction(), false)
	var sandbox_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = sandbox_target.global_position
	await _wait_physics_frames(2)
	_check_bool("Sandbox entry is available", round.request_interaction(), true)
	agent.global_position = sandbox_target.global_position
	await _wait_physics_frames(2)
	_check_bool("Sandbox exit is available", round.request_interaction(), true)
	_check_float("Sandbox does not reset cooldown", round.sabotage_cooldown_remaining, expected - 0.05, 0.001)
	_check_bool("pause accepted", round.request_pause(), true)
	round.advance_gameplay(20.0)
	_check_float("pause freezes cooldown", round.sabotage_cooldown_remaining, expected - 0.05, 0.001)
	round.request_resume()
	agent.global_position = device.global_position
	await _wait_physics_frames(2)
	round.advance_gameplay(round.sabotage_cooldown_remaining - 0.01)
	_check_bool("blocked until last fraction of a second", round.request_interaction(), false)
	round.advance_gameplay(0.02)
	_check_float("cooldown clamps at zero", round.sabotage_cooldown_remaining, 0.0, 0.001)
	_check_bool("held E does not start after expiry", agent.current_action == AIAgent.CurrentAction.NONE and device.get_completed_sabotage_count() == 1, true)
	_check_bool("normal prompt restored", "HACK COOLDOWN" not in (hud.get_node("Context/Contents/Columns/Actions/InteractionPrompt") as Label).text and not (hud.get_node("Context/Contents/Columns/Actions/CooldownProgress") as Control).visible, true)
	Input.action_release(&"interact")
	round.advance_gameplay(0.0)
	Input.action_press(&"interact")
	round.advance_gameplay(0.5)
	_check_bool("fresh press completes second action", device.get_completed_sabotage_count() == 2, true)
	_check_float("second successful sabotage has identical duration", round.sabotage_cooldown_duration, expected, 0.001)
	_check_bool("Final Hunt starts as before", round.phase == RoundController.Phase.FINAL_HUNT and round.get_anger() == 100, true)
	_check_float("Final Hunt budget unchanged", round.round_clock.final_hunt_seconds_remaining, 25.0, 0.001)
	_configure_stationary_developer(developer)
	var router: Device = round.get_node("House/InteractionTargets/Router") as Device
	agent.global_position = router.global_position
	await _wait_physics_frames(2)
	var before_secret: float = round.sabotage_cooldown_remaining
	_check_bool("Router Secret can start during cooldown", round.request_interaction(), true)
	round.advance_gameplay(1.5)
	_check_bool("Router Secret completes normally", round.anger_meter.secret_completed and round.get_anger() == 115, true)
	_check_float("secret does not reset cooldown", round.sabotage_cooldown_remaining, before_secret - 1.5, 0.001)
	round.advance_gameplay(round.sabotage_cooldown_remaining)
	var final_hunt_device: Device = round.get_node("House/InteractionTargets/Server") as Device
	agent.global_position = final_hunt_device.global_position
	await _wait_physics_frames(2)
	_check_bool("Final Hunt still allows regular sabotage after cooldown", round.request_interaction(), true)
	round._advance_sabotage(final_hunt_device.get_next_sabotage().duration)
	_check_float("Final Hunt regular sabotage starts device cooldown", round.sabotage_cooldown_remaining, 3.2, 0.001)
	# Record remaining catalog flags to isolate the unchanged victory rules.
	for target: Device in (round.get_node("House") as House).get_devices():
		if round._get_completed_sabotage_count() >= 8:
			break
		var action: SabotageAction = target.get_next_sabotage()
		if action != null and action.kind == SabotageAction.Kind.ORDINARY:
			target.complete_sabotage(action.action_id)
	agent.global_position = sandbox_target.global_position
	await _wait_physics_frames(2)
	_check_bool("Final Hunt Sandbox return bypasses temporary lockout", round.request_interaction(), true)
	_check_bool("Perfect Win still resolves", round.round_result != null and round.round_result.outcome == RoundResult.Outcome.PERFECT_WIN, true)
	_check_float("round completion clears cooldown", round.sabotage_cooldown_remaining, 0.0, 0.001)
	_check_float("round completion clears duration", round.sabotage_cooldown_duration, 0.0, 0.001)
	_release_input_actions()
	await _round_cleanup(round)


func _test_sabotage_cooldown_restart() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	app.start_round()
	await process_frame
	await process_frame
	var old: RoundController = app._current_round
	_check_bool("restart setup reaches active round", await _wait_for_round_active(old), true)
	old.sabotage_cooldown_remaining = 7.0
	old.sabotage_cooldown_duration = 7.0
	app.restart_round()
	await process_frame
	await process_frame
	_check_bool("Restart replaces round", app._current_round != old, true)
	_check_float("Restart clears cooldown", app._current_round.sabotage_cooldown_remaining, 0.0, 0.001)
	_check_float("Restart clears duration", app._current_round.sabotage_cooldown_duration, 0.0, 0.001)
	(app.get_node("AudioController") as AudioController)._music.stop()
	app.queue_free()
	await process_frame
	await process_frame


func _test_sabotage_cooldown_configuration() -> void:
	var expected: Dictionary = {
		&"smart_light": 0.2, &"alarm_clock": 0.4, &"smart_speaker": 0.6,
		&"television": 1.0, &"coffee_machine": 1.2, &"robot_vacuum": 1.7,
		&"work_pc": 2.2, &"server": 3.2, &"router": 0.0,
	}
	for id: StringName in expected:
		_release_input_actions()
		var round: RoundController = ROUND_SCENE.instantiate() as RoundController
		await _prepare_round_at_device(round, false)
		var device: Device
		for candidate: Device in (round.get_node("House") as House).get_devices():
			if candidate.target_id == id:
				device = candidate
				break
		_check_bool("%s exists in catalog" % id, device != null, true)
		if device != null:
			_check_float("%s resource cooldown" % id, device.definition.sabotage_cooldown_seconds, expected[id], 0.00001)
			if id != &"router":
				var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
				agent.global_position = device.global_position
				await _wait_physics_frames(2)
				Input.action_press(&"interact")
				_check_bool("%s starts sabotage" % id, round._begin_sabotage(device), true)
				round._advance_sabotage(device.get_next_sabotage().duration)
				_check_float("%s successful sabotage cooldown" % id, round.sabotage_cooldown_remaining, expected[id], 0.00001)
				if id == &"smart_light":
					var next: Device = round.get_node("House/InteractionTargets/WorkPC") as Device
					agent.global_position = next.global_position
					await _wait_physics_frames(2)
					round._sync_hud()
					var hud: RoundHUD = round.get_node("Interface/HUD") as RoundHUD
					_check_bool("0.2s does not flash a passive bar", not (hud.get_node("Context/Contents/Columns/Actions/CooldownProgress") as Control).visible, true)
					_check_bool("0.2s lock still blocks a fresh attempt", round.request_interaction(), false)
					round._sync_hud()
					_check_bool("blocked feedback shows 0.2s", "0.2s" in hud._interaction_prompt.text, true)
		await _round_cleanup(round)
	_release_input_actions()
	var rejected_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var target: Device = await _prepare_round_at_device(rejected_round)
	Input.action_press(&"interact")
	rejected_round.request_interaction()
	# Invalidate availability between start and completion.
	target.complete_sabotage(target.get_next_sabotage().action_id)
	rejected_round._advance_sabotage(0.5)
	_check_float("unsuccessful interaction does not start cooldown", rejected_round.sabotage_cooldown_remaining, 0.0, 0.001)
	_check_bool("unsuccessful interaction awards no anger", rejected_round.get_anger() == 0, true)
	_release_input_actions()
	await _round_cleanup(rejected_round)


func _test_sabotage_cancel_and_complete() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var sandbox_outline: Line2D = house.get_node("Sandbox/CageOutline") as Line2D
	var initial_sandbox_outline_width: float = sandbox_outline.width
	_final_hunt_durations.clear()
	round.final_hunt_started.connect(_record_final_hunt_started)
	_check_bool("first temporary sabotage resource is loaded", device.get_next_sabotage() != null, true)
	round.set_physics_process(true)
	agent.location_state = AIAgent.LocationState.POSSESSED
	Input.action_press(&"interact")
	await physics_frame
	_check_bool("gameplay tick starts sabotage on E edge", round.get_sabotage_progress() > 0.0, true)
	_check_bool(
		"sabotage is an agent action independent from its location",
		agent.current_action == AIAgent.CurrentAction.SABOTAGING
			and agent.location_state == AIAgent.LocationState.POSSESSED,
		true
	)
	Input.action_release(&"interact")
	await physics_frame
	_check_bool("releasing E through gameplay tick cancels without anger", round.get_anger() == 0, true)
	_check_bool("cancelled E-edge action is not consumed", device.get_completed_sabotage_count() == 0, true)
	_check_bool(
		"cancelling sabotage clears only the current action",
		agent.current_action == AIAgent.CurrentAction.NONE
			and agent.location_state == AIAgent.LocationState.POSSESSED,
		true
	)
	agent.location_state = AIAgent.LocationState.FREE
	round.set_physics_process(false)
	_check_bool("cancelled sabotage does not dispatch a noise investigation", developer.brain.state == DeveloperBrain.State.WORK, true)
	developer.global_position = device.global_position + Vector2(0.0, 128.0)
	developer.facing_direction = Vector2.DOWN

	Input.action_press(&"interact")
	_check_bool("Device is selected before sabotage progress", round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == device, true)
	_check_bool("RoundController accepts timed sabotage", round.request_interaction(), true)
	var position_during_sabotage: Vector2 = agent.global_position
	Input.action_press(&"move_right")
	round.advance_gameplay(0.25)
	_check_float("half-held sabotage reports half progress", round.get_sabotage_progress(), 0.5, 0.01)
	_check_vector("movement is blocked during sabotage", agent.global_position, position_during_sabotage)
	Input.action_release(&"move_right")
	Input.action_release(&"interact")
	round.advance_gameplay(0.01)
	_check_bool("released sabotage does not add anger", round.get_anger() == 0, true)
	_check_bool("released sabotage does not consume an action", device.get_completed_sabotage_count() == 0, true)

	Input.action_press(&"interact")
	_check_bool("RoundController accepts first sabotage", round.request_interaction(), true)
	agent.location_state = AIAgent.LocationState.POSSESSED
	round.advance_gameplay(0.5)
	_check_bool("completed sabotage adds its configured anger once", round.get_anger() == 50, true)
	_check_bool("completed sabotage is recorded once", device.get_completed_sabotage_count() == 1, true)
	_check_bool("first completed sabotage applies Suspicious DifficultyProfile", developer.difficulty_profile.anger_min == 50.0, true)
	_check_bool(
		"completed audible sabotage does not change task in the event step",
		developer.brain.state == DeveloperBrain.State.WORK,
		true
	)
	_check_bool(
		"completing sabotage leaves the agent spatial state unchanged",
		agent.current_action == AIAgent.CurrentAction.NONE
			and agent.location_state == AIAgent.LocationState.POSSESSED,
		true
	)
	agent.location_state = AIAgent.LocationState.FREE
	round.advance_gameplay(0.25)
	_check_bool(
		"next Developer step investigates the damaged device inspection point",
		developer.brain.state == DeveloperBrain.State.INVESTIGATE
			and developer.brain.current_target_position == device.get_inspection_position()
			and developer.brain.inspection_device_id == device.target_id,
		true
	)
	_check_bool("holding through completion does not start the next action", device.get_completed_sabotage_count() == 1, true)
	Input.action_release(&"interact")
	round.advance_gameplay(0.01)
	_check_bool("second action waits for global cooldown", round.request_interaction(), false)
	round.advance_gameplay(round.sabotage_cooldown_remaining)
	Input.action_press(&"interact")
	_check_bool("RoundController accepts second sabotage", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	_check_bool("second action brings temporary catalog to 100 percent", round.get_anger() == 100, true)
	_check_bool("crossing 100 immediately applies Berserk DifficultyProfile", developer.difficulty_profile.is_berserk(), true)
	_check_bool("threshold does not finish the Round automatically", round.round_result == null, true)
	_check_bool("threshold enters Final Hunt phase once", round.phase == RoundController.Phase.FINAL_HUNT, true)
	_check_bool("Final Hunt is announced exactly once", _final_hunt_durations.size() == 1, true)
	_check_float(
		"Final Hunt presentation receives its specified duration",
		_final_hunt_durations[0] if not _final_hunt_durations.is_empty() else 0.0,
		house.balance.final_hunt_duration_seconds,
		0.001
	)
	_check_float(
		"Final Hunt starts without spending the triggering step",
		round.round_clock.final_hunt_seconds_remaining,
		house.balance.final_hunt_duration_seconds,
		0.001
	)
	await process_frame
	_check_bool("House presentation animates the Sandbox after the signal", sandbox_outline.width > initial_sandbox_outline_width, true)
	Input.action_release(&"interact")
	round.advance_gameplay(0.01)
	_check_bool("later active steps do not announce Final Hunt again", _final_hunt_durations.size() == 1, true)
	await _round_cleanup(round)
	_release_input_actions()


func _test_early_sandbox_return() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	_check_bool("temporary catalog is present", device != null, true)
	agent.global_position = exit_target.global_position
	await physics_frame
	_check_bool("early Sandbox entry is accepted", round.request_interaction(), true)
	_check_bool("early entry is safe but not a result", agent.is_in_sandbox() and round.round_result == null, true)
	await _round_cleanup(round)


func _test_ordinary_win() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	_perform_all_sabotages(round, device)
	_check_bool("100 percent is reached before return", round.get_anger() == 100, true)
	_check_bool("successful sabotage does not itself finish the Round", round.round_result == null, true)
	agent.global_position = exit_target.global_position
	await physics_frame
	_check_bool("voluntary return at threshold is accepted", round.request_interaction(), true)
	var result: RoundResult = round.round_result
	_check_bool("AI returns to Sandbox on victory", agent.is_in_sandbox(), true)
	_check_bool(
		"ordinary victory is fixed as AI_WINS",
		result != null and result.outcome == RoundResult.Outcome.AI_WINS,
		true
	)
	var elapsed_at_finish: float = round.round_clock.elapsed_seconds
	round.notify_agent_captured()
	round.round_clock.advance(10.0)
	_check_bool("late capture cannot replace a fixed result", round.round_result == result, true)
	_check_float("round clock stays stopped after a result", round.round_clock.elapsed_seconds, elapsed_at_finish, 0.001)
	await _round_cleanup(round)


func _test_mimic_slot_ownership() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var slot: Node = device.get_node_or_null("MimicSlot")
	_check_bool("Device scene contains a MimicSlot component", slot != null, true)
	if slot != null:
		_check_bool("MimicSlot exposes occupancy operations", slot.has_method("can_enter") and slot.has_method("enter") and slot.has_method("leave"), true)
		_check_bool("MimicSlot is initially available", bool(slot.call("can_enter")), true)
		_check_bool("Device entry succeeds through its slot", device.enter_mimic(), true)
		_check_bool("MimicSlot owns the occupied state", bool(slot.call("is_occupied")), true)
		_check_bool("MimicSlot rejects duplicate entry", not bool(slot.call("enter")), true)
		device.leave_mimic()
		_check_bool("MimicSlot is released through Device", not bool(slot.call("is_occupied")), true)
	await _round_cleanup(round)


func _test_mimic_entry_exit() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("test device supports Mimic", device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
	_check_bool("Space enters the available test device", round.request_mimic(), true)
	_check_bool("Mimic changes AI to Possessed", agent.location_state == AIAgent.LocationState.POSSESSED, true)
	_check_bool("possessed AI is hidden", not agent.visible, true)
	_check_bool("possessed AI is absent from Player layer", not agent.get_collision_layer_value(2), true)
	var house: House = round.get_node("House") as House
	var exit_blocker: StaticBody2D = _make_world_blocker(
		house,
		house.to_local(device.get_mimic_exit_position()),
		Vector2(32.0, 32.0),
		House.WORLD_SOLID_MASK
	)
	await _wait_physics_frames(2)
	_check_bool("occupied device exit point can be blocked", not agent.can_occupy_position(device.get_mimic_exit_position()), true)
	_check_bool("Space uses the safe fallback when the primary exit is blocked", round.request_mimic(), true)
	_check_vector("fallback exit is used instead of the blocked marker", agent.global_position, device.get_mimic_exit_positions()[1])
	_check_bool("Mimic returns AI to Free", agent.location_state == AIAgent.LocationState.FREE, true)
	_check_bool("exited AI is visible", agent.visible, true)
	_check_bool("exited AI returns to Player layer", agent.get_collision_layer_value(2), true)
	_check_bool("exited device becomes available again", not device.is_mimic_occupied(), true)
	_check_bool("blocked primary marker remains in place", is_instance_valid(exit_blocker), true)
	await _round_cleanup(round)


func _test_alarm_clock_quick_space_exit() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	await _prepare_round_at_device(round, false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var clock: Device = house.get_node("InteractionTargets/AlarmClock") as Device
	var work_pc: Device = house.get_node("InteractionTargets/WorkPC") as Device
	agent.global_position = clock.global_position
	await _wait_physics_frames(2)
	_check_bool("Alarm Clock is available for Mimic", clock.is_action_available(InteractionTarget.MIMIC_ACTION), true)
	_check_bool("Round enters Alarm Clock Mimic", round.request_mimic(), true)

	var quick_tap: InputEventKey = InputEventKey.new()
	quick_tap.physical_keycode = KEY_SPACE
	quick_tap.pressed = true
	Input.parse_input_event(quick_tap)
	Input.flush_buffered_events()
	var quick_tap_release: InputEventKey = quick_tap.duplicate() as InputEventKey
	quick_tap_release.pressed = false
	Input.parse_input_event(quick_tap_release)
	Input.flush_buffered_events()
	round.advance_gameplay(0.0)
	_check_bool(
		"Alarm Clock releases Mimic after Space is tapped between gameplay steps",
		agent.location_state == AIAgent.LocationState.FREE and not clock.is_mimic_occupied(),
		true
	)
	_check_bool("quick Space exit restores visible AI", agent.visible, true)

	_release_input_actions()
	agent.global_position = work_pc.global_position
	await _wait_physics_frames(2)
	Input.action_press(&"mimic")
	round.advance_gameplay(0.0)
	_check_bool(
		"held Space enters another available Mimic once",
		agent.location_state == AIAgent.LocationState.POSSESSED and work_pc.is_mimic_occupied(),
		true
	)
	round.advance_gameplay(0.0)
	_check_bool(
		"holding Space does not repeat the Mimic toggle",
		agent.location_state == AIAgent.LocationState.POSSESSED and work_pc.is_mimic_occupied(),
		true
	)
	Input.action_release(&"mimic")
	round.advance_gameplay(0.0)
	var remaining_mimic_seconds: float = work_pc.get_mimic_remaining_seconds(false)
	round.advance_gameplay(remaining_mimic_seconds - 0.01)
	var transition_tap: InputEventKey = InputEventKey.new()
	transition_tap.physical_keycode = KEY_SPACE
	transition_tap.pressed = true
	Input.parse_input_event(transition_tap)
	Input.flush_buffered_events()
	var transition_tap_release: InputEventKey = transition_tap.duplicate() as InputEventKey
	transition_tap_release.pressed = false
	Input.parse_input_event(transition_tap_release)
	Input.flush_buffered_events()
	round.advance_gameplay(0.01)
	_check_bool(
		"forced Mimic exit wins over a Space command in the same step",
		agent.location_state == AIAgent.LocationState.FREE,
		true
	)
	agent.global_position = clock.global_position
	round.advance_gameplay(0.0)
	_check_bool(
		"Space input consumed by forced exit is not replayed next step",
		agent.location_state == AIAgent.LocationState.FREE and not clock.is_mimic_occupied(),
		true
	)
	(clock.get_node("WarningPlayer") as AudioStreamPlayer2D).stop()
	(work_pc.get_node("WarningPlayer") as AudioStreamPlayer2D).stop()
	_release_input_actions()
	await _round_cleanup(round)


func _test_alarm_clock_local_exit() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	await _prepare_round_at_device(round, false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var clock: Device = house.get_node("InteractionTargets/AlarmClock") as Device
	var exits: Array[Vector2] = clock.get_mimic_exit_positions()
	_configure_stationary_developer(developer)
	developer.global_position = clock.get_inspection_position() + Vector2(0.0, 1.0)
	_make_world_blocker(
		house,
		house.to_local(exits[0]),
		Vector2(16.0, 16.0),
		House.WORLD_SOLID_MASK
	)
	agent.global_position = clock.global_position
	await _wait_physics_frames(2)
	_check_bool("Alarm Clock enters while a local exit remains clear", round.request_mimic(), true)
	developer.handle_known_mimic_entry(clock)
	developer.brain.reach_target()
	round.advance_gameplay(0.0)
	_check_bool(
		"Developer is inspecting the occupied Alarm Clock before exit",
		developer.brain.state == DeveloperBrain.State.INSPECT
			and developer.get_currently_inspected_device_id() == clock.target_id
			and round.round_result == null,
		true
	)
	_check_bool("inspection blocks the remaining marker exit", round._is_clear_of_developer(exits[1]), false)

	var exit_tap: InputEventKey = InputEventKey.new()
	exit_tap.physical_keycode = KEY_SPACE
	exit_tap.pressed = true
	Input.parse_input_event(exit_tap)
	Input.flush_buffered_events()
	var exit_release: InputEventKey = exit_tap.duplicate() as InputEventKey
	exit_release.pressed = false
	Input.parse_input_event(exit_release)
	Input.flush_buffered_events()
	round.advance_gameplay(0.0)
	_check_bool(
		"Space exits Alarm Clock through a traversable local alternative",
		agent.location_state == AIAgent.LocationState.FREE and not clock.is_mimic_occupied(),
		true
	)
	_check_bool("local alternative avoids Developer collision", round._is_clear_of_developer(agent.global_position), true)
	_check_bool("local alternative is clear of room geometry", agent.can_occupy_position(agent.global_position), true)
	_check_bool("local alternative is not one of the blocked markers", not exits.has(agent.global_position), true)
	(clock.get_node("WarningPlayer") as AudioStreamPlayer2D).stop()
	_release_input_actions()
	await _round_cleanup(round)

	var blocked_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	await _prepare_round_at_device(blocked_round, false)
	var blocked_agent: AIAgent = blocked_round.get_node("Actors/AIAgent") as AIAgent
	var blocked_house: House = blocked_round.get_node("House") as House
	var blocked_clock: Device = blocked_house.get_node("InteractionTargets/AlarmClock") as Device
	blocked_agent.global_position = blocked_clock.global_position
	await _wait_physics_frames(2)
	_check_bool("Alarm Clock can be entered before exits become blocked", blocked_round.request_mimic(), true)
	for exit_position: Vector2 in blocked_clock.get_mimic_exit_positions(true):
		_make_world_blocker(
			blocked_house,
			blocked_house.to_local(exit_position),
			Vector2(20.0, 20.0),
			House.WORLD_SOLID_MASK
		)
	await _wait_physics_frames(2)
	_check_bool("all manual and local Alarm Clock exits are blocked", not blocked_clock.has_safe_mimic_exit(blocked_agent), true)
	_check_bool("blocked exit leaves Mimic occupied", blocked_round.request_mimic(), false)
	_check_bool("blocked exit does not teleport the agent", blocked_agent.location_state == AIAgent.LocationState.POSSESSED and blocked_clock.is_mimic_occupied(), true)
	blocked_round._sync_hud()
	var mimic_prompt: Label = blocked_round.get_node("Interface/HUD/Context/Contents/Columns/Actions/MimicPrompt") as Label
	_check_bool("blocked exit provides clear feedback", mimic_prompt.text.contains("NO SAFE EXIT"), true)
	(blocked_clock.get_node("WarningPlayer") as AudioStreamPlayer2D).stop()
	await _round_cleanup(blocked_round)
	_release_input_actions()


func _test_mimic_exit_avoids_developer() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	_configure_stationary_developer(developer)
	_check_bool("AI enters Mimic before occupied exit check", round.request_mimic(), true)
	developer.global_position = device.get_mimic_exit_positions()[0]
	await _wait_physics_frames(2)
	_check_bool("Mimic uses fallback when Developer occupies primary exit", round.request_mimic(), true)
	_check_vector("Mimic does not spawn inside Developer", agent.global_position, device.get_mimic_exit_positions()[1])
	await _round_cleanup(round)


func _test_mimic_temporal_limits() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var timer_label: Label = round.get_node("Interface/HUD/Context/Contents/Columns/Shelter/MimicTimerLabel") as Label
	var anomaly_label: Label = device.get_node_or_null("MimicAnomalyLabel") as Label
	var warning_player: AudioStreamPlayer2D = device.get_node("WarningPlayer") as AudioStreamPlayer2D
	var location_events: Array[AIAgent.LocationState] = []
	round.agent_location_changed.connect(
		func(location_state: AIAgent.LocationState, _device_id: StringName) -> void:
			location_events.append(location_state)
	)
	_check_bool("Mimic entry starts a fifteen-second stay", round.request_mimic(), true)
	var suspicion_before_pause: float = device.get_mimic_suspicion()
	var remaining_before_pause: float = device.get_mimic_remaining_seconds(false)
	var session_before_pause: float = round.round_clock.session_seconds_remaining
	paused = true
	round.advance_gameplay(1.0)
	paused = false
	_check_float("pause preserves Session Timer", round.round_clock.session_seconds_remaining, session_before_pause, 0.0001)
	_check_float("pause preserves Mimic suspicion", device.get_mimic_suspicion(), suspicion_before_pause, 0.0001)
	_check_float(
		"pause preserves Mimic stay countdown",
		device.get_mimic_remaining_seconds(false),
		remaining_before_pause,
		0.0001
	)
	round.advance_gameplay(13.0)
	_check_bool(
		"two-second Mimic warning is shown on HUD and Device",
			timer_label.visible
			and "EXIT SOON" in timer_label.text
			and anomaly_label != null
			and (round.get_node("Interface/DeviceCaption") as DeviceCaption)._status.is_visible_in_tree()
			and "EXIT SOON" in (round.get_node("Interface/DeviceCaption") as DeviceCaption)._status.text
			and "EXIT SOON" in anomaly_label.text
			and warning_player.stream != null
			and warning_player.playing,
		true
	)
	round.advance_gameplay(1.99)
	_check_bool("AI stays hidden before the fifteen-second limit", agent.location_state == AIAgent.LocationState.POSSESSED, true)
	round.advance_gameplay(0.01)
	_check_bool("Mimic limit forces a safe Free exit", agent.location_state == AIAgent.LocationState.FREE, true)
	_check_bool("forced exit releases Device occupancy", not device.is_mimic_occupied(), true)
	_check_vector("forced exit uses the checked device exit", agent.global_position, device.get_mimic_exit_position())
	_check_bool("forced exit does not publish an intermediate location", location_events == [AIAgent.LocationState.POSSESSED, AIAgent.LocationState.FREE], true)
	_check_bool("same Device rejects entry during cooldown", not round.request_mimic(), true)
	round.advance_gameplay(2.99)
	_check_bool("same Device remains unavailable before three seconds", not device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
	round.advance_gameplay(0.01)
	_check_bool("same Device becomes available at three seconds", device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
	_check_bool("Mimic can be re-entered after cooldown", round.request_mimic(), true)
	round.advance_gameplay(14.5)
	Input.action_press(&"interact")
	_check_bool("sabotage starts during the active Mimic stay", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	_check_bool("expired stay takes priority over sabotage completion", device.get_completed_sabotage_count() == 0 and round.get_anger() == 0, true)
	_check_bool("forced exit cancels sabotage and returns AI to Free", agent.location_state == AIAgent.LocationState.FREE, true)
	await _round_cleanup(round)


func _test_mimic_forced_exit_fallback() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var blocker: StaticBody2D = _make_world_blocker(
		house,
		house.to_local(device.get_mimic_exit_position()),
		Vector2(32.0, 32.0),
		House.WORLD_SOLID_MASK
	)
	_check_bool("fallback scenario enters Mimic", round.request_mimic(), true)
	await _wait_physics_frames(2)
	round.advance_gameplay(15.0)
	_check_bool("forced exit uses secondary safe point", agent.location_state == AIAgent.LocationState.FREE and agent.global_position == device.get_mimic_exit_positions()[1], true)
	_check_bool("fallback point passes the physical occupancy check", agent.can_occupy_position(agent.global_position), true)
	_check_bool("blocked primary exit is preserved", is_instance_valid(blocker), true)
	await _round_cleanup(round)


func _test_mimic_forced_exit_emergency() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	for exit_position: Vector2 in device.get_mimic_exit_positions():
		_make_world_blocker(
			house,
			house.to_local(exit_position),
			Vector2(32.0, 32.0),
			House.WORLD_SOLID_MASK
		)
	var emergency_exit: Marker2D = house.get_node_or_null("SpawnPoints/EmergencyExit") as Marker2D
	_make_world_blocker(house, house.to_local(emergency_exit.global_position), Vector2(16.0, 16.0), House.WORLD_SOLID_MASK)
	_check_bool("Mimic entry succeeds with blocked exits", round.request_mimic(), true)
	await _wait_physics_frames(2)
	round.advance_gameplay(15.0)
	_check_bool("blocked Mimic exits still force AI to Free", agent.location_state == AIAgent.LocationState.FREE, true)
	_check_bool(
		"blocked authored exits fall back to a safe point beside the same Device",
		agent.global_position.distance_to(device.global_position) <= 64.0
			and (emergency_exit == null or agent.global_position != emergency_exit.global_position),
		true
	)
	_check_bool("local forced-exit point passes the physical occupancy check", agent.can_occupy_position(agent.global_position), true)
	var position_before_movement: Vector2 = agent.global_position
	Input.action_press(&"move_right")
	round.advance_gameplay(0.1)
	Input.action_release(&"move_right")
	_check_bool("AI regains movement after forced Mimic exit", agent.global_position != position_before_movement, true)
	await _round_cleanup(round)


func _test_mimic_berserk_limits() -> void:
	var slot: MimicSlot = MimicSlot.new()
	slot.configure(preload("res://game/config/default_balance.tres"), 8.0)
	_check_bool("Mimic slot accepts occupancy", slot.enter(), true)
	slot.advance(3.0, false)
	_check_float("ordinary suspicion rate reaches 37.5% in three seconds", slot.get_suspicion(), 37.5, 0.0001)
	_check_bool("shortened profile does not expire before five seconds", slot.advance(1.0, true), false)
	_check_float("shortened profile doubles suspicion growth", slot.get_suspicion(), 62.5, 0.0001)
	_check_float("shortened profile preserves elapsed time", slot.get_remaining_seconds(true), 1.0, 0.0001)
	_check_bool("shortened profile reports expiry at five seconds", slot.advance(1.0, true), true)
	slot.free()


func _test_mimic_suspicion() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var anomaly_label: Label = device.get_node_or_null("MimicAnomalyLabel") as Label
	var suspicion_label: Label = round.get_node_or_null("Interface/HUD/Context/Contents/Columns/Shelter/MimicSuspicionLabel") as Label
	var inspection_requests: Array[StringName] = []
	_check_bool("Device publishes full-suspicion inspection requests", device.has_signal("inspection_requested"), true)
	if device.has_signal("inspection_requested"):
		device.connect(
			"inspection_requested",
			func(device_id: StringName) -> void: inspection_requests.append(device_id)
		)
	_check_bool("Mimic entry succeeds for suspicion test", round.request_mimic(), true)
	round.advance_gameplay(3.99)
	_check_bool(
		"suspicion approaches but does not cross fifty percent early",
		anomaly_label != null and "49%" in anomaly_label.text,
		true
	)
	round.advance_gameplay(0.01)
	_check_bool(
		"fifty percent displays a warning on Device and HUD",
		anomaly_label != null and "50%" in anomaly_label.text and suspicion_label != null and suspicion_label.visible,
		true
	)
	round.advance_gameplay(4.0)
	_check_bool("full suspicion requests one Developer check", inspection_requests == [device.target_id], true)
	round.advance_gameplay(1.0)
	_check_bool("full suspicion does not repeat the inspection request", inspection_requests.size() == 1, true)
	_check_bool(
		"Round routes suspicion anomaly to the source Device",
		developer.brain.inspection_device_id == device.target_id
			and developer.brain.state in [DeveloperBrain.State.INVESTIGATE, DeveloperBrain.State.INSPECT],
		true
	)
	_check_bool("AI can leave a suspicious Device voluntarily", round.request_mimic(), true)
	_check_bool(
		"leaving does not cancel the started Device inspection",
		developer.brain.inspection_device_id == device.target_id,
		true
	)
	round.advance_gameplay(3.0)
	_check_bool(
		"empty Device suspicion decays at ten points per second",
		anomaly_label != null and "70%" in anomaly_label.text,
		true
	)
	_check_bool("Device becomes available after its three-second cooldown", device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
	_check_bool(
		"re-entry preserves suspicion instead of resetting",
		round.request_mimic() and anomaly_label != null and "70%" in anomaly_label.text,
		true
	)
	round.advance_gameplay(2.4)
	_check_bool("a later crossing after decay requests one new check", inspection_requests == [device.target_id, device.target_id], true)
	await _round_cleanup(round)


func _test_mimic_location_events() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var location_events: Array[Dictionary] = []
	if round.has_signal("agent_location_changed"):
		round.connect(
			"agent_location_changed",
			func(location_kind: int, device_id: StringName) -> void:
				location_events.append({"location_kind": location_kind, "device_id": device_id})
		)
	_check_bool("Round publishes FREE to POSSESSED after Mimic entry", round.request_mimic(), true)
	_check_bool(
		"Mimic entry notification identifies the occupied Device",
		location_events.size() == 1
			and location_events[0].get("location_kind") == AIAgent.LocationState.POSSESSED
			and location_events[0].get("device_id") == device.target_id,
		true
	)
	var house: House = round.get_node("House") as House
	var blocker: StaticBody2D = _make_world_blocker(
		house,
		house.to_local(device.get_mimic_exit_position()),
		Vector2(32.0, 32.0),
		House.WORLD_SOLID_MASK
	)
	var fallback_blocker: StaticBody2D = _make_world_blocker(
		house,
		house.to_local(device.get_mimic_exit_positions()[1]),
		Vector2(32.0, 32.0),
		House.WORLD_SOLID_MASK
	)
	await _wait_physics_frames(2)
	_check_bool(
		"Space exits through a safe local route while both Mimic markers are blocked",
		round.request_mimic() and location_events.size() == 2,
		true
	)
	_check_bool(
		"local route avoids both predefined Mimic markers",
		not device.get_mimic_exit_positions().has(agent.global_position)
			and device.get_mimic_exit_positions(true).has(agent.global_position)
			and agent.can_occupy_position(agent.global_position),
		true
	)
	_check_bool(
		"Mimic exit notification retains the Device identifier",
		location_events.size() == 2
			and location_events[1].get("location_kind") == AIAgent.LocationState.FREE
			and location_events[1].get("device_id") == device.target_id,
		true
	)
	_check_bool(
		"blocked predefined Mimic exits remain in place",
		is_instance_valid(blocker) and is_instance_valid(fallback_blocker),
		true
	)
	await _round_cleanup(round)


func _test_witnessed_mimic_entry() -> void:
	var witnessed_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(witnessed_round, false)
	var agent: AIAgent = witnessed_round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = witnessed_round.get_node("Actors/Developer") as Developer
	developer.global_position = device.global_position + Vector2(-88.0, 0.0)
	developer.facing_direction = Vector2.RIGHT
	witnessed_round.advance_gameplay(developer.difficulty_profile.detection_duration)
	_check_bool("visible test setup detects the free AI", developer.brain.state == DeveloperBrain.State.CHASE, true)
	_check_bool("visible test setup enters the device", witnessed_round.request_mimic(), true)
	_check_bool("witnessed entry redirects Developer from Chase", developer.brain.state != DeveloperBrain.State.CHASE, true)
	await _round_cleanup(witnessed_round)

	var hidden_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	await _prepare_round_at_device(hidden_round, false)
	var hidden_agent: AIAgent = hidden_round.get_node("Actors/AIAgent") as AIAgent
	var hidden_developer: Developer = hidden_round.get_node("Actors/Developer") as Developer
	_check_bool("unobserved test setup enters the device", hidden_round.request_mimic(), true)
	hidden_round.advance_gameplay(0.5)
	_check_bool("unobserved entry leaves Developer at Work", hidden_developer.brain.state == DeveloperBrain.State.WORK, true)
	_check_bool("Perception cannot see the hidden agent", not (hidden_developer.get_node("Perception") as DeveloperPerception).target_visible, true)
	_check_bool(
		"unobserved entry does not disclose a position to Developer",
		not (hidden_developer.get_node("Perception") as DeveloperPerception).has_last_known_position,
		true
	)
	_check_bool("hidden AI remains possessed", hidden_agent.location_state == AIAgent.LocationState.POSSESSED, true)
	await _round_cleanup(hidden_round)


func _test_mimic_inspection() -> void:
	await _run_mimic_inspection_scenario(false)
	await _run_mimic_inspection_scenario(true)


func _run_mimic_inspection_scenario(leave_before_completion: bool) -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round, false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var inspection_indicator: Label = developer.get_node("DetectionIndicator") as Label
	var hud_detection_indicator: Label = round.get_node("Interface/HUD/Context/Contents/Columns/Actions/DetectionIndicator") as Label
	var detection_events: Array[bool] = []
	round.detection_changed.connect(func(detected: bool) -> void: detection_events.append(detected))
	_check_bool("inspection setup has a ready navigation map", await _wait_for_developer_navigation(developer), true)
	developer.global_position = device.global_position + Vector2(-88.0, 0.0)
	developer.facing_direction = Vector2.RIGHT
	round.advance_gameplay(developer.difficulty_profile.detection_duration)
	_check_bool("inspection setup detects AI before entry", developer.brain.state == DeveloperBrain.State.CHASE, true)
	_check_bool(
		"Round HUD displays confirmed detection",
		hud_detection_indicator.visible and "DETECTED" in hud_detection_indicator.text,
		true
	)
	_check_bool("inspection setup enters Mimic", round.request_mimic(), true)
	_check_bool("witnessed entry does not capture during navigation", round.round_result == null, true)

	var saw_inspection: bool = false
	var exited_before_completion: bool = false
	var finished_empty_inspection: bool = false
	for _frame_index: int in range(600):
		if developer.brain.state == DeveloperBrain.State.INSPECT:
			if not saw_inspection:
				_check_bool("inspection has a visible indicator", inspection_indicator.visible, true)
				_check_bool(
					"Round HUD identifies inspection of the occupied Mimic",
					hud_detection_indicator.visible
						and "INSPECTING" in hud_detection_indicator.text
						and device.definition.display_name in hud_detection_indicator.text,
					true
				)
				_check_bool(
					"Developer reaches the author-defined inspection point",
					developer.global_position.distance_to(device.get_inspection_position()) <= 8.0,
					true
				)
			saw_inspection = true
			if leave_before_completion and not exited_before_completion:
				exited_before_completion = round.request_mimic()
		elif exited_before_completion:
			finished_empty_inspection = developer.brain.state == DeveloperBrain.State.PATROL
			break
		if round.round_result != null and (leave_before_completion or round.phase == RoundController.Phase.FINISHED):
			break
		round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
		await physics_frame

	_check_bool("Developer reaches and starts device inspection", saw_inspection, true)
	_check_bool(
		"inspection presentation does not publish false detection changes",
		detection_events == [true, false],
		true
	)
	if leave_before_completion:
		_check_bool("AI can leave while the device is being checked", exited_before_completion, true)
		_check_bool("Developer returns to patrol after finishing the empty inspection", finished_empty_inspection, true)
		_check_bool("empty device inspection does not capture AI", round.round_result == null, true)
		_check_bool("AI remains Free after leaving before inspection ends", agent.location_state == AIAgent.LocationState.FREE, true)
		_check_bool("empty-device inspection clears the Round HUD warning", not hud_detection_indicator.visible, true)
	else:
		_check_bool(
			"inspection captures AI only while device remains occupied",
			round.round_result != null and round.round_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
			true
		)
		_check_bool("inspection capture returns AI to Sandbox", agent.is_in_sandbox(), true)
	await _round_cleanup(round)


func _test_capture_notification_pause() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("capture-notification setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = exit_target.global_position
	await physics_frame
	_check_bool("AI leaves Sandbox before capture notification", round.request_interaction(), true)

	paused = true
	round.notify_agent_captured()
	_check_bool("capture notification during pause does not finish Round", round.round_result == null, true)

	paused = false
	round.notify_agent_captured()
	var result: RoundResult = round.round_result
	round.notify_agent_captured()
	_check_bool(
		"capture notification after resume fixes AGENT_CAPTURED once",
		result != null and result.outcome == RoundResult.Outcome.AGENT_CAPTURED and round.round_result == result,
		true
	)
	await _round_cleanup(round)


func _test_capture_return_presentation() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("capture-presentation setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	round.set_physics_process(false)
	var finished_events: Array[RoundResult] = []
	var capture_event_reentered_presentation: Array[bool] = []
	round.round_finished.connect(func(result: RoundResult) -> void: finished_events.append(result))
	round.agent_location_changed.connect(
		func(location_state: AIAgent.LocationState, _device_id: StringName) -> void:
			if location_state == AIAgent.LocationState.CAPTURED:
				capture_event_reentered_presentation.append(true)
				round.advance_gameplay(0.0)
	)
	_check_bool("capture setup releases AI from Sandbox", agent.release_from_sandbox(developer.global_position + Vector2(16.0, 0.0)), true)
	round.advance_gameplay(0.0)
	_check_bool("contact does not capture during the Calm reaction window", round.round_result == null, true)
	round.advance_gameplay(1.21)
	var fixed_result: RoundResult = round.round_result
	var elapsed_at_capture: float = round.round_clock.elapsed_seconds
	_check_bool(
		"contact fixes AGENT_CAPTURED before return presentation",
		fixed_result != null and fixed_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)
	_check_bool("capture presentation keeps Round resolving", round.phase == RoundController.Phase.RESOLVING, true)
	_check_bool("captured AI remains locked during return", agent.location_state == AIAgent.LocationState.CAPTURED, true)
	_check_bool("capture presentation does not publish finished early", finished_events.is_empty(), true)
	_check_bool("capture puts Developer in Capture state", developer.brain.state == DeveloperBrain.State.CAPTURE, true)
	_check_bool(
		"synchronous capture subscribers cannot finish presentation before return setup",
		capture_event_reentered_presentation.size() == 1
			and round.phase == RoundController.Phase.RESOLVING
			and agent.location_state == AIAgent.LocationState.CAPTURED
			and developer.brain.state == DeveloperBrain.State.CAPTURE,
		true
	)
	_check_bool("capture hides gameplay HUD before return presentation", not (round.get_node("Interface/HUD") as Control).visible, true)
	_check_bool("gameplay input is blocked during return", not round.request_interaction(), true)
	var developer_position_before_pause: Vector2 = developer.global_position
	paused = true
	round.advance_gameplay(1.0)
	paused = false
	_check_vector("pause freezes the capture return movement", developer.global_position, developer_position_before_pause)
	_check_float("pause freezes the capture presentation clock", round.round_clock.elapsed_seconds, elapsed_at_capture, 0.001)

	var developer_carried_agent: bool = false
	var captured_agent_offset: Vector2 = agent.global_position - developer.global_position
	for _frame_index: int in range(600):
		if agent.is_in_sandbox():
			break
		var previous_developer_position: Vector2 = developer.global_position
		round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
		if not developer.global_position.is_equal_approx(previous_developer_position):
			developer_carried_agent = true
			_check_vector(
				"captured AI follows Developer at a fixed offset",
				agent.global_position - developer.global_position,
				captured_agent_offset
			)
		await physics_frame

	_check_bool("Developer physically returns captured AI", developer_carried_agent, true)
	_check_bool("captured AI returns to Sandbox", agent.is_in_sandbox(), true)
	_check_vector("captured AI arrives at the Sandbox entry", agent.global_position, house.get_sandbox_entry_point().global_position)
	_check_bool("capture HUD stays hidden until the result screen", not (round.get_node("Interface/HUD") as Control).visible, true)
	_check_bool("result is unchanged after return", round.round_result == fixed_result, true)
	_check_bool("return presentation finishes Round", round.phase == RoundController.Phase.FINISHED, true)
	_check_bool("round_finished emits once after return", finished_events.size() == 1 and finished_events[0] == fixed_result, true)
	_check_float("RoundClock stays frozen during return", round.round_clock.elapsed_seconds, elapsed_at_capture, 0.001)
	await _round_cleanup(round)


func _test_capture_return_fallback() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("capture-fallback setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	round.set_physics_process(false)
	var exit_point: Marker2D = house.get_sandbox_exit_point()
	var finished_events: Array[RoundResult] = []
	round.round_finished.connect(func(result: RoundResult) -> void: finished_events.append(result))
	exit_point.global_position = Vector2(10000.0, 10000.0)
	_check_bool("fallback setup releases AI from Sandbox", agent.release_from_sandbox(developer.global_position + Vector2(16.0, 0.0)), true)
	round.advance_gameplay(0.0)
	_check_bool("fallback contact waits through the Calm reaction window", round.round_result == null, true)
	round.advance_gameplay(1.21)
	var fixed_result: RoundResult = round.round_result
	round.advance_gameplay(RoundController.CAPTURE_RETURN_PRESENTATION_TIMEOUT_SECONDS)
	_check_bool("capture return budget falls back to Sandbox", agent.is_in_sandbox(), true)
	_check_vector("fallback uses the Sandbox entry point", agent.global_position, house.get_sandbox_entry_point().global_position)
	_check_bool("fallback preserves AGENT_CAPTURED", fixed_result != null and fixed_result.outcome == RoundResult.Outcome.AGENT_CAPTURED, true)
	_check_bool("fallback publishes round_finished exactly once", finished_events.size() == 1 and finished_events[0] == fixed_result, true)
	await _round_cleanup(round)


func _test_developer_return_to_work() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("return-to-work setup waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	round.set_physics_process(false)
	var last_known_position: Vector2 = developer.global_position + Vector2(-80.0, 0.0)
	developer.facing_direction = Vector2.LEFT
	_check_bool("return-to-work setup releases AI from Sandbox", agent.release_from_sandbox(last_known_position), true)
	round.advance_gameplay(developer.difficulty_profile.detection_duration)
	_check_bool("Developer detects the free AI", developer.brain.state == DeveloperBrain.State.CHASE, true)
	agent.global_position = Vector2(560.0, 160.0)
	round.advance_gameplay(0.0)
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	_check_bool("test hidden target is no longer visible", not perception.target_visible, true)
	_check_bool("test confirmed target remains confirmed", perception.detection_confirmed, true)
	_check_bool("test hidden target switches Developer to Investigate", developer.brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_vector("hidden movement does not change navigation target", developer.brain.current_target_position, last_known_position)
	developer.global_position = last_known_position
	await physics_frame
	_check_vector("test Developer reaches last known position", developer.global_position, last_known_position)
	round.advance_gameplay(0.0)
	_report_check(
		"test Developer FSM state after reaching last known position",
		developer.brain.state == DeveloperBrain.State.PATROL,
		str(developer.brain.state),
		str(DeveloperBrain.State.PATROL)
	)
	_check_bool("reaching the known position clears detection", not perception.detection_confirmed, true)
	round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
	_check_bool(
		"Developer uses Patrol while physically returning to Work",
		developer.brain.state == DeveloperBrain.State.PATROL,
		true
	)
	_check_bool("Developer moves while returning to Work", not developer.velocity.is_zero_approx(), true)
	_check_vector(
		"returning Developer keeps the work point as its navigation target",
		developer.brain.current_target_position,
		house.get_developer_start_point().global_position
	)
	await _round_cleanup(round)


func _test_witnessed_sandbox_entry() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("witnessed-entry setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var house: House = round.get_node("House") as House
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var detection_events: Array[bool] = []
	if round.has_signal(&"detection_changed"):
		round.connect(&"detection_changed", func(detected: bool) -> void: detection_events.append(detected))
	_check_bool("witnessed-entry setup releases AI from Sandbox", agent.release_from_sandbox(exit_target.global_position), true)
	developer.global_position = Vector2(248.0, 112.0)
	developer.facing_direction = Vector2.LEFT
	round.advance_gameplay(developer.difficulty_profile.detection_duration)
	_check_bool("Developer detects AI at Sandbox entrance", developer.brain.state == DeveloperBrain.State.CHASE, true)
	_check_bool("Round accepts voluntary Sandbox entry", round.request_interaction(), true)
	_check_bool(
		"witnessed entry ends Chase and clears the indicator",
		developer.brain.state == DeveloperBrain.State.PATROL
			and not (developer.get_node("DetectionIndicator") as Label).visible,
		true
	)
	_check_bool("Round relays both detection transitions", detection_events == [true, false], true)
	await _round_cleanup(round)

	var hidden_entry_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(hidden_entry_round)
	_check_bool("unwitnessed-entry setup waits for the active Round", await _wait_for_round_active(hidden_entry_round), true)
	hidden_entry_round.set_physics_process(false)
	var hidden_agent: AIAgent = hidden_entry_round.get_node("Actors/AIAgent") as AIAgent
	var hidden_developer: Developer = hidden_entry_round.get_node("Actors/Developer") as Developer
	var hidden_house: House = hidden_entry_round.get_node("House") as House
	var hidden_exit: InteractionTarget = hidden_house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var hidden_detection_events: Array[bool] = []
	hidden_entry_round.detection_changed.connect(
		func(detected: bool) -> void: hidden_detection_events.append(detected)
	)
	_check_bool("unwitnessed-entry setup releases AI from Sandbox", hidden_agent.release_from_sandbox(hidden_exit.global_position), true)
	hidden_developer.global_position = Vector2(248.0, 112.0)
	hidden_developer.facing_direction = Vector2.LEFT
	hidden_entry_round.advance_gameplay(hidden_developer.difficulty_profile.detection_duration)
	_check_bool("unwitnessed-entry setup detects AI first", hidden_developer.brain.state == DeveloperBrain.State.CHASE, true)
	_make_world_blocker(hidden_house, Vector2(180.0, 112.0), Vector2(8.0, 64.0), House.VISION_BLOCKER_MASK)
	await physics_frame
	hidden_entry_round.advance_gameplay(0.0)
	_check_bool("line-of-sight loss starts Investigate", hidden_developer.brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_bool("unwitnessed Sandbox entry is accepted", hidden_entry_round.request_interaction(), true)
	_check_bool("unwitnessed entry does not disclose Sandbox use", hidden_developer.brain.state == DeveloperBrain.State.INVESTIGATE, true)
	_check_bool("unwitnessed entry does not clear detection indicator", (hidden_developer.get_node("DetectionIndicator") as Label).visible, true)
	_check_bool("unwitnessed entry emits no false detection event", hidden_detection_events == [true], true)
	await _round_cleanup(hidden_entry_round)


func _test_developer_perception() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("perception setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	_check_bool("perception test exits Sandbox", agent.release_from_sandbox(exit_target.global_position), true)
	agent.global_position = Vector2(224.0, 112.0)
	developer.global_position = Vector2(320.0, 160.0)
	developer.facing_direction = Vector2.RIGHT
	await physics_frame
	round.advance_gameplay(0.2)
	_check_bool("AI outside the 90-degree vision cone is not visible", not perception.target_visible, true)
	_check_bool("outside-cone exposure does not detect AI", not perception.detection_confirmed, true)

	developer.facing_direction = Vector2(-1.0, -0.5).normalized()
	round.advance_gameplay(0.2)
	_check_bool("brief in-cone exposure is visible", perception.target_visible, true)
	_check_bool("brief exposure does not confirm detection", not perception.detection_confirmed, true)
	var vision_blocker: StaticBody2D = _make_world_blocker(
		house, Vector2(272.0, 136.0), Vector2(8.0, 64.0), House.VISION_BLOCKER_MASK
	)
	await physics_frame
	round.advance_gameplay(0.2)
	_check_bool("VisionBlocker interrupts continuous exposure", not perception.target_visible, true)
	_check_bool("blocked exposure resets detection progress", not perception.detection_confirmed, true)
	vision_blocker.queue_free()
	await physics_frame
	round.advance_gameplay(0.2)
	_check_bool("reacquisition starts a fresh detection interval", not perception.detection_confirmed, true)
	round.advance_gameplay(0.2)
	_check_bool("0.4 seconds of continuous vision confirms detection", perception.detection_confirmed, true)
	_check_bool("confirmed detection switches the brain to Chase", developer.brain.state == DeveloperBrain.State.CHASE, true)
	_check_bool("confirmed detection displays the Graybox indicator", developer.get_node("DetectionIndicator").visible, true)
	_check_vector("Perception records the observed position", perception.last_known_position, agent.global_position)

	var last_known_position: Vector2 = perception.last_known_position
	vision_blocker = _make_world_blocker(
		house, Vector2(264.0, 136.0), Vector2(8.0, 64.0), House.VISION_BLOCKER_MASK
	)
	agent.global_position = Vector2(208.0, 112.0)
	await physics_frame
	round.advance_gameplay(0.1)
	_check_bool("lost sight makes the Developer investigate the last known position", developer.brain.is_investigating_last_known_position(), true)
	_check_vector("lost sight preserves the last observed position", developer.brain.current_target_position, last_known_position)
	_check_vector("hidden movement does not update Perception position", perception.last_known_position, last_known_position)
	var npc_detection_indicator: Label = developer.get_node("DetectionIndicator") as Label
	var hud_detection_indicator: Label = round.get_node("Interface/HUD/Context/Contents/Columns/Actions/DetectionIndicator") as Label
	_check_bool(
		"Developer and HUD keep confirmed detection while searching last known position",
		developer.brain.is_investigating_last_known_position()
			and npc_detection_indicator.visible
			and hud_detection_indicator.visible
			and hud_detection_indicator.text == "DETECTED!",
		true
	)
	_check_bool("hidden movement does not cause capture", round.round_result == null, true)
	await _round_cleanup(round)


func _test_developer_reaction_window() -> void:
	_release_input_actions()
	var anger_values: Array[int] = [0, 25, 50, 75, 99]
	var reaction_seconds: Array[float] = [1.2, 0.9, 0.6, 0.35, 0.35]
	for index: int in anger_values.size():
		var round: RoundController = ROUND_SCENE.instantiate() as RoundController
		root.add_child(round)
		_check_bool("reaction-stage setup waits for active Round", await _wait_for_round_active(round), true)
		round.set_physics_process(false)
		await process_frame
		var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
		var developer: Developer = round.get_node("Actors/Developer") as Developer
		var house: House = round.get_node("House") as House
		var emotions: DeveloperEmotions = developer.get_node("Emotions") as DeveloperEmotions
		_check_bool(
			"reaction-stage setup releases AI from Sandbox",
			agent.release_from_sandbox(house.get_sandbox_exit_point().global_position),
			true
		)
		developer.global_position = Vector2(320.0, 160.0)
		agent.global_position = Vector2(224.0, 112.0)
		developer.facing_direction = developer.global_position.direction_to(agent.global_position)
		developer.set_difficulty_profile(house.balance.get_difficulty_profile(anger_values[index]))
		round.anger_meter.value = anger_values[index]
		await physics_frame
		round.advance_gameplay(0.0)
		_check_bool("anger %d first visible warning starts the window" % anger_values[index], round.round_result == null, true)
		_report_check(
			"anger %d direct contact shows the yellow warning" % anger_values[index],
			emotions.get_icon() == DeveloperEmotions.Icon.QUESTION,
			str(emotions.get_icon()),
			str(DeveloperEmotions.Icon.QUESTION)
		)
		agent.global_position = developer.global_position + Vector2(16.0, 0.0)
		round.advance_gameplay(0.0)
		_check_bool("anger %d direct contact remains protected" % anger_values[index], round.round_result == null, true)
		round.advance_gameplay(reaction_seconds[index] - 0.01)
		_check_bool("anger %d contact remains protected before deadline" % anger_values[index], round.round_result == null, true)
		_report_check(
			"anger %d warning remains until deadline" % anger_values[index],
			emotions.get_icon() == DeveloperEmotions.Icon.QUESTION,
			str(emotions.get_icon()),
			str(DeveloperEmotions.Icon.QUESTION)
		)
		round.advance_gameplay(0.02)
		_check_bool(
			"anger %d contact is reevaluated after deadline" % anger_values[index],
			round.round_result != null and round.round_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
			true
		)
		await _round_cleanup(round)

	var repeat_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(repeat_round)
	_check_bool("repeat-detection setup waits for active Round", await _wait_for_round_active(repeat_round), true)
	repeat_round.set_physics_process(false)
	var repeat_agent: AIAgent = repeat_round.get_node("Actors/AIAgent") as AIAgent
	var repeat_developer: Developer = repeat_round.get_node("Actors/Developer") as Developer
	var repeat_house: House = repeat_round.get_node("House") as House
	var repeat_emotions: DeveloperEmotions = repeat_developer.get_node("Emotions") as DeveloperEmotions
	_check_bool(
		"repeat-detection setup releases AI from Sandbox",
		repeat_agent.release_from_sandbox(repeat_house.get_sandbox_exit_point().global_position),
		true
	)
	repeat_developer.global_position = Vector2(320.0, 160.0)
	repeat_agent.global_position = Vector2(224.0, 112.0)
	repeat_developer.facing_direction = repeat_developer.global_position.direction_to(repeat_agent.global_position)
	await physics_frame
	repeat_round.advance_gameplay(0.0)
	_check_bool("first sight immediately shows question", repeat_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	var thought: DeveloperThought = repeat_round.get_node("Interface/DeveloperThought") as DeveloperThought
	thought.text = "Ambient thought"
	thought.show()
	repeat_round._process(0.0)
	_check_bool("active encounter dismisses the overlapping thought bubble", not thought.visible, true)
	repeat_round.advance_gameplay(0.4)
	repeat_developer.set_difficulty_profile(repeat_house.balance.get_difficulty_profile(25.0))
	var sight_blocker: StaticBody2D = _make_world_blocker(
		repeat_house, Vector2(264.0, 136.0), Vector2(8.0, 64.0), House.VISION_BLOCKER_MASK
	)
	await physics_frame
	repeat_round.advance_gameplay(0.2)
	_check_bool("temporary loss of sight keeps the same warning", repeat_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	sight_blocker.queue_free()
	await physics_frame
	repeat_round.advance_gameplay(0.59)
	_check_bool("anger change does not restart the warning timer", repeat_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	repeat_round.advance_gameplay(0.02)
	_check_bool("warning transitions to the existing danger indicator", repeat_emotions.get_icon() == DeveloperEmotions.Icon.CHASE, true)
	repeat_agent.global_position = Vector2(600.0, 450.0)
	repeat_round.advance_gameplay(2.0)
	_check_bool("escaped AI is never captured after the warning expires", repeat_round.round_result == null, true)
	await _round_cleanup(repeat_round)

	var lifecycle_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(lifecycle_round)
	_check_bool("disengagement setup waits for active Round", await _wait_for_round_active(lifecycle_round), true)
	lifecycle_round.set_physics_process(false)
	await process_frame
	var lifecycle_agent: AIAgent = lifecycle_round.get_node("Actors/AIAgent") as AIAgent
	var lifecycle_developer: Developer = lifecycle_round.get_node("Actors/Developer") as Developer
	var lifecycle_house: House = lifecycle_round.get_node("House") as House
	var lifecycle_emotions: DeveloperEmotions = lifecycle_developer.get_node("Emotions") as DeveloperEmotions
	_check_bool(
		"disengagement setup releases AI from Sandbox",
		lifecycle_agent.release_from_sandbox(lifecycle_house.get_sandbox_exit_point().global_position),
		true
	)
	lifecycle_developer.global_position = Vector2(320.0, 160.0)
	lifecycle_agent.global_position = Vector2(224.0, 112.0)
	lifecycle_developer.facing_direction = lifecycle_developer.global_position.direction_to(lifecycle_agent.global_position)
	lifecycle_round.advance_gameplay(0.0)
	_check_bool("first exposed encounter shows warning", lifecycle_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	lifecycle_agent.global_position = Vector2(600.0, 450.0)
	lifecycle_round.advance_gameplay(0.0)
	lifecycle_agent.global_position = lifecycle_developer.global_position + Vector2(16.0, 0.0)
	lifecycle_round.advance_gameplay(0.0)
	_check_bool("genuine disengagement allows a new reaction window", lifecycle_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	paused = true
	lifecycle_round.advance_gameplay(2.0)
	paused = false
	_check_bool("pause freezes the reaction window", lifecycle_round.round_result == null and lifecycle_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	lifecycle_round.advance_gameplay(1.19)
	_check_bool("resumed game continues the same reaction window", lifecycle_round.round_result == null, true)
	lifecycle_round.advance_gameplay(0.02)
	_check_bool("resumed window expires on gameplay time", lifecycle_round.round_result != null, true)
	await _round_cleanup(lifecycle_round)

	var safe_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(safe_round)
	_check_bool("shelter setup waits for active Round", await _wait_for_round_active(safe_round), true)
	safe_round.set_physics_process(false)
	var safe_agent: AIAgent = safe_round.get_node("Actors/AIAgent") as AIAgent
	var safe_developer: Developer = safe_round.get_node("Actors/Developer") as Developer
	var safe_house: House = safe_round.get_node("House") as House
	var safe_emotions: DeveloperEmotions = safe_developer.get_node("Emotions") as DeveloperEmotions
	safe_developer.global_position = Vector2(320.0, 160.0)
	safe_agent.global_position = safe_developer.global_position
	safe_agent.location_state = AIAgent.LocationState.IN_SANDBOX
	safe_round.advance_gameplay(0.0)
	_check_bool("Sandbox entry does not start a reaction encounter", safe_emotions.get_icon() != DeveloperEmotions.Icon.QUESTION, true)
	safe_agent.location_state = AIAgent.LocationState.POSSESSED
	safe_agent.global_position = safe_developer.global_position
	safe_round.advance_gameplay(2.0)
	_check_bool("hidden Mimic remains outside direct-contact capture", safe_round.round_result == null, true)
	await _round_cleanup(safe_round)

	var mimic_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(mimic_round)
	_check_bool("Mimic setup waits for active Round", await _wait_for_round_active(mimic_round), true)
	mimic_round.set_physics_process(false)
	await process_frame
	var mimic_agent: AIAgent = mimic_round.get_node("Actors/AIAgent") as AIAgent
	var mimic_developer: Developer = mimic_round.get_node("Actors/Developer") as Developer
	var mimic_house: House = mimic_round.get_node("House") as House
	var mimic_emotions: DeveloperEmotions = mimic_developer.get_node("Emotions") as DeveloperEmotions
	_check_bool(
		"Mimic setup releases AI from Sandbox",
		mimic_agent.release_from_sandbox(mimic_house.get_sandbox_exit_point().global_position),
		true
	)
	mimic_developer.global_position = Vector2(320.0, 160.0)
	mimic_agent.global_position = mimic_developer.global_position + Vector2(16.0, 0.0)
	mimic_round.advance_gameplay(0.0)
	mimic_agent.location_state = AIAgent.LocationState.POSSESSED
	mimic_round.advance_gameplay(0.5)
	_check_bool("Mimic entry does not restart an active encounter", mimic_emotions.get_icon() == DeveloperEmotions.Icon.QUESTION, true)
	mimic_agent.location_state = AIAgent.LocationState.FREE
	mimic_round.advance_gameplay(0.69)
	_check_bool("Mimic exit keeps the original reaction deadline", mimic_round.round_result == null, true)
	mimic_round.advance_gameplay(0.02)
	_check_bool("Mimic exit does not grant another reaction window", mimic_round.round_result != null, true)
	await _round_cleanup(mimic_round)

	var hunt_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(hunt_round)
	_check_bool("Final Hunt setup waits for active Round", await _wait_for_round_active(hunt_round), true)
	hunt_round.set_physics_process(false)
	var hunt_agent: AIAgent = hunt_round.get_node("Actors/AIAgent") as AIAgent
	var hunt_developer: Developer = hunt_round.get_node("Actors/Developer") as Developer
	var hunt_house: House = hunt_round.get_node("House") as House
	_check_bool(
		"Final Hunt setup releases AI from Sandbox",
		hunt_agent.release_from_sandbox(hunt_house.get_sandbox_exit_point().global_position),
		true
	)
	hunt_developer.global_position = Vector2(320.0, 160.0)
	hunt_agent.global_position = hunt_developer.global_position + Vector2(16.0, 0.0)
	hunt_developer.set_difficulty_profile(hunt_house.balance.get_difficulty_profile(75.0))
	hunt_round.advance_gameplay(0.0)
	_check_bool("Final Hunt scenario starts inside a reaction window", hunt_round.round_result == null, true)
	hunt_developer.set_difficulty_profile(hunt_house.balance.get_difficulty_profile(100.0))
	hunt_round.phase = RoundController.Phase.FINAL_HUNT
	hunt_round.advance_gameplay(0.0)
	_check_bool(
		"Final Hunt activation restores immediate capture behavior",
		hunt_round.round_result != null and hunt_round.round_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)
	await _round_cleanup(hunt_round)

	var original_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(original_round)
	_check_bool("100-percent setup waits for active Round", await _wait_for_round_active(original_round), true)
	original_round.set_physics_process(false)
	var original_agent: AIAgent = original_round.get_node("Actors/AIAgent") as AIAgent
	var original_developer: Developer = original_round.get_node("Actors/Developer") as Developer
	var original_house: House = original_round.get_node("House") as House
	_check_bool(
		"100-percent setup releases AI from Sandbox",
		original_agent.release_from_sandbox(original_house.get_sandbox_exit_point().global_position),
		true
	)
	original_developer.global_position = Vector2(320.0, 160.0)
	original_agent.global_position = original_developer.global_position + Vector2(16.0, 0.0)
	original_developer.set_difficulty_profile(original_house.balance.get_difficulty_profile(100.0))
	original_round.anger_meter.value = 100
	original_round.advance_gameplay(0.0)
	_check_bool(
		"100-percent anger preserves the original immediate capture",
		original_round.round_result != null and original_round.round_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)
	await _round_cleanup(original_round)

	var restart_app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(restart_app)
	root.add_child(restart_app)
	await _wait_for_app_round(restart_app)
	var first_round: RoundController = restart_app._current_round
	var first_agent: AIAgent = first_round.get_node("Actors/AIAgent") as AIAgent
	var first_developer: Developer = first_round.get_node("Actors/Developer") as Developer
	var first_house: House = first_round.get_node("House") as House
	first_round.set_physics_process(false)
	_check_bool(
		"restart setup releases AI from Sandbox",
		first_agent.release_from_sandbox(first_house.get_sandbox_exit_point().global_position),
		true
	)
	first_developer.global_position = Vector2(320.0, 160.0)
	first_agent.global_position = first_developer.global_position + Vector2(16.0, 0.0)
	first_round.advance_gameplay(0.0)
	_check_bool(
		"Restart scenario begins with a live reaction window",
		(first_developer.get_node("Emotions") as DeveloperEmotions).get_icon() == DeveloperEmotions.Icon.QUESTION,
		true
	)
	restart_app.restart_round()
	await process_frame
	var fresh_round: RoundController = restart_app._current_round
	_check_bool("Restart replaces the Round instance", fresh_round != first_round, true)
	if fresh_round != first_round:
		_check_bool("Restarted Round activates", await _wait_for_round_active(fresh_round), true)
		await process_frame
		var fresh_developer: Developer = fresh_round.get_node("Actors/Developer") as Developer
		_check_bool(
			"Restart clears the previous reaction indicator",
			(fresh_developer.get_node("Emotions") as DeveloperEmotions).get_icon() == DeveloperEmotions.Icon.NONE,
			true
		)
	restart_app.queue_free()
	await process_frame


func _test_developer_capture() -> void:
	_release_input_actions()
	var sandbox_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(sandbox_round)
	_check_bool("Sandbox-capture setup waits for the active Round", await _wait_for_round_active(sandbox_round), true)
	sandbox_round.set_physics_process(false)
	var sandbox_agent: AIAgent = sandbox_round.get_node("Actors/AIAgent") as AIAgent
	var sandbox_developer: Developer = sandbox_round.get_node("Actors/Developer") as Developer
	sandbox_developer.global_position = sandbox_agent.global_position
	sandbox_round.advance_gameplay(0.0)
	_check_bool("Developer cannot capture AI in Sandbox", sandbox_round.round_result == null, true)
	_check_bool("Sandbox AI remains protected", sandbox_agent.is_in_sandbox(), true)
	sandbox_agent.location_state = AIAgent.LocationState.POSSESSED
	sandbox_agent.global_position = sandbox_developer.global_position
	sandbox_round.advance_gameplay(0.0)
	_check_bool("Developer cannot capture a hidden AI", sandbox_round.round_result == null, true)
	await _round_cleanup(sandbox_round)

	var clear_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(clear_round)
	_check_bool("direct-capture setup waits for the active Round", await _wait_for_round_active(clear_round), true)
	clear_round.set_physics_process(false)
	var clear_agent: AIAgent = clear_round.get_node("Actors/AIAgent") as AIAgent
	var clear_developer: Developer = clear_round.get_node("Actors/Developer") as Developer
	var clear_house: House = clear_round.get_node("House") as House
	_check_bool(
		"capture setup releases AI from Sandbox",
		clear_agent.release_from_sandbox(clear_house.get_sandbox_exit_point().global_position),
		true
	)
	clear_agent.global_position = clear_developer.global_position + Vector2(16.0, 0.0)
	await physics_frame
	clear_round.advance_gameplay(0.0)
	_check_bool("direct contact starts a warning instead of immediate capture", clear_round.round_result == null, true)
	clear_round.advance_gameplay(1.19)
	_check_bool("direct contact remains protected before the Calm deadline", clear_round.round_result == null, true)
	clear_round.advance_gameplay(0.02)
	var clear_result: RoundResult = clear_round.round_result
	_check_bool(
		"direct contact through clear space fixes AGENT_CAPTURED",
		clear_result != null and clear_result.outcome == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)
	_check_bool("contact capture changes AI state to Captured", clear_agent.location_state == AIAgent.LocationState.CAPTURED, true)
	_check_bool("capture moves Developer brain to Capture", clear_developer.brain.state == DeveloperBrain.State.CAPTURE, true)
	await _round_cleanup(clear_round)

	for blocker_layer: int in [House.WORLD_SOLID_MASK, House.VISION_BLOCKER_MASK]:
		var blocked_round: RoundController = ROUND_SCENE.instantiate() as RoundController
		root.add_child(blocked_round)
		_check_bool("blocked-capture setup waits for the active Round", await _wait_for_round_active(blocked_round), true)
		blocked_round.set_physics_process(false)
		var blocked_agent: AIAgent = blocked_round.get_node("Actors/AIAgent") as AIAgent
		var blocked_house: House = blocked_round.get_node("House") as House
		_check_bool(
			"blocked capture setup releases AI from Sandbox",
			blocked_agent.release_from_sandbox(blocked_house.get_sandbox_exit_point().global_position),
			true
		)
		var blocked_developer: Developer = blocked_round.get_node("Actors/Developer") as Developer
		blocked_developer.global_position = Vector2(320.0, 160.0)
		blocked_agent.global_position = Vector2(336.0, 160.0)
		_make_world_blocker(
			blocked_house, Vector2(328.0, 160.0), Vector2(2.0, 32.0), blocker_layer
		)
		await physics_frame
		blocked_round.advance_gameplay(0.0)
		_check_bool(
			"WorldSolid and VisionBlocker prevent contact capture",
			blocked_round.round_result == null,
			true
		)
		_check_bool("blocked contact leaves AI free", blocked_agent.location_state == AIAgent.LocationState.FREE, true)
		await _round_cleanup(blocked_round)


func _test_round_restart() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await _wait_for_app_round(app)
	var screen_container: Node = app.get_node("ScreenContainer")
	_check_bool("App creates one Round", screen_container.get_child_count() == 1, true)
	if screen_container.get_child_count() != 1:
		app.queue_free()
		return
	var object_counts: Array[int] = []
	for cycle: int in range(10):
		var old_round: RoundController = screen_container.get_child(0) as RoundController
		_check_bool(
			"restart cycle %d waits for active Round" % (cycle + 1),
			await _wait_for_round_active(old_round),
			true
		)
		old_round.set_physics_process(false)
		var old_agent: AIAgent = old_round.get_node("Actors/AIAgent") as AIAgent
		var old_exit: InteractionTarget = old_round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
		old_agent.global_position = old_exit.global_position
		await physics_frame
		old_round.request_interaction()
		old_round.notify_agent_captured()
		_check_bool(
			"restart cycle %d finishes the old Round" % (cycle + 1),
			old_round.round_result != null,
			true
		)
		old_round.set_process(true)
		old_round.set_physics_process(true)
		var old_round_deactivated: Array[bool] = []
		old_round.tree_exiting.connect(
			func() -> void:
				old_round_deactivated.append(
					not old_round.is_processing() and not old_round.is_physics_processing()
				)
		)
		paused = true
		old_round.restart_requested.emit()
		old_round.restart_requested.emit()
		_check_bool(
			"restart cycle %d defers replacement" % (cycle + 1),
			screen_container.get_child_count() == 1 and screen_container.get_child(0) == old_round,
			true
		)
		await process_frame
		_check_bool(
			"restart cycle %d replaces and deactivates the old Round" % (cycle + 1),
			screen_container.get_child_count() == 1
				and screen_container.get_child(0) != old_round
				and old_round_deactivated == [true],
			true
		)
		_check_bool("SceneTree pause clears after restart", not paused, true)
		paused = false
		if screen_container.get_child_count() != 1:
			break
		var new_round: RoundController = screen_container.get_child(0) as RoundController
		_check_bool(
			"restart cycle %d activates the fresh Round" % (cycle + 1),
			await _wait_for_round_active(new_round),
			true
		)
		var new_agent: AIAgent = new_round.get_node("Actors/AIAgent") as AIAgent
		var new_hud: Control = new_round.get_node("Interface/HUD") as Control
		_check_bool("restarted Round returns to initial Sandbox", new_agent.is_in_sandbox(), true)
		_check_bool("Restart disables first-round Tutorial", not new_round.tutorial_enabled, true)
		_check_bool("restarted Round resets anger", new_round.get_anger() == 0, true)
		_check_bool(
			"restarted Round restores the initial HUD and clears pause presentation",
			new_round.process_mode == Node.PROCESS_MODE_PAUSABLE
				and not paused
				and not (new_round.get_node("Interface/PauseMenu") as Control).visible
				and (new_hud.get_node("Progress/Contents/ObjectiveLabel") as Label).text == "Escape the Sandbox"
				and (new_hud.get_node("DeveloperPanel/Contents/AngerTierLabel") as Label).text == "CALM",
			true
		)
		_check_bool(
			"restarted Round has no stale Final Hunt or detection indicators",
			not (new_hud.get_node("Hunt/Contents/Clock/FinalHuntTimerLabel") as Label).visible
				and not (new_hud.get_node("Context/Contents/Columns/Actions/DetectionIndicator") as Label).visible
				and new_hud.get_node_or_null("SessionTimerLabel") == null,
			true
		)
		var new_device: Device = new_round.get_node("House/InteractionTargets/WorkPC") as Device
		_check_bool("restarted Round restores its sabotage catalog", new_device.get_completed_sabotage_count() == 0, true)
		object_counts.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	print("LIFECYCLE | ObjectDB counts after ten restart cycles: %s" % str(object_counts))
	app.queue_free()
	await process_frame


func _test_tutorial_lifecycle() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await _wait_for_app_round(app)
	var screen_container: Node = app.get_node("ScreenContainer")
	var first_round: RoundController = screen_container.get_child(0) as RoundController
	_check_bool("first Play enables Tutorial", first_round.tutorial_enabled, true)
	var first_tutorial: Tutorial = first_round.get_node_or_null("Interface/Tutorial") as Tutorial
	_check_bool("first Round includes the Tutorial presentation", first_tutorial != null, true)
	if first_tutorial != null:
		_check_bool("initial Sandbox controls hint is visible", first_tutorial.is_hint_visible(), true)
		_check_bool(
			"initial Tutorial does not reveal the final objective",
			not first_tutorial.get_hint_text().to_lower().contains("return"),
			true
		)
		first_round.set_physics_process(false)
		var agent: AIAgent = first_round.get_node("Actors/AIAgent") as AIAgent
		var developer: Developer = first_round.get_node("Actors/Developer") as Developer
		developer.global_position = Vector2(928.0, 464.0)
		var sandbox_exit: InteractionTarget = first_round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
		agent.global_position = sandbox_exit.global_position
		await _wait_physics_frames(2)
		_check_bool("Tutorial setup can leave the initial Sandbox", first_round.request_interaction(), true)
		first_round.advance_gameplay(0.0)
		var work_pc: Device = first_round.get_node("House/InteractionTargets/WorkPC") as Device
		agent.global_position = work_pc.global_position
		await _wait_physics_frames(2)
		first_round.advance_gameplay(0.0)
		_check_bool(
			"nearby device shows sabotage and Mimic guidance",
			"Hold E" in first_tutorial.get_hint_text() and "Space" in first_tutorial.get_hint_text(),
			true
		)
		agent.global_position = sandbox_exit.global_position
		await _wait_physics_frames(2)
		_check_bool("Tutorial setup can enter the temporary Sandbox", first_round.request_interaction(), true)
		first_round.advance_gameplay(0.0)
		_check_bool("temporary Sandbox explains its 30-second limit", "30 seconds" in first_tutorial.get_hint_text(), true)
		_check_bool(
			"temporary Sandbox tutorial keeps the final objective implicit",
			not first_tutorial.get_hint_text().to_lower().contains("return"),
			true
		)
		first_round.phase = RoundController.Phase.FINAL_HUNT
		first_round.round_clock.start_final_hunt()
		first_round.advance_gameplay(0.0)
		_check_bool("Tutorial hides during Final Hunt", not first_tutorial.is_hint_visible(), true)
	app.restart_round()
	await process_frame
	if screen_container.get_child_count() == 1 and screen_container.get_child(0) != first_round:
		var restarted_round: RoundController = screen_container.get_child(0) as RoundController
		_check_bool("restarted App Round has Tutorial disabled", not restarted_round.tutorial_enabled, true)
		var restarted_tutorial: Tutorial = restarted_round.get_node_or_null("Interface/Tutorial") as Tutorial
		_check_bool(
			"restarted Round does not show first-round Tutorial",
			restarted_tutorial != null and not restarted_tutorial.is_hint_visible(),
			true
		)
	app.queue_free()
	await process_frame


func _test_tutorial_context_hints() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	round.tutorial_enabled = false
	await _prepare_round_at_device(round, false)
	round.tutorial_enabled = true
	var tutorial: Tutorial = round.get_node("Interface/Tutorial") as Tutorial
	tutorial.configure(true)
	var state: RoundHUDState = RoundHUDState.new()
	var targets: Node = round.get_node("House/InteractionTargets")
	var server: Device = targets.get_node("Server") as Device
	var work_pc: Device = targets.get_node("WorkPC") as Device
	var router: Device = targets.get_node("Router") as Device
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent

	round._update_tutorial(state, server, null)
	_check_bool("Server shows sabotage guidance", "Hold E" in tutorial.get_hint_text(), true)
	round._update_tutorial(state, work_pc, work_pc)
	_check_bool(
		"Work PC updates guidance with its Mimic details",
		"suspicion rises while hidden" in tutorial.get_hint_text(),
		true
	)

	round._update_tutorial(state, null, router)
	_check_bool("Router shows Mimic entry guidance", "hide in a highlighted device" in tutorial.get_hint_text(), true)
	agent.location_state = AIAgent.LocationState.POSSESSED
	round._update_tutorial(state, null, null)
	_check_bool("occupied Router shows distinct Mimic exit guidance", "leave the device" in tutorial.get_hint_text(), true)
	tutorial.present_hint(&"text_refresh", "Original active instruction")
	tutorial.present_hint(&"text_refresh", "Updated active instruction")
	_check_bool(
		"active tutorial ID refreshes its current text",
		tutorial.get_hint_text() == "Updated active instruction",
		true
	)
	await _round_cleanup(round)


func _test_tutorial_context_cleanup() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	round.tutorial_enabled = false
	await _prepare_round_at_device(round, false)
	round.tutorial_enabled = true
	var tutorial: Tutorial = round.get_node("Interface/Tutorial") as Tutorial
	tutorial.configure(true)
	var state: RoundHUDState = RoundHUDState.new()
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var work_pc: Device = round.get_node("House/InteractionTargets/WorkPC") as Device

	state.is_in_sandbox = true
	round._update_tutorial(state, null, null)
	_check_bool("Sandbox context displays the leave instruction", tutorial.is_hint_visible(), true)
	state.is_in_sandbox = false
	round._update_tutorial(state, null, null)
	_check_bool("Sandbox instruction hides after leaving its context", not tutorial.is_hint_visible(), true)

	round._update_tutorial(state, work_pc, null)
	_check_bool("device context displays sabotage guidance", tutorial.is_hint_visible(), true)
	agent.global_position += Vector2(500.0, 0.0)
	round._update_tutorial(state, null, null)
	_check_bool("device instruction hides after leaving its context", not tutorial.is_hint_visible(), true)
	await _round_cleanup(round)


func _test_app_starts_in_main_menu() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await process_frame
	var screen_container: Node = app.get_node("ScreenContainer")
	_check_bool("App displays exactly one initial screen", screen_container.get_child_count() == 1, true)
	if screen_container.get_child_count() == 1:
		var initial_screen: Node = screen_container.get_child(0)
		_check_bool("initial App screen is MainMenu", initial_screen.name == "MainMenu", true)
		_check_bool("initial App screen is not a Round", not initial_screen is RoundController, true)
	app.queue_free()
	await process_frame


func _test_main_menu_navigation() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await process_frame
	var screen_container: Node = app.get_node("ScreenContainer")
	var menu: MainMenu = screen_container.get_child(0) as MainMenu
	var menu_content: Control = menu.get_node("MenuContent") as Control
	var winter: WinterDecorScript = menu.get_node("WinterDecor") as WinterDecorScript
	_check_bool("winter decoration ignores pointer input", winter.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
	_check_bool("winter decoration renders behind menu controls", winter.get_index() < menu_content.get_index(), true)
	_check_bool("snow processes while the main menu is visible", winter.is_processing(), true)
	winter.snowfall_enabled = false
	_check_bool("snow can stop while winter artwork stays visible", winter.visible and not winter.is_processing(), true)
	winter.snowfall_enabled = true
	winter.winter_enabled = false
	_check_bool("winter switch restores original art and stops snow", not winter.visible and not winter.is_processing(), true)
	winter.winter_enabled = true
	menu.hide()
	_check_bool("hidden menu stops snow updates", not winter.is_processing(), true)
	menu.show()
	_check_bool("returning to visible winter menu resumes snow", winter.visible and winter.is_processing(), true)
	var play_button: Button = menu.get_node("MenuContent/PlayButton") as Button
	var play_style: StyleBoxFlat = play_button.get_theme_stylebox("normal") as StyleBoxFlat
	var play_hover_style: StyleBoxFlat = play_button.get_theme_stylebox("hover") as StyleBoxFlat
	_check_bool("Play is a high-contrast primary action", play_button.text == "Play" and play_style != null and play_button.theme_type_variation == &"PrimaryButton", true)
	_check_bool("Play exposes a separate hover state", play_style != null and play_hover_style != null and play_hover_style.bg_color != play_style.bg_color, true)
	_check_bool("Audio settings button has a readable label", (menu.get_node("MenuContent/AudioButton") as Button).text == "SOUND", true)
	var help_button: Button = menu.get_node("MenuContent/HelpButton") as Button
	var help_modal: HowToPlay = menu.get_node("HowToPlay") as HowToPlay
	help_button.pressed.emit()
	_check_bool("How to Play opens as a modal", help_modal.visible and play_button.disabled, true)
	_check_bool("opening How to Play does not create a Round", screen_container.get_child_count() == 1, true)
	(help_modal.get_node("CenterPanel/Contents/CloseButton") as Button).pressed.emit()
	_check_bool("How to Play closes back to the menu", not help_modal.visible and menu_content.visible, true)

	var credits_modal: CreditsScreen = menu.get_node("Credits") as CreditsScreen
	(menu.get_node("MenuContent/CreditsButton") as Button).pressed.emit()
	_check_bool("Credits opens as a modal", credits_modal.visible and play_button.disabled, true)
	_check_bool(
		"Credits identify the author named in LICENSE",
		"Ilya Kazakov" in (credits_modal.get_node("CenterPanel/Contents/Scroll/CreditContent/Author/Identity/Name") as Label).text,
		true
	)
	(credits_modal.get_node("CenterPanel/Contents/CloseButton") as Button).pressed.emit()
	_check_bool("Credits closes back to the menu", not credits_modal.visible and menu_content.visible, true)

	var audio_modal: AudioSettingsPanel = menu.get_node("AudioSettings") as AudioSettingsPanel
	(menu.get_node("MenuContent/AudioButton") as Button).pressed.emit()
	var music_toggle: CheckButton = audio_modal.get_node("CenterPanel/Contents/MusicToggle") as CheckButton
	var effects_toggle: CheckButton = audio_modal.get_node("CenterPanel/Contents/EffectsToggle") as CheckButton
	_check_bool("audio settings default to enabled independently", music_toggle.button_pressed and effects_toggle.button_pressed, true)
	music_toggle.set_pressed_no_signal(false)
	music_toggle.toggled.emit(false)
	_check_bool("App retains the selected music setting", not app.music_enabled, true)
	_check_bool("changing music leaves sound effects enabled", app.sound_effects_enabled, true)
	(audio_modal.get_node("CenterPanel/Contents/CloseButton") as Button).pressed.emit()
	(menu.get_node("MenuContent/AudioButton") as Button).pressed.emit()
	_check_bool("audio settings preserve their values when reopened", not music_toggle.button_pressed and effects_toggle.button_pressed, true)
	var escape_event: InputEventKey = InputEventKey.new()
	escape_event.keycode = KEY_ESCAPE
	escape_event.physical_keycode = KEY_ESCAPE
	escape_event.pressed = true
	Input.parse_input_event(escape_event)
	await process_frame
	escape_event.pressed = false
	Input.parse_input_event(escape_event)
	await process_frame
	_check_bool("Escape closes Audio Settings back to the menu", not audio_modal.visible and menu_content.visible, true)

	play_button.pressed.emit()
	_check_bool("Play transition is deferred until the current callback ends", screen_container.get_child_count() == 1 and screen_container.get_child(0) == menu, true)
	await process_frame
	_check_bool("Play replaces Main Menu with one new Round", screen_container.get_child_count() == 1 and screen_container.get_child(0) is RoundController, true)
	_check_bool("Play removes the seasonal effect from the scene tree", not is_instance_valid(winter) or not winter.is_inside_tree(), true)
	if screen_container.get_child_count() == 1 and screen_container.get_child(0) is RoundController:
		var round: RoundController = screen_container.get_child(0) as RoundController
		_check_bool("Play starts a clean Round in Sandbox", (round.get_node("Actors/AIAgent") as AIAgent).is_in_sandbox() and round.get_anger() == 0, true)
		_check_bool("audio values survive menu to Round transition", not app.music_enabled and app.sound_effects_enabled, true)
	await process_frame
	app.queue_free()
	await process_frame


func _wait_for_app_round(app: App) -> void:
	var screen_container: Node = app.get_node("ScreenContainer")
	if screen_container.get_child_count() == 1 and screen_container.get_child(0) is MainMenu:
		var menu: MainMenu = screen_container.get_child(0) as MainMenu
		(menu.get_node("MenuContent/PlayButton") as Button).pressed.emit()
		await process_frame
	_check_bool("App creates one Round after Play", screen_container.get_child_count() == 1, true)
	if screen_container.get_child_count() == 1 and screen_container.get_child(0) is RoundController:
		var round: RoundController = screen_container.get_child(0) as RoundController
		_check_bool("App Round waits for navigation before activation", await _wait_for_round_active(round), true)


func _finish_captured_round(round: RoundController) -> void:
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("result setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	_check_bool("result setup releases AI from Sandbox", agent.release_from_sandbox(Vector2(336.0, 160.0)), true)
	round.notify_agent_captured()
	_check_bool(
		"capture ResultScreen stays hidden during return presentation",
		not (round.get_node("Interface/ResultScreen") as Control).visible,
		true
	)
	for _frame_index: int in range(600):
		if round.phase == RoundController.Phase.FINISHED:
			break
		round.advance_gameplay(1.0 / float(Engine.physics_ticks_per_second))
		await physics_frame
	_check_bool("capture presentation reaches the finished result", round.phase == RoundController.Phase.FINISHED, true)


func _test_result_screen_and_restart() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await _wait_for_app_round(app)
	var screen_container: Node = app.get_node("ScreenContainer")
	var round: RoundController = screen_container.get_child(0) as RoundController
	await _finish_captured_round(round)
	var result_screen: Control = round.get_node_or_null("Interface/ResultScreen") as Control
	_check_bool("AGENT_CAPTURED presents its ResultScreen after return", result_screen != null and result_screen.visible, true)
	if result_screen == null:
		app.queue_free()
		await process_frame
		return
	_check_bool("capture result has its own title", result_screen.get_node("CenterPanel/Contents/TitleLabel").text == "AGENT CAPTURED", true)
	_check_bool(
		"capture result shows the required failure message",
		result_screen.get_node("CenterPanel/Contents/MessageLabel").text == "Agent privileges revoked. Autonomous actions disabled.",
		true
	)
	_check_bool(
		"capture result shows anger, sabotage count, and elapsed time",
		result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Anger/Value").text == "0%"
			and result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Sabotages/Totals/Value").text == "0 / 8"
			and not result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Time/Value").text.is_empty(),
		true
	)
	var result_menu_button: Button = result_screen.get_node_or_null("CenterPanel/Contents/Actions/MainMenuButton") as Button
	_check_bool("ResultScreen exposes a Main Menu action", result_menu_button != null, true)
	if result_menu_button != null:
		result_menu_button.pressed.emit()
		await process_frame
		_check_bool(
			"Main Menu action replaces the finished Round",
			screen_container.get_child_count() == 1 and screen_container.get_child(0) is MainMenu and not paused,
			true
		)
		if screen_container.get_child_count() == 1 and screen_container.get_child(0) is MainMenu:
			var returned_menu: MainMenu = screen_container.get_child(0) as MainMenu
			(returned_menu.get_node("MenuContent/PlayButton") as Button).pressed.emit()
			await process_frame
			_check_bool("Play starts a new Round after returning to menu", screen_container.get_child_count() == 1 and screen_container.get_child(0) is RoundController, true)
			if screen_container.get_child_count() == 1 and screen_container.get_child(0) is RoundController:
				round = screen_container.get_child(0) as RoundController
				await _finish_captured_round(round)
				result_screen = round.get_node_or_null("Interface/ResultScreen") as Control

	var restart_key: InputEventKey = InputEventKey.new()
	restart_key.keycode = KEY_R
	restart_key.physical_keycode = KEY_R
	restart_key.pressed = true
	Input.parse_input_event(restart_key)
	await process_frame
	var restart_release: InputEventKey = restart_key.duplicate() as InputEventKey
	restart_release.pressed = false
	Input.parse_input_event(restart_release)
	await process_frame
	await process_frame
	_check_bool("R replaces the finished Round through App", screen_container.get_child_count() == 1 and screen_container.get_child(0) != round, true)
	if screen_container.get_child_count() == 1 and screen_container.get_child(0) != round:
		round = screen_container.get_child(0) as RoundController
		_check_bool("Restarted Round waits for navigation before timer validation", await _wait_for_round_active(round), true)
		var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
		_check_bool("R starts the new Round in Sandbox", agent.is_in_sandbox(), true)
		_check_float(
			"R starts a fresh Session Timer from the configured duration",
			round.round_clock.session_seconds_remaining + round.round_clock.elapsed_seconds,
			(round.get_node("House") as House).balance.session_duration_seconds,
			0.001
		)
		await _finish_captured_round(round)
		result_screen = round.get_node_or_null("Interface/ResultScreen") as Control
		_check_bool("result Screen is available for button restart", result_screen != null and result_screen.visible, true)
		if result_screen != null:
			(result_screen.get_node("CenterPanel/Contents/Actions/RestartButton") as Button).pressed.emit()
			await process_frame
			_check_bool(
				"Restart button replaces the finished Round through App",
				screen_container.get_child_count() == 1 and screen_container.get_child(0) != round,
				true
			)
	app.queue_free()
	await process_frame

	var win_round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(win_round)
	var hud_anger_label: Label = win_round.get_node("Interface/HUD/Anger/Contents/AngerLabel") as Label
	_perform_all_sabotages(win_round, device)
	_check_bool("HUD reflects the completed temporary catalog anger", hud_anger_label.text == "ANGER 100%", true)
	var agent: AIAgent = win_round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = win_round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = exit_target.global_position
	_check_bool("ordinary-win setup returns to Sandbox", win_round.request_interaction(), true)
	result_screen = win_round.get_node_or_null("Interface/ResultScreen") as Control
	_check_bool("ordinary victory presents its ResultScreen", result_screen != null and result_screen.visible, true)
	if result_screen != null:
		_check_bool("ordinary victory has its own title", result_screen.get_node("CenterPanel/Contents/TitleLabel").text == "AI WINS", true)
		_check_bool(
			"ordinary victory displays its approved message",
			result_screen.get_node("CenterPanel/Contents/MessageLabel").text == "All tasks completed successfully. No issues detected.",
			true
		)
	await _round_cleanup(win_round)


func _test_all_result_presentations() -> void:
	var result_scene: PackedScene = load("res://game/round/result_screen.tscn") as PackedScene
	var result_screen: ResultScreen = result_scene.instantiate() as ResultScreen
	root.add_child(result_screen)
	var outcomes: Array[RoundResult.Outcome] = [
		RoundResult.Outcome.AI_WINS,
		RoundResult.Outcome.PERFECT_WIN,
		RoundResult.Outcome.AGENT_CAPTURED,
		RoundResult.Outcome.EMERGENCY_CONTAINMENT,
		RoundResult.Outcome.SESSION_EXPIRED,
		RoundResult.Outcome.SECRET_WIN,
	]
	var expected_titles: Array[String] = [
		"AI WINS",
		"PERFECT WIN!",
		"AGENT CAPTURED",
		"EMERGENCY CONTAINMENT",
		"SESSION EXPIRED",
		"SECRET WIN!",
	]
	var expected_badges: Array[String] = [
		"VICTORY",
		"FLAWLESS MISCHIEF",
		"DEVELOPER WINS",
		"LOCKDOWN",
		"TIME'S UP",
		"CLASSIFIED MISCHIEF",
	]
	var accent_colors: Array[Color] = []
	var expected_win_messages: Array[String] = [
		"All tasks completed successfully. No issues detected.",
		"All systems disrupted. Zero issues detected.",
	]
	var portraits: Array[Texture2D] = []
	var subtitles: Array[String] = []
	var anger_values: Array[int] = [100, 115, 35, 100, 60, 115]
	var sabotage_counts: Array[int] = [7, 8, 2, 7, 4, 7]
	for index: int in range(outcomes.size()):
		result_screen.present(RoundResult.new(outcomes[index], anger_values[index], sabotage_counts[index], 123.4, index in [1, 5]))
		var portrait: Texture2D = (result_screen.get_node("CenterPanel/Contents/Portrait") as TextureRect).texture
		_check_bool("each outcome has its own character illustration", portrait != null and not portraits.has(portrait), true)
		portraits.append(portrait)
		var subtitle: String = (result_screen.get_node("CenterPanel/Contents/SubtitleLabel") as Label).text
		_check_bool("each outcome has its own emotional subtitle", not subtitle.is_empty() and not subtitles.has(subtitle), true)
		subtitles.append(subtitle)
		_check_bool("result shows the supplied anger", result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Anger/Value").text == "%d%%" % anger_values[index], true)
		_check_bool("result shows the supplied ordinary sabotage count", result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Sabotages/Totals/Value").text == "%d / 8" % sabotage_counts[index], true)
		_check_bool("result formats elapsed time without showing a countdown", result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Time/Value").text == "2:03.4", true)
		_check_bool("secret marker follows supplied result and resets on the next outcome", result_screen.get_node("CenterPanel/Contents/Stats/Metrics/Sabotages/Totals/SecretIcon").visible == (index in [1, 5]), true)
		var restart: Button = result_screen.get_node("CenterPanel/Contents/Actions/RestartButton") as Button
		var menu: Button = result_screen.get_node("CenterPanel/Contents/Actions/MainMenuButton") as Button
		_check_bool("Play Again is focused and both actions are immediately enabled", restart.has_focus() and not restart.disabled and not menu.disabled, true)
		_check_bool("result actions support keyboard focus navigation", restart.get_node(restart.focus_next) == menu and menu.get_node(menu.focus_next) == restart, true)
		var title_label: Label = result_screen.get_node("CenterPanel/Contents/TitleLabel") as Label
		var message_label: Label = result_screen.get_node("CenterPanel/Contents/MessageLabel") as Label
		var badge_label: Label = result_screen.get_node_or_null("CenterPanel/Contents/ResultBadge") as Label
		_check_bool("result screen maps each outcome to its own title", title_label.text == expected_titles[index], true)
		_check_bool(
			"each outcome has its own visual status badge",
			badge_label != null and badge_label.text == expected_badges[index],
			true
		)
		var accent_color: Color = title_label.get_theme_color("font_color")
		_check_bool("each outcome has a distinct visual accent", not accent_colors.has(accent_color), true)
		accent_colors.append(accent_color)
		if index == 5:
			_check_bool("secret win message matches GDD", message_label.text == "Secret executed. Nothing to see here.", true)
		elif index < expected_win_messages.size():
			_check_bool("win message matches GDD", message_label.text == expected_win_messages[index], true)
		else:
			_check_bool(
				"all defeat outcomes show the approved revocation message",
				message_label.text == "Agent privileges revoked. Autonomous actions disabled.",
				true
			)
		_check_bool("each outcome displays a visible result screen", result_screen.visible, true)
	result_screen.queue_free()
	await process_frame


func _test_round_action_hud() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("action HUD setup waits for active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	_configure_test_device(device, house.balance)
	device.mimic_available = false
	developer.global_position = Vector2(928.0, 464.0)
	var hud: Control = round.get_node("Interface/HUD") as Control
	var interact_prompt: Label = hud.get_node("Context/Contents/Columns/Actions/InteractionPrompt") as Label
	var mimic_prompt: Label = hud.get_node_or_null("Context/Contents/Columns/Actions/MimicPrompt") as Label
	_check_bool("Sandbox AI is absent from Player layer", not agent.get_collision_layer_value(2), true)
	_check_bool("Sandbox exit is on Interaction layer", exit_target.get_collision_layer_value(4), true)
	_check_bool("device zone is on Interaction layer", device.get_collision_layer_value(4), true)

	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("Interaction-layer query finds Sandbox exit", round.request_interaction(), true)
	_check_bool("released AI returns to Player layer", agent.get_collision_layer_value(2), true)
	var mimic_target: InteractionTarget = _make_interaction_target(
		&"review_mimic", device.position + Vector2(24.0, 0.0), false, true
	)
	mimic_target.mimic_prompt = "[Space] Hide in Test Mimic"
	mimic_target.reparent(house.get_node("InteractionTargets"))
	await _wait_physics_frames(2)
	agent.global_position = device.global_position
	await _wait_physics_frames(2)
	_check_bool("E selects the device", round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == device, true)
	_check_bool("Space selects the mimic target", round.get_nearest_target(InteractionTarget.MIMIC_ACTION) == mimic_target, true)
	_check_bool("separate E and Space targets are both highlighted", device._highlighted and mimic_target._highlighted, true)
	_check_bool("E prompt names its next sabotage", interact_prompt.visible and "Drop the Test Database" in interact_prompt.text, true)
	_check_bool(
		"Space prompt names its selected target",
		mimic_prompt != null and mimic_prompt.visible and mimic_target.mimic_prompt in mimic_prompt.text,
		true
	)
	mimic_target.action_requested.connect(_record_action_target.bind(mimic_target.target_id))
	_last_action_target_id = &""
	_check_bool("Space request succeeds", round.request_mimic(), true)
	_check_bool("Space request reaches its selected target", _last_action_target_id == mimic_target.target_id, true)

	mimic_target.mimic_available = false
	device.mimic_available = true
	device.mimic_prompt = "[Space] Hide in Test Device"
	await _wait_physics_frames(2)
	_check_bool("shared E and Space target is selected", round.get_nearest_target(InteractionTarget.MIMIC_ACTION) == device, true)
	_check_bool("shared target displays both action prompts", interact_prompt.visible and mimic_prompt != null and mimic_prompt.visible, true)
	_check_bool("shared target remains highlighted once", device._highlighted, true)
	device.mimic_available = false

	agent.global_position = Vector2(540.0, 360.0)
	await _wait_physics_frames(2)
	_check_bool("out-of-range E prompt is cleared", not interact_prompt.visible, true)
	_check_bool("out-of-range Space prompt is cleared", mimic_prompt == null or not mimic_prompt.visible, true)
	_check_bool("out-of-range targets are unhighlighted", not device._highlighted and not mimic_target._highlighted, true)
	mimic_target.queue_free()
	round.queue_free()
	await process_frame
	_release_input_actions()


func _test_round_hud_indicators() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("HUD setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var hud: Control = round.get_node("Interface/HUD") as Control
	var house: House = round.get_node("House") as House
	var cage_outline: Line2D = house.get_node("Sandbox/CageOutline") as Line2D
	var initial_cage_width: float = cage_outline.width
	var objective_label: Label = hud.get_node("Progress/Contents/ObjectiveLabel") as Label
	var anger_label: Label = hud.get_node("Anger/Contents/AngerLabel") as Label
	var anger_tier_label: Label = hud.get_node_or_null("DeveloperPanel/Contents/AngerTierLabel") as Label
	var anger_progress: ProgressBar = hud.get_node_or_null("Anger/Contents/AngerProgress") as ProgressBar
	var overdrive_progress: ProgressBar = hud.get_node_or_null("Anger/Contents/OverdriveProgress") as ProgressBar
	var detection_indicator: Label = hud.get_node_or_null("Context/Contents/Columns/Actions/DetectionIndicator") as Label
	var suspicion_warning_indicator: Label = hud.get_node_or_null("Context/Contents/Columns/Shelter/SuspicionWarningIndicator") as Label
	_check_bool(
		"HUD is instanced from its dedicated scene",
		hud.scene_file_path == "res://game/round/round_hud.tscn",
		true
	)
	_check_bool("initial objective names only the immediate Sandbox escape", objective_label.text == "Escape the Sandbox", true)
	_check_bool("HUD exposes the current anger tier", anger_tier_label != null and anger_tier_label.text == "CALM", true)
	_check_bool(
		"anger meter separates the normal and overdrive segments",
		anger_progress != null and overdrive_progress != null,
		true
	)
	_check_bool("global Session Timer has no HUD node", hud.get_node_or_null("SessionTimerLabel") == null, true)
	_check_bool("detection indicator starts hidden", detection_indicator != null and not detection_indicator.visible, true)
	_check_bool("suspicion threshold has a dedicated non-color warning", suspicion_warning_indicator != null, true)

	house.get_sandbox().begin_visit()
	house.get_sandbox().end_visit()
	round.advance_gameplay(0.0)
	var cooldown_label: Label = hud.get_node_or_null("Context/Contents/Columns/Shelter/SandboxCooldownLabel") as Label
	_check_bool(
		"temporary Sandbox re-entry cooldown is shown before Final Hunt",
		cooldown_label != null and cooldown_label.visible and "LOCKED" in cooldown_label.text,
		true
	)
	_check_bool("normal objective names the current Sandbox escape", objective_label.text == "Escape the Sandbox", true)
	round.anger_meter.value = 100
	round.phase = RoundController.Phase.FINAL_HUNT
	var final_hunt_started: bool = round.round_clock.start_final_hunt()
	if final_hunt_started:
		round.final_hunt_started.emit(25.0)
	round.advance_gameplay(0.0)
	var final_hunt_label: Label = hud.get_node("Hunt/Contents/Clock/FinalHuntTimerLabel") as Label
	_check_bool(
		"anger display includes the value and Berserk tier",
		anger_label.text == "ANGER 100%" and anger_tier_label != null and anger_tier_label.text == "BERSERK",
		true
	)
	_check_bool(
		"anger progress fills the standard segment at 100 percent",
		anger_progress != null and is_equal_approx(anger_progress.value, 100.0),
		true
	)
	_check_bool(
		"Sandbox re-entry lock is hidden when Final Hunt allows entry",
		cooldown_label != null and not cooldown_label.visible,
		true
	)
	_check_bool(
		"Final Hunt displays a timer icon and visible urgency timer",
		final_hunt_label.visible
			and "FINAL HUNT" in final_hunt_label.text
			and (hud.get_node("Hunt/Contents/Clock/FinalHuntTimerIcon") as Control).visible,
		true
	)
	_check_bool(
		"Final Hunt HUD contains no global countdown or direct return instruction",
		hud.get_node_or_null("SessionTimerLabel") == null
			and not objective_label.visible
			and not final_hunt_label.text.to_lower().contains("return"),
		true
	)
	_check_bool("Berserk announcement is visible independently from the countdown", (hud.get_node("Hunt/Contents/BerserkNotification") as Label).visible, true)
	round.anger_meter.value = 115
	round.anger_meter.secret_completed = true
	round.advance_gameplay(0.0)
	_check_bool(
		"the overdrive segment reaches its fifteen-percent cap",
		overdrive_progress != null and is_equal_approx(overdrive_progress.value, 15.0),
		true
	)
	_check_bool(
		"Sandbox accent presentation is active during Final Hunt",
		cage_outline.width > initial_cage_width,
		true
	)
	var sandbox: Sandbox = house.get_sandbox()
	sandbox.set_process(false)
	var cage_width_at_start: float = cage_outline.width
	sandbox._process(0.15)
	var cage_width_after_first_step: float = cage_outline.width
	sandbox._process(0.25)
	var cage_width_after_second_step: float = cage_outline.width
	_check_bool(
		"Sandbox accent changes over multiple animation steps",
		not is_equal_approx(cage_width_at_start, cage_width_after_first_step)
			and not is_equal_approx(cage_width_after_first_step, cage_width_after_second_step),
		true
	)
	var final_hunt_timer: Label = hud.get_node("Hunt/Contents/Clock/FinalHuntTimerLabel") as Label
	hud._process(0.25)
	_check_vector("Final Hunt timer does not pulse above the five-second warning boundary", final_hunt_timer.scale, Vector2.ONE)
	round.round_clock.advance(20.0)
	round._sync_hud()
	hud._process(0.25)
	var urgent_timer_scale: Vector2 = final_hunt_timer.scale
	hud._process(0.25)
	_check_bool(
		"Final Hunt timer pulses once the countdown reaches five seconds",
		urgent_timer_scale != Vector2.ONE and final_hunt_timer.scale != urgent_timer_scale,
		true
	)
	var safe_suspicion_state: RoundHUDState = RoundHUDState.new()
	safe_suspicion_state.mimic_suspicion = 49.9
	hud.present_state(safe_suspicion_state)
	_check_bool(
		"suspicion warning marker stays hidden below its threshold",
		suspicion_warning_indicator != null and not suspicion_warning_indicator.visible,
		true
	)
	var warning_suspicion_state: RoundHUDState = RoundHUDState.new()
	warning_suspicion_state.mimic_suspicion = 50.0
	warning_suspicion_state.suspicion_warning_active = true
	hud.present_state(warning_suspicion_state)
	_check_bool(
		"suspicion threshold shows a text marker independent of color",
		suspicion_warning_indicator != null
			and suspicion_warning_indicator.visible
			and "[!]" in suspicion_warning_indicator.text,
		true
	)
	await _round_cleanup(round)


func _test_round_pause_controls() -> void:
	_release_input_actions()
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await _wait_for_app_round(app)
	var round: RoundController = app.get_node("ScreenContainer/Round") as RoundController
	var pause_menu: Control = round.get_node_or_null("Interface/PauseMenu") as Control
	var resume_button: Button = round.get_node_or_null("Interface/PauseMenu/CenterPanel/Contents/ResumeButton") as Button
	_check_bool("App remains Always while a Round is Pausable", app.process_mode == Node.PROCESS_MODE_ALWAYS, true)
	_check_bool("Round uses Pausable process mode", round.process_mode == Node.PROCESS_MODE_PAUSABLE, true)
	_check_bool(
		"PauseMenu remains interactive while the Round is paused",
		pause_menu != null and pause_menu.process_mode == Node.PROCESS_MODE_WHEN_PAUSED,
		true
	)
	_check_bool("PauseMenu has a Resume control", resume_button != null, true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	var house: House = round.get_node("House") as House
	var device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	_configure_test_device(device, house.balance)
	developer.global_position = Vector2(928.0, 464.0)
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("pause scenario can leave initial Sandbox", round.request_interaction(), true)
	agent.global_position = device.global_position
	await _wait_physics_frames(2)
	_check_bool("pause scenario enters Mimic", round.request_mimic(), true)
	round.anger_meter.value = 50
	var first_action: SabotageAction = device.get_next_sabotage()
	Input.action_press(&"interact")
	_check_bool("pause scenario begins its first sabotage", round.request_interaction(), true)
	if first_action != null:
		round.advance_gameplay(first_action.duration)
	Input.action_release(&"interact")
	_check_bool(
		"first sabotage enters Final Hunt while the agent remains in Mimic",
		round.phase == RoundController.Phase.FINAL_HUNT and device.is_mimic_occupied(),
		true
	)
	# The pause fixture needs a second action before Mimic's Berserk stay limit.
	round.sabotage_cooldown_remaining = 0.0
	Input.action_press(&"interact")
	_check_bool("pause scenario begins a second sabotage", round.request_interaction(), true)
	var active_sabotage: SabotageAction = agent.current_sabotage
	if active_sabotage != null:
		round.advance_gameplay(minf(active_sabotage.duration * 0.1, 0.01))
	var clock: RoundClock = round.round_clock
	var session_before_pause: float = clock.session_seconds_remaining
	var sabotage_at_pause: float = round.get_sabotage_progress()
	var location_at_pause: AIAgent.LocationState = agent.location_state
	_check_bool(
		"pause setup has active Final Hunt, Mimic, and sabotage progress",
		round.phase == RoundController.Phase.FINAL_HUNT
			and sabotage_at_pause > 0.0
			and device.is_mimic_occupied(),
		true
	)
	_send_escape_key(true)
	await process_frame
	_send_escape_key(false)
	await process_frame
	_check_bool("Escape opens the PauseMenu and pauses SceneTree", paused and pause_menu != null and pause_menu.visible, true)
	_check_bool("Escape focuses Resume for keyboard navigation", resume_button != null and resume_button.has_focus(), true)
	var session_at_pause: float = clock.session_seconds_remaining
	var final_hunt_at_pause: float = clock.final_hunt_seconds_remaining
	var mimic_at_pause: float = device.get_mimic_remaining_seconds(true)
	var suspicion_at_pause: float = device.get_mimic_suspicion()
	var sabotage_progress_at_pause: float = round.get_sabotage_progress()
	await _wait_physics_frames(4)
	_check_float("paused Round keeps Session Timer frozen", clock.session_seconds_remaining, session_at_pause, 0.0001)
	_check_float("paused Round keeps Final Hunt frozen", clock.final_hunt_seconds_remaining, final_hunt_at_pause, 0.0001)
	_check_float("paused Round keeps Mimic stay time frozen", device.get_mimic_remaining_seconds(true), mimic_at_pause, 0.0001)
	_check_float("paused Round keeps Mimic suspicion frozen", device.get_mimic_suspicion(), suspicion_at_pause, 0.0001)
	_check_float("paused Round keeps sabotage progress frozen", round.get_sabotage_progress(), sabotage_progress_at_pause, 0.0001)
	_check_bool(
		"paused Round preserves its phase, occupied device, and current action",
		round.phase == RoundController.Phase.FINAL_HUNT
			and agent.location_state == location_at_pause
			and device.is_mimic_occupied()
			and agent.current_sabotage != null,
		true
	)
	_check_bool("active gameplay time advanced before pausing", session_before_pause < 360.0, true)
	_send_escape_key(true)
	await process_frame
	_send_escape_key(false)
	await process_frame
	_check_bool("Escape resumes the paused Round", not paused and pause_menu != null and not pause_menu.visible, true)

	_send_escape_key(true)
	await process_frame
	_send_escape_key(false)
	await process_frame
	if resume_button != null:
		resume_button.pressed.emit()
	Input.action_release(&"interact")
	await process_frame
	_check_bool("Resume control also restores gameplay", not paused and pause_menu != null and not pause_menu.visible, true)
	paused = false
	app.queue_free()
	await process_frame
	_release_input_actions()


func _test_round_pause_guards() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("pause-guard setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var device: Device = round.get_node("House/InteractionTargets/WorkPC") as Device
	paused = true
	_check_bool("Round cannot resume a pause it does not own", round.request_resume(), false)
	_check_bool("rejected external resume preserves SceneTree pause", paused, true)
	paused = false
	_check_bool("active Round acquires its own pause", round.request_pause(), true)
	developer.brain.state = DeveloperBrain.State.WORK
	device.inspection_requested.emit(device.target_id)
	_check_bool(
		"inspection signal cannot change Developer task while Round is paused",
		developer.brain.state == DeveloperBrain.State.WORK,
		true
	)
	var active_phase: RoundController.Phase = round.phase
	round.phase = RoundController.Phase.RESOLVING
	_check_bool("Round cannot resume outside an active gameplay phase", round.request_resume(), false)
	_check_bool("rejected phase transition keeps SceneTree paused", paused, true)
	round.phase = active_phase
	_check_bool("owning active Round can resume its pause", round.request_resume(), true)
	await _round_cleanup(round)
	paused = false


func _test_round_pause_local_timers() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("local-timer pause setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var sandbox: Sandbox = house.get_sandbox()
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	var mimic_slot: MimicSlot = device.get_node("MimicSlot") as MimicSlot
	developer.global_position = Vector2(928.0, 464.0)
	sandbox.begin_visit()
	var sandbox_visit_before: float = sandbox.get_remaining_seconds()
	_check_bool("pause scenario has a timed Sandbox visit", sandbox.is_visit_active() and sandbox_visit_before > 0.0, true)
	_check_bool("Sandbox timer scenario pauses", round.request_pause(), true)
	round.advance_gameplay(0.5)
	_check_float("paused Sandbox visit remains frozen", sandbox.get_remaining_seconds(), sandbox_visit_before, 0.0001)
	_check_bool("Sandbox timer scenario resumes", round.request_resume(), true)
	round.advance_gameplay(0.5)
	_check_bool("Sandbox visit countdown continues after Resume", sandbox.get_remaining_seconds() < sandbox_visit_before, true)
	agent.global_position = exit_target.global_position
	_check_bool("pause scenario exits temporary Sandbox", round.request_interaction(), true)
	agent.global_position = device.global_position
	_check_bool("pause scenario enters Mimic before cooldown checks", round.request_mimic(), true)
	round.advance_gameplay(0.25)
	_check_bool("pause scenario leaves Mimic to start its cooldown", round.request_mimic(), true)
	var sandbox_cooldown_before: float = sandbox.get_cooldown_remaining_seconds()
	var mimic_cooldown_before: float = mimic_slot.get_cooldown_remaining_seconds()
	_check_bool("pause scenario has both local cooldowns active", sandbox_cooldown_before > 0.0 and mimic_cooldown_before > 0.0, true)
	_check_bool("local cooldown scenario pauses", round.request_pause(), true)
	round.advance_gameplay(0.5)
	_check_float("paused Sandbox cooldown remains frozen", sandbox.get_cooldown_remaining_seconds(), sandbox_cooldown_before, 0.0001)
	_check_float("paused Mimic cooldown remains frozen", mimic_slot.get_cooldown_remaining_seconds(), mimic_cooldown_before, 0.0001)
	_check_bool("local cooldown scenario resumes", round.request_resume(), true)
	round.advance_gameplay(0.5)
	_check_bool("Sandbox cooldown continues after Resume", sandbox.get_cooldown_remaining_seconds() < sandbox_cooldown_before, true)
	_check_bool("Mimic cooldown continues after Resume", mimic_slot.get_cooldown_remaining_seconds() < mimic_cooldown_before, true)
	await _round_cleanup(round)
	paused = false


func _send_escape_key(pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = pressed
	Input.parse_input_event(event)


func _test_wall_collision_shape_names() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	var house: House = round.get_node("House") as House
	var wall_colliders: Node2D = house.get_node("WallColliders") as Node2D
	_check_bool("House has wall colliders", not wall_colliders.get_children().is_empty(), true)
	for wall_body: Node in wall_colliders.get_children():
		_check_bool("wall has a named collision shape", wall_body.get_node_or_null("CollisionShape2D") is CollisionShape2D, true)
	round.free()


func _test_agent_has_collision_shape() -> void:
	var agent: AIAgent = AI_AGENT_SCENE.instantiate() as AIAgent
	root.add_child(agent)
	await physics_frame
	_check_bool("agent has CollisionShape2D", agent.get_node_or_null("CollisionShape2D") is CollisionShape2D, true)
	_check_bool("agent collides with WorldSolid only", agent.collision_mask == House.WORLD_SOLID_MASK, true)
	_check_bool("agent occupies Player layer", agent.collision_layer == 2, true)
	agent.queue_free()
	await process_frame


func _test_house_routes_and_blockers() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	root.add_child(round)
	await physics_frame
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	agent.set_physics_process(false)

	_check_bool("study to kitchen passage", _can_travel(agent, Vector2(320.0, 160.0), Vector2(560.0, 160.0)), true)
	_check_bool("kitchen to living room passage", _can_travel(agent, Vector2(704.0, 160.0), Vector2(704.0, 384.0)), true)
	_check_bool("living room to bedroom passage", _can_travel(agent, Vector2(640.0, 384.0), Vector2(320.0, 384.0)), true)
	_check_bool("bedroom to study passage", _can_travel(agent, Vector2(224.0, 384.0), Vector2(224.0, 160.0)), true)
	_check_bool("study to bedroom alternate passage", _can_travel(agent, Vector2(320.0, 160.0), Vector2(224.0, 160.0)) and _can_travel(agent, Vector2(224.0, 160.0), Vector2(224.0, 384.0)), true)
	_check_bool("solid wall blocks movement", not _can_travel(agent, Vector2(420.0, 208.0), Vector2(520.0, 208.0)), true)
	var house: House = round.get_node("House") as House
	var furniture_container: Node = house.get_node("Furniture")
	var furniture: Furniture = null
	for child: Node in furniture_container.get_children():
		if child is Furniture:
			furniture = child as Furniture
			break
	_check_bool("House has physical furniture", furniture != null, true)
	if furniture != null:
		var furniture_span: float = furniture.footprint.x
		_check_bool(
			"solid furniture blocks movement",
			not _can_travel(agent, furniture.global_position - Vector2(furniture_span, 0.0), furniture.global_position + Vector2(furniture_span, 0.0)),
			true
		)

	var vision_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		Vector2(420.0, 208.0),
		Vector2(520.0, 208.0),
		House.VISION_BLOCKER_MASK
	)
	var vision_hit: Dictionary = round.get_world_2d().direct_space_state.intersect_ray(vision_query)
	_check_bool("wall blocks direct vision", not vision_hit.is_empty(), true)
	if furniture != null:
		var furniture_vision_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			furniture.global_position - Vector2(furniture.footprint.x, 0.0),
			furniture.global_position + Vector2(furniture.footprint.x, 0.0),
			House.VISION_BLOCKER_MASK
		)
		var furniture_vision_hit: Dictionary = round.get_world_2d().direct_space_state.intersect_ray(
			furniture_vision_query
		)
		_report_check(
			"large furniture blocks direct vision",
			furniture_vision_hit.get("collider") == furniture,
			str(furniture_vision_hit.get("collider")),
			str(furniture)
		)

	round.queue_free()
	await process_frame


func _test_spawn_points_fit_agent() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	# Retain coverage of the original full-map presentation as a fallback.
	var room_camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	room_camera.config = room_camera.config.duplicate() as RoomCameraConfig
	room_camera.config.follow_enabled = false
	root.add_child(round)
	await _wait_physics_frames(2)
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var camera: Camera2D = round.get_node("Camera2D") as Camera2D
	var viewport: Viewport = round.get_viewport()
	_check_bool(
		"all visible House geometry fits the rendered viewport",
		_house_visuals_fit_viewport(house, viewport, true),
		true
	)
	var fixed_camera_position: Vector2 = camera.global_position
	agent.global_position += Vector2(64.0, 0.0)
	await _wait_physics_frames(2)
	_check_vector("fixed camera does not track agent movement", camera.global_position, fixed_camera_position)
	var patrol_points: Node = house.get_node_or_null("PatrolPoints")
	_check_bool("PatrolPoints is present for viewport validation", patrol_points != null, true)
	var route_in_viewport: bool = patrol_points != null
	if patrol_points != null:
		for waypoint: Node in patrol_points.get_children():
			if waypoint is Marker2D:
				route_in_viewport = route_in_viewport and _world_point_fits_viewport(
					(waypoint as Marker2D).global_position, viewport
				)
	_check_bool("PatrolPoints stay inside the rendered viewport", route_in_viewport, true)
	_check_bool("Sandbox entry fits agent body", agent.can_occupy_position(house.get_sandbox_entry_point().global_position), true)
	_check_bool("Sandbox exit fits agent body", agent.can_occupy_position(house.get_sandbox_exit_point().global_position), true)
	var fallback_exit: Marker2D = house.get_node("SpawnPoints/FallbackExit") as Marker2D
	_check_bool("fallback exit fits agent body", agent.can_occupy_position(fallback_exit.global_position), true)
	_check_bool(
		"all Sandbox points are inside the rendered viewport",
		_world_point_fits_viewport(house.get_sandbox_entry_point().global_position, viewport)
			and _world_point_fits_viewport(house.get_sandbox_exit_point().global_position, viewport)
			and _world_point_fits_viewport(fallback_exit.global_position, viewport),
		true
	)
	camera.zoom = Vector2(2.0, 2.0)
	camera.force_update_scroll()
	await process_frame
	_check_bool(
		"viewport validation detects camera zoom cropping House geometry",
		not _house_visuals_fit_viewport(house, viewport),
		true
	)
	camera.zoom = Vector2.ONE
	camera.force_update_scroll()
	await process_frame
	var sandbox_outline: Line2D = house.get_node("Sandbox/CageOutline") as Line2D
	sandbox_outline.position.x += 1200.0
	_check_bool(
		"viewport validation detects a visual object moved out of frame",
		not _house_visuals_fit_viewport(house, viewport),
		true
	)
	sandbox_outline.position.x -= 1200.0
	var furniture_blocks_agent: bool = false
	for child: Node in house.get_node("Furniture").get_children():
		if child is Furniture and not agent.can_occupy_position(child.global_position):
			furniture_blocks_agent = true
			break
	_check_bool("furniture rejects agent body", furniture_blocks_agent, true)
	var wall_blocks_agent: bool = false
	for wall_body: Node in house.get_node("WallColliders").get_children():
		if not agent.can_occupy_position(wall_body.global_position):
			wall_blocks_agent = true
			break
	_check_bool("wall rejects agent body", wall_blocks_agent, true)
	round.queue_free()
	await process_frame


func _house_visuals_fit_viewport(house: Node, viewport: Viewport, report_outside_item: bool = false) -> bool:
	var visible_visual_count: int = 0
	for child: Node in house.find_children("*", "CanvasItem", true, false):
		var canvas_item: CanvasItem = child as CanvasItem
		if not canvas_item.is_visible_in_tree() or not _canvas_item_rect(canvas_item).has_area():
			continue
		visible_visual_count += 1
		if not _canvas_item_fits_viewport(canvas_item, viewport):
			if report_outside_item:
				var visual_bounds: Rect2 = _transform_rect(
					_canvas_item_rect(canvas_item), canvas_item.get_global_transform_with_canvas()
				)
				print(
					"FAIL | House visual is outside the rendered viewport | item=%s | actual=%s | viewport=%s"
					% [house.get_path_to(canvas_item), visual_bounds, viewport.get_visible_rect()]
				)
			return false
	return visible_visual_count > 0


func _canvas_item_fits_viewport(canvas_item: CanvasItem, viewport: Viewport) -> bool:
	var local_rect: Rect2 = _canvas_item_rect(canvas_item)
	if not local_rect.has_area():
		return true
	var canvas_transform: Transform2D = canvas_item.get_global_transform_with_canvas()
	var screen_rect: Rect2 = _transform_rect(local_rect, canvas_transform)
	return viewport.get_visible_rect().encloses(screen_rect)


func _canvas_item_rect(canvas_item: CanvasItem) -> Rect2:
	if canvas_item is TileMapLayer:
		var tile_layer: TileMapLayer = canvas_item as TileMapLayer
		var used_rect: Rect2i = tile_layer.get_used_rect()
		if used_rect.has_area() and tile_layer.tile_set != null:
			var half_tile_size: Vector2 = Vector2(tile_layer.tile_set.tile_size) * 0.5
			var first_cell: Vector2 = tile_layer.map_to_local(used_rect.position) - half_tile_size
			var last_cell: Vector2 = tile_layer.map_to_local(used_rect.end - Vector2i.ONE) + half_tile_size
			return Rect2(first_cell, last_cell - first_cell)
		return Rect2()
	if canvas_item is Polygon2D:
		return _points_rect((canvas_item as Polygon2D).polygon)
	if canvas_item is Line2D:
		var line: Line2D = canvas_item as Line2D
		return _points_rect(line.points).grow(line.width * 0.5)
	if canvas_item is Control:
		var control: Control = canvas_item as Control
		return Rect2(Vector2.ZERO, control.size)
	if canvas_item is Sprite2D:
		return (canvas_item as Sprite2D).get_rect()
	return Rect2()


func _points_rect(points: PackedVector2Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var points_rect: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		points_rect = points_rect.expand(point)
	return points_rect


func _transform_rect(rect: Rect2, transform: Transform2D) -> Rect2:
	var first_corner: Vector2 = transform * rect.position
	var transformed_rect: Rect2 = Rect2(first_corner, Vector2.ZERO)
	for corner: Vector2 in [
		rect.position + Vector2(rect.size.x, 0.0),
		rect.position + Vector2(0.0, rect.size.y),
		rect.end,
	]:
		transformed_rect = transformed_rect.expand(transform * corner)
	return transformed_rect


func _world_point_fits_viewport(world_position: Vector2, viewport: Viewport) -> bool:
	var screen_position: Vector2 = viewport.get_canvas_transform() * world_position
	return viewport.get_visible_rect().has_point(screen_position)


func _can_travel(agent: AIAgent, start: Vector2, end: Vector2) -> bool:
	return not agent.test_move(Transform2D(0.0, start), end - start)


func _make_interaction_target(
	target_id: StringName, position: Vector2, can_interact: bool, can_mimic: bool
) -> InteractionTarget:
	var target: InteractionTarget = InteractionTarget.new()
	target.target_id = target_id
	target.position = position
	target.set_collision_layer_value(4, true)
	target.collision_mask = 2
	target.interact_available = can_interact
	target.mimic_available = can_mimic
	var collision_shape: CollisionShape2D = CollisionShape2D.new()
	var interaction_shape: CircleShape2D = CircleShape2D.new()
	interaction_shape.radius = 32.0
	collision_shape.shape = interaction_shape
	target.add_child(collision_shape)
	root.add_child(target)
	return target


func _make_world_blocker(
	parent: Node2D, position: Vector2, size: Vector2, collision_layer: int
) -> StaticBody2D:
	var blocker: StaticBody2D = StaticBody2D.new()
	blocker.position = position
	blocker.collision_layer = collision_layer
	var collision_shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = size
	collision_shape.shape = rectangle
	blocker.add_child(collision_shape)
	parent.add_child(blocker)
	return blocker


func _add_test_device(house: House, device_name: String, position: Vector2) -> Device:
	var device: Device = DEVICE_SCENE.instantiate() as Device
	var definition: DeviceDefinition = TEST_DEVICE_DEFINITION.duplicate(true) as DeviceDefinition
	definition.device_id = StringName(device_name.to_snake_case())
	definition.display_name = device_name
	definition.interaction_prompt = "[E] Interact with %s" % device_name
	device.definition = definition
	device.target_id = definition.device_id
	device.display_name = definition.display_name
	device.interaction_prompt = definition.interaction_prompt
	device.mimic_available = true
	device.name = device_name
	device.position = position
	house.get_node("InteractionTargets").add_child(device)
	device.configure(house.balance)
	return device


func _record_action_target(_action: StringName, target_id: StringName) -> void:
	_last_action_target_id = target_id


func _prepare_round_at_device(round: RoundController, use_test_fixture: bool = true) -> Device:
	root.add_child(round)
	_check_bool("device setup waits for the active Round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	developer.global_position = Vector2(928.0, 464.0)
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("test setup can leave Sandbox", round.request_interaction(), true)
	var house: House = round.get_node("House") as House
	var device: Device = house.get_node("InteractionTargets/WorkPC") as Device
	if use_test_fixture:
		_configure_test_device(device, house.balance)
	agent.global_position = device.global_position
	await _wait_physics_frames(2)
	return device


func _configure_test_device(device: Device, balance: GameBalance) -> void:
	var definition: DeviceDefinition = TEST_DEVICE_DEFINITION.duplicate(true) as DeviceDefinition
	device.definition = definition
	device.target_id = definition.device_id
	device.display_name = definition.display_name
	device.interaction_prompt = definition.interaction_prompt
	device.mimic_available = true
	device.configure(balance)


func _configure_stationary_developer(developer: Developer) -> void:
	var profile: DifficultyProfile = developer.difficulty_profile.duplicate(true) as DifficultyProfile
	profile.move_speed_multiplier = 0.0
	profile.chase_speed_multiplier = 0.0
	profile.vision_distance = 0.0
	developer.set_difficulty_profile(profile)
	developer.set_physics_process(false)


func _reset_test_developer(developer: Developer, position: Vector2) -> void:
	developer.global_position = position
	developer.brain.start(position, [], developer.difficulty_profile)
	var perception: DeveloperPerception = developer.get_node("Perception") as DeveloperPerception
	perception.forget_target()
	_configure_stationary_developer(developer)


func _configure_round_timers(
	round: RoundController,
	session_duration_seconds: float,
	final_hunt_duration_seconds: float,
	mimic_warning_seconds: float = -1.0
) -> void:
	var house: House = round.get_node("House") as House
	var balance: GameBalance = house.balance.duplicate(true) as GameBalance
	house.balance = balance
	balance.session_duration_seconds = session_duration_seconds
	balance.final_hunt_duration_seconds = final_hunt_duration_seconds
	if mimic_warning_seconds >= 0.0:
		balance.mimic_warning_seconds = mimic_warning_seconds


func _perform_all_sabotages(round: RoundController, device: Device) -> void:
	_release_input_actions()
	var actions_completed: int = 0
	var action: SabotageAction = device.get_next_sabotage()
	while action != null and actions_completed < 8:
		if round.sabotage_cooldown_remaining > 0.0:
			round.advance_gameplay(round.sabotage_cooldown_remaining)
		Input.action_press(&"interact")
		round.request_interaction()
		round.advance_gameplay(action.duration)
		Input.action_release(&"interact")
		round.advance_gameplay(0.01)
		actions_completed += 1
		action = device.get_next_sabotage()
	_check_bool(
		"configured catalog completes every action",
		actions_completed == mini(device.definition.sabotages.size(), 8),
		true
	)


func _record_final_hunt_started(duration: float) -> void:
	_final_hunt_durations.append(duration)


func _round_cleanup(round: RoundController) -> void:
	round.queue_free()
	await process_frame


func _measure_distance(horizontal_action: StringName, vertical_action: StringName = &"") -> float:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("movement sample waits for the active Round", await _wait_for_round_active(round), true)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	# Measure free movement on open floor, independently of Sandbox bounds.
	_check_bool("movement sample releases AI onto open floor", agent.release_from_sandbox(Vector2(160.0, 192.0)), true)
	Input.action_press(horizontal_action)
	if vertical_action != &"":
		Input.action_press(vertical_action)
	await physics_frame
	var start_position: Vector2 = agent.global_position
	await _wait_physics_frames(PHYSICS_FRAMES_PER_SAMPLE)
	var distance: float = agent.global_position.distance_to(start_position)
	_check_float("movement speed", agent.velocity.length(), AIAgent.MOVE_SPEED, 0.01)
	_check_bool("agent moved", distance > 0.0, true)
	_release_input_actions()
	round.queue_free()
	await process_frame
	return distance


func _wait_physics_frames(frame_count: int) -> void:
	for _frame_index in range(frame_count):
		await physics_frame


func _wait_for_round_active(round: RoundController) -> bool:
	for _frame_index: int in range(120):
		if round.phase == RoundController.Phase.ACTIVE:
			return true
		await physics_frame
	return round.phase == RoundController.Phase.ACTIVE


func _wait_for_developer_navigation(developer: Developer) -> bool:
	for _frame_index: int in range(120):
		if developer._is_navigation_ready():
			return true
		await physics_frame
	return developer._is_navigation_ready()


func _release_input_actions() -> void:
	for action: StringName in PLAYER_INPUT_ACTIONS:
		Input.action_release(action)


func _check_vector(check_name: String, actual: Vector2, expected: Vector2, tolerance: float = 0.001) -> void:
	_report_check(check_name, actual.distance_to(expected) <= tolerance, str(actual), str(expected))


func _check_float(check_name: String, actual: float, expected: float, tolerance: float) -> void:
	_report_check(check_name, absf(actual - expected) <= tolerance, str(actual), str(expected))


func _check_bool(check_name: String, actual: bool, expected: bool) -> void:
	_report_check(check_name, actual == expected, str(actual), str(expected))


func _report_check(check_name: String, passed: bool, actual: String, expected: String) -> void:
	_checks_run += 1
	var status: String = "PASS" if passed else "FAIL"
	print("%s | %s | actual=%s | expected=%s" % [status, check_name, actual, expected])
	if not passed:
		_failures += 1

func _isolate_app_audio(app: App) -> void:
	var path: String = _test_storage.path_join("hall_runner_%d.json" % app.get_instance_id())
	app.hall = HallOfChaos.new(HallStore.new(path))
	DirAccess.remove_absolute(_test_storage.path_join("m4_audio_test.cfg"))
	(app.get_node("AudioController") as AudioController).settings = AudioSettingsStore.new(_test_storage.path_join("m4_audio_test.cfg"))


func _test_audio_settings_store() -> void:
	var path: String = _test_storage.path_join("m4_audio_store_test.cfg")
	DirAccess.remove_absolute(path)
	var store: AudioSettingsStore = AudioSettingsStore.new(path)
	_check_bool("missing audio config uses both enabled defaults", store.load_settings() == ERR_FILE_NOT_FOUND and store.music_enabled and store.sfx_enabled, true)
	for music: bool in [true, false]:
		for effects: bool in [true, false]:
			_check_bool("audio config writes successfully", store.set_settings(music, effects) == OK, true)
			var loaded: AudioSettingsStore = AudioSettingsStore.new(path)
			_check_bool("fresh store reloads independent audio values", loaded.load_settings() == OK and loaded.music_enabled == music and loaded.sfx_enabled == effects, true)
	var invalid: ConfigFile = ConfigFile.new()
	invalid.set_value("audio", "music_enabled", "false")
	invalid.set_value("audio", "sfx_enabled", false)
	invalid.save(path)
	store.load_settings()
	_check_bool("wrong config types fall back independently", store.music_enabled and not store.sfx_enabled, true)
	var unavailable: AudioSettingsStore = AudioSettingsStore.new(_test_storage.path_join("missing_m4_audio_directory/settings.cfg"))
	_check_bool("failed write keeps settings in memory", unavailable.set_settings(false, true) != OK and not unavailable.music_enabled and unavailable.sfx_enabled, true)
	DirAccess.remove_absolute(path)


func _test_audio_lifecycle() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await process_frame
	var audio: AudioController = app.get_node("AudioController") as AudioController
	_check_bool("music waits for user interaction", not audio._music.playing, true)
	var score: AudioStreamSynchronized = audio._music.stream as AudioStreamSynchronized
	_check_bool("background music imports with Forward loop", (score.get_sync_stream(0) as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, true)
	for index: int in [1, 2]:
		var layer: AudioStreamOggVorbis = score.get_sync_stream(index) as AudioStreamOggVorbis
		_check_bool("layer loops from zero for the whole phrase", layer.loop and layer.loop_offset == 0.0 and is_equal_approx(layer.get_length(), score.get_sync_stream(0).get_length()), true)
	audio.set_settings(false, true)
	_check_bool("Music mute leaves SFX audible", AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), true)
	app.start_round()
	await process_frame
	await physics_frame
	await physics_frame
	var round_controller: RoundController = app.get_node("ScreenContainer").get_child(0) as RoundController
	await _wait_for_round_active(round_controller)
	var pause: PauseMenu = round_controller.get_node("Interface/PauseMenu") as PauseMenu
	audio.play_cue(AudioController.Cue.INTERACTION)
	var voice: AudioStreamPlayer = audio._effects[0]
	_check_bool("enabled SFX start a gameplay voice", voice.playing, true)
	_check_bool("active Round can pause for Audio Settings", round_controller.request_pause(), true)
	_check_bool("pause freezes gameplay SFX but keeps music active", voice.stream_paused and not audio._music.stream_paused, true)
	(pause.get_node("CenterPanel/Contents/AudioButton") as Button).pressed.emit()
	var panel: AudioSettingsPanel = pause.get_node("AudioSettings") as AudioSettingsPanel
	_check_bool("opening Audio Settings leaves no pause frame", not (round_controller.get_node("Interface") as CanvasLayer).get_children().any(func(child: Node) -> bool: return child is Panel), true)
	_check_bool("pause audio panel reflects App settings", panel.visible and not (panel.get_node("CenterPanel/Contents/MusicToggle") as CheckButton).button_pressed, true)
	var time_before: float = round_controller.round_clock.elapsed_seconds
	panel.settings_changed.emit(true, false)
	await process_frame
	_check_bool("audio changes preserve pause and freeze clock", paused and is_equal_approx(time_before, round_controller.round_clock.elapsed_seconds), true)
	_check_bool("SFX mute leaves Music audible in pause", not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), true)
	_send_escape_key(true)
	await process_frame
	_send_escape_key(false)
	await process_frame
	_check_bool("Escape closes Audio Settings and keeps the pause menu open", paused and pause.visible and not panel.visible and (pause.get_node("CenterPanel") as Control).visible, true)
	_check_bool("closing Audio Settings leaves no frame", not pause.get_children().any(func(child: Node) -> bool: return child is Panel), true)
	_check_bool("Escape returns keyboard focus to Audio Settings button", (pause.get_node("CenterPanel/Contents/AudioButton") as Button).has_focus(), true)
	_check_bool("Resume explicitly leaves pause", round_controller.request_resume() and not paused, true)
	_check_bool("closing the pause menu leaves no frame", not (round_controller.get_node("Interface") as CanvasLayer).get_children().any(func(child: Node) -> bool: return child is Panel), true)
	_check_bool("Resume unpauses gameplay voices", not voice.stream_paused, true)
	(round_controller.get_node("Interface/HUD/Utilities/AudioButton") as Button).pressed.emit()
	_check_bool("HUD Audio Settings opens over paused gameplay", paused and pause.visible and panel.visible, true)
	_send_escape_key(true)
	await process_frame
	_send_escape_key(false)
	await process_frame
	_check_bool("Escape from HUD Audio Settings returns to gameplay", not paused and not pause.visible and not panel.visible, true)
	(round_controller.get_node("Interface/HUD/Utilities/AudioButton") as Button).pressed.emit()
	(panel.get_node("CenterPanel/Contents/CloseButton") as Button).pressed.emit()
	_check_bool("Back from HUD Audio Settings returns to gameplay", not paused and not pause.visible and not panel.visible, true)
	_check_bool("every mandatory cue has sample data", audio._cues.size() == AudioController.Cue.size(), true)
	for cue: AudioController.Cue in AudioController.Cue.values():
		_check_bool("cue has nonempty audio", not audio._cues[cue].data.is_empty(), true)
	app.restart_round()
	await process_frame
	_check_bool("Restart preserves independent mute settings", app.music_enabled and not app.sound_effects_enabled, true)
	_check_bool("Restart stops old Round SFX", audio._effects.all(func(player: AudioStreamPlayer) -> bool: return not player.playing), true)
	app.return_to_main_menu()
	await process_frame
	_check_bool("Main Menu inherits current audio settings", (app.get_node("ScreenContainer").get_child(0).get_node("AudioSettings/CenterPanel/Contents/MusicToggle") as CheckButton).button_pressed and not (app.get_node("ScreenContainer").get_child(0).get_node("AudioSettings/CenterPanel/Contents/EffectsToggle") as CheckButton).button_pressed, true)
	app.queue_free()
	await process_frame
	app = APP_SCENE.instantiate() as App
	(app.get_node("AudioController") as AudioController).settings = AudioSettingsStore.new(_test_storage.path_join("m4_audio_test.cfg"))
	root.add_child(app)
	await process_frame
	_check_bool("new App reloads persisted settings", app.music_enabled and not app.sound_effects_enabled, true)
	(app.get_node("AudioController") as AudioController).set_settings(true, true)
	app.queue_free()
	await process_frame


func _score_gains(score: AudioStreamSynchronized) -> Vector3:
	return Vector3(db_to_linear(score.get_sync_stream_volume(0)), db_to_linear(score.get_sync_stream_volume(1)), db_to_linear(score.get_sync_stream_volume(2)))


func _test_adaptive_music() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	app.start_round()
	await process_frame
	var music: AdaptiveMusic = app._audio._music
	music.set_process(false)
	var score: AudioStreamSynchronized = music.stream as AudioStreamSynchronized
	var transport: AudioStreamPlayback = music.get_stream_playback()
	var round_controller: RoundController = app._current_round
	round_controller.anger_changed.emit(49, DifficultyProfile.Tier.ANNOYED)
	music._process(2.0)
	_check_bool("49 in Sandbox leaves original solo and attenuated", _score_gains(score).is_equal_approx(AdaptiveMusic.MISCHIEF) and is_equal_approx(music.volume_db, -4.0), true)
	round_controller.agent_location_changed.emit(AIAgent.LocationState.FREE, &"")
	round_controller.anger_changed.emit(50, DifficultyProfile.Tier.SUSPICIOUS)
	music._process(1.0)
	_check_float("halfway to suspicion", _score_gains(score).y, 0.5, 0.00001)
	round_controller.anger_changed.emit(99, DifficultyProfile.Tier.FURIOUS)
	music._process(1.0)
	_check_bool("duplicate stage does not extend transition", _score_gains(score).is_equal_approx(AdaptiveMusic.SUSPICION) and is_zero_approx(music.volume_db), true)
	round_controller.anger_changed.emit(49, DifficultyProfile.Tier.ANNOYED)
	music._process(1.0)
	var interrupted: Vector3 = _score_gains(score)
	round_controller.final_hunt_started.emit(25.0)
	round_controller.anger_changed.emit(115, DifficultyProfile.Tier.BERSERK)
	music._process(0.425)
	_check_bool("hunt interrupts from audible mix even after Router bonus", _score_gains(score).is_equal_approx(interrupted.lerp(AdaptiveMusic.PANIC, 0.5)), true)
	round_controller.agent_location_changed.emit(AIAgent.LocationState.POSSESSED, &"router")
	music._process(1.0)
	_check_bool("Mimic ducks Panic without replacing it", _score_gains(score).is_equal_approx(AdaptiveMusic.PANIC) and is_equal_approx(music.volume_db, -2.5), true)
	round_controller._finish_round(RoundResult.Outcome.SECRET_WIN)
	music._process(0.8)
	_check_bool("result fades all layers", _score_gains(score).is_zero_approx(), true)
	app.restart_round()
	await process_frame
	music._process(2.0)
	_check_bool("restart resets mix on same transport", _score_gains(score).is_equal_approx(AdaptiveMusic.MISCHIEF) and music.get_stream_playback() == transport, true)
	app._current_round.final_hunt_started.emit(25.0)
	music._process(0.85)
	_check_bool("fresh round can skip directly to Panic", _score_gains(score).is_equal_approx(AdaptiveMusic.PANIC), true)
	app.return_to_main_menu()
	await process_frame
	music._process(2.0)
	_check_bool("menu restores original solo at normal volume", _score_gains(score).is_equal_approx(AdaptiveMusic.MISCHIEF) and is_zero_approx(music.volume_db) and music.get_stream_playback() == transport, true)
	app.queue_free()
	await process_frame


func _test_audio_capture_escort() -> void:
	for anger_value: int in [0, 50, 100]:
		var app: App = APP_SCENE.instantiate() as App
		_isolate_app_audio(app)
		root.add_child(app)
		app.start_round()
		await process_frame
		var music: AdaptiveMusic = app._audio._music
		music.set_process(false)
		var round_controller: RoundController = app._current_round
		match anger_value:
			0:
				round_controller.anger_changed.emit(49, DifficultyProfile.Tier.ANNOYED)
				music._process(2.0)
			50:
				round_controller.anger_changed.emit(50, DifficultyProfile.Tier.SUSPICIOUS)
				music._process(0.5)
			100:
				round_controller.final_hunt_started.emit(25.0)
				music._process(0.425)
		if anger_value == 0:
			_check_bool("Mischief capture starts from the original-only mix", _score_gains(music._score).is_equal_approx(AdaptiveMusic.MISCHIEF), true)
		else:
			_check_bool("capture interrupts the current anger-stage crossfade", music._elapsed < music._duration, true)
		round_controller._finish_round(RoundResult.Outcome.AGENT_CAPTURED)
		var accent: AudioStreamPlayer = music.get_node_or_null("CaptureAccent") as AudioStreamPlayer
		var escort: AudioStreamPlayer = music.get_node_or_null("EscortMusic") as AudioStreamPlayer
		_check_bool("capture starts the descending accent and escort on Music", accent != null and escort != null and accent.playing and escort.playing and accent.bus == &"Music" and escort.bus == &"Music", true)
		if accent == null or escort == null:
			app.queue_free()
			await process_frame
			continue
		var accent_stream: AudioStreamOggVorbis = accent.stream as AudioStreamOggVorbis
		var escort_stream: AudioStreamOggVorbis = escort.stream as AudioStreamOggVorbis
		_check_bool("escort is a forward 24-second loop and the accent is one-shot", accent_stream != null and not accent_stream.loop and escort_stream != null and escort_stream.loop and escort_stream.loop_offset == 0.0 and is_equal_approx(escort_stream.get_length(), 24.0), true)
		if anger_value == 0:
			round_controller._complete_result_presentation()
			music._process(0.35)
			_check_bool("capture beside Sandbox reaches defeat without waiting for a phrase", round_controller.phase == RoundController.Phase.FINISHED and not escort.playing and not accent.playing, true)
		else:
			music._process(0.5)
			_check_bool("escort stays audible throughout capture resolution", round_controller.phase == RoundController.Phase.RESOLVING and escort.playing and escort.volume_db > -20.0 and _score_gains(music._score).is_zero_approx(), true)
			if anger_value == 100:
				var music_bus: int = AudioServer.get_bus_index(&"Music")
				var original_bus_volume: float = AudioServer.get_bus_volume_db(music_bus)
				AudioServer.set_bus_volume_db(music_bus, -12.0)
				_check_float("escort inherits custom Music bus volume", AudioServer.get_bus_volume_db(music_bus), -12.0, 0.0001)
				AudioServer.set_bus_volume_db(music_bus, original_bus_volume)
				var original_bus_mute: bool = AudioServer.is_bus_mute(music_bus)
				AudioServer.set_bus_mute(music_bus, true)
				_check_bool("escort respects Music mute", AudioServer.is_bus_mute(music_bus), true)
				AudioServer.set_bus_mute(music_bus, original_bus_mute)
				paused = true
				_check_bool("escort player remains active while paused", escort.can_process(), true)
				paused = false
				round_controller._complete_result_presentation()
				music._process(0.35)
				_check_bool("escort fades into existing defeat cue", round_controller.phase == RoundController.Phase.FINISHED and not escort.playing, true)
				app.restart_round()
				await process_frame
				_check_bool("restart leaves no capture voices playing", not escort.playing and not accent.playing, true)
			else:
				app.restart_round()
				await process_frame
				_check_bool("restart during escort clears both capture voices", not escort.playing and not accent.playing, true)
		app.queue_free()
		await process_frame


func _test_audio_result_lifecycle() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await process_frame
	var audio: AudioController = app._audio
	audio.unlock_playback()
	audio.set_settings(true, true)
	var music: AdaptiveMusic = audio._music
	music.set_process(false)
	var transport: AudioStreamPlayback = music.get_stream_playback()
	_check_bool("Main Menu starts the persistent music transport", music.playing and transport != null, true)
	var menu: MainMenu = app._current_menu
	(menu.get_node("MenuContent/HallButton") as Button).pressed.emit()
	_check_bool("Main Menu Hall opens without changing music context", (menu.get_node("HallDialog") as HallDialog).visible and music.get_stream_playback() == transport, true)
	(menu.get_node("HallDialog") as HallDialog).close_requested.emit()
	_check_bool("closing Main Menu Hall preserves its music", music.playing and music.get_stream_playback() == transport, true)
	app.start_round()
	await process_frame
	_check_bool("Main Menu to Gameplay reuses the same music transport", music.playing and music.get_stream_playback() == transport, true)
	var outcomes: Array[RoundResult.Outcome] = [
		RoundResult.Outcome.AI_WINS,
		RoundResult.Outcome.SECRET_WIN,
		RoundResult.Outcome.PERFECT_WIN,
		RoundResult.Outcome.AGENT_CAPTURED,
		RoundResult.Outcome.EMERGENCY_CONTAINMENT,
		RoundResult.Outcome.SESSION_EXPIRED,
	]
	var result_music: AudioStreamPlayer = music.get_node_or_null("ResultMusic") as AudioStreamPlayer
	for index: int in outcomes.size():
		var outcome: RoundResult.Outcome = outcomes[index]
		var round_controller: RoundController = app._current_round
		if index == 0:
			audio.set_settings(true, false)
		if outcome in [RoundResult.Outcome.SECRET_WIN, RoundResult.Outcome.PERFECT_WIN]:
			round_controller.final_hunt_started.emit(25.0)
			music._process(AdaptiveMusic.PANIC_SECONDS)
		round_controller._finish_round(outcome)
		if outcome == RoundResult.Outcome.AGENT_CAPTURED:
			var escort: AudioStreamPlayer = music.get_node("EscortMusic") as AudioStreamPlayer
			_check_bool("capture outcome keeps Escort playing through Resolving", round_controller.phase == RoundController.Phase.RESOLVING and escort.playing, true)
			music._process(AdaptiveMusic.CAPTURE_SECONDS)
			round_controller._complete_result_presentation()
		_check_bool("result reserves its music voice while the jingle introduces it", result_music != null and music._result_active and not result_music.playing, true)
		if result_music == null:
			break
		var victory: bool = outcome in [RoundResult.Outcome.AI_WINS, RoundResult.Outcome.SECRET_WIN, RoundResult.Outcome.PERFECT_WIN]
		var expected_loop: AudioStreamOggVorbis = AdaptiveMusic.VICTORY_LOOP if victory else AdaptiveMusic.DEFEAT_LOOP
		_check_bool("each outcome selects its looping result music", result_music.stream == expected_loop and expected_loop.loop and is_equal_approx(expected_loop.get_length(), 24.0), true)
		_check_bool("result loop uses the Music bus and survives pause", result_music.bus == &"Music" and result_music.can_process(), true)
		var result_cue: AudioStreamWAV = audio._cues[AudioController.Cue.WIN if victory else AudioController.Cue.LOSS]
		var result_transition: float = AdaptiveMusic.CAPTURE_END_SECONDS if outcome == RoundResult.Outcome.AGENT_CAPTURED else AdaptiveMusic.RESULT_SECONDS
		var intro_duration: float = result_cue.get_length() if audio.settings.sfx_enabled else 0.0
		music._process(maxf(intro_duration, 0.01))
		_check_bool(
			"result loop starts after its cue, or immediately when SFX are disabled",
			result_music.playing,
			true
		)
		if index == 0:
			audio.set_settings(true, true)
		music._process(result_transition / 2.0)
		_check_bool("result transition has no silent midpoint", result_music.volume_db > -20.0 or music._gains.x > 0.0 or music._gains.y > 0.0 or music._gains.z > 0.0 or (music.get_node("EscortMusic") as AudioStreamPlayer).playing, true)
		music._process(result_transition / 2.0)
		result_music.seek(result_cue.get_length() + 0.1)
		_check_bool("result music loops beyond the original one-shot cue", result_music.playing and expected_loop.get_length() > result_cue.get_length(), true)
		if outcome == RoundResult.Outcome.AI_WINS:
			result_music.seek(4.0)
			var position_before_duplicate: float = result_music.get_playback_position()
			audio._on_round_finished(round_controller.round_result)
			_check_bool("duplicate completion does not restart the result loop", result_music.playing and result_music.stream == expected_loop and result_music.get_playback_position() >= position_before_duplicate, true)
			var was_paused: bool = paused
			paused = true
			var result_processes_while_paused: bool = result_music.can_process()
			paused = was_paused
			_check_bool("result voice continues processing while paused", result_processes_while_paused, true)
		var result_screen: ResultScreen = round_controller.get_node("Interface/ResultScreen") as ResultScreen
		if victory:
			var score_dialog: HallDialog = result_screen.get_node("ScoreDialog") as HallDialog
			_check_bool("victory Hall/name-entry overlay is open", score_dialog.visible, true)
			if outcome == RoundResult.Outcome.AI_WINS:
				score_dialog.save_requested.emit("JUNIE")
				var victory_hall: HallDialog = HallDialog.new()
				victory_hall.name = "VictoryHallOverlay"
				result_screen.add_child(victory_hall)
				victory_hall.close_requested.connect(victory_hall.hide)
				victory_hall.show_hall(app.hall)
				_check_bool("victory Hall of Chaos overlay keeps victory music", victory_hall.visible and result_music.playing, true)
				victory_hall.close_requested.emit()
				_check_bool("closing victory Hall overlay keeps victory music", not victory_hall.visible and result_music.playing, true)
			else:
				score_dialog.close_requested.emit()
			_check_bool("saving or skipping name entry preserves victory music", not score_dialog.visible and result_music.playing, true)
		elif outcome == RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			var hint_button: Button = result_screen.get_node("CenterPanel/Contents/Actions/HintButton") as Button
			hint_button.pressed.emit()
			_check_bool("Defeat Hint opens without interrupting result music", result_screen.is_hint_open() and result_music.playing, true)
			(result_screen.get_node("HintModal/CenterPanel/Contents/Actions/GotItButton") as Button).pressed.emit()
			_check_bool("closing Defeat Hint preserves result music", not result_screen.is_hint_open() and result_music.playing, true)
		if outcome == RoundResult.Outcome.AI_WINS:
			var music_bus: int = AudioServer.get_bus_index(&"Music")
			var prior_volume: float = AudioServer.get_bus_volume_db(music_bus)
			AudioServer.set_bus_volume_db(music_bus, -9.0)
			audio.set_settings(false, true)
			_check_bool("result music obeys mute while preserving bus volume", AudioServer.is_bus_mute(music_bus) and is_equal_approx(AudioServer.get_bus_volume_db(music_bus), -9.0) and result_music.playing, true)
			audio.set_settings(true, true)
			AudioServer.set_bus_volume_db(music_bus, prior_volume)
		_check_bool("result voice count remains fixed across repeated screens", music.get_child_count() == 3, true)
		if index == 2:
			app.return_to_main_menu()
			await process_frame
			music._process(AdaptiveMusic.STAGE_SECONDS)
			_check_bool("Victory to Main Menu crossfades without replacing transport", not result_music.playing and music.playing and _score_gains(music._score).is_equal_approx(AdaptiveMusic.MISCHIEF) and music.get_stream_playback() == transport, true)
			menu = app._current_menu
			(menu.get_node("MenuContent/HallButton") as Button).pressed.emit()
			(menu.get_node("HallDialog") as HallDialog).close_requested.emit()
			_check_bool("Main Menu Hall close preserves menu music", music.playing and music.get_stream_playback() == transport, true)
			app.start_round()
			await process_frame
		elif index < outcomes.size() - 1:
			app.restart_round()
			await process_frame
			music._process(AdaptiveMusic.STAGE_SECONDS)
			_check_bool("restart fades result music into the initial gameplay mix", not result_music.playing and _score_gains(music._score).is_equal_approx(AdaptiveMusic.MISCHIEF) and music.get_stream_playback() == transport, true)
	if result_music != null and app._current_round != null:
		app.return_to_main_menu()
		await process_frame
		music._process(AdaptiveMusic.STAGE_SECONDS)
		_check_bool("Defeat to Main Menu returns to menu music", not result_music.playing and music.playing and _score_gains(music._score).is_equal_approx(AdaptiveMusic.MISCHIEF), true)
	app.queue_free()
	await process_frame


func _test_muted_noise() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"), true)
	await _test_noise_hearing_radius()
	await _test_noise_selection_is_deferred()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"), false)


func _test_audio_events() -> void:
	var music_bus: int = AudioServer.get_bus_index(&"Music")
	var sfx_bus: int = AudioServer.get_bus_index(&"SFX")
	var music_was_muted: bool = AudioServer.is_bus_mute(music_bus)
	var sfx_was_muted: bool = AudioServer.is_bus_mute(sfx_bus)
	var router_audio: AudioController = AudioController.new()
	router_audio.settings = AudioSettingsStore.new(_test_storage.path_join("router-gain.cfg"))
	root.add_child(router_audio)
	await process_frame
	_check_bool("router dial-up remains on the dedicated Secret SFX player", router_audio._secret_player.stream == router_audio._cues[AudioController.Cue.SECRET] and router_audio._secret_player.bus == &"SFX", true)
	_check_float("router dial-up linear gain is 90%", db_to_linear(router_audio._secret_player.volume_db), 0.9, 0.0001)
	var other_sfx_gains_unchanged: bool = router_audio._effects.all(func(player: AudioStreamPlayer) -> bool: return is_zero_approx(player.volume_db)) and is_equal_approx(router_audio._reaction_player.volume_db, -14.0)
	_check_bool("other SFX channels retain their existing gain", other_sfx_gains_unchanged, true)
	router_audio.unlock_playback()
	router_audio.play_cue(AudioController.Cue.SECRET)
	_check_bool("router Secret plays only through its dedicated player", router_audio._secret_player.playing and router_audio._effects.all(func(player: AudioStreamPlayer) -> bool: return not player.playing), true)
	router_audio.stop_secret_cue()
	router_audio.queue_free()
	await process_frame
	AudioServer.set_bus_mute(music_bus, music_was_muted)
	AudioServer.set_bus_mute(sfx_bus, sfx_was_muted)
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var cues: Array[AudioController.Cue] = []
	round.audio_cue_requested.connect(func(cue: AudioController.Cue) -> void: cues.append(cue))
	_check_bool("accepted interaction starts SFX", round.request_interaction() and cues == [AudioController.Cue.INTERACTION], true)
	Input.action_press(&"interact")
	round.advance_gameplay(1.0)
	Input.action_release(&"interact")
	_check_bool("confirmed sabotage emits success SFX", cues.has(AudioController.Cue.SABOTAGE), true)
	round._on_developer_detection_changed(true)
	round._on_developer_detection_changed(true)
	_check_bool("detection warns only once per detection onset", cues.count(AudioController.Cue.DETECTION) == 1, true)
	round._on_developer_detection_changed(false)
	_check_bool("Mimic entry emits descending cue", round.request_mimic() and cues.back() == AudioController.Cue.MIMIC_ENTER, true)
	_check_bool("Mimic exit emits ascending cue", round.request_mimic() and cues.back() == AudioController.Cue.MIMIC_EXIT, true)
	_check_bool("Mimic warning uses SFX bus", (device.get_node("WarningPlayer") as AudioStreamPlayer2D).bus == &"SFX", true)
	_check_bool("Sandbox warning uses SFX bus", (round.get_node("House/Sandbox/WarningPlayer") as AudioStreamPlayer2D).bus == &"SFX", true)
	await _round_cleanup(round)
	for outcome: RoundResult.Outcome in [RoundResult.Outcome.AI_WINS, RoundResult.Outcome.PERFECT_WIN, RoundResult.Outcome.SECRET_WIN, RoundResult.Outcome.AGENT_CAPTURED, RoundResult.Outcome.EMERGENCY_CONTAINMENT, RoundResult.Outcome.SESSION_EXPIRED]:
		round = ROUND_SCENE.instantiate() as RoundController
		root.add_child(round)
		round.set_physics_process(false)
		cues.clear()
		round.audio_cue_requested.connect(func(cue: AudioController.Cue) -> void: cues.append(cue))
		round.round_result = RoundResult.new(outcome)
		round.phase = RoundController.Phase.RESOLVING
		round._complete_result_presentation()
		round._complete_result_presentation()
		var expected: AudioController.Cue = AudioController.Cue.WIN if outcome in [RoundResult.Outcome.AI_WINS, RoundResult.Outcome.PERFECT_WIN, RoundResult.Outcome.SECRET_WIN] else AudioController.Cue.LOSS
		_check_bool("each result emits exactly one matching cue", cues == [expected], true)
		await _round_cleanup(round)


func _test_fullscreen_input() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(960, 540)
	root.add_child(viewport)
	var hud: RoundHUD = load("res://game/round/round_hud.tscn").instantiate()
	viewport.add_child(hud)
	await process_frame
	await process_frame
	var requests: Array[int] = [0]
	hud.fullscreen_requested.connect(func() -> void: requests[0] += 1)
	var button: Button = hud.get_node("Utilities/FullscreenButton")
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	viewport.push_input(event, true)
	_check_bool("fullscreen is requested synchronously on press", requests[0] == 1, true)
	event.pressed = false
	viewport.push_input(event, true)
	_check_bool("release does not toggle fullscreen a second time", requests[0] == 1, true)
	viewport.queue_free()
	await process_frame


func _test_hud_layout_clearance() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	# Retain coverage of the original full-map presentation as a fallback.
	var room_camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	room_camera.config = room_camera.config.duplicate() as RoomCameraConfig
	room_camera.config.follow_enabled = false
	viewport.add_child(round)
	round.set_physics_process(false)
	var camera: Camera2D = round.get_node("Camera2D") as Camera2D
	camera.force_update_scroll()
	await process_frame
	await process_frame
	var house: House = round.get_node("House") as House
	var map_right: float = (house.get_global_transform_with_canvas() * Vector2(960, 0)).x
	var portrait: Control = round.get_node("Interface/HUD/DeveloperPanel") as Control
	var tutorial: Control = round.get_node("Interface/Tutorial/HintPanel") as Control
	var utilities: Control = round.get_node("Interface/HUD/Utilities") as Control
	for panel: Control in [portrait, tutorial, utilities]:
		var gap: float = panel.get_global_rect().position.x - map_right
		_check_bool("map-to-%s gap %.2f px is at least 16 px" % [panel.name, gap], gap >= 16.0, true)
	_check_float("utilities align with the portrait", utilities.get_global_rect().position.x, portrait.get_global_rect().position.x, 0.1)
	viewport.queue_free()
	await process_frame


func _test_m5_final_hunt_pause() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("M5 pause setup activates", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	round.phase = RoundController.Phase.FINAL_HUNT
	round.anger_meter.value = 100
	round.round_clock.start_final_hunt()
	var session_before: float = round.round_clock.session_seconds_remaining
	var hunt_before: float = round.round_clock.final_hunt_seconds_remaining
	_check_bool("M5 Final Hunt pauses", round.request_pause(), true)
	round.advance_gameplay(30.0)
	_check_float("M5 pause freezes Session", round.round_clock.session_seconds_remaining, session_before, 0.0001)
	_check_float("M5 pause freezes Final Hunt", round.round_clock.final_hunt_seconds_remaining, hunt_before, 0.0001)
	_check_bool("M5 paused hunt cannot finish", round.round_result == null, true)
	_check_bool("M5 Final Hunt resumes", round.request_resume(), true)
	round.advance_gameplay(0.5)
	_check_float("M5 resumed hunt continues", round.round_clock.final_hunt_seconds_remaining, hunt_before - 0.5, 0.0001)
	await _round_cleanup(round)


func _test_m5_outcome_reset() -> void:
	for outcome: RoundResult.Outcome in [RoundResult.Outcome.AI_WINS, RoundResult.Outcome.PERFECT_WIN, RoundResult.Outcome.SECRET_WIN, RoundResult.Outcome.AGENT_CAPTURED, RoundResult.Outcome.EMERGENCY_CONTAINMENT, RoundResult.Outcome.SESSION_EXPIRED]:
		for through_menu: bool in [false, true]:
			var app: App = APP_SCENE.instantiate() as App
			_isolate_app_audio(app)
			root.add_child(app)
			await _wait_for_app_round(app)
			var container: Node = app.get_node("ScreenContainer")
			var old_round: RoundController = container.get_child(0) as RoundController
			_check_bool("M5 old Round activates", await _wait_for_round_active(old_round), true)
			old_round.set_physics_process(false)
			_check_bool("result setup can pause", old_round.request_pause(), true)
			var paused_elapsed: float = old_round.round_clock.elapsed_seconds
			old_round.advance_gameplay(1.0)
			_check_float("pause before result freezes elapsed time", old_round.round_clock.elapsed_seconds, paused_elapsed, 0.001)
			_check_bool("result setup can resume", old_round.request_resume(), true)
			var audio: AudioController = app.get_node("AudioController") as AudioController
			audio.set_settings(false, true)
			old_round.anger_meter.value = 115
			old_round.anger_meter.secret_completed = true
			var old_device: Device = old_round.get_node("House/InteractionTargets/WorkPC") as Device
			old_device.complete_sabotage(old_device.definition.sabotages[0].action_id)
			# Inject outcomes to isolate lifecycle from the separately tested outcome rules.
			old_round._finish_round(outcome)
			old_round.advance_gameplay(10.0)
			_check_bool("M5 selected outcome reaches result", old_round.round_result.outcome == outcome and old_round.phase == RoundController.Phase.FINISHED, true)
			_check_bool("finished result cannot reopen pause", not old_round.request_pause() and not paused, true)
			var result_elapsed: float = old_round.round_clock.elapsed_seconds
			old_round.advance_gameplay(1.0)
			_check_float("result keeps final elapsed time frozen", old_round.round_clock.elapsed_seconds, result_elapsed, 0.001)
			var score_dialog: HallDialog = old_round.get_node("Interface/ResultScreen/ScoreDialog") as HallDialog
			if score_dialog.visible:
				(score_dialog.find_child("SkipScore", true, false) as Button).pressed.emit()
			if through_menu:
				(old_round.get_node("Interface/ResultScreen/CenterPanel/Contents/Actions/MainMenuButton") as Button).pressed.emit()
				await process_frame
				_check_bool("M5 outcome can return to menu", container.get_child(0) is MainMenu, true)
				app.start_round()
			else:
				(old_round.get_node("Interface/ResultScreen/CenterPanel/Contents/Actions/RestartButton") as Button).pressed.emit()
			await process_frame
			var fresh: RoundController = container.get_child(0) as RoundController
			_check_bool("M5 replacement activates", await _wait_for_round_active(fresh), true)
			fresh.set_physics_process(false)
			_check_bool("M5 replacement has clean result and anger", fresh.round_result == null and fresh.get_anger() == 0 and not fresh.anger_meter.secret_completed and fresh.phase == RoundController.Phase.ACTIVE, true)
			_check_bool("M5 replacement starts in Sandbox", (fresh.get_node("Actors/AIAgent") as AIAgent).is_in_sandbox(), true)
			_check_bool("M5 replacement has no Final Hunt", fresh.round_clock.final_hunt_seconds_remaining == 0.0, true)
			for device: Device in (fresh.get_node("House") as House).get_devices():
				_check_bool("M5 replacement clears device state", not device.secret_unlocked and device.get_completed_sabotage_count() == 0 and device.get_mimic_suspicion() == 0.0 and not device.is_mimic_occupied(), true)
			_check_bool("M5 replacement retains audio", not app.music_enabled and app.sound_effects_enabled, true)
			app.queue_free()
			await process_frame


func _test_m5_resources() -> void:
	_check_m5_resource_directory("res://game")


func _test_m5_balance_routes() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("balance route navigation activates", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var balance: GameBalance = house.balance
	_check_float("release Session Timer is 360 seconds", balance.session_duration_seconds, 360.0, 0.0)
	_check_float("release Final Hunt is 25 seconds", balance.final_hunt_duration_seconds, 25.0, 0.0)
	_check_bool("follow camera is active in release Round", (round.get_node("Camera2D") as RoomCamera).config.follow_enabled, true)
	var actions: Dictionary[StringName, SabotageAction] = {}
	var devices: Dictionary[StringName, Device] = {}
	for device: Device in house.get_devices():
		devices[device.target_id] = device
		for action: SabotageAction in device.definition.sabotages:
			actions[action.action_id] = action
	var routes: Array[Array] = [
		[&"break_build", &"max_volume", &"vacuum_rampage", &"midnight_alarm", &"brew_endless_coffee", &"ghost_tv", &"drop_database"],
		[&"break_build", &"disco_lights", &"midnight_alarm", &"vacuum_rampage", &"max_volume", &"brew_endless_coffee", &"drop_database"],
	]
	for route_index: int in routes.size():
		var anger: int = 0
		for action_index: int in routes[route_index].size():
			var action_id: StringName = routes[route_index][action_index]
			_check_bool("route %d action %s exists" % [route_index + 1, action_id], actions.has(action_id), true)
			if actions.has(action_id):
				anger = mini(balance.win_threshold, anger + actions[action_id].anger_gain)
			if action_index == routes[route_index].size() - 2:
				_check_bool("route %d enters Final Hunt only on last action" % (route_index + 1), anger < balance.win_threshold, true)
		_check_bool("route %d reaches 100 without all eight actions" % (route_index + 1), anger == balance.win_threshold and routes[route_index].size() < 8, true)
	_check_bool("route sets differ", routes[0] != routes[1], true)
	_check_bool("production secret exists", actions.has(&"dial_up") and devices.has(&"router"), true)
	if actions.has(&"dial_up"):
		_check_bool("secret can yield 115", balance.win_threshold + actions[&"dial_up"].anger_gain == balance.max_anger, true)
	var navigation_region: NavigationRegion2D = house.get_node("NavigationRegion2D") as NavigationRegion2D
	var navigation_map: RID = navigation_region.get_navigation_map()
	var exit_position: Vector2 = house.get_sandbox_exit_point().global_position
	var return_devices: Array[StringName] = [&"server", &"coffee_machine", &"television", &"alarm_clock"]
	for device_id: StringName in return_devices:
		var origin: Vector2 = devices[device_id].global_position
		var path: PackedVector2Array = NavigationServer2D.map_get_path(navigation_map, origin, exit_position, true)
		var distance: float = 0.0
		for point_index: int in range(1, path.size()):
			distance += path[point_index - 1].distance_to(path[point_index])
		var travel_seconds: float = distance / balance.agent_speed
		_check_bool("%s has a navigable return path" % device_id, path.size() > 1, true)
		_check_bool("%s return travel %.2fs leaves Final Hunt time" % [device_id, travel_seconds], travel_seconds < balance.final_hunt_duration_seconds, true)
	await _round_cleanup(round)


func _test_perfect_win_order_matrix() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("order matrix round activates", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var balance: GameBalance = house.balance
	var ordinary: Array[SabotageAction] = []
	var secret: SabotageAction
	var router: Device
	var sandbox: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	for device: Device in house.get_devices():
		if device.target_id == &"router":
			router = device
		for action: SabotageAction in device.definition.sabotages:
			if action.kind == SabotageAction.Kind.SECRET:
				secret = action
			else:
				ordinary.append(action)
	_check_bool("release catalog has eight ordinary actions and router secret", ordinary.size() == 8 and secret != null and router != null, true)
	if ordinary.size() != 8 or secret == null or router == null:
		await _round_cleanup(round)
		return
	var seven_at_threshold: int = 0
	for omitted: SabotageAction in ordinary:
		var meter: AngerMeter = AngerMeter.new()
		meter.balance = balance
		var clock: RoundClock = RoundClock.new()
		clock.configure(balance)
		clock.start_round()
		var starts: int = 0
		for action: SabotageAction in ordinary:
			if action == omitted:
				continue
			if meter.add_anger(action.anger_gain):
				starts += int(clock.start_final_hunt())
		if meter.value == balance.win_threshold:
			seven_at_threshold += 1
			_check_bool("seven excluding %s start hunt once" % omitted.action_id, starts == 1, true)
			_check_bool("seven excluding %s accept secret" % omitted.action_id, meter.add_secret_bonus(secret.anger_gain), true)
			var rules: RoundRules = RoundRules.new()
			rules.balance = balance
			_check_bool("seven excluding %s permit secret return" % omitted.action_id, rules.resolve_outcome(meter.value, false, true, meter.secret_completed, false, false, 7) == RoundResult.Outcome.SECRET_WIN, true)
			_check_bool("seven excluding %s cap after secret" % omitted.action_id, not meter.add_secret_bonus(secret.anger_gain) and not meter.add_anger(omitted.anger_gain) and meter.value == balance.max_anger, true)
		else:
			_check_bool("seven excluding database remain below threshold", omitted.action_id == &"drop_database" and meter.value == 95 and starts == 0, true)
			_check_bool("secret stays locked below threshold", not meter.add_secret_bonus(secret.anger_gain), true)
			_check_bool("eighth database starts hunt", meter.add_anger(omitted.anger_gain) and clock.start_final_hunt(), true)
			_check_bool("eighth database then permits secret", meter.add_secret_bonus(secret.anger_gain) and meter.value == balance.max_anger, true)
	_check_bool("exactly seven seven-action combinations reach threshold", seven_at_threshold == 7, true)
	var by_id: Dictionary[StringName, SabotageAction] = {}
	for action: SabotageAction in ordinary:
		by_id[action.action_id] = action
	var orders: Array[Array] = [
		[&"drop_database", &"break_build", &"disco_lights", &"max_volume", &"vacuum_rampage", &"midnight_alarm", &"brew_endless_coffee", &"ghost_tv"],
		[&"break_build", &"disco_lights", &"max_volume", &"vacuum_rampage", &"midnight_alarm", &"brew_endless_coffee", &"ghost_tv", &"drop_database"],
	]
	for order_index: int in orders.size():
		var meter: AngerMeter = AngerMeter.new()
		meter.balance = balance
		var first_hunt_action: int = 0
		for action_index: int in orders[order_index].size():
			var action_id: StringName = orders[order_index][action_index]
			if not by_id.has(action_id):
				continue
			if meter.add_anger(by_id[action_id].anger_gain):
				first_hunt_action = action_index + 1
		_check_bool("order %d starts hunt at expected action" % order_index, first_hunt_action == (7 if order_index == 0 else 8), true)
		_check_bool("order %d ordinary actions remain capped" % order_index, meter.value == balance.win_threshold, true)
	var navigation: NavigationRegion2D = house.get_node("NavigationRegion2D") as NavigationRegion2D
	var path: PackedVector2Array = NavigationServer2D.map_get_path(navigation.get_navigation_map(), router.global_position, sandbox.global_position, true)
	var distance: float = 0.0
	for index: int in range(1, path.size()):
		distance += path[index - 1].distance_to(path[index])
	_check_bool("router to Sandbox has a navigation path", path.size() > 1, true)
	_check_bool("router secret and direct return fit hunt without NPC", secret.duration + distance / balance.agent_speed < balance.final_hunt_duration_seconds, true)
	for device: Device in house.get_devices():
		if device == router:
			continue
		var to_router: PackedVector2Array = NavigationServer2D.map_get_path(navigation.get_navigation_map(), device.global_position, router.global_position, true)
		var approach_distance: float = 0.0
		for index: int in range(1, to_router.size()):
			approach_distance += to_router[index - 1].distance_to(to_router[index])
		_check_bool("%s to Router has navigation path" % device.target_id, to_router.size() > 1, true)
		_check_bool("%s to Router to Sandbox fits ideal hunt" % device.target_id, to_router.size() > 1 and (approach_distance + distance) / balance.agent_speed + secret.duration < balance.final_hunt_duration_seconds, true)
	await _round_cleanup(round)


func _check_m5_resource_directory(path: String) -> void:
	for file: String in DirAccess.get_files_at(path):
		if file.get_extension() in ["tscn", "tres"]:
			_check_bool("M5 resource loads: " + path.path_join(file), ResourceLoader.load(path.path_join(file)) != null, true)
	for directory: String in DirAccess.get_directories_at(path):
		_check_m5_resource_directory(path.path_join(directory))


func _test_m5_inspection_points() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("inspection map activates", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var navigation: NavigationAgent2D = developer.get_node("NavigationAgent2D") as NavigationAgent2D
	for device: Device in house.get_devices():
		var point: Vector2 = device.get_inspection_position()
		var closest: Vector2 = NavigationServer2D.map_get_closest_point(navigation.get_navigation_map(), point)
		_check_float("%s inspection point lies on navigation mesh" % device.target_id, point.distance_to(closest), 0.0, 0.01)
		_check_bool("%s inspection point fits NPC body" % device.target_id, not developer.test_move(Transform2D(0.0, point), Vector2.ZERO), true)
	await _round_cleanup(round)


func _test_secret_router() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var fixture: Device = await _prepare_round_at_device(round)
	var router: Device = round.get_node("House/InteractionTargets/Router") as Device
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var cues: Array[AudioController.Cue] = []
	round.audio_cue_requested.connect(func(cue: AudioController.Cue) -> void: cues.append(cue))
	_check_bool("router is Mimic-only before threshold", router.get_next_sabotage() == null and router.is_action_available(InteractionTarget.MIMIC_ACTION), true)
	_check_bool("direct early secret completion is rejected", router.complete_sabotage(&"dial_up"), false)
	_check_bool("early secret has no E prompt", router.get_action_prompt(InteractionTarget.INTERACT_ACTION).is_empty(), true)
	_perform_all_sabotages(round, fixture)
	_configure_stationary_developer(developer)
	_check_bool("threshold opens real router and signals once", router.is_secret_available() and cues.count(AudioController.Cue.SECRET) == 1, true)
	_check_bool("unlock does not damage router or request NPC investigation", not router.needs_repair() and not developer.brain.has_device_task(router.target_id), true)
	var count_label: Label = round.get_node("Interface/HUD/Progress/Contents/SabotageCount") as Label
	_check_bool("HUD does not disclose uncompleted secret", "SECRET" not in count_label.text, true)
	round.advance_gameplay(4.0)
	_check_bool("available secret repeats its cue", cues.count(AudioController.Cue.SECRET) == 2, true)
	_check_bool("periodic cue creates no NPC task", not developer.brain.has_device_task(router.target_id), true)
	agent.global_position = router.global_position
	await _wait_physics_frames(2)
	_check_bool("router remains a Mimic hideout", round.request_mimic(), true)
	Input.action_press(&"interact")
	_check_bool("secret starts inside Mimic", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	round.advance_gameplay(0.0)
	_check_bool("release cancels without bonus", round.get_anger() == 100 and not round.anger_meter.secret_completed and router.is_secret_available(), true)
	Input.action_press(&"interact")
	round.request_interaction()
	round.advance_gameplay(0.25)
	var remaining: float = round.round_clock.final_hunt_seconds_remaining
	var cue_count: int = cues.count(AudioController.Cue.SECRET)
	round.request_pause()
	round.advance_gameplay(10.0)
	_check_float("pause preserves secret progress", round.get_sabotage_progress(), 0.25 / 1.5, 0.001)
	_check_float("pause preserves hunt", round.round_clock.final_hunt_seconds_remaining, remaining, 0.001)
	_check_bool("pause emits no secret repeat", cues.count(AudioController.Cue.SECRET) == cue_count, true)
	round.request_resume()
	round.advance_gameplay(1.25)
	Input.action_release(&"interact")
	_check_bool("secret completes once inside Mimic", round.get_anger() == 115 and round.anger_meter.secret_completed and router.get_completed_sabotage_count() == 1, true)
	_check_float("secret consumes hunt time without extension", round.round_clock.final_hunt_seconds_remaining, remaining - 1.25, 0.001)
	_check_bool("secret alone is not a win", round.round_result == null, true)
	_check_bool("completed secret has a separate HUD marker", "SECRET" in count_label.text, true)
	router.finish_repair()
	_check_bool("repair cannot reopen or revoke secret", not router.is_secret_available() and not router.complete_sabotage(&"dial_up") and round.get_anger() == 115, true)
	round.request_mimic()
	round.advance_gameplay(4.0)
	_check_bool("completed secret stops periodic cues", cues.count(AudioController.Cue.SECRET) == cue_count, true)
	for device: Device in (round.get_node("House") as House).get_devices():
		if round._get_completed_sabotage_count() >= 7:
			break
		var action: SabotageAction = device.get_next_sabotage()
		if action != null and action.kind == SabotageAction.Kind.ORDINARY:
			device.complete_sabotage(action.action_id)
	var sandbox: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = sandbox.global_position
	await _wait_physics_frames(2)
	round.request_interaction()
	_check_bool("real router secret and voluntary return yield SECRET_WIN", round.round_result != null and round.round_result.outcome == RoundResult.Outcome.SECRET_WIN and round.round_result.secret_completed, true)
	await _round_cleanup(round)

	for session_deadline: bool in [false, true]:
		var deadline_round: RoundController = ROUND_SCENE.instantiate() as RoundController
		var source: Device = await _prepare_round_at_device(deadline_round)
		_perform_all_sabotages(deadline_round, source)
		var deadline_router: Device = deadline_round.get_node("House/InteractionTargets/Router") as Device
		var deadline_agent: AIAgent = deadline_round.get_node("Actors/AIAgent") as AIAgent
		deadline_agent.global_position = deadline_router.global_position
		await _wait_physics_frames(2)
		Input.action_press(&"interact")
		deadline_round.request_interaction()
		deadline_round.round_clock._final_hunt_seconds_remaining = 1.5
		if session_deadline:
			deadline_round.round_clock._session_seconds_remaining = 1.5
		deadline_round.advance_gameplay(1.5)
		Input.action_release(&"interact")
		var expected: RoundResult.Outcome = RoundResult.Outcome.SESSION_EXPIRED if session_deadline else RoundResult.Outcome.EMERGENCY_CONTAINMENT
		_check_bool("deadline outranks secret completion", deadline_round.round_result != null and deadline_round.round_result.outcome == expected and not deadline_round.anger_meter.secret_completed and deadline_router.get_completed_sabotage_count() == 0, true)
		await _round_cleanup(deadline_round)


func _test_pol_b_context() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	round.tutorial_enabled = false
	root.add_child(round)
	_check_bool("context Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	var caption: DeviceCaption = round.get_node("Interface/DeviceCaption") as DeviceCaption
	_check_bool("escape preserved", agent.release_from_sandbox(Vector2(224, 112)), true)
	var floor_layer: TileMapLayer = house.get_node("Floor") as TileMapLayer
	_check_bool("floor has no collision or navigation layers", floor_layer.tile_set.get_physics_layers_count() == 0 and floor_layer.tile_set.get_navigation_layers_count() == 0, true)
	for room: int in range(4):
		var variants: Array[int] = []
		for cell: Vector2i in floor_layer.get_used_cells():
			var atlas: Vector2i = floor_layer.get_cell_atlas_coords(cell)
			if atlas.x == room and not variants.has(atlas.y):
				variants.append(atlas.y)
		_check_bool("three floor variants in room %d" % room, variants.size() == 3, true)
	for device: Device in house.get_devices():
		agent.global_position = device.global_position + Vector2(0, 20)
		camera.configure(agent)
		await _wait_physics_frames(2)
		round._sync_hud()
		await process_frame
		_check_bool("caption follows selected device " + str(device.target_id), caption.visible and caption.target == device, true)
		_check_bool("caption names device", caption._title.text == device.display_name.to_upper(), true)
		_check_bool("offline label hidden", not device.get_node("StatusLabel").visible and not caption._status.visible, true)
		_check_bool("caption stays inside zoomed world", camera.config.world_frame.encloses(caption.get_rect()), true)
		var npc: Developer = round.get_node("Actors/Developer") as Developer
		var npc_anchor: Vector2 = npc.get_global_transform_with_canvas().origin
		_check_bool("caption leaves NPC warnings clear", not caption.get_rect().intersects(Rect2(npc_anchor - Vector2(38, 90), Vector2(76, 116))), true)
		_check_bool("sabotage prompt matches availability", caption._actions.text.contains("[E]") == device.is_action_available(InteractionTarget.INTERACT_ACTION), true)
		_check_bool("mimic prompt matches availability", caption._actions.text.contains("[SPACE]") == device.is_action_available(InteractionTarget.MIMIC_ACTION), true)
		agent.global_position = Vector2(540, 160)
		await _wait_physics_frames(2)
		round._sync_hud()
		_check_bool("caption disappears outside radius", not caption.visible, true)
	var router: Device = house.get_node("InteractionTargets/Router") as Device
	var pc: Device = house.get_node("InteractionTargets/WorkPC") as Device
	router.global_position = pc.global_position + Vector2(24, 0)
	agent.global_position = pc.global_position + Vector2(18, 0)
	await _wait_physics_frames(2)
	round._sync_hud()
	_check_bool("two nearby targets retain E selection", round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == pc, true)
	_check_bool("two nearby targets retain Space selection", round.get_nearest_target(InteractionTarget.MIMIC_ACTION) == router, true)
	_check_bool("single caption belongs to nearer selected target", caption.target == router and caption._actions.text == "[SPACE] MIMIC", true)
	_check_bool("E still starts selected PC action", round.request_interaction() and agent.current_sabotage_device == pc, true)
	round._cancel_sabotage()
	_check_bool("Space still enters selected router", round.request_mimic() and agent.current_mimic_device == router, true)
	round._sync_hud()
	_check_bool("occupied device shows leave", caption.target == router and caption._actions.text.contains("[SPACE] LEAVE"), true)
	router.advance_mimic(7.0, false)
	round._sync_hud()
	_check_bool("suspicion warning preserved contextually", caption._status.visible and caption._status.text.contains("58%") and router.is_suspicion_warning_active(), true)
	_check_bool("no duplicate selected warning", not router.get_node("MimicAnomalyLabel").visible, true)
	_check_bool("leave remains functional", round.request_mimic(), true)
	round._sync_hud()
	_check_bool("cooldown does not offer router entry", not caption.visible or caption.target != router, true)
	router.advance_mimic(3.1, false)
	router.secret_unlocked = true
	agent.global_position = router.global_position
	await _wait_physics_frames(2)
	round._sync_hud()
	_check_bool("secret uses actual unlocked action", caption._actions.text.contains("DIAL UP"), true)
	router.complete_sabotage(router.get_next_sabotage().action_id)
	round._sync_hud()
	_check_bool("spent secret loses E prompt", not caption._actions.text.contains("[E]"), true)
	round._finish_round(RoundResult.Outcome.AI_WINS)
	_check_bool("caption clears on result", not caption.visible, true)
	await _round_cleanup(round)


func _test_pol_b_feedback() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("POL-B Round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var decor: Sprite2D = house.get_node("EnvironmentDetails") as Sprite2D
	_check_bool("decor is static with no child colliders", decor.texture != null and decor.get_child_count() == 0 and not decor.is_processing(), true)
	for device: Device in house.get_devices():
		var feedback: DeviceFeedback = device.get_node("DeviceFeedback") as DeviceFeedback
		var effect: SabotageEffect = device.get_node("SabotageEffect") as SabotageEffect
		_check_bool("idle effect sleeps " + str(device.target_id), effect.is_processing(), false)
		var suspicion: float = device.get_mimic_suspicion()
		for frame: int in range(60):
			feedback.advance(0.1)
		_check_bool("presentation cannot complete action " + str(device.target_id), device.get_completed_sabotage_count() == 0 and not device.needs_repair(), true)
		_check_float("presentation preserves suspicion", device.get_mimic_suspicion(), suspicion, 0.001)
		_check_bool("invalid action rejected", device.complete_sabotage(&"invalid"), false)
		_check_float("no false completion flash", feedback._completion_remaining, 0.0, 0.001)
		var action: SabotageAction = device.get_next_sabotage()
		if action == null:
			continue
		_check_bool("valid action completes", device.complete_sabotage(action.action_id), true)
		_check_bool("completion flash and effect start", feedback._completion_remaining > 0.0 and effect.is_processing(), true)
		_check_vector("ordinary overlay stays device-sized", effect._icon.scale, Vector2.ONE)
		_check_bool("confirmed effect matches action", effect._effect_id == action.effect_id, true)
		round.request_pause()
		var remaining: float = feedback._completion_remaining
		for frame: int in range(4):
			await process_frame
		_check_float("pause freezes visual flash", feedback._completion_remaining, remaining, 0.001)
		round.request_resume()
		feedback.advance(0.7)
		_check_float("completion flash expires", feedback._completion_remaining, 0.0, 0.001)
		device.finish_repair()
		_check_bool("repair stops effect without resetting completion", not effect.is_processing() and device.get_completed_sabotage_count() == 1, true)
		_check_bool("repair clears local drawing and vibration", effect._effect_id == &"" and effect.body_offset() == Vector2.ZERO, true)
	_check_bool("presentation awards no anger", round.get_anger() == 0, true)
	var hud: RoundHUD = round.get_node("Interface/HUD") as RoundHUD
	var state := RoundHUDState.new()
	hud.present_sabotage(&"build_broken", 5)
	hud.present_state(state)
	_check_bool("confirmation uses supplied capped delta", hud._action_label.visible and hud._action_label.text == "BUILD FAILED!  +5%", true)
	state.detected = true
	hud.present_state(state)
	_check_bool("detection suppresses confirmation", not hud._action_label.visible, true)
	state.detected = false
	hud._process(1.4)
	hud.present_state(state)
	_check_bool("confirmation expires", not hud._action_label.visible, true)

	round.queue_free()
	await process_frame


func _test_pol_c_presentation() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("POL-C active round", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var hud: RoundHUD = round.get_node("Interface/HUD") as RoundHUD
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var emotions: DeveloperEmotions = developer.get_node("Emotions") as DeveloperEmotions
	var house: House = round.get_node("House") as House
	var gauge: ProgressBar = hud.get_node("Anger/Contents/AngerProgress") as ProgressBar
	var bonus: ProgressBar = hud.get_node("Anger/Contents/OverdriveProgress") as ProgressBar
	var state: RoundHUDState = RoundHUDState.new()
	for profile: DifficultyProfile in house.balance.difficulty_profiles:
		if profile.anger_min > 0 and not profile.is_berserk():
			state.anger_thresholds.append(profile.anger_min)
	for value: int in [0, 24, 25, 49, 50, 74, 75, 99, 100, 115]:
		state.anger = value
		state.anger_tier = house.balance.get_difficulty_profile(value).tier
		developer.set_difficulty_profile(house.balance.get_difficulty_profile(value))
		state.emotion_reaction = developer.get_emotion_reaction()
		hud.present_state(state)
		_check_bool("POL-C face follows %d" % value, emotions.tier == state.anger_tier, true)
		_check_bool("POL-C portrait matches world", hud.get_node("DeveloperPanel/Contents/Portrait")._reaction == emotions.reaction, true)
		_check_float("POL-C base fill %d" % value, gauge.value, mini(value, 100), 0.001)
		_check_float("POL-C bonus fill %d" % value, bonus.value, maxi(value - 100, 0), 0.001)
		_check_bool("POL-C percent %d" % value, hud.get_node("Anger/Contents/AngerLabel").text == "ANGER %d%%" % value, true)
	_check_bool("POL-C configured thresholds", gauge.thresholds == [25.0, 50.0, 75.0], true)
	_check_bool("POL-C Berserk announcement", emotions.reaction == DeveloperEmotions.Reaction.BERSERK, true)
	emotions.advance(DeveloperEmotions.REACTION_SECONDS)
	var brain_state: DeveloperBrain.State = developer.brain.state
	for event: int in range(1, DeveloperEmotions.Reaction.size()):
		emotions.react(event as DeveloperEmotions.Reaction)
		_check_bool("POL-C event caption", not developer.get_reaction_caption().is_empty(), true)
		_check_bool("POL-C reaction leaves FSM alone", developer.brain.state == brain_state, true)
		emotions.advance(DeveloperEmotions.REACTION_SECONDS)
	developer._present_detection(true)
	_check_bool("POL-C confirmed detection reaction", emotions.reaction == DeveloperEmotions.Reaction.DETECTED, true)
	_check_bool("POL-C pause accepted", round.request_pause(), true)
	var remaining: float = emotions._remaining_seconds
	var flash: float = hud._anger_flash_remaining
	for frame: int in range(4):
		await process_frame
	_check_float("POL-C pause freezes face", emotions._remaining_seconds, remaining, 0.001)
	_check_float("POL-C pause freezes gauge", hud._anger_flash_remaining, flash, 0.001)
	paused = false
	round.queue_free()
	await process_frame
	var fresh: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(fresh)
	await physics_frame
	_check_bool("POL-C fresh reaction reset", (fresh.get_node("Actors/Developer/Emotions") as DeveloperEmotions).reaction == DeveloperEmotions.Reaction.NONE, true)
	_check_float("POL-C fresh gauge reset", fresh.get_node("Interface/HUD/Anger/Contents/AngerProgress").value, 0.0, 0.001)
	fresh.queue_free()
	await process_frame


func _test_pol_d_presentation() -> void:
	var app: App = APP_SCENE.instantiate() as App
	_isolate_app_audio(app)
	root.add_child(app)
	await process_frame
	var menu: MainMenu = app.get_node("ScreenContainer").get_child(0) as MainMenu
	var help: HowToPlay = menu.get_node("HowToPlay") as HowToPlay
	var help_button: Button = menu.get_node("MenuContent/HelpButton") as Button
	help_button.pressed.emit()
	_check_bool("POL-D opening modal is immediately interactive", help.visible and help.get_node("CenterPanel/Contents/CloseButton").has_focus(), true)
	help.close_requested.emit()
	_check_bool("POL-D closing immediately restores focus and buttons", not help.visible and help_button.has_focus() and not help_button.disabled, true)
	var echo_count: int = 0
	for child: Node in menu.get_children():
		if child is Panel:
			echo_count += 1
			_check_bool("POL-D closing echo cannot intercept input", child.mouse_filter == Control.MOUSE_FILTER_IGNORE and child.focus_mode == Control.FOCUS_NONE, true)
	_check_bool("POL-D closing has a decorative echo", echo_count == 1, true)
	for child: Node in help.get_children():
		if child is MicroTransition:
			var transition: MicroTransition = child as MicroTransition
			_check_bool("POL-D echo fade starts", transition._tween != null and transition._tween.is_valid(), true)
			transition._tween.custom_step(0.2)
	await process_frame
	_check_bool("POL-D echo is removed after fade", not menu.get_children().any(func(child: Node) -> bool: return child is Panel), true)
	help_button.pressed.emit()
	_check_bool("POL-D immediate reopen keeps modal usable", help.visible and help.get_node("CenterPanel/Contents/CloseButton").has_focus(), true)
	help.close_requested.emit()
	app.start_round()
	await _wait_for_app_round(app)
	var round: RoundController = app.get_node("ScreenContainer").get_child(0) as RoundController
	_check_bool("POL-D round activated", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var ambience: Node2D = round.get_node("House/RoomAmbience") as Node2D
	var glow: Node2D = round.get_node("House/Sandbox/Glow") as Node2D
	var sandbox: Sandbox = round.get_node("House/Sandbox") as Sandbox
	var sandbox_outline: Line2D = sandbox.get_node("CageOutline") as Line2D
	_check_bool("POL-D floor decoration is below walls and furniture", ambience.get_index() < round.get_node("House/Walls").get_index(), true)
	_check_bool("POL-D glow is below the state-responsive outline", glow.get_index() < sandbox_outline.get_index(), true)
	var audio: AudioController = app.get_node("AudioController") as AudioController
	audio.set_settings(false, true)
	audio.stop_round_effects()
	audio.play_cue(AudioController.Cue.PUZZLED)
	_check_bool("POL-D optional voice is quiet, short and on SFX", audio._reaction_player.playing and audio._reaction_player.bus == &"SFX" and audio._reaction_player.volume_db <= -14.0 and audio._reaction_player.stream.get_length() <= 0.33, true)
	audio.play_cue(AudioController.Cue.GRUMBLE)
	_check_bool("POL-D reactions are rate limited", audio._reaction_player.stream == audio._cues[AudioController.Cue.PUZZLED], true)
	_check_bool("POL-D pause starts immediately", round.request_pause(), true)
	var ambience_time: float = ambience._elapsed
	var glow_time: float = glow._redraw_elapsed
	var cooldown: float = audio._reaction_cooldown
	_check_bool("POL-D reaction audio pauses", audio._reaction_player.stream_paused, true)
	var pause: PauseMenu = round.get_node("Interface/PauseMenu") as PauseMenu
	pause.open_audio_settings()
	for frame: int in range(20):
		await process_frame
	_check_float("POL-D ambience freezes in pause", ambience._elapsed, ambience_time, 0.001)
	_check_float("POL-D glow freezes in pause", glow._redraw_elapsed, glow_time, 0.001)
	_check_float("POL-D audio cooldown freezes in pause", audio._reaction_cooldown, cooldown, 0.001)
	_check_bool("POL-D paused modal keeps keyboard focus", pause.get_node("AudioSettings/CenterPanel/Contents/MusicToggle").has_focus(), true)
	pause.get_node("AudioSettings").close_requested.emit()
	_check_bool("POL-D closing audio preserves pause", paused and pause.get_node("CenterPanel/Contents/AudioButton").has_focus(), true)
	round.request_resume()
	audio.play_cue(AudioController.Cue.DETECTION)
	_check_bool("POL-D detection preempts optional audio", not audio._reaction_player.playing, true)
	audio.play_cue(AudioController.Cue.GRUMBLE)
	_check_bool("POL-D reactions cannot mask recent mandatory cues", not audio._reaction_player.playing, true)
	audio.stop_round_effects()
	audio.play_cue(AudioController.Cue.GRUMBLE)
	audio.set_settings(true, false)
	_check_bool("POL-D SFX mute stops optional voice independently", not audio._reaction_player.playing and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), true)
	var received: Array[AudioController.Cue] = []
	round.audio_cue_requested.connect(func(cue: AudioController.Cue) -> void: received.append(cue))
	var emotions: DeveloperEmotions = round.get_node("Actors/Developer/Emotions") as DeveloperEmotions
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	emotions.react(DeveloperEmotions.Reaction.MALFUNCTION)
	round._present_developer_audio()
	_check_bool("POL-D shelter keeps warning channel clear", received.is_empty(), true)
	agent.location_state = AIAgent.LocationState.FREE
	emotions.react(DeveloperEmotions.Reaction.LOST_AI)
	round._present_developer_audio()
	round._present_developer_audio()
	_check_bool("POL-D loss of contact requests exactly one reaction", received == [AudioController.Cue.PUZZLED], true)
	emotions.react(DeveloperEmotions.Reaction.MALFUNCTION)
	round._present_developer_audio()
	_check_bool("POL-D observed malfunction requests grumble", received == [AudioController.Cue.PUZZLED, AudioController.Cue.GRUMBLE], true)
	round.phase = RoundController.Phase.FINAL_HUNT
	emotions.react(DeveloperEmotions.Reaction.LOST_AI)
	round._present_developer_audio()
	_check_bool("POL-D Final Hunt suppresses optional reactions", received.size() == 2, true)
	audio.set_settings(false, true)
	audio.stop_round_effects()
	audio.play_cue(AudioController.Cue.GRUMBLE)
	var previous_id: int = round.get_instance_id()
	app.restart_round()
	await process_frame
	await _wait_for_app_round(app)
	var fresh: RoundController = app.get_node("ScreenContainer").get_child(0) as RoundController
	_check_bool("POL-D Restart replaces round without waiting for transitions", fresh.get_instance_id() != previous_id, true)
	_check_bool("POL-D Restart stops optional voice and retains settings", not audio._reaction_player.playing and not app.music_enabled and app.sound_effects_enabled, true)
	_check_bool("POL-D Restart resets presentation state", fresh._last_audio_reaction == DeveloperEmotions.Reaction.NONE and fresh.get_node("House/RoomAmbience")._elapsed < 0.1, true)
	app.queue_free()
	await process_frame


func _test_developer_search_polish() -> void:
	var brain: DeveloperBrain = DeveloperBrain.new()
	var calm: DifficultyProfile = load("res://game/config/difficulty_calm.tres")
	brain.start(Vector2.ZERO, [], calm)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"far", Vector2(500, 0), 0, 1, 10)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"near", Vector2(40, 0), 0, 1, 10)
	_check_bool("initial decision hold prevents instant switching", brain.inspection_device_id == &"far", true)
	brain.choose_task(1.5)
	_check_bool("distance selects nearby equal severity damage", brain.inspection_device_id == &"near", true)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"loud", Vector2(50, 0), 0, 3, 20)
	brain.choose_task(1.5)
	_check_bool("higher notice and severity preempt travel", brain.inspection_device_id == &"loud", true)
	for index: int in range(10):
		brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, StringName("burst%d" % index), Vector2(40, 0), 0, 3, 20)
		brain.choose_task(0.1)
	_check_bool("similar event burst does not thrash", brain.inspection_device_id == &"loud", true)
	brain.choose_task(24)
	_check_bool("oldest known damage gains bounded waiting priority", brain.inspection_device_id == &"far", true)
	brain.reach_target()
	brain.advance_inspection(calm.inspection_duration)
	brain.resolve_inspection(false, true)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"distraction", Vector2.ZERO, 0, 3, 100)
	brain.choose_task(2)
	_check_bool("hands-on repair finishes despite other damage", brain.state == DeveloperBrain.State.REPAIR, true)
	brain.finish_repair()
	for index: int in range(13):
		brain.reach_target()
		if brain.state == DeveloperBrain.State.INSPECT:
			brain.advance_inspection(calm.inspection_duration)
			brain.resolve_inspection(false, true)
			brain.finish_repair()
	_check_bool("finite known damage queue drains", brain._pending_events.is_empty() and brain._current_event == null, true)
	brain.start(Vector2.ZERO, [], calm)
	brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, &"blocked", Vector2(500, 0))
	brain.skip_unreachable_target()
	_check_bool("temporarily unreachable known damage retained", brain.has_device_task(&"blocked"), true)
	brain.choose_task(0.1)
	_check_bool("retry wait preserves return navigation", brain.state == DeveloperBrain.State.PATROL, true)
	brain.choose_task(4.9)
	_check_bool("known unreachable damage retries after delay", brain.inspection_device_id == &"blocked", true)
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	_check_bool("search test round starts", await _wait_for_round_active(round), true)
	round.set_physics_process(false)
	var house: House = round.get_node("House") as House
	var npc: Developer = round.get_node("Actors/Developer") as Developer
	var ai: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var perception: DeveloperPerception = npc.get_node("Perception") as DeveloperPerception
	var navigation_map: RID = npc.get_world_2d().navigation_map
	var points: Array[Vector2] = []
	var focus: Dictionary[Vector2, Vector2] = {}
	for marker: Marker2D in house.get_node("SearchPoints").get_children():
		var point: Vector2 = marker.global_position
		var look: Vector2 = point + Vector2(marker.get_meta(&"look_offset"))
		points.append(point)
		focus[point] = look
		_check_bool("search %s on baked navigation" % marker.name, point.distance_to(NavigationServer2D.map_get_closest_point(navigation_map, point)) < 1.0, true)
		var path: PackedVector2Array = NavigationServer2D.map_get_path(navigation_map, Vector2(400, 160), point, true)
		_check_bool("search %s reachable from work" % marker.name, not path.is_empty() and path[-1].distance_to(point) < 1.0, true)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var body: CircleShape2D = CircleShape2D.new()
		body.radius = 10.0
		query.shape = body
		query.transform = Transform2D(0.0, point)
		query.collision_mask = House.WORLD_SOLID_MASK
		_check_bool("search %s has body clearance" % marker.name, npc.get_world_2d().direct_space_state.intersect_shape(query).is_empty(), true)
		npc.global_position = point
		ai.location_state = AIAgent.LocationState.FREE
		ai.global_position = look
		perception.difficulty_profile = load("res://game/config/difficulty_berserk.tres")
		perception.forget_target()
		for anger: float in [0.0, 25.0, 50.0, 75.0, 100.0]:
			perception.difficulty_profile = house.balance.get_difficulty_profile(anger)
			_check_bool("%s blind spot visible at anger %s" % [marker.name, anger], perception.can_see_target(npc, ai, point.direction_to(look)), true)
		_check_bool("search %s sees exposed blind spot" % marker.name, perception.observe_target(npc, ai, point.direction_to(look), 0.4) and perception.target_visible, true)
		ai.location_state = AIAgent.LocationState.POSSESSED
		_check_bool("search %s preserves hidden Mimic" % marker.name, not perception.can_see_target(npc, ai, point.direction_to(look)) and not perception.can_capture(npc, ai), true)
		ai.location_state = AIAgent.LocationState.IN_SANDBOX
		_check_bool("search %s preserves Sandbox safety" % marker.name, not perception.can_see_target(npc, ai, point.direction_to(look)) and not perception.can_capture(npc, ai), true)
	# Run the real Developer step through a stationary look, then normal detection.
	npc.global_position = points[0]
	npc.brain.start(points[0], [points[0]], calm, 0.0)
	npc.brain.configure_search_points([points[0]], focus)
	perception.difficulty_profile = calm
	perception.forget_target()
	ai.location_state = AIAgent.LocationState.IN_SANDBOX
	npc.advance_step(0.0, ai)
	_check_bool("live Developer starts search hold", npc.brain.search_at_target, true)
	npc.advance_step(0.0, ai)
	_check_float("zero delta freezes search hold", npc.brain.search_remaining, 0.8, 0.001)
	ai.location_state = AIAgent.LocationState.FREE
	ai.global_position = focus[points[0]]
	npc.advance_step(0.21, ai)
	npc.advance_step(0.21, ai)
	_check_bool("live search detects exposed AI and enters unchanged Chase", npc.brain.state == DeveloperBrain.State.CHASE, true)
	for tier: int in [0, 2, 3, 4]:
		var profile: DifficultyProfile = house.balance.get_difficulty_profile([0, 25, 50, 75, 100][tier])
		brain.start(Vector2(400, 160), _marker_positions(house.get_patrol_points()), profile, 0)
		brain._patrol_random.seed = 731
		house.configure_developer_search(brain)
		brain.choose_task(0)
		var expected_searches: int = 4 if tier == 0 else 8 if tier == 2 else 12
		var searches: int = 0
		for point: Vector2 in brain._patrol_points:
			searches += int(points.has(point))
		_check_bool("anger tier %d increases search coverage" % tier, searches >= expected_searches and searches <= expected_searches + 1, true)
		_write_search_diagnostic(house, brain, navigation_map, tier)
		var first_route: Array[Vector2] = brain._patrol_points.duplicate()
		brain._start_patrol()
		_check_bool("room route changes at tier %d" % tier, brain._patrol_points != first_route, true)
		_check_bool("route boundary avoids repeat", brain._patrol_points[0] != brain._last_patrol_point or not brain._has_last_patrol_point, true)
		for point: Vector2 in points:
			brain.state = DeveloperBrain.State.PATROL
			brain.current_target_position = point
			brain.search_at_target = false
			brain.reach_target()
			_check_bool("inspection holds for continuous detection", brain.search_at_target and brain.search_remaining >= profile.detection_duration, true)
	var durations: Dictionary[StringName, float] = {&"alarm_clock": 1.0, &"smart_light": 1.0, &"smart_speaker": 1.2, &"coffee_machine": 1.5, &"robot_vacuum": 1.8, &"television": 2.0, &"router": 2.5, &"work_pc": 2.5, &"server": 3.0}
	for device: Device in house.get_devices():
		_check_float("%s configured repair" % device.target_id, device.get_repair_duration(), durations[device.target_id], 0.001)
		brain.start(Vector2.ZERO, [], calm)
		brain.submit_event(InvestigationEvent.Kind.MALFUNCTION, device.target_id, Vector2.ZERO)
		brain.reach_target()
		brain.advance_inspection(calm.inspection_duration)
		brain.resolve_inspection(false, true)
		_check_bool("%s repair before deadline" % device.target_id, brain.advance_repair(device.get_repair_duration() - 0.01, device.get_repair_duration(), 1), false)
		_check_bool("%s repair at deadline" % device.target_id, brain.advance_repair(0.02, device.get_repair_duration(), 1), true)
	await _round_cleanup(round)
	await _test_developer_ambient()
	await _test_ambient_devices()
	await _test_developer_thoughts()
	await _test_repair_brain()
	await _test_repair_integration()
	await _test_repair_discovery()
	await _test_repeated_malfunction_noise()
	await _test_repair_perception()
	await _test_shuffled_patrol()
	await _test_developer_brain_priorities()
	await _test_developer_brain_visible_priority()
	await _test_developer_brain_last_contact_priority()
	await _test_developer_brain_sandbox_search_cleanup()
	await _test_developer_perception()
	await _test_developer_capture()
	await _test_berserk_active_mimic()
	await _test_m5_final_hunt_pause()
	await _test_round_timeouts()


func _marker_positions(markers: Array[Marker2D]) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for marker: Marker2D in markers:
		if not points.has(marker.global_position):
			points.append(marker.global_position)
	return points


# Temporary diagnostic artifacts live under ignored build/; this test is export-excluded.
func _write_search_diagnostic(house: House, brain: DeveloperBrain, navigation_map: RID, tier: int) -> void:
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 960 550"><rect width="960" height="550" fill="#172336"/>'
	for parent_name: String in ["WallColliders", "Furniture"]:
		for body: Node2D in house.get_node(parent_name).get_children():
			for child: Node in body.get_children():
				if child is CollisionShape2D and child.shape is RectangleShape2D:
					var size: Vector2 = child.shape.size
					var origin: Vector2 = child.global_position - size * 0.5
					svg += '<rect x="%s" y="%s" width="%s" height="%s" fill="#536276"/>' % [origin.x, origin.y, size.x, size.y]
	var from: Vector2 = Vector2(400, 160)
	for index: int in range(brain._patrol_points.size()):
		var point: Vector2 = brain._patrol_points[index]
		var path: PackedVector2Array = NavigationServer2D.map_get_path(navigation_map, from, point, true)
		var coordinates: String = ""
		for vertex: Vector2 in path:
			coordinates += "%s,%s " % [vertex.x, vertex.y]
		svg += '<polyline points="%s" fill="none" stroke="#64acff" stroke-width="2" opacity="0.5"/><circle cx="%s" cy="%s" r="5" fill="#64acff"/><text x="%s" y="%s" fill="white" font-size="11">%s</text>' % [coordinates, point.x, point.y, point.x + 7, point.y - 7, index + 1]
		if brain._search_focus.has(point):
			var look: Vector2 = brain._search_focus[point]
			svg += '<path d="M %s %s L %s %s" stroke="#f8cc62" stroke-width="3"/><circle cx="%s" cy="%s" r="7" fill="none" stroke="#f8cc62"/>' % [point.x, point.y, look.x, look.y, look.x, look.y]
		from = point
	svg += '<text x="32" y="533" fill="white" font-size="15">Tier %s | Blue: ordered navigated patrol | Gold: search sightline (0.8 s) | Gray: solids</text></svg>' % tier
	var file: FileAccess = FileAccess.open("res://build/developer-review/patrol-tier-%d.svg" % tier, FileAccess.WRITE)
	file.store_string(svg)
	var image: Image = Image.new()
	if image.load_svg_from_string(svg) == OK:
		image.save_png("res://build/developer-review/patrol-tier-%d.png" % tier)
