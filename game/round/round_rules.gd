extends RefCounted
class_name RoundRules

const REQUIRED_SABOTAGE_COUNT: int = 8

var balance: GameBalance = preload("res://game/config/default_balance.tres")


func resolve_outcome(
	anger: int,
	agent_captured: bool,
	sandbox_entry_confirmed: bool,
	completed_sabotages_count: int,
	session_expired: bool = false,
	final_hunt_expired: bool = false
) -> RoundResult.Outcome:
	if session_expired:
		return RoundResult.Outcome.SESSION_EXPIRED
	if final_hunt_expired:
		return RoundResult.Outcome.EMERGENCY_CONTAINMENT
	if agent_captured:
		return RoundResult.Outcome.AGENT_CAPTURED
	if not sandbox_entry_confirmed or anger < balance.win_threshold:
		return RoundResult.Outcome.NONE
	if anger >= balance.max_anger and completed_sabotages_count >= REQUIRED_SABOTAGE_COUNT:
		return RoundResult.Outcome.PERFECT_WIN
	return RoundResult.Outcome.AI_WINS