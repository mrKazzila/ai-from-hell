extends RefCounted
class_name AngerMeter

const WIN_THRESHOLD: int = 100
const MAX_VALUE: int = 115

enum Tier { CALM, ANNOYED, SUSPICIOUS, FURIOUS, BERSERK }

var value: int = 0
var final_hunt_started: bool = false


func add_anger(amount: int) -> bool:
	if amount <= 0:
		return false

	value = mini(value + amount, MAX_VALUE)
	if final_hunt_started or value < WIN_THRESHOLD:
		return false

	final_hunt_started = true
	return true


func get_tier(balance: GameBalance) -> Tier:
	var profile: DifficultyProfile = balance.get_difficulty_profile(value)
	if profile == null:
		return Tier.CALM
	return profile.tier as Tier