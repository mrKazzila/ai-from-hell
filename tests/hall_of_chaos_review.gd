extends SceneTree

const APP: PackedScene = preload("res://game/app/app.tscn")
const REVIEW: String = "res://build/leaderboard-badge-review"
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
	_test_countdown_badge()
	if "--layout-only" not in OS.get_cmdline_user_args():
		_test_rotation()
		_test_pending_rollover()
		_test_model()
		_test_persistence()
		await _test_ui()
	await _test_polished_layouts()
	for file: String in DirAccess.get_files_at(_temp):
		DirAccess.remove_absolute(_temp.path_join(file))
	DirAccess.remove_absolute(_temp)
	print("HALL RESULT | checks=%d | failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _test_rotation() -> void:
	_check("countdown colors follow cream, gold, and orange thresholds", CountdownBadge.countdown_color(1801) == CountdownBadge.CREAM and CountdownBadge.countdown_color(1800) == CountdownBadge.GOLD and CountdownBadge.countdown_color(300) == CountdownBadge.GOLD and CountdownBadge.countdown_color(299) == CountdownBadge.ORANGE)
	var hall: HallOfChaos = _hall("rotation.json")
	hall.load_data(1000)
	_check("empty leaderboard waits for a completed game", hall.entries.is_empty() and hall.leaderboard_expires_at == 0)
	hall.record_round(_round(RoundResult.Outcome.AGENT_CAPTURED, 12.34), 1000)
	_check("first completed game starts a three-hour period", hall.leaderboard_expires_at == 11800)
	var first_score: RoundResult = _round(PERFECT, 11.2)
	hall.record_round(first_score, 1100)
	_check("first score qualifies inside the existing period", hall.submit(first_score, "OLD", 1100).get("rank") == 1)
	var later_score: RoundResult = _round(REGULAR, 12.3)
	hall.record_round(later_score, 5000)
	hall.submit(later_score, "NEW", 5000)
	_check("additional completed games do not extend the period", hall.leaderboard_expires_at == 11800)
	_check("period keeps the existing victory ranking order", hall.entries.size() == 2 and hall.entries[0]["nickname"] == "OLD" and hall.entries[1]["nickname"] == "NEW")
	var booth_counts: Dictionary = hall.counts.duplicate(true)
	_check("one second before expiry keeps records", not hall.refresh_expiration(11799) and hall.entries.size() == 2)
	_check("expiration boundary clears records and deadline", hall.refresh_expiration(11800) and hall.entries.is_empty() and hall.leaderboard_expires_at == 0)
	var cleared_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_temp.path_join("rotation.json")))
	var saved_counts: Variant = cleared_data.get("counts") if cleared_data is Dictionary else null
	var counts_preserved: bool = saved_counts is Dictionary
	if counts_preserved:
		for category: String in booth_counts:
			counts_preserved = counts_preserved and int(saved_counts.get(category, -1)) == int(booth_counts[category])
	_check("expired names are removed and Booth Stats persist", cleared_data is Dictionary and not cleared_data.has("leaderboard_expires_at") and not JSON.stringify(cleared_data).contains("OLD") and counts_preserved)
	hall.record_round(_round(RoundResult.Outcome.SESSION_EXPIRED, 60.0), 11801)
	_check("next completed game starts a fresh period", hall.leaderboard_expires_at == 22601)
	var after_boundary: HallOfChaos = _hall("after-boundary.json")
	after_boundary.load_data(20000)
	var after_score: RoundResult = _round(PERFECT, 9.0)
	after_boundary.record_round(after_score, 20000)
	after_boundary.submit(after_score, "OLD", 20000)
	_check("one second after expiry clears the old table", after_boundary.refresh_expiration(30801) and after_boundary.entries.is_empty())
	_check("invalid clock sample cannot clear scores", not after_boundary.refresh_expiration(-2) and after_boundary.entries.is_empty())
	var invalid_clock: HallOfChaos = _hall("invalid-clock.json")
	invalid_clock.load_data(-2)
	var untimed_result: RoundResult = _round(PERFECT, 8.0)
	invalid_clock.record_round(untimed_result, -2)
	_check("invalid clock preserves game stats but cannot create an untimed score", invalid_clock.total_games() == 1 and invalid_clock.leaderboard_expires_at == 0 and invalid_clock.rank_for(untimed_result, -2) == 0 and invalid_clock.submit(untimed_result, "UNTIMED", -2).is_empty())


	var active: HallOfChaos = _hall("active-restart.json")
	active.load_data(40000)
	var active_score: RoundResult = _round(SECRET, 8.0)
	active.record_round(active_score, 40000)
	active.submit(active_score, "LIVE", 40000)
	var restarted: HallOfChaos = _hall("active-restart.json")
	restarted.load_data(40100)
	_check("restart restores the active absolute expiration", restarted.leaderboard_expires_at == 50800 and restarted.entries.size() == 1)
	var launched_late: HallOfChaos = _hall("active-restart.json")
	launched_late.load_data(50800)
	_check("startup after expiration clears saved names but keeps counts", launched_late.entries.is_empty() and launched_late.total_games() == 1 and launched_late.leaderboard_expires_at == 0)

	_write("legacy.json", JSON.stringify({"version": 1, "entries": [{"nickname": "LEGACY", "outcome": "AI_WINS", "elapsed_tenths": 10}], "counts": {"AI_WINS": 4, "SECRET_WIN": 2, "PERFECT_WIN": 1, "DEFEAT": 9}}))
	var migrated: HallOfChaos = _hall("legacy.json")
	migrated.load_data(60000)
	var migration_deadline: int = migrated.leaderboard_expires_at
	var migrated_again: HallOfChaos = _hall("legacy.json")
	migrated_again.load_data(60001)
	_check("legacy entries migrate once without resetting statistics", migration_deadline == 70800 and migrated_again.leaderboard_expires_at == migration_deadline and migrated_again.entries[0]["nickname"] == "LEGACY" and migrated_again.total_games() == 16)

	_write("invalid-expiration.json", JSON.stringify({"version": 1, "leaderboard_expires_at": "broken", "entries": [{"nickname": "KEEP", "outcome": "AI_WINS", "elapsed_tenths": 10}], "counts": {"AI_WINS": 3, "SECRET_WIN": 1, "PERFECT_WIN": 2, "DEFEAT": 5}}))
	var invalid_metadata: HallOfChaos = _hall("invalid-expiration.json")
	invalid_metadata.load_data(80000)
	_check("invalid expiration migrates valid records and preserves stats", invalid_metadata.leaderboard_expires_at == 90800 and invalid_metadata.entries.size() == 1 and invalid_metadata.total_games() == 11)
	_write("empty-invalid-expiration.json", JSON.stringify({"version": 1, "leaderboard_expires_at": -5, "entries": [], "counts": {"AI_WINS": 3, "SECRET_WIN": 1, "PERFECT_WIN": 2, "DEFEAT": 5}}))
	var empty_invalid: HallOfChaos = _hall("empty-invalid-expiration.json")
	empty_invalid.load_data(80000)
	_check("invalid metadata on empty table stays inactive and keeps stats", empty_invalid.leaderboard_expires_at == 0 and empty_invalid.entries.is_empty() and empty_invalid.total_games() == 11)
	_write("distant-expiration.json", JSON.stringify({"version": 1, "leaderboard_expires_at": 200000, "entries": [{"nickname": "KEEP", "outcome": "AI_WINS", "elapsed_tenths": 10}], "counts": {"AI_WINS": 3, "SECRET_WIN": 1, "PERFECT_WIN": 2, "DEFEAT": 5}}))
	var distant_expiration: HallOfChaos = _hall("distant-expiration.json")
	distant_expiration.load_data(80000)
	_check("unreasonably distant expiration migrates without losing records", distant_expiration.leaderboard_expires_at == 90800 and distant_expiration.entries.size() == 1 and distant_expiration.total_games() == 11)

	var late_entry: HallOfChaos = _hall("late-entry.json")
	late_entry.load_data(100000)
	var late_result: RoundResult = _round(PERFECT, 10.0)
	late_entry.record_round(late_result, 100000)
	var late_submit: Dictionary = late_entry.submit(late_result, "LATE", 110800)
	_check("result submitted exactly at expiry starts a fresh period", late_submit.get("rank") == 1 and late_entry.leaderboard_expires_at == 121600 and late_entry.entries[0]["nickname"] == "LATE")
	var next_period_result: RoundResult = _round(REGULAR, 11.0)
	late_entry.record_round(next_period_result, 110800)
	_check("repeat save is rejected and later scores use the active period", late_entry.submit(late_result, "LATE", 110800).is_empty() and late_entry.submit(next_period_result, "NEXT", 110800).get("rank") == 2)


