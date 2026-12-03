extends Control
class_name ResultScreen

const PORTRAITS: Array[Texture2D] = [
	preload("res://assets/ui/result_win.svg"),
	preload("res://assets/ui/result_perfect.svg"),
	preload("res://assets/ui/result_captured.svg"),
	preload("res://assets/ui/result_containment.svg"),
	preload("res://assets/ui/result_expired.svg"),
]

signal restart_requested
signal main_menu_requested

@onready var _panel: PanelContainer = $CenterPanel
@onready var _badge_label: Label = $CenterPanel/Contents/ResultBadge
@onready var _title_label: Label = $CenterPanel/Contents/TitleLabel
@onready var _message_label: Label = $CenterPanel/Contents/MessageLabel
@onready var _stats_label: Label = $CenterPanel/Contents/StatsLabel
@onready var _restart_button: Button = $CenterPanel/Contents/RestartButton
@onready var _main_menu_button: Button = $CenterPanel/Contents/MainMenuButton


func _ready() -> void:
	_restart_button.pressed.connect(_on_restart_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)


func present(result: RoundResult) -> void:
	$CenterPanel/Contents/Portrait.texture = PORTRAITS[clampi(int(result.outcome) - 1, 0, PORTRAITS.size() - 1)]
	_title_label.text = _get_title(result.outcome)
	_badge_label.text = _get_badge(result.outcome)
	_message_label.text = _get_message(result.outcome)
	var accent_color: Color = _get_accent_color(result.outcome)
	_title_label.add_theme_color_override("font_color", accent_color)
	_badge_label.add_theme_color_override("font_color", accent_color)
	_panel.add_theme_stylebox_override("panel", _get_panel_style(accent_color, result.outcome))
	_stats_label.text = "ANGER %d%%  |  SABOTAGES %d  |  TIME %.1f s" % [
		result.anger,
		result.completed_sabotages_count,
		result.elapsed_seconds,
	]
	if result.secret_completed:
		_stats_label.text += "  |  SECRET ◆"
	visible = true


func _get_title(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "AI WINS"
		RoundResult.Outcome.PERFECT_WIN:
			return "PERFECT WIN"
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
			return "SANDBOX // SECURE"
		RoundResult.Outcome.PERFECT_WIN:
			return "ALL SYSTEMS // DISRUPTED"
		RoundResult.Outcome.AGENT_CAPTURED:
			return "DEVELOPER // CAPTURE"
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			return "FINAL HUNT // CONTAINMENT"
		RoundResult.Outcome.SESSION_EXPIRED:
			return "SESSION // ACCESS REVOKED"
	return "ROUND COMPLETE"


func _get_message(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "All tasks completed successfully. No issues detected."
		RoundResult.Outcome.PERFECT_WIN:
			return "All systems disrupted. Zero issues detected."
	return "Agent privileges revoked. Autonomous actions disabled."


func _get_accent_color(outcome: RoundResult.Outcome) -> Color:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return Color("65d9a8")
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
	return panel_style


func _get_panel_background(outcome: RoundResult.Outcome) -> Color:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return Color("102b2b")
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
	restart_requested.emit()


func _on_main_menu_pressed() -> void:
	main_menu_requested.emit()