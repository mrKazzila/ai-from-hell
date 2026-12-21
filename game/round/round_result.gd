extends RefCounted
class_name RoundResult

enum Outcome { NONE, AI_WINS, PERFECT_WIN, AGENT_CAPTURED, EMERGENCY_CONTAINMENT, SESSION_EXPIRED, SECRET_WIN }

var outcome: Outcome
var anger: int
var completed_sabotages_count: int
var secret_completed: bool = false
var elapsed_seconds: float
var unfinished_sabotages: Array[Dictionary] = []
var used_mimic: bool = false
var used_sandbox_shelter: bool = false
var captured_in_mimic: bool = false


func _init(
	result_outcome: Outcome = Outcome.NONE,
	result_anger: int = 0,
	result_completed_sabotages_count: int = 0,
	result_elapsed_seconds: float = 0.0,
	result_secret_completed: bool = false
) -> void:
	outcome = result_outcome
	anger = result_anger
	completed_sabotages_count = result_completed_sabotages_count
	elapsed_seconds = result_elapsed_seconds
	secret_completed = result_secret_completed

func elapsed_tenths() -> int:
	return roundi(elapsed_seconds * 10.0)


@warning_ignore("integer_division")
static func format_time(tenths: int, pad_minutes: bool = false) -> String:
	var format: String = "%02d:%02d.%d" if pad_minutes else "%d:%02d.%d"
	return format % [tenths / 600, (tenths / 10) % 60, tenths % 10]
