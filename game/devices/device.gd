extends InteractionTarget
class_name Device

@export var definition: DeviceDefinition

@onready var _visual: Polygon2D = $Visual
@onready var _status_label: Label = $StatusLabel

var interaction_count: int = 0


func _ready() -> void:
	if definition != null:
		target_id = definition.device_id
		display_name = definition.display_name
		interaction_prompt = definition.interaction_prompt
	action_requested.connect(_on_action_requested)


func _on_action_requested(action: StringName) -> void:
	if action != INTERACT_ACTION:
		return

	interaction_count += 1
	_visual.color = Color("79e9ff")
	_status_label.text = "ONLINE"