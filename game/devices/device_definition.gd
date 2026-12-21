extends Resource
class_name DeviceDefinition

enum MimicAnomaly { NONE, ROUTER_LEDS, SCREEN_GLITCH, SPEAKER_RING, TV_STATIC, ALARM_DIGITS }

@export var device_id: StringName
@export var display_name: String = "Device"
@export var interaction_prompt: String = "[E] Interact"
@export var supports_mimic: bool = false
@export_range(0.0, 120.0, 0.1) var seconds_to_full_suspicion: float = 0.0
@export var mimic_anomaly: MimicAnomaly = MimicAnomaly.NONE
@export var mimic_anomaly_label: String = ""
@export var mimic_anomaly_color: Color = Color("79e9ff")
@export_range(0.1, 60.0, 0.1) var secret_cue_interval: float = 4.0
# Zero uses GameBalance.repair_duration_seconds.
@export_range(0.0, 60.0, 0.1) var repair_duration_seconds: float = 0.0
@export_range(0.0, 60.0, 0.1) var sabotage_cooldown_seconds: float = 0.0
@export var sabotages: Array[SabotageAction] = []