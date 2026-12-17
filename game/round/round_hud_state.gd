extends RefCounted
class_name RoundHUDState

var is_in_sandbox: bool = false
var interaction_prompt: String = ""
var sabotage_cooldown_remaining: float = 0.0
var sabotage_cooldown_progress: float = 0.0
var mimic_prompt: String = ""
var anger: int = 0
var anger_tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM
var win_threshold: int = GameBalance.DEFAULT_WIN_THRESHOLD
var max_anger: int = GameBalance.DEFAULT_MAX_ANGER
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
var secret_completed: bool = false
var completed_sabotages: int = 0
var total_sabotages: int = 0
var developer_reaction: String = ""

var emotion_reaction: DeveloperEmotions.Reaction = DeveloperEmotions.Reaction.NONE
var anger_thresholds: Array[float] = []
