extends Node2D
class_name SabotageEffect

const FRAME_SIZE: Vector2 = Vector2(32.0, 32.0)

var _disco_active: bool = false
var _elapsed: float = 0.0
var _visual_frame: int = 0
var _activation_tween: Tween

@onready var _icon: Sprite2D = $EffectIcon


func _ready() -> void:
	_icon.visible = false
	set_process(false)


func deactivate() -> void:
	if _activation_tween != null:
		_activation_tween.kill()
	set_process(false)
	_icon.position = Vector2.ZERO
	_disco_active = false
	_icon.visible = false


func activate(effect_id: StringName) -> bool:
	var frame_position: Vector2
	match effect_id:
		&"database_dropped":
			frame_position = Vector2(0.0, 0.0)
		&"disco_lights":
			frame_position = Vector2(32.0, 0.0)
		&"dial_up":
			frame_position = Vector2(0.0, 64.0)
		&"build_broken":
			frame_position = Vector2(64.0, 0.0)
		&"coffee_overflow":
			frame_position = Vector2(96.0, 0.0)
		&"volume_maxed":
			frame_position = Vector2(0.0, 32.0)
		&"vacuum_rampage":
			frame_position = Vector2(32.0, 32.0)
		&"tv_haunted":
			frame_position = Vector2(64.0, 32.0)
		&"alarm_midnight":
			frame_position = Vector2(96.0, 32.0)
		_:
			return false

	_elapsed = 0.0
	_visual_frame = 0
	_icon.position = Vector2.ZERO
	set_process(true)
	_disco_active = effect_id == &"disco_lights"
	_icon.region_rect = Rect2(frame_position, FRAME_SIZE)
	_icon.visible = true
	_icon.scale = Vector2(1.35, 1.35)
	_icon.modulate = Color(1.5, 1.5, 1.5, 1.0)
	if _activation_tween != null:
		_activation_tween.kill()
	_activation_tween = create_tween()
	_activation_tween.set_parallel()
	_activation_tween.tween_property(_icon, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_activation_tween.tween_property(_icon, "modulate", Color.WHITE, 0.32)
	return true


func _process(delta: float) -> void:
	_elapsed += delta
	var frame: int = int(_elapsed * 8.0)
	if frame == _visual_frame:
		return
	_visual_frame = frame
	# The persistent icon only moves while a confirmed sabotage still needs repair.
	_icon.position.y = -1.0 if frame % 8 < 4 else 0.0
	if _disco_active:
		_icon.modulate = Color.from_hsv(fmod(_elapsed * 0.35, 1.0), 0.55, 1.0)
