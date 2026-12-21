extends Label

var _music: AdaptiveMusic = AdaptiveMusic.new()
var _stage: int = -1


func _ready() -> void:
	add_child(_music)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var stage: int = (event as InputEventKey).keycode - KEY_0
	if stage < 0 or stage > 3 or stage == _stage:
		return
	if not _music.playing:
		_music.play()
	if _stage < 1 or _stage == 3:
		_music.begin_round()
		_music.set_location(AIAgent.LocationState.FREE)
	_stage = stage
	match stage:
		0:
			_music.end_round()
		1, 2:
			_music.set_anger(0 if stage == 1 else 50)
		3:
			_music.begin_final_hunt()