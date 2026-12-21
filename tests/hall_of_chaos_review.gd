extends SceneTree

const APP: PackedScene = preload("res://game/app/app.tscn")
const REVIEW: String = "res://build/hall-of-chaos-final-review/screenshots"
const REGULAR: RoundResult.Outcome = RoundResult.Outcome.AI_WINS
const SECRET: RoundResult.Outcome = RoundResult.Outcome.SECRET_WIN
const PERFECT: RoundResult.Outcome = RoundResult.Outcome.PERFECT_WIN

var _checks: int = 0
var _failures: int = 0
var _temp: String
var _capture: bool


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	_temp = OS.get_temp_dir().path_join("ai-from-hell-hall-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(_temp)
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if "--layout-only" not in OS.get_cmdline_user_args():
		_test_model()
		_test_persistence()
		await _test_ui()
	await _test_polished_layouts()
	for file: String in DirAccess.get_files_at(_temp):
		DirAccess.remove_absolute(_temp.path_join(file))
	DirAccess.remove_absolute(_temp)
	print("HALL RESULT | checks=%d | failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _test_model() -> void:
	var hall: HallOfChaos = _hall("ranking.json")
	hall.load_data()
	_check("empty scores and statistics", hall.entries.is_empty() and hall.total_games() == 0 and hall.win_rate() == 0)
	_check("nickname normalization", HallOfChaos.normalize_nickname(" aZ9 ") == "AZ9")
	for invalid: String in ["AB", "ABCDEFGHI", "éVA", "ßAA", "A B", "[B]", "AA!"]:
		_check("reject nickname " + invalid, HallOfChaos.normalize_nickname(invalid).is_empty())
	for outcome: RoundResult.Outcome in [RoundResult.Outcome.NONE, RoundResult.Outcome.AGENT_CAPTURED, RoundResult.Outcome.EMERGENCY_CONTAINMENT, RoundResult.Outcome.SESSION_EXPIRED]:
		var loss: RoundResult = RoundResult.new(outcome)
		hall.record_round(loss)
		hall.record_round(loss)
		_check("losing/unfinished run cannot enter", hall.rank_for(loss) == 0 and hall.submit(loss, "BOT").is_empty())
	_check("all defeats counted once", hall.counts[HallOfChaos.DEFEAT] == 3 and hall.total_games() == 3)
	_check("first score wins rank 1", _submit(hall, REGULAR, 4.0, "BOT").get("rank") == 1)
	_check("slower Secret outranks regular", _submit(hall, SECRET, 8.0, "BOT").get("rank") == 1)
	_check("slower Perfect outranks Secret", _submit(hall, PERFECT, 20.01, "OLD").get("rank") == 1)
	_check("display-time tie preserves earlier first place", _submit(hall, PERFECT, 19.98, "TIE").get("rank") == 2 and hall.entries[0]["nickname"] == "OLD")
	_check("faster displayed time sets record", _submit(hall, PERFECT, 19.94, "NEW").get("rank") == 1)
	for index: int in 8:
		_submit(hall, SECRET, 21.0 + index, "BOT")
	_check("limit and displacement", hall.entries.size() == 10 and hall.entries[9]["elapsed_tenths"] == 260)
	var outside: RoundResult = _round(REGULAR, 1)
	hall.record_round(outside)
	_check("out-of-table run still counts", hall.rank_for(outside) == 0 and hall.submit(outside, "BOT").is_empty() and hall.total_games() == 17)
	var skipped: RoundResult = _round(PERFECT, 3)
	hall.record_round(skipped)
	hall.skip(skipped)
	hall.record_round(skipped)
	_check("skipped result cannot be resubmitted", hall.submit(skipped, "SKIP").is_empty() and hall.total_games() == 18)
	_check("statistics invariants and win rate", hall.ai_wins() == 15 and is_equal_approx(hall.win_rate(), 100.0 * 15 / 18))


func _test_persistence() -> void:
	var hall: HallOfChaos = _hall("ranking.json")
	hall.load_data()
	_check("reload persisted counts and sorted table", hall.total_games() == 18 and hall.entries.size() == 10 and hall.entries[0]["nickname"] == "NEW" and hall.entries[1]["nickname"] == "OLD")
	var audio: AudioSettingsStore = AudioSettingsStore.new(_temp.path_join("settings.cfg"))
	audio.set_settings(false, true)
	_check("reset succeeds in isolated storage", hall.reset() == OK and hall.entries.is_empty() and hall.total_games() == 0)
	_check("reset preserves audio settings", audio.load_settings() == OK and not audio.music_enabled and audio.sfx_enabled)
	hall.load_data()
	_check("reopen after reset stays empty", hall.entries.is_empty() and hall.total_games() == 0)
	var future: String = '{"version":99,"entries":[]}'
	_write("future.json", future)
	hall = _hall("future.json")
	hall.load_data()
	var saved: Dictionary = _submit(hall, REGULAR, 12, "BOT")
	_check("future format preserved with memory fallback", saved.get("persisted") == false and FileAccess.get_file_as_string(_temp.path_join("future.json")) == future)
	_write("broken.json", "{broken")
	hall = _hall("broken.json")
	hall.load_data()
	_check("corruption falls back safely", hall.entries.is_empty() and _submit(hall, REGULAR, 12, "BOT").get("persisted") == false)
	_write("invalid.json", '{"version":1,"counts":{"AI_WINS":3,"PERFECT_WIN":2.5,"DEFEAT":-9},"entries":[null,{"nickname":"BAD","outcome":"UNKNOWN","elapsed_tenths":10},{"nickname":"BAD","outcome":"SECRET_WIN","elapsed_tenths":3601},{"nickname":"BAD","outcome":"SECRET_WIN","elapsed_tenths":-1},{"nickname":"BAD","outcome":"SECRET_WIN","elapsed_tenths":"2"},{"nickname":"[x]","outcome":"AI_WINS","elapsed_tenths":10},{"nickname":"GOOD","outcome":"AI_WINS","elapsed_tenths":10}]}')
	hall = _hall("invalid.json")
	hall.load_data()
	_check("validate individual records and counters", hall.entries.size() == 1 and hall.entries[0]["nickname"] == "GOOD" and hall.total_games() == 3)
	_write("oversize.json", "x".repeat(HallStore.MAX_BYTES + 1))
	hall = _hall("oversize.json")
	hall.load_data()
	_check("oversized file cannot be loaded or overwritten", hall.entries.is_empty() and _submit(hall, REGULAR, 12, "BOT").get("persisted") == false)
	hall = _hall("missing-directory/no-file.json")
	_check("write failure leaves usable in-memory score", _submit(hall, REGULAR, 12, "BOT").get("persisted") == false and hall.entries.size() == 1 and hall.total_games() == 1)


func _test_ui() -> void:
	var app: App = APP.instantiate() as App
	app.hall = _hall("ui.json")
	var audio_settings: AudioSettingsStore = AudioSettingsStore.new(_temp.path_join("ui-audio.cfg"))
	audio_settings.set_settings(false, true)
	(app.get_node("AudioController") as AudioController).settings = audio_settings
	root.add_child(app)
	var menu: MainMenu = app._current_menu
	var button: Button = menu.get_node("MenuContent/HallButton") as Button
	var play: Button = menu.get_node("MenuContent/PlayButton") as Button
	await _settle()
	_check("trophy does not overlap Play", not button.get_global_rect().intersects(play.get_global_rect()))
	await _snapshot("01-menu")
	button.pressed.emit()
	await _settle()
	var dialog: HallDialog = menu.get_node("HallDialog") as HallDialog
	_check("Hall opens and disables Play", dialog.visible and play.disabled)
	_check("empty Hall fits 960x540", _fits(dialog))
	await _snapshot("02-empty")
	await _key(KEY_ESCAPE)
	_check("Escape closes Hall and restores focus", not dialog.visible and button.has_focus() and not play.disabled)
	for index: int in 10:
		var categories: Array[RoundResult.Outcome] = [PERFECT, SECRET, REGULAR]
		_submit(app.hall, categories[index % 3], 90.0 + index, "BOT%d" % index)
	button.pressed.emit()
	await _settle()
	_check("all 10 entries fit", _fits(dialog) and app.hall.entries.size() == 10)
	await _snapshot("03-top-10")
	var tabs: TabContainer = dialog._tabs
	_check("Hall gives keyboard focus to the first tab", dialog._tab_buttons[0].has_focus())
	await _key(KEY_TAB)
	_check("Tab reaches Booth Stats", dialog._tab_buttons[1].has_focus())
	await _key(KEY_TAB)
	_check("Tab reaches Close", (dialog.find_child("CloseButton", true, false) as Button).has_focus())
	await _key(KEY_TAB)
	_check("Tab wraps to the first tab", dialog._tab_buttons[0].has_focus())
	await _key(KEY_RIGHT)
	_check("keyboard can open Booth Stats", tabs.current_tab == 1 and dialog._tab_buttons[1].has_focus())
	dialog._tab_buttons[0].pressed.emit()
	_check("button can reopen Top 10", tabs.current_tab == 0 and dialog._tab_buttons[0].button_pressed)
	dialog._tab_buttons[1].pressed.emit()
	_check("stats tab fits", _fits(dialog))
	await _snapshot("04-stats")
	await _key(KEY_BACKSPACE, true)
	var confirm: Button = dialog.find_child("ConfirmReset", true, false) as Button
	_check("reset asks for explicit confirmation", confirm != null and not confirm.has_focus() and app.hall.total_games() == 10)
	await _key(KEY_ESCAPE)
	_check("Escape cancels reset without losing data", dialog.visible and app.hall.total_games() == 10)
	await _key(KEY_ESCAPE)
	app.start_round()
	await _settle()
	await _ready_round(app._current_round)
	var first: RoundController = app._current_round
	_finish_perfect(first)
	var screen: ResultScreen = first.get_node("Interface/ResultScreen") as ResultScreen
	dialog = screen.get_node("ScoreDialog") as HallDialog
	await _settle()
	var nickname: LineEdit = dialog.find_child("Nickname", true, false) as LineEdit
	var save: Button = dialog.find_child("SaveScore", true, false) as Button
	_check("qualifying victory focuses nickname; submission fits", dialog.visible and nickname.has_focus() and _fits(dialog))
	await _snapshot("05-submission")
	await _key(KEY_R, false, 114)
	await _key(KEY_W, false, 119)
	await _key(KEY_A, false, 97)
	await _key(KEY_S, false, 115)
	await _key(KEY_D, false, 100)
	await _key(KEY_E, false, 101)
	await _key(KEY_SPACE, false, 32)
	_check("typing gameplay keys remains inside the modal", app._current_round == first and nickname.text.begins_with("rwasde"))
	nickname.text = "A!"
	nickname.text_changed.emit(nickname.text)
	await _key(KEY_ENTER)
	_check("invalid Enter does not save", dialog.visible and save.disabled and app.hall.entries[0]["nickname"] == "BOT0")
	await _snapshot("06-invalid")
	nickname.text = "bot0"
	nickname.text_changed.emit(nickname.text)
	_check("nickname comparison uses the same category", "FASTER RUN" in dialog._feedback.text)
	nickname.text = " run1 "
	nickname.text_changed.emit(nickname.text)
	await _key(KEY_ENTER)
	_check("Enter saves once and restores restart focus", not dialog.visible and screen._restart_button.has_focus() and app.hall.entries[0]["nickname"] == "RUN1")
	_check("record feedback uses first-place improvement", "NEW RECORD" in screen._message_label.text and "Score Saved" in screen._message_label.text)
	save.pressed.emit()
	screen.offer_score(app.hall, first.round_result)
	_check("repeat signal and reopening do not duplicate score", not dialog.visible and app.hall.entries[1]["nickname"] == "BOT0")
	await _snapshot("07-new-record-saved")
	await _key(KEY_R)
	_check("R restarts after modal closes", app._current_round != first and app.hall.total_games() == 11)
	await _ready_round(app._current_round)
	_finish_perfect(app._current_round)
	screen = app._current_round.get_node("Interface/ResultScreen") as ResultScreen
	dialog = screen.get_node("ScoreDialog") as HallDialog
	await _settle()
	_check("equal record still qualifies behind earlier saved score", dialog.visible and app.hall.rank_for(app._current_round.round_result) == 2)
	await _key(KEY_ESCAPE)
	_check("Escape skips and keeps only statistics", not dialog.visible and app.hall.total_games() == 12 and app.hall.entries[1]["nickname"] == "BOT0")
	screen.main_menu_requested.emit()
	await _settle()
	_check("menu transition keeps stats exactly once", app._current_menu != null and app.hall.total_games() == 12)
	app.start_round()
	await _settle()
	await _ready_round(app._current_round)
	app._current_round._finish_round(RoundResult.Outcome.SESSION_EXPIRED)
	app.restart_round()
	await _settle()
	await _ready_round(app._current_round)
	app._current_round._finish_round(RoundResult.Outcome.EMERGENCY_CONTAINMENT)
	screen = app._current_round.get_node("Interface/ResultScreen") as ResultScreen
	_check("defeat keeps hint and has no score dialog", screen._hint_button.visible and not screen.is_modal_open())
	screen._hint_button.pressed.emit()
	await _key(KEY_ESCAPE)
	_check("Escape closes defeat hint and restores focus", not screen.is_modal_open() and screen._hint_button.has_focus())
	_check("every completed round persisted in UI flow", app.hall.total_games() == 14)
	app.restart_round()
	await _settle()
	app.return_to_main_menu()
	await _settle()
	_check("abandoned round leaves totals unchanged", app.hall.total_games() == 14)
	menu = app._current_menu
	(menu.get_node("MenuContent/HallButton") as Button).pressed.emit()
	await _key(KEY_BACKSPACE, true)
	(menu.find_child("ConfirmReset", true, false) as Button).pressed.emit()
	_check("confirmed maintenance reset clears the stored Hall", app.hall.total_games() == 0 and app.hall.entries.is_empty() and not FileAccess.file_exists(_temp.path_join("ui.json")))
	app.queue_free()
	await _settle()


func _finish_perfect(round: RoundController) -> void:
	round.anger_meter.value = 115
	round.anger_meter.secret_completed = true
	round.round_clock.start_round()
	round.round_clock.advance(74.6)
	for device: Device in (round.get_node("House") as House).get_devices():
		var action: SabotageAction = device.get_next_sabotage()
		if action != null and action.kind == SabotageAction.Kind.ORDINARY:
			device.complete_sabotage(action.action_id)
	round._finish_round(PERFECT)


func _test_polished_layouts() -> void:
	var menu: MainMenu = preload("res://game/ui/main_menu/main_menu.tscn").instantiate() as MainMenu
	var hall: HallOfChaos = _hall("layout-only.json")
	menu.hall = hall
	root.add_child(menu)
	var dialog: HallDialog = menu.get_node("HallDialog") as HallDialog
	var open: Button = menu.get_node("MenuContent/HallButton") as Button
	open.pressed.emit()
	await _settle()

	var header_y: float = -1.0
	var panel: Control = dialog.find_child("HallPanel", true, false) as Control
	var initial_rect: Rect2 = panel.get_global_rect()
	for count: int in [0, 1, 3, 10]:
		hall.entries.clear()
		_fixture_scores(hall, count, false)
		dialog.show_hall(hall)
		await _settle()
		_check("leaderboard fits with %d entries at the same panel size" % count, _fits(dialog) and panel.get_global_rect().is_equal_approx(initial_rect))
		var scores: VBoxContainer = dialog._tabs.get_node("Scores") as VBoxContainer
		var first: Control = scores.get_child(0) as Control
		if count == 0:
			_check("empty message is vertically centered", absf(first.get_rect().get_center().y - scores.size.y * 0.5) <= 1.0)
		else:
			if header_y < 0:
				header_y = first.position.y
			_check("header stays at the top with %d entries" % count, is_zero_approx(first.position.y) and is_equal_approx(first.position.y, header_y))
			var previous_bottom: float = first.get_rect().end.y
			for row_index: int in range(2, scores.get_child_count()):
				var row: Control = scores.get_child(row_index) as Control
				_check("row %d follows the previous row with %d entries" % [row_index - 1, count], row.position.y >= previous_bottom)
				previous_bottom = row.get_rect().end.y
		await _snapshot("leaderboard-%02d" % count)
	hall.entries.clear()
	_fixture_scores(hall, 10, true)
	dialog.show_hall(hall)
	await _settle()
	_check("10 maximum-length nicknames fit", _fits(dialog))
	await _snapshot("leaderboard-long-nicknames")

	var fixture_names: Array[String] = ["zero", "few", "populated", "all-ai", "all-dev", "large"]
	var counts: Array[Vector4i] = [
		Vector4i(0, 0, 0, 0), Vector4i(1, 0, 0, 2), Vector4i(24, 9, 4, 91),
		Vector4i(24, 9, 4, 0), Vector4i(0, 0, 0, 91),
		Vector4i(1000000000, 1000000000, 1000000000, 1000000000),
	]
	for index: int in counts.size():
		var fixture: Vector4i = counts[index]
		hall.counts[HallOfChaos.REGULAR] = fixture.x
		hall.counts[HallOfChaos.SECRET] = fixture.y
		hall.counts[HallOfChaos.PERFECT] = fixture.z
		hall.counts[HallOfChaos.DEFEAT] = fixture.w
		dialog.show_hall(hall)
		await _settle()
		var leaderboard_rect: Rect2 = panel.get_global_rect()
		dialog._tab_buttons[1].pressed.emit()
		dialog._tab_buttons[1].grab_focus()
		await _settle()
		var bar: ProgressBar = dialog.find_child("WinRate", true, false) as ProgressBar
		var expected_track: Color = Color("324653") if hall.total_games() == 0 else HallDialog.ORANGE
		var track: StyleBoxFlat = bar.get_theme_stylebox("background") as StyleBoxFlat
		_check("stats %s use actual wins and correct track" % fixture_names[index], is_equal_approx(bar.value, float(hall.ai_wins())) and is_equal_approx(bar.max_value, float(maxi(1, hall.total_games()))) and track.bg_color == expected_track)
		_check("stats %s fit with stable tabs (%s → %s)" % [fixture_names[index], leaderboard_rect, panel.get_global_rect()], _fits(dialog) and panel.get_global_rect().is_equal_approx(leaderboard_rect) and panel.get_global_rect().position.y >= 10.0)
		await _snapshot("stats-" + fixture_names[index])

	hall.counts[HallOfChaos.REGULAR] = 24
	hall.counts[HallOfChaos.SECRET] = 9
	hall.counts[HallOfChaos.PERFECT] = 4
	hall.counts[HallOfChaos.DEFEAT] = 91
	dialog.show_hall(hall)
	await _settle()
	await _key(KEY_RIGHT)
	_check("keyboard selects Booth Stats and updates the subtitle", dialog._tab_buttons[1].has_focus() and dialog._tab_subtitle.text == "AI vs Developer on this device")
	await _key(KEY_LEFT)
	_check("keyboard restores Top 10 and its subtitle", dialog._tab_buttons[0].has_focus() and dialog._tab_subtitle.text == "Best runs on this device")
	for resolution: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		await _settle()
		dialog._tab_buttons[0].pressed.emit()
		dialog._tab_buttons[0].grab_focus()
		await _settle()
		_check("full leaderboard and subtitle fit at %s" % str(resolution), _fits(dialog) and dialog._tab_subtitle.text == "Best runs on this device")
		if resolution.x > 960:
			await _snapshot("leaderboard-%d" % resolution.x)
		dialog._tab_buttons[1].pressed.emit()
		dialog._tab_buttons[1].grab_focus()
		await _settle()
		_check("populated stats and subtitle fit at %s" % str(resolution), _fits(dialog) and dialog._tab_subtitle.text == "AI vs Developer on this device")
		if resolution.x > 960:
			await _snapshot("stats-%d" % resolution.x)
	menu.queue_free()
	await _settle()


func _fixture_scores(hall: HallOfChaos, count: int, long_names: bool) -> void:
	for index: int in count:
		var categories: Array[String] = [HallOfChaos.PERFECT, HallOfChaos.SECRET, HallOfChaos.REGULAR]
		var names: Array[String] = ["KAZ", "BOT", "GHOST", "STATIC", "PIXEL", "ROUTER", "CACHE", "PATCH", "BYTE", "GLITCH"]
		@warning_ignore("integer_division")
		var category: String = categories[mini(index / 3, 2)]
		var nickname: String = "WWWWWWW%d" % index if long_names else names[index]
		hall.entries.append({"nickname": nickname, "outcome": category, "elapsed_tenths": 846 + index * 75})


func _hall(file: String) -> HallOfChaos:
	return HallOfChaos.new(HallStore.new(_temp.path_join(file)))


func _write(file: String, data: String) -> void:
	var handle: FileAccess = FileAccess.open(_temp.path_join(file), FileAccess.WRITE)
	handle.store_string(data)
	handle.close()


func _round(outcome: RoundResult.Outcome, elapsed: float) -> RoundResult:
	return RoundResult.new(outcome, 115, 8, elapsed, true)


func _submit(hall: HallOfChaos, outcome: RoundResult.Outcome, time: float, name: String) -> Dictionary:
	var result: RoundResult = _round(outcome, time)
	hall.record_round(result)
	var saved: Dictionary = hall.submit(result, name)
	_check("duplicate save blocked for " + name, hall.submit(result, name).is_empty())
	return saved


func _check(label: String, passed: bool) -> void:
	_checks += 1
	if not passed:
		_failures += 1
	print("%s | %s" % ["PASS" if passed else "FAIL", label])


func _key(code: Key, maintenance: bool = false, character: int = 0) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.unicode = character
	key.ctrl_pressed = maintenance
	key.shift_pressed = maintenance
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	var release: InputEventKey = key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await _settle()


func _settle() -> void:
	for frame: int in 4:
		await process_frame


func _ready_round(round: RoundController) -> void:
	for frame: int in 120:
		if round.phase == RoundController.Phase.ACTIVE:
			break
		await physics_frame
	round.set_physics_process(false)


func _fits(control: Control) -> bool:
	var viewport: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for child: Node in control.find_children("*", "Control", true, false):
		var widget: Control = child as Control
		if widget.is_visible_in_tree() and not viewport.grow(1.0).encloses(widget.get_global_rect()):
			print("Outside viewport: %s %s in %s" % [widget.get_path(), widget.get_global_rect(), viewport])
			return false
	return true


func _snapshot(name: String) -> void:
	if not _capture:
		return
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(REVIEW)
	_check("capture " + name, root.get_texture().get_image().save_png(REVIEW.path_join(name + ".png")) == OK)
