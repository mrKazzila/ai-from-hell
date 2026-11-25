extends RefCounted
class_name RoundHUDState

var is_in_sandbox: bool = false
var interaction_prompt: String = ""
var mimic_prompt: String = ""
var anger: int = 0
var anger_tier: AngerMeter.Tier = AngerMeter.Tier.CALM
var action_name: String = ""
var action_progress: float = 0.0
var sandbox_seconds_remaining: float = -1.0
var sandbox_cooldown_seconds_remaining: float = 0.0
var mimic_seconds_remaining: float = -1.0
var mimic_device_name: String = ""
var sandbox_warning_active: bool = false
var mimic_warning_active: bool = false
var mimic_suspicion: float = -1.0
var suspicion_warning_active: bool = false
var final_hunt_seconds_remaining: float = -1.0
var detected: bool = false
var inspected_device_name: String = ""