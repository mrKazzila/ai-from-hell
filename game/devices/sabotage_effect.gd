extends Node2D
class_name SabotageEffect

const FRAME_SIZE: Vector2 = Vector2(32.0, 32.0)

var _effect_id: StringName = &""
var _disco_active: bool = false
var _elapsed: float = 0.0
var _visual_frame: int = 0
var _activation_tween: Tween

@onready var _icon: Sprite2D = $EffectIcon


func _ready() -> void:
	_icon.visible = false
	_icon.show_behind_parent = true
	set_process(false)


func deactivate() -> void:
	if _activation_tween != null:
		_activation_tween.kill()
	set_process(false)
	_icon.position = Vector2.ZERO
	_disco_active = false
	_icon.visible = false
	_effect_id = &""
	queue_redraw()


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

	_effect_id = effect_id
	_elapsed = 0.0
	_visual_frame = 0
	_icon.position = Vector2.ZERO
	set_process(true)
	_disco_active = effect_id == &"disco_lights"
	_icon.region_rect = Rect2(frame_position, FRAME_SIZE)
	_icon.visible = true
	_icon.scale = Vector2.ONE
	_icon.modulate = Color(1.5, 1.5, 1.5, 1.0)
	if _activation_tween != null:
		_activation_tween.kill()
	_activation_tween = create_tween()
	_activation_tween.set_parallel()
	_activation_tween.tween_property(_icon, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_activation_tween.tween_property(_icon, "modulate", Color.WHITE, 0.32)
	queue_redraw()
	return true


func _process(delta: float) -> void:
	_elapsed += delta
	var frame: int = int(_elapsed * 8.0)
	if frame == _visual_frame:
		return
	_visual_frame = frame
	if _disco_active:
		_icon.modulate = Color.from_hsv(fmod(_elapsed * 0.35, 1.0), 0.55, 1.0)
	queue_redraw()


func body_offset() -> Vector2:
	if _effect_id in [&"volume_maxed", &"vacuum_rampage", &"alarm_midnight"]:
		# One-pixel presentation movement; never move the interaction or collision body.
		if _elapsed < 0.6 or _visual_frame % 24 < 3:
			return Vector2(1 if _visual_frame % 2 == 0 else -1, 0)
	return Vector2.ZERO


func _draw() -> void:
	var burst: bool = _elapsed < 0.6
	var pulse: bool = burst or _visual_frame % 24 < 4
	match _effect_id:
		&"coffee_overflow":
			draw_rect(Rect2(-1, 4, 2, 8), Color("b47743"))
			if pulse:
				draw_rect(Rect2(4, 8 + _visual_frame % 3, 2, 3), Color("e2ad64"))
		&"volume_maxed", &"alarm_midnight":
			if pulse:
				var radius: int = 10 + (_visual_frame % 3) * 2
				var ink: Color = Color("d9a1d9") if _effect_id == &"volume_maxed" else Color("ffc083")
				for side: int in [-1, 1]:
					draw_rect(Rect2(side * radius, -5, 1, 9), ink)
					draw_rect(Rect2(side * (radius - 1), -7, 1, 2), ink)
					draw_rect(Rect2(side * (radius - 1), 4, 1, 2), ink)
		&"build_broken":
			if burst:
				draw_rect(Rect2(-9, -7 + _visual_frame % 4 * 2, 18, 1), Color("e890a0"))
		&"database_dropped":
			if pulse:
				draw_rect(Rect2(-5, 7, 3, 2), Color("ffd2b1"))
		&"tv_haunted":
			if pulse:
				draw_rect(Rect2(-10, -5 + _visual_frame % 3 * 2, 20, 1), Color("e2d9e3"))

		&"dial_up":
			# Fault LEDs and tiny interrupted transmissions stay attached to the router.
			if pulse:
				var step: int = _visual_frame % 3
				var ink: Color = Color("ed83bf")
				for antenna_x: int in [-7, 7]:
					draw_rect(Rect2(antenna_x - 2, -13 - step, 5, 1), ink)
					draw_rect(Rect2(antenna_x - 3, -12 - step, 1, 2), ink)
					draw_rect(Rect2(antenna_x + 3, -12 - step, 1, 2), ink)
				var led: int = _visual_frame % 3
				draw_rect(Rect2(-8 + led * 5, 1, 3, 2), Color("ffd2b1"))
