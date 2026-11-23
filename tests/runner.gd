extends SceneTree

const AI_AGENT_SCENE: PackedScene = preload("res://game/player/ai_agent.tscn")
const APP_SCENE: PackedScene = preload("res://game/app/app.tscn")
const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")
const NAVIGATION_PROBE_SCENE: PackedScene = preload("res://tests/fixtures/navigation_probe.tscn")
const NavigationProbeScript = preload("res://tests/fixtures/navigation_probe.gd")
const NavigationGeometryValidator = preload("res://tests/navigation_geometry_validator.gd")
const PLAYER_INPUT_ACTIONS: Array[StringName] = [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
	&"interact",
	&"mimic",
]
const PHYSICS_FRAMES_PER_SAMPLE: int = 8

var _tests_run: int = 0
var _checks_run: int = 0
var _failures: int = 0
var _final_hunt_durations: Array[float] = []
var _player_input: PlayerInput
var _last_action_target_id: StringName


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("Running movement and interaction tests")
	_player_input = PlayerInput.new()
	root.add_child(_player_input)

	await _run_test("neutral input returns zero", Callable(self, "_test_neutral_input"))
	await _run_test("cardinal input has unit length", Callable(self, "_test_cardinal_input"))
	await _run_test("diagonal input is normalized", Callable(self, "_test_diagonal_input"))
	await _run_test("diagonal movement does not increase speed", Callable(self, "_test_movement_speed"))
	await _run_test("movement stops without input", Callable(self, "_test_stops_without_input"))
	await _run_test("player input exposes interaction intent", Callable(self, "_test_interaction_intent_api"))
	await _run_test("interaction selection respects distance and action", Callable(self, "_test_interaction_selection"))
	await _run_test("round contains a graybox house", Callable(self, "_test_round_contains_house"))
	await _run_test("RoundClock tracks and stops active time", Callable(self, "_test_round_clock"))
	await _run_test("RoundRules prioritize capture and gate victories", Callable(self, "_test_round_rules"))
	await _run_test("AngerMeter crosses the threshold once", Callable(self, "_test_anger_meter"))
	await _run_test("house has baked navigation geometry", Callable(self, "_test_navigation_geometry"))
	await _run_test("navigation probe traverses Graybox route", Callable(self, "_test_navigation_route"))
	await _run_test("sandbox start is bounded and needs E", Callable(self, "_test_sandbox_start_and_escape"))
	await _run_test("sandbox escape uses a safe fallback", Callable(self, "_test_sandbox_escape_fallback"))
	await _run_test("sandbox remains hidden when exits are blocked", Callable(self, "_test_sandbox_escape_blocked"))
	await _run_test("device interaction is intentional and visual", Callable(self, "_test_device_interaction"))
	await _run_test("sabotage cancels on release and completes once", Callable(self, "_test_sabotage_cancel_and_complete"))
	await _run_test("Sandbox return before the threshold is temporary", Callable(self, "_test_early_sandbox_return"))
	await _run_test("100 percent anger wins only on Sandbox return", Callable(self, "_test_ordinary_win"))
	await _run_test("capture notification respects pause", Callable(self, "_test_capture_notification_pause"))
	await _run_test("App replaces Round with a fresh instance", Callable(self, "_test_round_restart"))
	await _run_test("round syncs action targets and HUD", Callable(self, "_test_round_action_hud"))
	await _run_test("wall collision shapes have explicit names", Callable(self, "_test_wall_collision_shape_names"))
	await _run_test("agent has a physical body shape", Callable(self, "_test_agent_has_collision_shape"))
	await _run_test("graybox ring routes and blockers", Callable(self, "_test_house_routes_and_blockers"))
	await _run_test("sandbox spawn points fit the agent", Callable(self, "_test_spawn_points_fit_agent"))

	_release_input_actions()
	_player_input.queue_free()
	print("RESULT | tests=%d | checks=%d | failures=%d" % [_tests_run, _checks_run, _failures])
	quit(0 if _failures == 0 else 1)


func _run_test(test_name: String, test: Callable) -> void:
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
	root.add_child(round)
	await physics_frame
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("round contains House", house != null, true)
	_check_bool("House has interaction targets", not house.get_interaction_targets().is_empty(), true)
	_check_bool("reusable Device scene exists", ResourceLoader.exists("res://game/devices/device.tscn"), true)
	_check_vector("agent starts inside Sandbox", agent.global_position, house.get_sandbox_entry_point().global_position)
	_check_vector("fixed camera is centered on map", round.get_node("Camera2D").position, Vector2(480.0, 270.0))
	round.queue_free()
	await process_frame


func _test_round_clock() -> void:
	var clock: RoundClock = RoundClock.new()
	clock.start_round()
	clock.advance(2.5)
	_check_float("active clock elapsed time", clock.elapsed_seconds, 2.5, 0.001)
	clock.stop()
	clock.advance(3.0)
	_check_float("stopped clock remains frozen", clock.elapsed_seconds, 2.5, 0.001)


