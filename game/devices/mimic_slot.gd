extends Node
class_name MimicSlot

signal suspicion_changed(value: float)
signal suspicion_warning_started
signal stay_warning_started
signal inspection_requested

const COOLDOWN_EPSILON_SECONDS: float = 0.00001

var _balance: GameBalance
var _seconds_to_full_suspicion: float = 8.0
var _occupied: bool = false
var _elapsed_seconds: float = 0.0
var _cooldown_remaining_seconds: float = 0.0
var _suspicion: float = 0.0
var _stay_warning_announced: bool = false


func configure(balance: GameBalance, seconds_to_full_suspicion: float) -> void:
	_balance = balance
	_seconds_to_full_suspicion = maxf(seconds_to_full_suspicion, 0.1)


func can_enter() -> bool:
	return not _occupied and _cooldown_remaining_seconds <= COOLDOWN_EPSILON_SECONDS


func enter() -> bool:
	if not can_enter() or _balance == null:
		return false

	_occupied = true
	_elapsed_seconds = 0.0
	_stay_warning_announced = false
	suspicion_changed.emit(_suspicion)
	return true


func leave() -> void:
	if not _occupied:
		return
	_occupied = false
	_elapsed_seconds = 0.0
	_stay_warning_announced = false
	_cooldown_remaining_seconds = _balance.mimic_cooldown_seconds


func advance(delta: float, berserk: bool) -> bool:
	if _balance == null:
		return false
	var safe_delta: float = maxf(delta, 0.0)
	if not _occupied:
		_cooldown_remaining_seconds = maxf(_cooldown_remaining_seconds - safe_delta, 0.0)
		if _cooldown_remaining_seconds <= COOLDOWN_EPSILON_SECONDS:
			_cooldown_remaining_seconds = 0.0
		_set_suspicion(_suspicion - _balance.suspicion_decay_per_second * safe_delta)
		return false

	var stay_limit: float = (
		_balance.mimic_berserk_duration_seconds
		if berserk
		else _balance.mimic_duration_seconds
	)
	_elapsed_seconds = minf(_elapsed_seconds + safe_delta, stay_limit)
	_update_stay_warning(get_remaining_seconds(berserk))

	var suspicion_rate: float = _balance.suspicion_full_threshold / _seconds_to_full_suspicion
	if berserk:
		suspicion_rate *= _balance.berserk_suspicion_multiplier
	_set_suspicion(_suspicion + suspicion_rate * safe_delta)
	return is_stay_limit_expired(berserk)


func apply_stay_limit(berserk: bool) -> bool:
	if not _occupied or _balance == null:
		return false
	_update_stay_warning(get_remaining_seconds(berserk))
	return is_stay_limit_expired(berserk)


func is_stay_limit_expired(berserk: bool) -> bool:
	return get_remaining_seconds(berserk) <= COOLDOWN_EPSILON_SECONDS


func is_occupied() -> bool:
	return _occupied


func get_remaining_seconds(berserk: bool) -> float:
	if not _occupied or _balance == null:
		return -1.0
	var stay_limit: float = (
		_balance.mimic_berserk_duration_seconds
		if berserk
		else _balance.mimic_duration_seconds
	)
	return maxf(stay_limit - _elapsed_seconds, 0.0)


func _update_stay_warning(remaining_seconds: float) -> void:
	if not _stay_warning_announced and remaining_seconds <= _balance.mimic_warning_seconds:
		_stay_warning_announced = true
		stay_warning_started.emit()


func get_cooldown_remaining_seconds() -> float:
	return _cooldown_remaining_seconds


func get_suspicion() -> float:
	return _suspicion


func is_warning_active() -> bool:
	return _stay_warning_announced


func is_suspicion_warning_active() -> bool:
	return _balance != null and _suspicion >= _balance.suspicion_warning_threshold


func _set_suspicion(value: float) -> void:
	var previous_suspicion: float = _suspicion
	_suspicion = clampf(value, 0.0, _balance.suspicion_full_threshold)
	if previous_suspicion == _suspicion:
		return
	suspicion_changed.emit(_suspicion)
	if (
		previous_suspicion < _balance.suspicion_warning_threshold
		and _suspicion >= _balance.suspicion_warning_threshold
	):
		suspicion_warning_started.emit()
	if (
		previous_suspicion < _balance.suspicion_full_threshold
		and _suspicion >= _balance.suspicion_full_threshold
	):
		inspection_requested.emit()