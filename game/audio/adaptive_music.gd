extends AudioStreamPlayer
class_name AdaptiveMusic

const BASE: AudioStreamWAV = preload("res://assets/audio/quiet_intrusion.wav")
const SUSPICION_LAYER: AudioStreamOggVorbis = preload("res://assets/audio/quiet_suspicion.ogg")
const PANIC_LAYER: AudioStreamOggVorbis = preload("res://assets/audio/quiet_panic.ogg")
const CAPTURE_ACCENT: AudioStreamOggVorbis = preload("res://assets/audio/quiet_capture_accent.ogg")
const ESCORT_LOOP: AudioStreamOggVorbis = preload("res://assets/audio/quiet_escort.ogg")
const VICTORY_LOOP: AudioStreamOggVorbis = preload("res://assets/audio/quiet_victory.ogg")
const DEFEAT_LOOP: AudioStreamOggVorbis = preload("res://assets/audio/quiet_defeat.ogg")

const MISCHIEF := Vector3(1.0, 0.0, 0.0)
const SUSPICION := Vector3(0.90, 1.0, 0.0)
const PANIC := Vector3(0.80, 0.88, 1.0)
const STAGE_SECONDS: float = 2.0
const PANIC_SECONDS: float = 0.85
const END_SECONDS: float = 0.8
const CAPTURE_SECONDS: float = 0.45
const CAPTURE_END_SECONDS: float = 0.35
const CAPTURE_ACCENT_GAIN: float = 0.5623
const RESULT_SECONDS: float = 0.7

var _score: AudioStreamSynchronized = AudioStreamSynchronized.new()
var _gains: Vector3 = MISCHIEF
var _from: Vector3 = MISCHIEF
var _target: Vector3 = MISCHIEF
var _elapsed: float = 0.0
var _duration: float = 0.0
var _context_db: float = 0.0
var _in_round: bool = false
var _final_hunt: bool = false
var _capture_accent_player: AudioStreamPlayer
var _escort_player: AudioStreamPlayer
var _capture_active: bool = false
var _capture_mix: Vector2 = Vector2.ZERO
var _capture_from: Vector2 = Vector2.ZERO
var _capture_target: Vector2 = Vector2.ZERO
var _capture_elapsed: float = 0.0
var _capture_duration: float = 0.0
var _stop_capture_after_fade: bool = false
var _result_player: AudioStreamPlayer
var _result_active: bool = false
var _result_gain: float = 0.0
var _result_from: float = 0.0
var _result_target: float = 0.0
var _result_elapsed: float = 0.0
var _result_duration: float = 0.0
var _result_intro_remaining: float = 0.0
var _stop_result_after_fade: bool = false


func _ready() -> void:
	bus = &"Music"
	# Use the stream mixer on Web as well: the three loops share one transport.
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_score.stream_count = 3
	_score.set_sync_stream(0, BASE)
	_score.set_sync_stream(1, SUSPICION_LAYER)
	_score.set_sync_stream(2, PANIC_LAYER)
	stream = _score
	_capture_accent_player = _create_music_player(&"CaptureAccent", CAPTURE_ACCENT)
	_escort_player = _create_music_player(&"EscortMusic", ESCORT_LOOP)
	_escort_player.volume_db = -80.0
	_result_player = _create_music_player(&"ResultMusic", VICTORY_LOOP)
	_result_player.volume_db = -80.0
	_apply_gains()


func begin_round() -> void:
	if _capture_active and _result_active:
		_set_capture_mix(Vector2.ZERO, STAGE_SECONDS, true)
	else:
		_reset_capture_audio()
	_fade_result(STAGE_SECONDS)
	_in_round = true
	_final_hunt = false
	set_location(AIAgent.LocationState.IN_SANDBOX)
	_transition(MISCHIEF, STAGE_SECONDS)


func enter_menu() -> void:
	_in_round = false
	_final_hunt = false
	_context_db = 0.0
	_fade_result(STAGE_SECONDS)
	_transition(MISCHIEF, STAGE_SECONDS)
	if _capture_active:
		_set_capture_mix(Vector2.ZERO, CAPTURE_END_SECONDS, true)


func end_round() -> void:
	_in_round = false
	_transition(Vector3.ZERO, END_SECONDS)


func begin_capture() -> void:
	if not _in_round or _capture_active:
		return
	_in_round = false
	_final_hunt = false
	_context_db = 0.0
	_transition(Vector3.ZERO, CAPTURE_SECONDS)
	_capture_active = true
	_capture_mix = Vector2(0.0, 1.0)
	_capture_accent_player.stop()
	_capture_accent_player.volume_db = linear_to_db(CAPTURE_ACCENT_GAIN)
	_capture_accent_player.play()
	_escort_player.stop()
	_escort_player.volume_db = -80.0
	_escort_player.play()
	_set_capture_mix(Vector2.ONE, CAPTURE_SECONDS, false)
	_apply_capture_gains()


func finish_capture() -> void:
	if not _capture_active:
		return
	_transition(Vector3.ZERO, CAPTURE_END_SECONDS)
	_set_capture_mix(Vector2.ZERO, CAPTURE_END_SECONDS, true)


