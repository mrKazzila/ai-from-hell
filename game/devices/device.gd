extends InteractionTarget
class_name Device

@export var definition: DeviceDefinition

@onready var _visual: Polygon2D = $Visual
@onready var _status_label: Label = $StatusLabel

var interaction_count: int = 0
var _completed_sabotage_ids: Array[StringName] = []


func _ready() -> void:
	if definition != null:
		target_id = definition.device_id
		display_name = definition.display_name
		interaction_prompt = definition.interaction_prompt


func is_action_available(action: StringName) -> bool:
	if action == INTERACT_ACTION:
		return get_next_sabotage() != null
	return super.is_action_available(action)


func get_action_prompt(action: StringName) -> String:
	if action == INTERACT_ACTION:
		var sabotage: SabotageAction = get_next_sabotage()
		return "" if sabotage == null else "[E] Hold to %s" % sabotage.display_name
	return super.get_action_prompt(action)


func get_next_sabotage() -> SabotageAction:
	if definition == null:
		return null

	for sabotage: SabotageAction in definition.sabotages:
		if not _completed_sabotage_ids.has(sabotage.action_id):
			return sabotage
	return null


func complete_sabotage(action_id: StringName) -> bool:
	var sabotage: SabotageAction = get_next_sabotage()
	if sabotage == null or sabotage.action_id != action_id:
		return false

	_completed_sabotage_ids.append(action_id)
	interaction_count += 1
	_visual.color = Color("79e9ff")
	_status_label.text = str(sabotage.effect_id).to_upper()
	return true


func get_completed_sabotage_count() -> int:
	return _completed_sabotage_ids.size()