extends SceneTree

const AI_AGENT_SCENE: PackedScene = preload("res://game/player/ai_agent.tscn")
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