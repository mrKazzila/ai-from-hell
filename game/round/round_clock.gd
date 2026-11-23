extends RefCounted
class_name RoundClock

const FINAL_HUNT_DURATION_SECONDS: float = 25.0

var elapsed_seconds: float = 0.0
var is_running: bool = false


func start_round() -> void:
	elapsed_seconds = 0.0
	is_running = true


func advance(delta: float) -> void:
	if not is_running or delta <= 0.0:
		return

	elapsed_seconds += delta


func stop() -> void:
	is_running = false