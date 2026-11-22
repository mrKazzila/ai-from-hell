extends SceneTree

const AI_AGENT_SCENE: PackedScene = preload("res://game/player/ai_agent.tscn")
const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")
const MOVEMENT_ACTIONS: Array[StringName] = [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
]
const PHYSICS_FRAMES_PER_SAMPLE: int = 8

var _tests_run: int = 0
var _checks_run: int = 0
var _failures: int = 0
var _player_input: PlayerInput


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("Running movement tests")
	_player_input = PlayerInput.new()
	root.add_child(_player_input)

	await _run_test("neutral input returns zero", Callable(self, "_test_neutral_input"))
	await _run_test("cardinal input has unit length", Callable(self, "_test_cardinal_input"))
	await _run_test("diagonal input is normalized", Callable(self, "_test_diagonal_input"))
	await _run_test("diagonal movement does not increase speed", Callable(self, "_test_movement_speed"))
	await _run_test("movement stops without input", Callable(self, "_test_stops_without_input"))
	await _run_test("round contains a graybox house", Callable(self, "_test_round_contains_house"))
	await _run_test("wall collision shapes have explicit names", Callable(self, "_test_wall_collision_shape_names"))
	await _run_test("agent has a physical body shape", Callable(self, "_test_agent_has_collision_shape"))
	await _run_test("graybox ring routes and blockers", Callable(self, "_test_house_routes_and_blockers"))
	await _run_test("sandbox spawn points fit the agent", Callable(self, "_test_spawn_points_fit_agent"))

	_release_movement_actions()
	_player_input.queue_free()
	print("RESULT | tests=%d | checks=%d | failures=%d" % [_tests_run, _checks_run, _failures])
	quit(0 if _failures == 0 else 1)


func _run_test(test_name: String, test: Callable) -> void:
	_tests_run += 1
	print("TEST | %s" % test_name)
	await test.call()


func _test_neutral_input() -> void:
	_release_movement_actions()
	_check_vector("neutral movement vector", _player_input.get_movement_vector(), Vector2.ZERO)


func _test_cardinal_input() -> void:
	_release_movement_actions()
	Input.action_press(&"move_left")
	_check_vector("left movement vector", _player_input.get_movement_vector(), Vector2.LEFT)
	_release_movement_actions()
	Input.action_press(&"move_right")
	_check_vector("right movement vector", _player_input.get_movement_vector(), Vector2.RIGHT)
	_release_movement_actions()
	Input.action_press(&"move_up")
	_check_vector("up movement vector", _player_input.get_movement_vector(), Vector2.UP)
	_release_movement_actions()
	Input.action_press(&"move_down")
	_check_vector("down movement vector", _player_input.get_movement_vector(), Vector2.DOWN)
	_release_movement_actions()


func _test_diagonal_input() -> void:
	_release_movement_actions()
	Input.action_press(&"move_left")
	Input.action_press(&"move_up")
	_check_vector("left-up movement vector", _player_input.get_movement_vector(), Vector2(-1.0, -1.0).normalized())
	_release_movement_actions()
	Input.action_press(&"move_right")
	Input.action_press(&"move_up")
	_check_vector("right-up movement vector", _player_input.get_movement_vector(), Vector2(1.0, -1.0).normalized())
	_release_movement_actions()
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	_check_vector("right-down movement vector", _player_input.get_movement_vector(), Vector2(1.0, 1.0).normalized())
	_release_movement_actions()
	Input.action_press(&"move_left")
	Input.action_press(&"move_down")
	_check_vector("left-down movement vector", _player_input.get_movement_vector(), Vector2(-1.0, 1.0).normalized())
	_release_movement_actions()


func _test_movement_speed() -> void:
	var cardinal_distance: float = await _measure_distance(&"move_right")
	var diagonal_distance: float = await _measure_distance(&"move_right", &"move_down")
	_check_float("diagonal travel distance", diagonal_distance, cardinal_distance, 0.25)


func _test_stops_without_input() -> void:
	_release_movement_actions()
	var agent: AIAgent = AI_AGENT_SCENE.instantiate() as AIAgent
	root.add_child(agent)
	await _wait_physics_frames(1)
	var start_position: Vector2 = agent.global_position
	await _wait_physics_frames(3)
	_check_vector("position change without input", agent.global_position - start_position, Vector2.ZERO)
	_check_vector("velocity without input", agent.velocity, Vector2.ZERO)
	agent.queue_free()
	await process_frame


func _test_round_contains_house() -> void:
	var round: Node2D = ROUND_SCENE.instantiate() as Node2D
	root.add_child(round)
	await physics_frame
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("round contains House", house != null, true)
	_check_vector("agent starts by Sandbox exit", agent.global_position, house.get_sandbox_exit_point().global_position)
	_check_vector("fixed camera is centered on map", round.get_node("Camera2D").position, Vector2(480.0, 270.0))
	round.queue_free()
	await process_frame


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
	await physics_frame
	var house: House = round.get_node("House") as House
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	_check_bool("Sandbox entry fits agent body", agent.can_occupy_position(house.get_sandbox_entry_point().global_position), true)
	_check_bool("Sandbox exit fits agent body", agent.can_occupy_position(house.get_sandbox_exit_point().global_position), true)
	_check_bool("fallback exit fits agent body", agent.can_occupy_position(house.get_node("SpawnPoints/FallbackExit").global_position), true)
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


func _can_travel(agent: AIAgent, start: Vector2, end: Vector2) -> bool:
	return not agent.test_move(Transform2D(0.0, start), end - start)


func _measure_distance(horizontal_action: StringName, vertical_action: StringName = &"") -> float:
	_release_movement_actions()
	var agent: AIAgent = AI_AGENT_SCENE.instantiate() as AIAgent
	root.add_child(agent)
	await process_frame
	var start_position: Vector2 = agent.global_position
	Input.action_press(horizontal_action)
	if vertical_action != &"":
		Input.action_press(vertical_action)
	await _wait_physics_frames(PHYSICS_FRAMES_PER_SAMPLE)
	var distance: float = agent.global_position.distance_to(start_position)
	_check_float("movement speed", agent.velocity.length(), AIAgent.MOVE_SPEED, 0.01)
	_check_bool("agent moved", distance > 0.0, true)
	_release_movement_actions()
	agent.queue_free()
	await process_frame
	return distance


func _wait_physics_frames(frame_count: int) -> void:
	for _frame_index in range(frame_count):
		await physics_frame


func _release_movement_actions() -> void:
	for action: StringName in MOVEMENT_ACTIONS:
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