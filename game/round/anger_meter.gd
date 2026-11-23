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


func get_tier() -> Tier:
	if value >= WIN_THRESHOLD:
		return Tier.BERSERK
	if value >= 75:
		return Tier.FURIOUS
	if value >= 50:
		return Tier.SUSPICIOUS
	if value >= 25:
		return Tier.ANNOYED
	return Tier.CALM