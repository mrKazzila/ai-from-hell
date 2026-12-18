extends RefCounted
class_name HintSelector

const DEVICE_ICON: Texture2D = preload("res://assets/ui/hint_device.svg")
const EYE_ICON: Texture2D = preload("res://assets/ui/hint_eye.svg")
const HOME_ICON: Texture2D = preload("res://assets/ui/hint_home.svg")
const CLOCK_ICON: Texture2D = preload("res://assets/ui/hunt_stopwatch.svg")


static func choose(result: RoundResult, previous_id: String) -> Dictionary:
	var candidates: Array[Dictionary] = []
	match result.outcome:
		RoundResult.Outcome.SESSION_EXPIRED:
			candidates.append(_tip("time", "Keep moving", "The round has a time limit. Try a new device when a path is blocked.", CLOCK_ICON))
		RoundResult.Outcome.EMERGENCY_CONTAINMENT:
			candidates.append(_tip("hunt", "Plan your escape", "When the Final Hunt starts, make a path back to the Sandbox.", HOME_ICON))
		RoundResult.Outcome.AGENT_CAPTURED:
			if result.captured_in_mimic:
				candidates.append(_tip("hiding", "Keep moving", "A device is a short hiding place. Leave before the Developer checks it.", DEVICE_ICON))
			else:
				candidates.append(_tip("stealth", "Watch the Developer", "Watch where he looks. Move when he turns away or leaves the room.", EYE_ICON))
	if result.anger < 100:
		for unfinished: Dictionary in result.unfinished_sabotages:
			var device_name: String = str(unfinished.get("device", ""))
			if not device_name.is_empty():
				candidates.append(_tip("device_" + device_name, "Cause more chaos", "Try the %s. Its sabotage can raise the anger meter." % device_name, DEVICE_ICON))
	if result.anger >= 100:
		candidates.append(_tip("almost", "Almost there", "You made enough chaos. Find a safe way back to the Sandbox.", HOME_ICON))
	elif result.completed_sabotages_count <= 2:
		candidates.append(_tip("explore", "Explore the house", "Look for devices in other rooms. Hold E near a highlighted device.", DEVICE_ICON))
	if not result.used_mimic:
		candidates.append(_tip("mimic", "Hide in plain sight", "Press Space near a device that can hide you. Leave before suspicion grows.", DEVICE_ICON))
	if not result.used_sandbox_shelter and result.anger < 100:
		candidates.append(_tip("sandbox", "Safe place", "You can return to the Sandbox for a short break before the Final Hunt.", HOME_ICON))
	candidates.append(_tip("general", "Cause more chaos", "Sabotage devices to fill the anger meter, then return to the Sandbox.", DEVICE_ICON))
	for index: int in range(candidates.size()):
		if candidates[index]["id"] == previous_id:
			return candidates[(index + 1) % candidates.size()]
	return candidates[0]


static func _tip(id: String, title: String, message: String, icon: Texture2D) -> Dictionary:
	return {"id": id, "title": title, "message": message, "icon": icon}