func show_result(is_victory: bool, intro_duration: float) -> void:
	var result_transition: float = CAPTURE_END_SECONDS if _capture_active else RESULT_SECONDS
	_in_round = false
	_final_hunt = false
	_context_db = 0.0
	_transition(Vector3.ZERO, result_transition)
	if _capture_active:
		_set_capture_mix(Vector2.ZERO, result_transition, true)
	var result_stream: AudioStreamOggVorbis = VICTORY_LOOP if is_victory else DEFEAT_LOOP
	if _result_active and _result_player.stream == result_stream:
		if _result_target == 0.0:
			_set_result_gain(1.0, result_transition, false)
		return
	_result_player.stop()
	_result_player.stream = result_stream
	_result_player.volume_db = -80.0
	_result_gain = 0.0
	_result_from = 0.0
	_result_target = 0.0
	_result_elapsed = 0.0
	_result_duration = 0.0
	_result_intro_remaining = maxf(intro_duration, 0.0)
	_result_active = true
	_set_result_gain(1.0, result_transition, false)


func set_anger(value: int) -> void:
	if _in_round and not _final_hunt:
		_transition(SUSPICION if value >= 50 else MISCHIEF, STAGE_SECONDS)


func begin_final_hunt() -> void:
	if _in_round:
		_final_hunt = true
		_transition(PANIC, PANIC_SECONDS)


func set_location(location: AIAgent.LocationState) -> void:
	if not _in_round:
		return
	match location:
		AIAgent.LocationState.POSSESSED:
			_context_db = -2.5
		AIAgent.LocationState.IN_SANDBOX:
			_context_db = -4.0
		_:
			_context_db = 0.0


func _transition(target: Vector3, duration: float) -> void:
	if target != _target:
		_from = _gains
		_target = target
		_elapsed = 0.0
		_duration = duration


func _process(delta: float) -> void:
	if volume_db != _context_db:
		volume_db = move_toward(volume_db, _context_db, delta * 4.0)
	if _elapsed < _duration:
		_elapsed = minf(_duration, _elapsed + delta)
		_gains = _from.lerp(_target, smoothstep(0.0, _duration, _elapsed))
		_apply_gains()
	_advance_capture_audio(delta)
	_advance_result_audio(delta)


func _create_music_player(player_name: StringName, audio_stream: AudioStreamOggVorbis) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = &"Music"
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.stream = audio_stream
	add_child(player)
	return player


func _set_capture_mix(target: Vector2, duration: float, stop_after_fade: bool) -> void:
	if target == _capture_target and _capture_duration > 0.0:
		return
	_capture_from = _capture_mix
	_capture_target = target
	_capture_elapsed = 0.0
	_capture_duration = duration
	_stop_capture_after_fade = stop_after_fade


func _advance_capture_audio(delta: float) -> void:
	if _capture_elapsed < _capture_duration:
		_capture_elapsed = minf(_capture_duration, _capture_elapsed + delta)
		_capture_mix = _capture_from.lerp(_capture_target, smoothstep(0.0, _capture_duration, _capture_elapsed))
		_apply_capture_gains()
		if _capture_elapsed >= _capture_duration and _stop_capture_after_fade:
			_capture_accent_player.stop()
			_escort_player.stop()
			_capture_active = false


func _apply_capture_gains() -> void:
	_escort_player.volume_db = linear_to_db(maxf(_capture_mix.x, 0.0001))
	_capture_accent_player.volume_db = linear_to_db(maxf(_capture_mix.y * CAPTURE_ACCENT_GAIN, 0.0001))


func _reset_capture_audio() -> void:
	_capture_accent_player.stop()
	_escort_player.stop()
	_capture_active = false
	_capture_mix = Vector2.ZERO
	_capture_from = Vector2.ZERO
	_capture_target = Vector2.ZERO
	_capture_elapsed = 0.0
	_capture_duration = 0.0
	_stop_capture_after_fade = false
	_apply_capture_gains()


func _fade_result(duration: float) -> void:
	if not _result_active:
		return
	if _result_intro_remaining > 0.0:
		_result_intro_remaining = 0.0
		_result_player.stop()
		_result_active = false
		_result_gain = 0.0
		_result_target = 0.0
		_result_duration = 0.0
		return
	_set_result_gain(0.0, duration, true)


func _set_result_gain(target: float, duration: float, stop_after_fade: bool) -> void:
	if target == _result_target and _result_duration > 0.0:
		return
	_result_from = _result_gain
	_result_target = target
	_result_elapsed = 0.0
	_result_duration = duration
	_stop_result_after_fade = stop_after_fade


func _advance_result_audio(delta: float) -> void:
	var fade_delta: float = delta
	if _result_intro_remaining > 0.0:
		if fade_delta < _result_intro_remaining:
			_result_intro_remaining -= fade_delta
			return
		fade_delta -= _result_intro_remaining
		_result_intro_remaining = 0.0
	if _result_active and not _result_player.playing:
		_result_player.play()
	if _result_elapsed >= _result_duration:
		return
	_result_elapsed = minf(_result_duration, _result_elapsed + fade_delta)
	_result_gain = lerpf(_result_from, _result_target, smoothstep(0.0, _result_duration, _result_elapsed))
	_result_player.volume_db = linear_to_db(maxf(_result_gain, 0.0001))
	if _result_elapsed >= _result_duration and _stop_result_after_fade:
		_result_player.stop()
		_result_active = false


func _apply_gains() -> void:
	for i: int in range(3):
		_score.set_sync_stream_volume(i, linear_to_db(_gains[i]))