func _test_round_rules() -> void:
	var rules: RoundRules = RoundRules.new()
	_check_bool(
		"115 percent with an incomplete sabotage catalog is not a perfect win",
		rules.resolve_outcome(115, false, true, 2) == RoundResult.Outcome.AI_WINS,
		true
	)
	_check_bool(
		"115 percent with all eight sabotages resolves perfect win",
		rules.resolve_outcome(115, false, true, 8) == RoundResult.Outcome.PERFECT_WIN,
		true
	)
	_check_bool(
		"100 percent return resolves ordinary win",
		rules.resolve_outcome(100, false, true, 8) == RoundResult.Outcome.AI_WINS,
		true
	)
	_check_bool(
		"early Sandbox return is not a result",
		rules.resolve_outcome(99, false, true, 8) == RoundResult.Outcome.NONE,
		true
	)
	_check_bool(
		"capture outranks simultaneous Sandbox return",
		rules.resolve_outcome(115, true, true, 8) == RoundResult.Outcome.AGENT_CAPTURED,
		true
	)


func _test_anger_meter() -> void:
	var anger_meter: AngerMeter = AngerMeter.new()
	_check_bool("anger below threshold does not start Final Hunt", not anger_meter.add_anger(99), true)
	_check_bool("first threshold crossing starts Final Hunt", anger_meter.add_anger(1), true)
	_check_bool("later anger does not restart Final Hunt", not anger_meter.add_anger(15), true)
	_check_bool("anger is capped at 115", anger_meter.value == 115, true)
	_check_bool("anger tier changes to Berserk", anger_meter.get_tier() == AngerMeter.Tier.BERSERK, true)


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


func _test_sandbox_start_and_escape() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_physics_frames(2)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var interaction_prompt: Label = round.get_node("Interface/HUD/InteractionPrompt") as Label
	var objective_label: Label = round.get_node("Interface/HUD/ObjectiveLabel") as Label
	_check_bool("round begins In Sandbox", agent.is_in_sandbox(), true)
	_check_bool("initial objective names Sandbox escape", objective_label.text == "Escape the Sandbox", true)
	_check_bool("E outside exit zone does not escape", not round.request_interaction(), true)
	_check_bool("Space is unavailable in Sandbox", not round.request_mimic(), true)

	Input.action_press(&"move_left")
	await _wait_physics_frames(30)
	Input.action_release(&"move_left")
	_check_bool("movement remains inside Sandbox bounds", house.get_sandbox_bounds().has_point(agent.global_position), true)
	_check_bool("Sandbox start movement cannot leave state", agent.is_in_sandbox(), true)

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
	await _wait_physics_frames(2)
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
	await _wait_physics_frames(2)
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


