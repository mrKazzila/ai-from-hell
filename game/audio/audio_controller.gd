extends Node
class_name AudioController

const MUSIC: AudioStream = preload("res://assets/audio/quiet_intrusion.wav")

enum Cue { INTERACTION, SABOTAGE, DETECTION, MIMIC_ENTER, MIMIC_EXIT, BERSERK, WIN, LOSS, SECRET, PUZZLED, GRUMBLE }

var settings: AudioSettingsStore = AudioSettingsStore.new()
var _music: AudioStreamPlayer
var _effects: Array[AudioStreamPlayer] = []
var _cues: Array[AudioStreamWAV] = []
var _next_voice: int = 0
var _secret_player: AudioStreamPlayer
var _unlocked: bool = false
var _reaction_player: AudioStreamPlayer
var _reaction_cooldown: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings.load_settings()
	apply_settings()
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.stream = MUSIC
	add_child(_music)
	for index: int in range(8):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"SFX"
		# Gameplay one-shots freeze with the paused Round; music continues.
		player.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(player)
		_effects.append(player)
	_secret_player = AudioStreamPlayer.new()
	_secret_player.bus = &"SFX"
	_secret_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_secret_player)
	_reaction_player = AudioStreamPlayer.new()
	_reaction_player.bus = &"SFX"
	_reaction_player.volume_db = -14.0
	_reaction_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_reaction_player)
	_cues = [
		ToneGenerator.create_phrase([520.0, 780.0]),
		ToneGenerator.create_phrase([330.0, 440.0, 660.0]),
		ToneGenerator.create_phrase([980.0, 490.0, 980.0]),
		ToneGenerator.create_phrase([880.0, 660.0, 440.0]),
		ToneGenerator.create_phrase([440.0, 660.0, 880.0]),
		ToneGenerator.create_phrase([110.0, 165.0, 220.0, 110.0]),
		ToneGenerator.create_phrase([523.25, 659.25, 783.99, 1046.5]),
		ToneGenerator.create_phrase([440.0, 349.23, 261.63, 130.81]),
		ToneGenerator.create_dial_up(),
		ToneGenerator.create_phrase([240.0, 320.0]),
		ToneGenerator.create_phrase([155.0, 120.0]),
	]

	_secret_player.stream = _cues[Cue.SECRET]


func _process(delta: float) -> void:
	if not get_tree().paused:
		_reaction_cooldown = maxf(0.0, _reaction_cooldown - delta)


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		unlock_playback()


func unlock_playback() -> void:
	if _unlocked:
		return
	_unlocked = true
	_music.play()


func set_settings(music_enabled: bool, sfx_enabled: bool) -> Error:
	unlock_playback()
	var error: Error = settings.set_settings(music_enabled, sfx_enabled)
	apply_settings()
	return error


func apply_settings() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), not settings.music_enabled)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"), not settings.sfx_enabled)
	if not settings.sfx_enabled and is_instance_valid(_reaction_player):
		_reaction_player.stop()


func play_cue(cue: Cue) -> void:
	if not _unlocked or not settings.sfx_enabled:
		return
	if cue == Cue.PUZZLED or cue == Cue.GRUMBLE:
		if _reaction_cooldown > 0.0 or get_tree().paused:
			return
		_reaction_player.stream = _cues[cue]
		_reaction_player.play()
		_reaction_cooldown = 1.5
		return
	# Mandatory feedback always preempts optional reactions; no queued stale sounds.
	_reaction_player.stop()
	_reaction_cooldown = 1.0
	if cue == Cue.SECRET:
		_secret_player.play()
		return
	var player: AudioStreamPlayer = _effects[_next_voice]
	_next_voice = (_next_voice + 1) % _effects.size()
	player.stream = _cues[cue]
	player.play()


func stop_secret_cue() -> void:
	_secret_player.stop()


func stop_round_effects() -> void:
	stop_secret_cue()
	_reaction_player.stop()
	_reaction_cooldown = 0.0
	for player: AudioStreamPlayer in _effects:
		player.stop()
