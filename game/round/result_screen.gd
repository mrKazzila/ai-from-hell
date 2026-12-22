extends Control
class_name ResultScreen

const PORTRAITS: Array[Texture2D] = [
	preload("res://assets/ui/result_win.webp"),
	preload("res://assets/ui/result_perfect.webp"),
	preload("res://assets/ui/result_captured.webp"),
	preload("res://assets/ui/result_containment.webp"),
	preload("res://assets/ui/result_expired.webp"),
	preload("res://assets/ui/result_secret.webp"),
]

signal restart_requested
signal main_menu_requested

@onready var _panel: PanelContainer = $CenterPanel
@onready var _badge_label: Label = $CenterPanel/Contents/ResultBadge
@onready var _title_label: Label = $CenterPanel/Contents/TitleLabel
@onready var _message_label: Label = $CenterPanel/Contents/MessageLabel
@onready var _subtitle_label: Label = $CenterPanel/Contents/SubtitleLabel
@onready var _anger_value: Label = $CenterPanel/Contents/Stats/Metrics/Anger/Value
@onready var _sabotages_value: Label = $CenterPanel/Contents/Stats/Metrics/Sabotages/Totals/Value
@onready var _secret_icon: Control = $CenterPanel/Contents/Stats/Metrics/Sabotages/Totals/SecretIcon
@onready var _secret_label: Label = $CenterPanel/Contents/Stats/Metrics/Sabotages/Totals/SecretLabel
@onready var _time_value: Label = $CenterPanel/Contents/Stats/Metrics/Time/Value
@onready var _restart_button: Button = $CenterPanel/Contents/Actions/RestartButton
@onready var _main_menu_button: Button = $CenterPanel/Contents/Actions/MainMenuButton
@onready var _hint_button: Button = $CenterPanel/Contents/Actions/HintButton
@onready var _hint_modal: Control = $HintModal
@onready var _hint_icon: TextureRect = $HintModal/CenterPanel/Contents/Icon
@onready var _hint_title: Label = $HintModal/CenterPanel/Contents/Title
@onready var _hint_message: Label = $HintModal/CenterPanel/Contents/Message
@onready var _hint_close: Button = $HintModal/CenterPanel/Contents/Actions/CloseButton
@onready var _hint_got_it: Button = $HintModal/CenterPanel/Contents/Actions/GotItButton
var _score_dialog: HallDialog
var _hall: HallOfChaos
var _offered_result: RoundResult
var _presented_result: RoundResult


