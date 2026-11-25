extends Resource
class_name DeviceDefinition

@export var device_id: StringName
@export var display_name: String = "Device"
@export var interaction_prompt: String = "[E] Interact"
@export_range(0.1, 120.0, 0.1) var seconds_to_full_suspicion: float = 8.0
@export var sabotages: Array[SabotageAction] = []