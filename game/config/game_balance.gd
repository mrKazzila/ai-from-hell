extends Resource
class_name GameBalance

enum NoiseLevel { NONE, LOW, MEDIUM, HIGH }

const DEFAULT_AGENT_SPEED: float = 120.0
const DEFAULT_WIN_THRESHOLD: int = 100
const DEFAULT_MAX_ANGER: int = 115

@export var agent_speed: float = DEFAULT_AGENT_SPEED
@export var win_threshold: int = DEFAULT_WIN_THRESHOLD
@export var max_anger: int = DEFAULT_MAX_ANGER
@export var noise_radii: Vector3 = Vector3(96.0, 192.0, 320.0)
@export var difficulty_profiles: Array[DifficultyProfile] = []
@export_range(0.0, 60.0, 0.1) var initial_patrol_delay_seconds: float = 5.0
@export_range(0.1, 60.0, 0.1) var repair_duration_seconds: float = 3.0
@export_range(0.1, 60.0, 0.1) var malfunction_noise_interval_seconds: float = 4.0
@export_range(0.0, 60.0, 0.1) var sabotage_cooldown_min_seconds: float = 3.0
@export_range(0.0, 60.0, 0.1) var sabotage_cooldown_max_seconds: float = 10.0

@export_range(0.0, 3600.0, 0.1) var session_duration_seconds: float = 360.0
@export_range(0.0, 3600.0, 0.1) var final_hunt_duration_seconds: float = 25.0
@export_range(0.0, 3600.0, 0.1) var sandbox_duration_seconds: float = 30.0
@export_range(0.0, 60.0, 0.1) var sandbox_warning_seconds: float = 5.0
@export_range(0.0, 60.0, 0.1) var sandbox_cooldown_seconds: float = 10.0
@export_range(0.0, 3600.0, 0.1) var mimic_duration_seconds: float = 15.0
@export_range(0.0, 3600.0, 0.1) var mimic_berserk_duration_seconds: float = 5.0
@export_range(0.0, 60.0, 0.1) var mimic_cooldown_seconds: float = 3.0
@export_range(0.0, 60.0, 0.1) var mimic_warning_seconds: float = 2.0
@export_range(0.0, 100.0, 0.1) var suspicion_warning_threshold: float = 50.0
@export_range(0.1, 100.0, 0.1) var suspicion_full_threshold: float = 100.0
@export_range(0.0, 100.0, 0.1) var suspicion_decay_per_second: float = 10.0
@export_range(1.0, 10.0, 0.1) var berserk_suspicion_multiplier: float = 2.0


func get_noise_radius(noise_level: NoiseLevel) -> float:
	match noise_level:
		NoiseLevel.LOW:
			return noise_radii.x
		NoiseLevel.MEDIUM:
			return noise_radii.y
		NoiseLevel.HIGH:
			return noise_radii.z
	return 0.0


func get_difficulty_profile(anger: float) -> DifficultyProfile:
	var selected_profile: DifficultyProfile
	for profile: DifficultyProfile in difficulty_profiles:
		if profile.is_berserk():
			if anger >= win_threshold:
				return profile
			continue
		if profile.anger_min <= anger and (selected_profile == null or profile.tier > selected_profile.tier):
			selected_profile = profile
	return selected_profile