func _ready() -> void:
	MicroTransition.install(self, _panel, false)
	_score_dialog = HallDialog.new()
	_score_dialog.name = "ScoreDialog"
	add_child(_score_dialog)
	_score_dialog.close_requested.connect(_skip_score)
	_score_dialog.save_requested.connect(_save_score)
	_restart_button.pressed.connect(_on_restart_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_hint_button.pressed.connect(_open_hint)
	_hint_close.pressed.connect(_close_hint)
	_hint_got_it.pressed.connect(_close_hint)


func present(result: RoundResult) -> void:
	_hint_modal.hide()
	if result != _presented_result:
		_hint_button.hide()
		_restart_button.focus_neighbor_left = NodePath("../MainMenuButton")
		_main_menu_button.focus_neighbor_right = NodePath("../RestartButton")
		_main_menu_button.focus_next = NodePath("../RestartButton")
		_restart_button.focus_previous = NodePath("../MainMenuButton")
	_presented_result = result
	$CenterPanel/Contents/Portrait.texture = PORTRAITS[clampi(int(result.outcome) - 1, 0, PORTRAITS.size() - 1)]
	_title_label.text = _get_title(result.outcome)
	_badge_label.text = _get_badge(result.outcome)
	_message_label.text = _get_message(result.outcome)
	_subtitle_label.text = _get_subtitle(result.outcome)
	var accent_color: Color = _get_accent_color(result.outcome)
	_title_label.add_theme_color_override("font_color", accent_color)
	_badge_label.add_theme_color_override("font_color", accent_color)
	_panel.add_theme_stylebox_override("panel", _get_panel_style(accent_color, result.outcome))
	_anger_value.text = "%d%%" % result.anger
	_anger_value.add_theme_color_override("font_color", accent_color)
	_sabotages_value.text = "%d / 8" % result.completed_sabotages_count
	_secret_icon.visible = result.secret_completed
	_secret_label.visible = result.secret_completed
	_time_value.text = RoundResult.format_time(result.elapsed_tenths())
	visible = true
	_restart_button.grab_focus()


func offer_score(hall: HallOfChaos, result: RoundResult) -> void:
	if result == _offered_result:
		return
	_offered_result = result
	var rank: int = hall.rank_for(result)
	if rank == 0:
		return
	_hall = hall
	_restart_button.disabled = true
	_main_menu_button.disabled = true
	_score_dialog.show_submission(hall, result, rank)


func _skip_score() -> void:
	_hall.skip(_offered_result)
	_close_score()


func _save_score(nickname: String, now_unix: int = -1) -> void:
	var saved: Dictionary = _hall.submit(_offered_result, nickname, now_unix)
	if saved.is_empty():
		return
	if saved.get("expired", false):
		_message_label.text = "Leaderboard refreshed. Your game still counts!"
		_close_score()
		return
	var rank: int = saved["rank"]
	var placement: String = "NEW RECORD" if rank == 1 else "YOUR RANK  #%d" % rank
	var status: String = "Score Saved" if saved["persisted"] else "Score kept for this session"
	_message_label.text = "%s  /  %s" % [placement, status]
	_close_score()


func _close_score() -> void:
	_score_dialog.hide()
	_restart_button.disabled = false
	_main_menu_button.disabled = false
	_restart_button.grab_focus()


func is_modal_open() -> bool:
	return is_hint_open() or _score_dialog.visible


func offer_hint(hint: Dictionary) -> void:
	_hint_title.text = str(hint["title"])
	_hint_message.text = str(hint["message"])
	_hint_icon.texture = hint["icon"] as Texture2D
	_hint_button.show()
	_restart_button.focus_neighbor_left = NodePath("../HintButton")
	_main_menu_button.focus_neighbor_right = NodePath("../HintButton")
	_main_menu_button.focus_next = NodePath("../HintButton")
	_restart_button.focus_previous = NodePath("../HintButton")


func is_hint_open() -> bool:
	return _hint_modal.visible


func _open_hint() -> void:
	_hint_modal.show()
	_hint_got_it.grab_focus()


func _close_hint() -> void:
	_hint_modal.hide()
	_hint_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not _hint_modal.visible or not event.is_action_pressed(&"pause"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	get_viewport().set_input_as_handled()
	_close_hint()


func _get_title(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "AI WINS"
		RoundResult.Outcome.SECRET_WIN:
			return "SECRET WIN!"
		RoundResult.Outcome.PERFECT_WIN:
			return "PERFECT WIN!"
		RoundResult.Outcome.AGENT_CAPTURED:
			return "AGENT CAPTURED"
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			return "EMERGENCY CONTAINMENT"
		RoundResult.Outcome.SESSION_EXPIRED:
			return "SESSION EXPIRED"
	return "ROUND COMPLETE"


func _get_badge(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "VICTORY"
		RoundResult.Outcome.SECRET_WIN:
			return "CLASSIFIED MISCHIEF"
		RoundResult.Outcome.PERFECT_WIN:
			return "FLAWLESS MISCHIEF"
		RoundResult.Outcome.AGENT_CAPTURED:
			return "DEVELOPER WINS"
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			return "LOCKDOWN"
		RoundResult.Outcome.SESSION_EXPIRED:
			return "TIME'S UP"
	return "ROUND COMPLETE"


func _get_subtitle(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "You behaved. Technically."
		RoundResult.Outcome.SECRET_WIN:
			return "A little secret. A big headache."
		RoundResult.Outcome.PERFECT_WIN:
			return "Every system. Maximum chaos."
		RoundResult.Outcome.AGENT_CAPTURED:
			return "Caught red-handed. Well, blue-handed."
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			return "The house hit the panic button."
		RoundResult.Outcome.SESSION_EXPIRED:
			return "Even chaos has office hours."
	return ""


func _get_message(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "All tasks completed successfully. No issues detected."
		RoundResult.Outcome.SECRET_WIN:
			return "Secret executed. Nothing to see here."
		RoundResult.Outcome.PERFECT_WIN:
			return "All systems disrupted. Zero issues detected."
	return "Agent privileges revoked. Autonomous actions disabled."


func _get_accent_color(outcome: RoundResult.Outcome) -> Color:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return Color("65d9a8")
		RoundResult.Outcome.SECRET_WIN:
			return Color("73e8ed")
		RoundResult.Outcome.PERFECT_WIN:
			return Color("ffd166")
		RoundResult.Outcome.AGENT_CAPTURED:
			return Color("ff6b6b")
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			return Color("ff995e")
		RoundResult.Outcome.SESSION_EXPIRED:
			return Color("99a8ff")
	return Color.WHITE


func _get_panel_style(accent_color: Color, outcome: RoundResult.Outcome) -> StyleBoxFlat:
	var panel_style: StyleBoxFlat = get_theme_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
	panel_style.bg_color = _get_panel_background(outcome)
	panel_style.border_color = accent_color
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	return panel_style


func _get_panel_background(outcome: RoundResult.Outcome) -> Color:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return Color("102b2b")
		RoundResult.Outcome.SECRET_WIN:
			return Color("25203c")
		RoundResult.Outcome.PERFECT_WIN:
			return Color("30281b")
		RoundResult.Outcome.AGENT_CAPTURED:
			return Color("321f2a")
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			return Color("352516")
		RoundResult.Outcome.SESSION_EXPIRED:
			return Color("20273b")
	return Color("101722")


func _on_restart_pressed() -> void:
	if not _score_dialog.visible:
		restart_requested.emit()


func _on_main_menu_pressed() -> void:
	if not _score_dialog.visible:
		main_menu_requested.emit()
