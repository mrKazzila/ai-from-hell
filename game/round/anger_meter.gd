extends RefCounted
class_name AngerMeter

const WIN_THRESHOLD: int = GameBalance.DEFAULT_WIN_THRESHOLD
const MAX_VALUE: int = GameBalance.DEFAULT_MAX_ANGER

var value: int = 0
var final_hunt_started: bool = false
var balance: GameBalance = preload("res://game/config/default_balance.tres")


func add_anger(amount: int) -> bool:
	if amount <= 0:
		return false

	value = mini(value + amount, balance.max_anger)
	if final_hunt_started or get_tier(balance) != DifficultyProfile.Tier.BERSERK:
		return false

	final_hunt_started = true
	return true


func get_tier(game_balance: GameBalance) -> DifficultyProfile.Tier:
	var profile: DifficultyProfile = game_balance.get_difficulty_profile(value)
	if profile == null:
		return DifficultyProfile.Tier.CALM
	return profile.tier