func _test_device_interaction() -> void:
	_release_input_actions()
	await process_frame
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_physics_frames(2)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var device: Device = house.get_node("InteractionTargets/TestDevice") as Device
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
	_check_bool("device prompt appears when available", round.get_node("Interface/HUD/InteractionPrompt").visible, true)

	Input.action_press(&"interact")
	_check_bool("Device is selected before sabotage input", round.get_nearest_target(InteractionTarget.INTERACT_ACTION) == device, true)
	_check_bool("RoundController accepts a held Device action", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	Input.action_release(&"interact")
	round.advance_gameplay(0.01)
	_check_bool("Device has a configured temporary action", device.get_next_sabotage() != null, true)
	_check_bool("E activates Device once", device.interaction_count == 1, true)
	_check_bool("Device shows sabotage feedback", device.get_node("StatusLabel").text == "DATABASE_DROPPED", true)
	_check_bool(
		"Space is rejected for non-Mimic Device",
		not round.request_mimic(),
		true
	)
	_check_bool("Space does not activate non-Mimic Device", device.interaction_count == 1, true)
	_check_bool(
		"device prompt names the next sabotage and not Mimic",
		"Delete the Test Logs" in String(round.get_node("Interface/HUD/InteractionPrompt").text),
		true
	)
	round.queue_free()
	await process_frame
	_release_input_actions()


func _test_sabotage_cancel_and_complete() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	var device: Device = await _prepare_round_at_device(round)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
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
	_check_bool(
		"completing sabotage leaves the agent spatial state unchanged",
		agent.current_action == AIAgent.CurrentAction.NONE
			and agent.location_state == AIAgent.LocationState.POSSESSED,
		true
	)
	agent.location_state = AIAgent.LocationState.FREE
	round.advance_gameplay(0.25)
	_check_bool("holding through completion does not start the next action", device.get_completed_sabotage_count() == 1, true)
	Input.action_release(&"interact")
	round.advance_gameplay(0.01)
	Input.action_press(&"interact")
	_check_bool("RoundController accepts second sabotage", round.request_interaction(), true)
	round.advance_gameplay(0.5)
	_check_bool("second action brings temporary catalog to 100 percent", round.get_anger() == 100, true)
	_check_bool("threshold does not finish the Round automatically", round.round_result == null, true)
	_check_bool("threshold enters Final Hunt phase once", round.phase == RoundController.Phase.FINAL_HUNT, true)
	_check_bool("Final Hunt is announced exactly once", _final_hunt_durations.size() == 1, true)
	_check_float(
		"Final Hunt presentation receives its specified duration",
		_final_hunt_durations[0] if not _final_hunt_durations.is_empty() else 0.0,
		RoundClock.FINAL_HUNT_DURATION_SECONDS,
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


func _test_capture_notification_pause() -> void:
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_physics_frames(2)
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


func _test_round_restart() -> void:
	var app: App = APP_SCENE.instantiate() as App
	root.add_child(app)
	await _wait_physics_frames(2)
	var screen_container: Node = app.get_node("ScreenContainer")
	_check_bool("App creates one Round", screen_container.get_child_count() == 1, true)
	if screen_container.get_child_count() != 1:
		app.queue_free()
		return
	var old_round: RoundController = screen_container.get_child(0) as RoundController
	old_round.set_physics_process(false)
	var old_agent: AIAgent = old_round.get_node("Actors/AIAgent") as AIAgent
	var old_exit: InteractionTarget = old_round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	old_agent.global_position = old_exit.global_position
	await physics_frame
	old_round.request_interaction()
	old_round.notify_agent_captured()
	_check_bool("finished Round has a fixed result before replacement", old_round.round_result != null, true)
	app.restart_round()
	await _wait_physics_frames(2)
	_check_bool("restart replaces the old Round instance", screen_container.get_child_count() == 1 and screen_container.get_child(0) != old_round, true)
	if screen_container.get_child_count() == 1:
		var new_round: RoundController = screen_container.get_child(0) as RoundController
		var new_agent: AIAgent = new_round.get_node("Actors/AIAgent") as AIAgent
		_check_bool("restarted Round returns to initial Sandbox", new_agent.is_in_sandbox(), true)
		_check_bool("restarted Round resets anger", new_round.get_anger() == 0, true)
		var new_device: Device = new_round.get_node("House/InteractionTargets/TestDevice") as Device
		_check_bool("restarted Round restores its sabotage catalog", new_device.get_completed_sabotage_count() == 0, true)
	app.queue_free()
	await process_frame


func _test_round_action_hud() -> void:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await _wait_physics_frames(2)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var house: House = round.get_node("House") as House
	var exit_target: InteractionTarget = house.get_node("InteractionTargets/SandboxExitTarget") as InteractionTarget
	var device: Device = house.get_node("InteractionTargets/TestDevice") as Device
	var hud: Control = round.get_node("Interface/HUD") as Control
	var interact_prompt: Label = hud.get_node("InteractionPrompt") as Label
	var mimic_prompt: Label = hud.get_node_or_null("MimicPrompt") as Label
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

	round.queue_free()
	await process_frame


func _test_spawn_points_fit_agent() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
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
	_check_vector("fixed camera centers the map", camera.position, Vector2(480.0, 270.0))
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
	await physics_frame
	_check_bool(
		"viewport validation detects camera zoom cropping House geometry",
		not _house_visuals_fit_viewport(house, viewport),
		true
	)
	camera.zoom = Vector2.ONE
	await physics_frame
	var sandbox_cell: Polygon2D = house.get_node("Sandbox/Cell") as Polygon2D
	sandbox_cell.position.x += 1200.0
	_check_bool(
		"viewport validation detects a visual object moved out of frame",
		not _house_visuals_fit_viewport(house, viewport),
		true
	)
	sandbox_cell.position.x -= 1200.0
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


func _record_action_target(_action: StringName, target_id: StringName) -> void:
	_last_action_target_id = target_id


func _prepare_round_at_device(round: RoundController) -> Device:
	root.add_child(round)
	await _wait_physics_frames(2)
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var exit_target: InteractionTarget = round.get_node("House/InteractionTargets/SandboxExitTarget") as InteractionTarget
	agent.global_position = exit_target.global_position
	await _wait_physics_frames(2)
	_check_bool("test setup can leave Sandbox", round.request_interaction(), true)
	var device: Device = round.get_node("House/InteractionTargets/TestDevice") as Device
	agent.global_position = device.global_position
	await _wait_physics_frames(2)
	return device


func _perform_all_sabotages(round: RoundController, device: Device) -> void:
	_release_input_actions()
	var actions_completed: int = 0
	var action: SabotageAction = device.get_next_sabotage()
	while action != null and actions_completed < 8:
		Input.action_press(&"interact")
		round.request_interaction()
		round.advance_gameplay(action.duration)
		Input.action_release(&"interact")
		round.advance_gameplay(0.01)
		actions_completed += 1
		action = device.get_next_sabotage()
	_check_bool("temporary catalog completes both actions", actions_completed == 2, true)


func _record_final_hunt_started(duration: float) -> void:
	_final_hunt_durations.append(duration)


func _round_cleanup(round: RoundController) -> void:
	round.queue_free()
	await process_frame


func _measure_distance(horizontal_action: StringName, vertical_action: StringName = &"") -> float:
	_release_input_actions()
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	await process_frame
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var start_position: Vector2 = agent.global_position
	Input.action_press(horizontal_action)
	if vertical_action != &"":
		Input.action_press(vertical_action)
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