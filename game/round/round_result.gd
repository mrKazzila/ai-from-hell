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
