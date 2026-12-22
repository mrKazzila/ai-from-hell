extends Node
class_name App

const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")
const MAIN_MENU_SCENE: PackedScene = preload("res://game/ui/main_menu/main_menu.tscn")

@onready var _audio: AudioController = $AudioController

@onready var _screen_container: Node = $ScreenContainer

var hall: HallOfChaos = HallOfChaos.new()

var _current_round: RoundController
var _current_menu: MainMenu
var _leaderboard_timer: Timer
var _restart_pending: bool = false
var _tutorial_seen: bool = false
var consecutive_defeats: int = 0
var _previous_hint_id: String = ""
var _last_counted_result: RoundResult
var music_enabled: bool:
	get:
		return _audio.settings.music_enabled
var sound_effects_enabled: bool:
	get:
		return _audio.settings.sfx_enabled


func _ready() -> void:
	hall.load_data()
	get_window().focus_entered.connect(_refresh_leaderboard)
	_leaderboard_timer = Timer.new()
	_leaderboard_timer.wait_time = 1.0
	_leaderboard_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_leaderboard_timer.timeout.connect(_refresh_leaderboard)
	add_child(_leaderboard_timer)
	_leaderboard_timer.start()
	_create_main_menu()


func _create_main_menu() -> void:
	_audio.enter_menu()
	_current_menu = MAIN_MENU_SCENE.instantiate() as MainMenu
	_current_menu.hall = hall
	_current_menu.play_requested.connect(start_round)
	_current_menu.audio_settings_changed.connect(_on_audio_settings_changed)
	_screen_container.add_child(_current_menu)
	_current_menu.set_audio_settings(music_enabled, sound_effects_enabled)


func _create_round() -> void:
	_current_round = ROUND_SCENE.instantiate() as RoundController
	_current_round.tutorial_enabled = not _tutorial_seen
	_tutorial_seen = true
	_current_round.restart_requested.connect(restart_round)
	_current_round.main_menu_requested.connect(return_to_main_menu)
	_current_round.audio_settings_changed.connect(_on_audio_settings_changed)
	_current_round.audio_cue_requested.connect(_audio.play_cue)
	_current_round.stop_secret_cue_requested.connect(_audio.stop_secret_cue)
	_current_round.outcome_recorded.connect(hall.record_round)
	_audio.observe_round(_current_round)
	_screen_container.add_child(_current_round)
	_current_round.round_finished.connect(_on_round_finished)
	_current_round.set_audio_settings(music_enabled, sound_effects_enabled)


func start_round() -> void:
	if _current_menu == null or _restart_pending:
		return
	_audio.unlock_playback()
	_restart_pending = true
	call_deferred("_replace_with_round")


func restart_round() -> void:
	if _current_round == null or _restart_pending:
		return
	_audio.unlock_playback()
	_restart_pending = true
	call_deferred("_replace_with_round")


func _replace_with_round() -> void:
	if not _restart_pending:
		return
	_restart_pending = false
	_remove_current_screen()
	_create_round()


func return_to_main_menu() -> void:
	if _current_round == null or _restart_pending:
		return
	_restart_pending = true
	call_deferred("_replace_with_main_menu")


func _replace_with_main_menu() -> void:
	if not _restart_pending:
		return
	_restart_pending = false
	_refresh_leaderboard()
	_remove_current_screen()
	_create_main_menu()


func _remove_current_screen() -> void:
	get_tree().paused = false
	_audio.stop_round_effects()
	if _current_round != null:
		var old_round: RoundController = _current_round
		hall.skip(old_round.round_result)
		old_round.deactivate()
		_screen_container.remove_child(old_round)
		old_round.queue_free()
		_current_round = null
	elif _current_menu != null:
		var old_menu: MainMenu = _current_menu
		_screen_container.remove_child(old_menu)
		old_menu.queue_free()
		_current_menu = null


func _on_audio_settings_changed(music_is_enabled: bool, effects_are_enabled: bool) -> void:
	_audio.set_settings(music_is_enabled, effects_are_enabled)


func _refresh_leaderboard() -> void:
	hall.tick()


func _on_round_finished(result: RoundResult) -> void:
	if result == _last_counted_result:
		return
	_last_counted_result = result
	if HallOfChaos.win_category(result.outcome) != "":
		consecutive_defeats = 0
		(_current_round.get_node("Interface/ResultScreen") as ResultScreen).offer_score(hall, result)
		return
	consecutive_defeats += 1
	if consecutive_defeats % 2 == 0:
		var hint: Dictionary = HintSelector.choose(result, _previous_hint_id)
		_previous_hint_id = hint["id"]
		(_current_round.get_node("Interface/ResultScreen") as ResultScreen).offer_hint(hint)