func _test_pending_rollover() -> void:
	var before_expiry: HallOfChaos = _hall("pending-before-expiry.json")
	before_expiry.load_data(1000)
	var before_result: RoundResult = _round(PERFECT, 10.0)
	before_expiry.record_round(before_result, 1000)
	var before_saved: Dictionary = before_expiry.submit(before_result, "EARLY", 11799)
	_check("pending result saves before the old boundary", before_saved.get("rank") == 1 and before_expiry.leaderboard_expires_at == 11800 and before_expiry.total_games() == 1)

	var at_boundary: HallOfChaos = _hall("pending-at-boundary.json")
	at_boundary.load_data(2000)
	var boundary_result: RoundResult = _round(PERFECT, 10.0)
	at_boundary.record_round(boundary_result, 2000)
	at_boundary.tick(12800)
	var boundary_saved: Dictionary = at_boundary.submit(boundary_result, "BOUND", 12800)
	_check("tick expiry keeps the open-dialog result claimable at the boundary", boundary_saved.get("rank") == 1 and at_boundary.entries.size() == 1 and at_boundary.entries[0]["nickname"] == "BOUND" and at_boundary.leaderboard_expires_at == 23600 and at_boundary.total_games() == 1)

	var after_expiry: HallOfChaos = _hall("pending-after-expiry.json")
	after_expiry.load_data(3000)
	var late_result: RoundResult = _round(PERFECT, 10.0)
	after_expiry.record_round(late_result, 3000)
	_check("refresh expires the old period without losing Booth Stats", after_expiry.refresh_expiration(13800) and after_expiry.entries.is_empty() and after_expiry.leaderboard_expires_at == 0 and after_expiry.total_games() == 1)
	_check("invalid nickname cannot start a period", after_expiry.submit(late_result, "BAD!", 13859).is_empty() and after_expiry.leaderboard_expires_at == 0)
	var late_saved: Dictionary = after_expiry.submit(late_result, "LATER", 13860)
	var restored: HallOfChaos = _hall("pending-after-expiry.json")
	restored.load_data(13860)
	_check("late valid save starts and restores a full period", late_saved.get("rank") == 1 and restored.entries.size() == 1 and restored.entries[0]["nickname"] == "LATER" and restored.leaderboard_expires_at == 24660 and restored.total_games() == 1)

	var reranked: HallOfChaos = _hall("pending-reranked.json")
	reranked.load_data(4000)
	var reranked_result: RoundResult = _round(PERFECT, 10.0)
	reranked.record_round(reranked_result, 4000)
	reranked.refresh_expiration(14800)
	reranked.entries.append({"nickname": "NEW", "outcome": HallOfChaos.PERFECT, "elapsed_tenths": 90})
	reranked.leaderboard_expires_at = 25600
	var reranked_saved: Dictionary = reranked.submit(reranked_result, "PENDING", 14803)
	_check("pending result reranks against an already active new period", reranked_saved.get("rank") == 2 and reranked.entries[0]["nickname"] == "NEW" and reranked.entries[1]["nickname"] == "PENDING" and reranked.leaderboard_expires_at == 25600 and reranked.total_games() == 1)

	var skipped: HallOfChaos = _hall("pending-skipped.json")
	skipped.load_data(5000)
	var skipped_result: RoundResult = _round(PERFECT, 10.0)
	skipped.record_round(skipped_result, 5000)
	skipped.tick(15800)
	skipped.skip(skipped_result)
	_check("skipping after expiry permanently invalidates the pending result", skipped.submit(skipped_result, "SKIP", 15801).is_empty() and skipped.leaderboard_expires_at == 0 and skipped.total_games() == 1)

	var reset: HallOfChaos = _hall("pending-reset.json")
	reset.load_data(6000)
	var reset_result: RoundResult = _round(PERFECT, 10.0)
	reset.record_round(reset_result, 6000)
	_check("explicit reset invalidates pending submission", reset.reset() == OK and reset.submit(reset_result, "RESET", 16800).is_empty() and reset.entries.is_empty() and reset.leaderboard_expires_at == 0 and reset.total_games() == 0)


