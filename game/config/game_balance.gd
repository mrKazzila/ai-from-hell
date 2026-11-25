extends Resource
class_name GameBalance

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