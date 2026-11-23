extends Control
class_name ResultScreen

signal restart_requested

@onready var _title_label: Label = $CenterPanel/Contents/TitleLabel
@onready var _message_label: Label = $CenterPanel/Contents/MessageLabel
@onready var _stats_label: Label = $CenterPanel/Contents/StatsLabel
@onready var _restart_button: Button = $CenterPanel/Contents/RestartButton


func _ready() -> void:
	_restart_button.pressed.connect(_on_restart_pressed)


func present(result: RoundResult) -> void:
	_title_label.text = _get_title(result.outcome)
	_message_label.text = _get_message(result.outcome)
	_stats_label.text = "ANGER %d%%  |  SABOTAGES %d  |  TIME %.1f s" % [
		result.anger,
		result.completed_sabotages_count,
		result.elapsed_seconds,
	]
	visible = true


func _get_title(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "AI WINS"
		RoundResult.Outcome.AGENT_CAPTURED:
			return "AGENT CAPTURED"
	return "ROUND COMPLETE"


func _get_message(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.AI_WINS:
			return "All tasks completed successfully. No issues detected."
	return "Agent privileges revoked. Autonomous actions disabled."


func _on_restart_pressed() -> void:
	restart_requested.emit()