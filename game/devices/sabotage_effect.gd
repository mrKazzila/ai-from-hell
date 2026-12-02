extends Node2D
class_name SabotageEffect

const FRAME_SIZE: Vector2 = Vector2(32.0, 32.0)

@onready var _icon: Sprite2D = $EffectIcon


func _ready() -> void:
	_icon.visible = false


func deactivate() -> void:
	_icon.visible = false


func activate(effect_id: StringName) -> bool:
	var frame_position: Vector2
	match effect_id:
		&"database_dropped":
			frame_position = Vector2(0.0, 0.0)
		&"logs_deleted":
			frame_position = Vector2(32.0, 0.0)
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

	_icon.region_rect = Rect2(frame_position, FRAME_SIZE)
	_icon.visible = true
	_icon.scale = Vector2(1.35, 1.35)
	_icon.modulate = Color(1.5, 1.5, 1.5, 1.0)
	var activation_tween: Tween = create_tween()
	activation_tween.set_parallel()
	activation_tween.tween_property(_icon, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	activation_tween.tween_property(_icon, "modulate", Color.WHITE, 0.32)
	return true
