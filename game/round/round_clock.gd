extends RefCounted
class_name RoundClock

const TIMER_EPSILON_SECONDS: float = 0.00001

var elapsed_seconds: float:
	get:
		return _elapsed_seconds
var session_seconds_remaining: float:
	get:
		return _session_seconds_remaining
var final_hunt_seconds_remaining: float:
	get:
		return _final_hunt_seconds_remaining
var is_running: bool:
	get:
		return _is_running

var _elapsed_seconds: float = 0.0
var _session_seconds_remaining: float = 0.0
var _final_hunt_seconds_remaining: float = 0.0
var _is_running: bool = false
var _session_duration_seconds: float = 0.0
var _final_hunt_started: bool = false
var _balance: GameBalance


func configure(balance: GameBalance) -> void:
	_balance = balance


func start_round() -> void:
	_elapsed_seconds = 0.0
	_session_duration_seconds = maxf(_balance.session_duration_seconds, 0.0) if _balance != null else 0.0
	_session_seconds_remaining = _session_duration_seconds
	_final_hunt_seconds_remaining = 0.0
	_final_hunt_started = false
	_is_running = true


func start_final_hunt() -> bool:
	if not is_running or _final_hunt_started or _balance == null:
		return false
	_final_hunt_started = true
	_final_hunt_seconds_remaining = maxf(_balance.final_hunt_duration_seconds, 0.0)
	return true


func advance(delta: float) -> void:
	if not _is_running or delta <= 0.0:
		return

	var safe_delta: float = maxf(delta, 0.0)
	_elapsed_seconds = minf(_elapsed_seconds + safe_delta, _session_duration_seconds)
	_session_seconds_remaining = maxf(_session_seconds_remaining - safe_delta, 0.0)
	if _final_hunt_started:
		_final_hunt_seconds_remaining = maxf(_final_hunt_seconds_remaining - safe_delta, 0.0)


func is_session_expired() -> bool:
	return _session_seconds_remaining <= TIMER_EPSILON_SECONDS


func is_final_hunt_expired() -> bool:
	return _final_hunt_started and _final_hunt_seconds_remaining <= TIMER_EPSILON_SECONDS


func stop() -> void:
	_is_running = false