func _test_countdown_badge() -> void:
	var seconds: Array[int] = [10800, 3600, 3599, 1800, 300, 299, 60, 59, 1, 0]
	var expected: Array[String] = ["3h 00m", "1h 00m", "59m", "30m", "5m", "4m", "1m", "59s", "1s", ""]
	for index: int in seconds.size():
		_check("compact countdown formats %d seconds" % seconds[index], CountdownBadge.format_compact_time(seconds[index]) == expected[index])
	_check("negative countdown is hidden instead of displaying a negative value", CountdownBadge.format_compact_time(-1).is_empty())
	_check("countdown colors follow cream, gold, and orange boundaries", CountdownBadge.countdown_color(1801) == CountdownBadge.CREAM and CountdownBadge.countdown_color(1800) == CountdownBadge.GOLD and CountdownBadge.countdown_color(300) == CountdownBadge.GOLD and CountdownBadge.countdown_color(299) == CountdownBadge.ORANGE)


func _test_model() -> void:
	var hall: HallOfChaos = _hall("ranking.json")
	hall.load_data()
	_check("empty scores and statistics", hall.entries.is_empty() and hall.total_games() == 0 and hall.win_rate() == 0)
	_check("nickname normalization", HallOfChaos.normalize_nickname(" aZ9 ") == "AZ9")
	for length: int in [3, 8, 12]:
		var nickname: String = "W".repeat(length)
		_check("accept %d-character nickname" % length, HallOfChaos.normalize_nickname(nickname) == nickname)
	_check("trim a padded maximum-length nickname", HallOfChaos.normalize_nickname("  %s  " % "W".repeat(12)) == "W".repeat(12))
	for invalid: String in ["AB", "W".repeat(13), "  %s  " % "W".repeat(13), "éVA", "ßAA", "A B", "[B]", "AA!"]:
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
	var long_name: String = "W".repeat(12)
	var long_name_hall: HallOfChaos = _hall("twelve-character.json")
	long_name_hall.load_data(1000)
	var long_name_result: RoundResult = _round(PERFECT, 9.0)
	long_name_hall.record_round(long_name_result, 1000)
	var long_name_saved: Dictionary = long_name_hall.submit(long_name_result, long_name, 1000)
	var reloaded_long_name: HallOfChaos = _hall("twelve-character.json")
	reloaded_long_name.load_data(1001)
	_check("save and reload a maximum-length nickname", long_name_saved.get("rank") == 1 and reloaded_long_name.entries.size() == 1 and reloaded_long_name.entries[0]["nickname"] == long_name)
	_write("old-nickname.json", JSON.stringify({"version": 1, "entries": [{"nickname": "abcdefgh", "outcome": HallOfChaos.REGULAR, "elapsed_tenths": 10}], "counts": {}}))
	var old_name_hall: HallOfChaos = _hall("old-nickname.json")
	old_name_hall.load_data(1001)
	_check("existing eight-character nickname remains valid", old_name_hall.entries.size() == 1 and old_name_hall.entries[0]["nickname"] == "ABCDEFGH")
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
	var menu_expiration: int = int(Time.get_unix_time_from_system()) + 7200
	_write("ui.json", JSON.stringify({"version": 1, "entries": [], "counts": {"AI_WINS": 0, "SECRET_WIN": 0, "PERFECT_WIN": 0, "DEFEAT": 0}, "leaderboard_expires_at": menu_expiration}))
	var audio_settings: AudioSettingsStore = AudioSettingsStore.new(_temp.path_join("ui-audio.cfg"))
	audio_settings.set_settings(false, true)
	(app.get_node("AudioController") as AudioController).settings = audio_settings
	root.add_child(app)
	var menu: MainMenu = app._current_menu
	var button: Button = menu.get_node("MenuContent/HallButton") as Button
	var play: Button = menu.get_node("MenuContent/PlayButton") as Button
	var menu_countdown: CountdownBadge = menu.find_child("HallCountdown", true, false) as CountdownBadge
	await _settle()
	_check("trophy does not overlap Play", not button.get_global_rect().intersects(play.get_global_rect()))
	_check("main menu shows the attached active countdown badge", menu_countdown != null and menu_countdown.visible and menu_countdown.text == "2h 00m" and absf(menu_countdown.get_global_rect().get_center().x - button.get_global_rect().get_center().x) <= 1.0 and not menu_countdown.get_global_rect().intersects(play.get_global_rect()))
	_check("countdown timer runs every second while paused", app._leaderboard_timer.wait_time == 1.0 and app._leaderboard_timer.process_mode == Node.PROCESS_MODE_ALWAYS)
	await _snapshot("main-menu-active-960")
	button.pressed.emit()
	await _settle()
	var dialog: HallDialog = menu.get_node("HallDialog") as HallDialog
	_check("Hall opens and disables Play", dialog.visible and play.disabled)
	_check("empty Hall fits 960x540", _fits(dialog))
	await _snapshot("top-10-empty-960")
	await _key(KEY_ESCAPE)
	_check("Escape closes Hall and restores focus", not dialog.visible and button.has_focus() and not play.disabled)
	for index: int in 10:
		var categories: Array[RoundResult.Outcome] = [PERFECT, SECRET, REGULAR]
		_submit(app.hall, categories[index % 3], 90.0 + index, "BOT%d" % index)
	button.pressed.emit()
	await _settle()
	_check("all 10 entries fit", _fits(dialog) and app.hall.entries.size() == 10)
	await _snapshot("top-10-populated-960")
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
	await _snapshot("booth-stats-cumulative-960")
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
	_check("submission prompt states the 3–12 character limit", nickname.placeholder_text == "3–12 letters or digits")
	var nickname_text_width: float = nickname.get_theme_font("font").get_string_size("W".repeat(12), HORIZONTAL_ALIGNMENT_LEFT, -1.0, nickname.get_theme_font_size("font_size")).x
	_check("submission field can display twelve wide characters", nickname.size.x >= nickname_text_width + 20.0)
	await _key(KEY_TAB)
	_check("Tab reaches Skip from an invalid nickname field", (dialog.find_child("SkipScore", true, false) as Button).has_focus())
	await _key(KEY_TAB, false, 0, true)
	_check("Shift+Tab returns from Skip to nickname", nickname.has_focus())
	await _snapshot("05-submission")
	for length: int in [2, 3, 8, 12, 13]:
		nickname.text = "W".repeat(length)
		nickname.text_changed.emit(nickname.text)
		_check("submission validation handles %d characters" % length, save.disabled == (length < 3 or length > 12))
	_check("invalid length guidance matches the 3–12 rule", "3–12" in dialog._feedback.text)
	nickname.text = "  %s  " % "W".repeat(12)
	nickname.text_changed.emit(nickname.text)
	_check("padded maximum-length input validates after trimming", not save.disabled and nickname.text.length() == 16)
	nickname.text = "W".repeat(12)
	nickname.text_changed.emit(nickname.text)
	await _snapshot("submission-wide-nickname")
	for resolution: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		await _settle()
		_check("maximum-name submission dialog fits at %s" % resolution, dialog.visible and nickname.has_focus() and _fits(dialog) and nickname.size.x >= nickname_text_width + 20.0)
		await _snapshot("submission-wide-nickname-%d" % resolution.x)
	root.size = Vector2i(960, 540)
	await _settle()
	nickname.text = "W".repeat(13)
	nickname.text_changed.emit(nickname.text)
	_check("thirteen-character input stays intact and invalid", save.disabled and nickname.text.length() == 13)
	await _key(KEY_R, false, 114)
	await _key(KEY_W, false, 119)
	await _key(KEY_A, false, 97)
	await _key(KEY_S, false, 115)
	await _key(KEY_D, false, 100)
	await _key(KEY_E, false, 101)
	await _key(KEY_SPACE, false, 32)
	_check("typing gameplay keys remains inside the modal", app._current_round == first and nickname.text.begins_with("rwasde"))
	await _key(KEY_BACKSPACE, true)
	_check("Hall reset chord is ignored while nickname modal is open", dialog.visible and not dialog._confirming_reset and app._current_round == first)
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
	_check("trimmed valid nickname enables Save Score", not save.disabled)
	await _key(KEY_TAB)
	_check("Tab reaches enabled Save Score", save.has_focus())
	await _key(KEY_TAB)
	_check("Tab reaches Skip from Save Score", (dialog.find_child("SkipScore", true, false) as Button).has_focus())
	await _key(KEY_TAB, false, 0, true)
	_check("Shift+Tab returns from Skip to Save Score", save.has_focus())
	await _key(KEY_TAB, false, 0, true)
	_check("Shift+Tab returns from Save Score to nickname", nickname.has_focus())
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
	nickname = dialog.find_child("Nickname", true, false) as LineEdit
	_check("reopened score dialog autofocuses and still ranks below the earlier score", dialog.visible and nickname.has_focus() and app.hall.rank_for(app._current_round.round_result) == 2)
	await _key(KEY_ESCAPE)
	_check("Escape skips, restores restart focus, and keeps only statistics", not dialog.visible and screen._restart_button.has_focus() and app.hall.total_games() == 12 and app.hall.entries[1]["nickname"] == "BOT0")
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
	app.start_round()
	await _settle()
	await _ready_round(app._current_round)
	_finish_perfect(app._current_round)
	screen = app._current_round.get_node("Interface/ResultScreen") as ResultScreen
	var expired_at: int = app.hall.leaderboard_expires_at
	var counts_before_rollover: Dictionary = app.hall.counts.duplicate(true)
	var rollover_dialog: HallDialog = screen.get_node("ScoreDialog") as HallDialog
	var rollover_nickname: LineEdit = rollover_dialog.find_child("Nickname", true, false) as LineEdit
	var rollover_save: Button = rollover_dialog.find_child("SaveScore", true, false) as Button
	await _settle()
	_check("rollover submission opens with keyboard focus", rollover_dialog.visible and rollover_nickname.has_focus())
	rollover_dialog.save_requested.disconnect(screen._save_score)
	rollover_dialog.save_requested.connect(screen._save_score.bind(expired_at))
	for index: int in 4:
		var keys: Array[Key] = [KEY_L, KEY_A, KEY_T, KEY_E]
		var characters: Array[int] = [108, 97, 116, 101]
		await _key(keys[index], false, characters[index])
	app.hall.tick(expired_at)
	_check("nickname dialog remains saveable after automatic rollover while editing", rollover_dialog.visible and HallOfChaos.normalize_nickname(rollover_nickname.text) == "LATE" and not rollover_save.disabled)
	await _key(KEY_ENTER)
	_check("dialog saves after expiration with the new-period rank", not screen.is_modal_open() and "NEW RECORD" in screen._message_label.text and "Score Saved" in screen._message_label.text and app.hall.entries.size() == 1 and app.hall.entries[0]["nickname"] == "LATE" and app.hall.leaderboard_expires_at == expired_at + HallOfChaos.LEADERBOARD_DURATION_SECONDS and app.hall.counts == counts_before_rollover and app.hall.total_games() == 15)
	app.return_to_main_menu()
	await _settle()
	_check("saved rollover result returns to menu without losing Booth Stats", app._current_menu != null and app.hall.total_games() == 15)
	menu = app._current_menu
	(menu.get_node("MenuContent/HallButton") as Button).pressed.emit()
	await _settle()
	var rollover_hall: HallDialog = menu.get_node("HallDialog") as HallDialog
	var displays_rollover_result: bool = false
	if rollover_hall._score_rows.get_child_count() > 2:
		var visible_row: PanelContainer = rollover_hall._score_rows.get_child(2) as PanelContainer
		if visible_row != null:
			var visible_cells: HBoxContainer = visible_row.get_child(0) as HBoxContainer
			displays_rollover_result = (visible_cells.get_child(0) as Label).text == "1" and (visible_cells.get_child(1) as Label).text == "LATE"
	_check("main-menu Hall displays the newly saved first-place result", rollover_hall.visible and displays_rollover_result)
	rollover_hall._tab_buttons[1].pressed.emit()
	await _settle()
	var rollover_stats: ProgressBar = rollover_hall.find_child("WinRate", true, false) as ProgressBar
	_check("main-menu Booth Stats retain all counted rounds after rollover", rollover_stats.max_value == 15.0 and app.hall.counts == counts_before_rollover)
	await _key(KEY_BACKSPACE, true)
	(menu.find_child("ConfirmReset", true, false) as Button).pressed.emit()
	_check("confirmed maintenance reset clears the stored Hall", app.hall.total_games() == 0 and app.hall.entries.is_empty() and not FileAccess.file_exists(_temp.path_join("ui.json")))
	var reset_dialog: HallDialog = menu.get_node("HallDialog") as HallDialog
	_check("main menu hides countdown after reset", not (menu.find_child("HallCountdown", true, false) as CountdownBadge).visible)
	reset_dialog.close_requested.emit()
	await _settle()
	app.start_round()
	await _settle()
	await _ready_round(app._current_round)
	var active_round: RoundController = app._current_round
	app.hall.leaderboard_expires_at = int(Time.get_unix_time_from_system())
	app._refresh_leaderboard()
	_check("expiration during active round does not interrupt gameplay", app._current_round == active_round and active_round.phase == RoundController.Phase.ACTIVE and app.hall.leaderboard_expires_at == 0)
	app.return_to_main_menu()
	await _settle()
	_check("returning to menu keeps inactive period empty", app._current_menu != null and app.hall.leaderboard_expires_at == 0)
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
	await _settle()
	var dialog: HallDialog = menu.get_node("HallDialog") as HallDialog
	var open: Button = menu.get_node("MenuContent/HallButton") as Button
	var play: Button = menu.get_node("MenuContent/PlayButton") as Button
	var menu_countdown: CountdownBadge = menu.find_child("HallCountdown", true, false) as CountdownBadge
	_check("inactive main menu countdown is hidden", not menu_countdown.visible)
	_check("main menu badge ignores mouse and keyboard focus", menu_countdown.mouse_filter == Control.MOUSE_FILTER_IGNORE and menu_countdown.focus_mode == Control.FOCUS_NONE)
	var hall_button_rect: Rect2 = open.get_global_rect()
	var menu_badge_rect: Rect2 = menu_countdown.get_global_rect()
	_check("menu badge is centered and overlaps only the Hall button's upper edge (%s vs %s)" % [menu_badge_rect, hall_button_rect], absf(menu_badge_rect.get_center().x - hall_button_rect.get_center().x) <= 1.0 and menu_badge_rect.position.y < hall_button_rect.position.y and menu_badge_rect.end.y > hall_button_rect.position.y and menu_badge_rect.end.y <= hall_button_rect.position.y + 12.0)
	_check("menu badge width is close to half the Hall button (%s vs %s)" % [menu_badge_rect.size.x, hall_button_rect.size.x], menu_badge_rect.size.x / hall_button_rect.size.x >= 0.45 and menu_badge_rect.size.x / hall_button_rect.size.x <= 0.60)
	_check("menu badge stays clear of Play", not menu_badge_rect.intersects(play.get_global_rect()))
	await _snapshot("main-menu-inactive-960")
	var badge_size: Vector2 = menu_badge_rect.size
	var menu_values: Array[int] = [9959, 959, 45]
	var menu_text: Array[String] = ["2h 45m", "15m", "45s"]
	var menu_names: Array[String] = ["2h45", "15m", "45s"]
	for index: int in menu_values.size():
		_set_countdown(hall, menu_values[index])
		await _settle()
		_check("main menu badge shows %s with stable dimensions" % menu_text[index], menu_countdown.visible and menu_countdown.text == menu_text[index] and menu_countdown.get_global_rect().size.is_equal_approx(badge_size))
		_check("main menu badge avoids Play and keeps fixed Hall positioning (%s vs %s)" % [menu_countdown.get_global_rect(), play.get_global_rect()], not menu_countdown.get_global_rect().intersects(play.get_global_rect()) and absf(menu_countdown.get_global_rect().get_center().x - open.get_global_rect().get_center().x) <= 1.0)
		await _snapshot("main-menu-%s-960" % menu_names[index])
	_set_countdown(hall, 0)
	open.pressed.emit()
	await _settle()
	_check("Hall without active period shows its waiting state", dialog._countdown_waiting.text == "Waiting for the first game" and dialog._countdown_waiting.visible and not dialog._countdown.visible)
	_set_countdown(hall, 179)
	await _settle()
	_check("under-five-minute countdown uses orange in Hall", dialog._countdown.text == "Leaderboard resets in 2m" and dialog._countdown.text_color == CountdownBadge.ORANGE)
	_check("menu countdown remains visible without shifting controls", menu_countdown.visible and menu_countdown.get_global_rect().size.is_equal_approx(badge_size))
	await _snapshot("countdown-under-five-960")
	dialog.close_requested.emit()
	await _settle()
	root.size = Vector2i(1280, 720)
	await _settle()
	_check("active main menu countdown fits at 1280x720", _fits(menu) and menu_countdown.visible)
	for index: int in menu_values.size():
		_set_countdown(hall, menu_values[index])
		await _settle()
		_check("1280px menu badge shows %s with stable dimensions" % menu_text[index], menu_countdown.visible and menu_countdown.text == menu_text[index] and menu_countdown.get_global_rect().size.is_equal_approx(badge_size))
		await _snapshot("main-menu-%s-1280" % menu_names[index])
	_set_countdown(hall, 0)
	await _settle()
	_check("inactive main menu countdown hides completely", not menu_countdown.visible)
	await _snapshot("main-menu-inactive-1280")
	root.size = Vector2i(960, 540)
	open.pressed.emit()
	await _settle()
	_set_countdown(hall, 179)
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
			var empty: VBoxContainer = scores.get_node("EmptyState") as VBoxContainer
			var first_message: Label = empty.get_child(0) as Label
			var second_message: Label = empty.get_child(1) as Label
			var message_center: float = (first_message.position.y + second_message.get_rect().end.y) * 0.5
			_check("empty table headers remain visible", scores.get_child_count() == 3 and first != empty)
			_check("empty message is centered and invites a first record", first_message.text == "No records yet." and second_message.text == "Be the first to cause chaos!" and absf(message_center - empty.size.y * 0.5) <= 1.0)
			await _snapshot("top-10-empty-960")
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
		if count == 10:
			await _snapshot("top-10-populated-960")
	hall.entries.clear()
	_fixture_scores(hall, 10, true)
	dialog.show_hall(hall)
	await _settle()
	_check("10 maximum-length nicknames fit", _fits(dialog))
	var wide_scores: VBoxContainer = dialog._tabs.get_node("Scores") as VBoxContainer
	var wide_rows_preserve_columns: bool = wide_scores.get_child_count() == 12
	for row_index: int in range(2, wide_scores.get_child_count()):
		var cells: HBoxContainer = (wide_scores.get_child(row_index) as PanelContainer).get_child(0) as HBoxContainer
		var rank_label: Label = cells.get_child(0) as Label
		var nickname_label: Label = cells.get_child(1) as Label
		var result_label: Label = cells.get_child(2) as Label
		var time_label: Label = cells.get_child(3) as Label
		var entry_index: int = row_index - 2
		var entry: Dictionary = hall.entries[entry_index]
		var nickname_width: float = nickname_label.get_theme_font("font").get_string_size(nickname_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, nickname_label.get_theme_font_size("font_size")).x
		var nickname_rect: Rect2 = nickname_label.get_global_rect()
		var result_rect: Rect2 = result_label.get_global_rect()
		var time_rect: Rect2 = time_label.get_global_rect()
		wide_rows_preserve_columns = wide_rows_preserve_columns and rank_label.text == str(entry_index + 1) and nickname_label.text == "W".repeat(12) and result_label.text == str(entry["outcome"]).replace("_", " ") and time_label.text == RoundResult.format_time(entry["elapsed_tenths"], true) and nickname_width <= nickname_rect.size.x and nickname_label.autowrap_mode == TextServer.AUTOWRAP_OFF and not nickname_rect.intersects(result_rect) and not result_rect.intersects(time_rect)
	_check("all 10 twelve-wide names fit without wrapping or disturbing rank/result/time columns", wide_rows_preserve_columns)
	await _snapshot("leaderboard-long-nicknames")
	for resolution: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		await _settle()
		_check("10 wide-name rows fit at %s" % resolution, _fits(dialog) and wide_rows_preserve_columns)
		await _snapshot("leaderboard-long-nicknames-%d" % resolution.x)
	root.size = Vector2i(960, 540)
	await _settle()
	hall.entries.clear()
	_fixture_scores(hall, 10, false)
	dialog.show_hall(hall)
	await _settle()
	_check("under-five-minute full leaderboard fits", _fits(dialog) and dialog._countdown.text_color == CountdownBadge.ORANGE)
	await _snapshot("countdown-under-five-960")
	_set_countdown(hall, 45)
	dialog.show_hall(hall)
	await _settle()
	_check("Hall badge formats a sub-minute period and keeps ten rows", dialog._countdown.text == "Leaderboard resets in 45s" and dialog._score_rows.get_child_count() == 12 and _fits(dialog))
	await _snapshot("hall-10-records-under-one-minute-960")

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
	_check("keyboard selects Booth Stats and updates the subtitle", dialog._tab_buttons[1].has_focus() and dialog._tab_subtitle.text == "All games on this device")
	await _key(KEY_LEFT)
	_check("keyboard restores Top 10 and its subtitle", dialog._tab_buttons[0].has_focus() and dialog._tab_subtitle.text == "Best runs on this device")
	for resolution: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		await _settle()
		dialog._tab_buttons[0].pressed.emit()
		dialog._tab_buttons[0].grab_focus()
		await _settle()
		if resolution == Vector2i(1280, 720):
			var populated_entries: Array[Dictionary] = hall.entries.duplicate(true)
			hall.entries.clear()
			dialog.show_hall(hall)
			await _settle()
			_check("empty Top 10 layout fits at 1280x720", _fits(dialog) and dialog.find_child("EmptyState", true, false) != null)
			await _snapshot("top-10-empty-1280")
			hall.entries = populated_entries
			dialog.show_hall(hall)
			await _settle()
			_set_countdown(hall, 45)
			dialog.show_hall(hall)
			await _settle()
			_check("Hall sub-minute badge and ten rows fit at 1280x720", dialog._countdown.text == "Leaderboard resets in 45s" and dialog._score_rows.get_child_count() == 12 and _fits(dialog))
			await _snapshot("hall-10-records-under-one-minute-1280")
		_check("full leaderboard and subtitle fit at %s" % str(resolution), _fits(dialog) and dialog._tab_subtitle.text == "Best runs on this device")
		if resolution.x > 960:
			await _snapshot("leaderboard-%d" % resolution.x)
			if resolution == Vector2i(1280, 720):
				await _snapshot("top-10-populated-1280")
				await _snapshot("countdown-under-five-1280")
		dialog._tab_buttons[1].pressed.emit()
		dialog._tab_buttons[1].grab_focus()
		await _settle()
		_check("populated stats and subtitle fit at %s" % str(resolution), _fits(dialog) and dialog._tab_subtitle.text == "All games on this device")
		if resolution.x > 960:
			await _snapshot("stats-%d" % resolution.x)
			if resolution == Vector2i(1280, 720):
				await _snapshot("booth-stats-cumulative-1280")

	var saved_counts: Dictionary = hall.counts.duplicate(true)
	var expiration: int = hall.leaderboard_expires_at
	dialog._tab_buttons[1].grab_focus()
	hall.refresh_expiration(expiration)
	await _settle()
	_check("expiration preserves selected tab and keyboard focus", dialog._tabs.current_tab == 1 and dialog._tab_buttons[1].has_focus())
	_check("Hall expiration clears scores and leaves cumulative stats", hall.entries.is_empty() and hall.leaderboard_expires_at == 0 and hall.counts == saved_counts and not menu_countdown.visible)
	dialog._tab_buttons[0].pressed.emit()
	await _settle()
	_check("expired Top 10 shows its empty state and no active countdown", dialog.find_child("EmptyState", true, false) != null and dialog._countdown_waiting.visible and not dialog._countdown.visible)
	for resolution: Vector2i in [Vector2i(1280, 720), Vector2i(960, 540)]:
		root.size = resolution
		await _settle()
		_check("expired leaderboard fits at %s" % str(resolution), _fits(dialog))
		await _snapshot("expired-leaderboard-%d" % resolution.x)
	menu.queue_free()
	await _settle()


func _set_countdown(hall: HallOfChaos, remaining: int) -> void:
	hall.leaderboard_expires_at = int(Time.get_unix_time_from_system()) + remaining
	hall.countdown_updated.emit()


func _fixture_scores(hall: HallOfChaos, count: int, long_names: bool) -> void:
	for index: int in count:
		var categories: Array[String] = [HallOfChaos.PERFECT, HallOfChaos.SECRET, HallOfChaos.REGULAR]
		var names: Array[String] = ["KAZ", "BOT", "GHOST", "STATIC", "PIXEL", "ROUTER", "CACHE", "PATCH", "BYTE", "GLITCH"]
		@warning_ignore("integer_division")
		var category: String = categories[mini(index / 3, 2)]
		var nickname: String = "W".repeat(12) if long_names else names[index]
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


func _key(code: Key, maintenance: bool = false, character: int = 0, shift: bool = false) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.unicode = character
	key.ctrl_pressed = maintenance
	key.shift_pressed = maintenance or shift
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
