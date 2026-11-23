extends Resource
class_name DeviceDefinition

@export var device_id: StringName
@export var display_name: String = "Device"
@export var interaction_prompt: String = "[E] Interact"
@export var sabotages: Array[SabotageAction] = []