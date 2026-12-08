extends RefCounted
class_name RoundRules

var balance: GameBalance = preload("res://game/config/default_balance.tres")


func resolve_outcome(
	anger: int,
	agent_captured: bool,
	sandbox_entry_confirmed: bool,
	secret_completed: bool,
	session_expired: bool = false,
	final_hunt_expired: bool = false,
	completed_sabotages_count: int = 0
) -> RoundResult.Outcome:
	if session_expired:
		return RoundResult.Outcome.SESSION_EXPIRED
	if final_hunt_expired:
		return RoundResult.Outcome.EMERGENCY_CONTAINMENT
	if agent_captured:
		return RoundResult.Outcome.AGENT_CAPTURED
	if not sandbox_entry_confirmed or anger < balance.win_threshold:
		return RoundResult.Outcome.NONE
	if anger >= balance.max_anger and secret_completed:
		if completed_sabotages_count == 8:
			return RoundResult.Outcome.PERFECT_WIN
		if completed_sabotages_count == 7:
			return RoundResult.Outcome.SECRET_WIN
		return RoundResult.Outcome.NONE
	if not secret_completed:
		return RoundResult.Outcome.AI_WINS
	return RoundResult.Outcome.NONE