extends Node2D
class_name Sandbox

signal warning_started

const WARNING_COLOR: Color = Color("ffd166")
const SAFE_COLOR: Color = Color("4dd0e1")
const TIME_EPSILON_SECONDS: float = 0.00001

@export var balance: GameBalance

@onready var _outline: Line2D = $CageOutline
@onready var _warning_player: AudioStreamPlayer2D = $WarningPlayer

var _visit_active: bool = false
var _visit_elapsed_seconds: float = 0.0
var _cooldown_remaining_seconds: float = 0.0
var _warning_announced: bool = false
var _warning_elapsed_seconds: float = 0.0
var _final_hunt_active: bool = false
var _final_hunt_elapsed_seconds: float = 0.0


func _ready() -> void:
	_warning_player.stream = ToneGenerator.create_beep(880.0)
	warning_started.connect(_play_warning)
	set_process(false)


func can_enter(final_hunt: bool) -> bool:
	return final_hunt or _cooldown_remaining_seconds <= TIME_EPSILON_SECONDS


func begin_visit() -> void:
	if balance == null or _visit_active:
		return
	_visit_active = true
	_visit_elapsed_seconds = 0.0
	_warning_announced = false
	_warning_elapsed_seconds = 0.0
	_refresh_outline()


func end_visit() -> bool:
	if not _visit_active:
		return false
	_visit_active = false
	_visit_elapsed_seconds = 0.0
	_cooldown_remaining_seconds = balance.sandbox_cooldown_seconds
	_warning_announced = false
	_warning_elapsed_seconds = 0.0
	_refresh_outline()
	return true


func advance(delta: float) -> bool:
	var safe_delta: float = maxf(delta, 0.0)
	if not _visit_active:
		_cooldown_remaining_seconds = maxf(_cooldown_remaining_seconds - safe_delta, 0.0)
		if _cooldown_remaining_seconds <= TIME_EPSILON_SECONDS:
			_cooldown_remaining_seconds = 0.0
		return false

	_visit_elapsed_seconds = minf(
		_visit_elapsed_seconds + safe_delta, balance.sandbox_duration_seconds
	)
	var remaining_seconds: float = get_remaining_seconds()
	if not _warning_announced and remaining_seconds <= balance.sandbox_warning_seconds + TIME_EPSILON_SECONDS:
		_warning_announced = true
		_warning_elapsed_seconds = 0.0
		set_process(true)
		warning_started.emit()

	return remaining_seconds <= TIME_EPSILON_SECONDS


func is_visit_active() -> bool:
	return _visit_active


func get_remaining_seconds() -> float:
	if not _visit_active or balance == null:
		return -1.0
	return maxf(balance.sandbox_duration_seconds - _visit_elapsed_seconds, 0.0)


func get_cooldown_remaining_seconds() -> float:
	return _cooldown_remaining_seconds


func is_warning_active() -> bool:
	return _warning_announced


func set_final_hunt_accent(active: bool) -> void:
	_final_hunt_active = active
	_final_hunt_elapsed_seconds = 0.0
	_refresh_outline()


func _process(delta: float) -> void:
	if _final_hunt_active:
		_final_hunt_elapsed_seconds += delta
	elif _warning_announced:
		_warning_elapsed_seconds += delta
	_refresh_outline()


func _refresh_outline() -> void:
	var strength: float = 0.0
	var accent_color: Color = WARNING_COLOR
	if _final_hunt_active:
		strength = 0.65 + 0.35 * sin(_final_hunt_elapsed_seconds * TAU)
		accent_color = Color.WHITE
	elif _warning_announced:
		strength = 0.5 + 0.5 * sin(_warning_elapsed_seconds * TAU)
	_outline.width = lerpf(3.0, 7.0, strength)
	_outline.default_color = SAFE_COLOR.lerp(accent_color, strength)
	set_process(_final_hunt_active or _warning_announced)


func _play_warning() -> void:
	_warning_player.play()