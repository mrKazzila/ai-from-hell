extends SceneTree

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var app: App = load("res://game/app/app.tscn").instantiate() as App
	root.add_child(app)
	await process_frame
	app.start_round()
	await process_frame
	await process_frame
	var round: RoundController = app.get_node("ScreenContainer/Round") as RoundController
	var screen: ResultScreen = round.get_node("Interface/ResultScreen") as ResultScreen
	var hint_button: Button = screen.get_node("CenterPanel/Contents/Actions/HintButton") as Button
	var first: RoundResult = RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 20, 1, 50.0)
	first.unfinished_sabotages.append({"device": "Television", "action": "Ghost TV"})
	round.round_finished.emit(first)
	_check(app.consecutive_defeats == 1 and not hint_button.visible, "first defeat")
	round.round_finished.emit(first)
	_check(app.consecutive_defeats == 1, "duplicate completion does not count")
	var second: RoundResult = RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 20, 1, 50.0)
	round.round_finished.emit(second)
	_check(app.consecutive_defeats == 2 and hint_button.visible, "second defeat")
	var hint_title: Label = screen.get_node("HintModal/CenterPanel/Contents/Title") as Label
	var first_title: String = hint_title.text
	hint_button.pressed.emit()
	_check(screen.is_hint_open(), "modal opens")
	_check(root.get_viewport().gui_get_focus_owner() == screen.get_node("HintModal/CenterPanel/Contents/Actions/GotItButton"), "modal focus")
	var count_before_close: int = app.consecutive_defeats
	(screen.get_node("HintModal/CenterPanel/Contents/Actions/CloseButton") as Button).pressed.emit()
	_check(not screen.is_hint_open() and app.consecutive_defeats == count_before_close, "modal closes without counting")
	_check(root.get_viewport().gui_get_focus_owner() == hint_button, "focus returns to hint button")
	hint_button.pressed.emit()
	var escape: InputEventAction = InputEventAction.new()
	escape.action = &"pause"
	escape.pressed = true
	screen._unhandled_input(escape)
	_check(not screen.is_hint_open(), "Escape closes modal")
	screen.present(second)
	_check(app.consecutive_defeats == 2 and hint_button.visible, "reopening result keeps hint without counting")
	app.restart_round()
	await process_frame
	await process_frame
	round = app.get_node("ScreenContainer/Round") as RoundController
	screen = round.get_node("Interface/ResultScreen") as ResultScreen
	hint_button = screen.get_node("CenterPanel/Contents/Actions/HintButton") as Button
	_check(app.consecutive_defeats == 2, "retry preserves count")
	round.round_finished.emit(RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 20, 1, 50.0))
	_check(app.consecutive_defeats == 3 and not hint_button.visible, "third defeat")
	app.return_to_main_menu()
	await process_frame
	await process_frame
	_check(app.consecutive_defeats == 3, "menu preserves count")
	app.start_round()
	await process_frame
	await process_frame
	round = app.get_node("ScreenContainer/Round") as RoundController
	screen = round.get_node("Interface/ResultScreen") as ResultScreen
	hint_button = screen.get_node("CenterPanel/Contents/Actions/HintButton") as Button
	round.round_finished.emit(RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 20, 1, 50.0))
	_check(app.consecutive_defeats == 4 and hint_button.visible, "fourth defeat")
	_check((screen.get_node("HintModal/CenterPanel/Contents/Title") as Label).text != first_title, "consecutive offers differ")
	for victory: RoundResult.Outcome in [RoundResult.Outcome.AI_WINS, RoundResult.Outcome.SECRET_WIN, RoundResult.Outcome.PERFECT_WIN]:
		app._on_round_finished(RoundResult.new(victory))
		_check(app.consecutive_defeats == 0, "victory resets %s" % victory)
		app._on_round_finished(RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 20, 1, 50.0))
		_check(app.consecutive_defeats == 1, "defeat after victory %s" % victory)
	var device_result: RoundResult = RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 45, 4, 90.0)
	device_result.used_mimic = true
	device_result.used_sandbox_shelter = true
	device_result.unfinished_sabotages.append({"device": "Smart Light", "action": "Disco Lights"})
	var device_hint: Dictionary = HintSelector.choose(device_result, "stealth")
	_check("Smart Light" in str(device_hint["message"]), "unfinished device selected")
	var hunt_hint: Dictionary = HintSelector.choose(RoundResult.new(RoundResult.Outcome.EMERGENCY_CONTAINMENT, 100, 7, 140.0), "")
	_check(hunt_hint["id"] == "hunt", "final hunt context")
	var time_hint: Dictionary = HintSelector.choose(RoundResult.new(RoundResult.Outcome.SESSION_EXPIRED, 50, 3, 360.0), "")
	_check(time_hint["id"] == "time", "session time context")
	var fallback_hint: Dictionary = HintSelector.choose(RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 25, 3, 80.0), "stealth")
	_check(not str(fallback_hint["message"]).is_empty(), "general fallback")
	var house: House = round.get_node("House") as House
	var completed_name: String = ""
	for device: Device in house.get_devices():
		var action: SabotageAction = device.get_next_sabotage()
		if action != null and action.kind == SabotageAction.Kind.ORDINARY:
			completed_name = device.definition.display_name
			_check(device.complete_sabotage(action.action_id), "fixture sabotage completes")
			break
	round._finish_round(RoundResult.Outcome.AGENT_CAPTURED)
	var snapshot: RoundResult = round.round_result
	var completed_was_suggested: bool = false
	for unfinished: Dictionary in snapshot.unfinished_sabotages:
		if unfinished["device"] == completed_name:
			completed_was_suggested = true
	_check(not completed_name.is_empty() and not completed_was_suggested, "completed sabotage excluded from snapshot")
	print("HINT RESULTS | failures=%d" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL | " + label)
