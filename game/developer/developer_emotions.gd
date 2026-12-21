extends Node2D
class_name DeveloperEmotions
## Presentation only. Advanced by Developer's existing, pausable game step.

enum Reaction { NONE, SABOTAGE, MALFUNCTION, LOST_AI, DETECTED, TIER_UP, BERSERK }
enum Icon { NONE, ANNOYED, SUSPICIOUS, FURIOUS, BERSERK, SHOCK, QUESTION, ALERT, CHASE, THINKING, COFFEE, TV, MUSIC }

const REACTION_SECONDS: float = 0.9
const POP_SECONDS: float = 0.14
const FADE_SECONDS: float = 0.18
const TIER_COLORS: Array[Color] = [
	Color("9de0c1"), Color("ffd166"), Color("ffa94d"), Color("ff735c"), Color("ff3355")
]
const TIER_NAMES: Array[String] = ["CALM", "ANNOYED", "SUSPICIOUS", "FURIOUS", "BERSERK"]

var tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM
var reaction: Reaction = Reaction.NONE
var activity: DeveloperBrain.Activity = DeveloperBrain.Activity.NONE
var state: DeveloperBrain.State = DeveloperBrain.State.WORK
var activity_device_id: StringName
var screen_frame: Rect2 = Rect2(112, 90, 688, 340)
var _sip_seconds: float = 0.0
var _remaining_seconds: float = 0.0
var _shown_icon: Icon = Icon.NONE
var _age: float = 0.0
var _fade: float = 0.0
var _pulse: float = 0.0
var _thought_visible: bool = false
var _enabled: bool = true
var _encounter_warning: bool = false
var _encounter_threat: bool = false


func reset() -> void:
	tier = DifficultyProfile.Tier.CALM
	reaction = Reaction.NONE
	activity = DeveloperBrain.Activity.NONE
	state = DeveloperBrain.State.WORK
	activity_device_id = &""
	_remaining_seconds = 0.0
	_sip_seconds = 0.0
	_shown_icon = Icon.NONE
	_age = 0.0
	_fade = 0.0
	_pulse = 0.0
	_thought_visible = false
	_enabled = true
	_encounter_warning = false
	_encounter_threat = false
	self_modulate.a = 1.0
	queue_redraw()


func set_tier(value: DifficultyProfile.Tier) -> void:
	var increased: bool = value > tier
	tier = value
	if increased:
		react(Reaction.BERSERK if tier == DifficultyProfile.Tier.BERSERK else Reaction.TIER_UP)
	_refresh_icon()


func react(value: Reaction) -> void:
	# Keep the threshold announcement visible if discovery occurs in the same step.
	if reaction == Reaction.BERSERK and _remaining_seconds > 0.0:
		return
	reaction = value
	_remaining_seconds = REACTION_SECONDS
	_refresh_icon()


func set_activity(value: DeveloperBrain.Activity) -> void:
	if activity == value:
		return
	activity = value
	_sip_seconds = 1.4 if value == DeveloperBrain.Activity.COFFEE_BREAK else 0.0
	_refresh_icon()


func set_context(value: DeveloperBrain.State, device_id: StringName) -> void:
	if state == value and activity_device_id == device_id:
		return
	state = value
	activity_device_id = device_id
	_refresh_icon()


func set_thought_visible(value: bool) -> void:
	if _thought_visible == value:
		return
	_thought_visible = value
	_refresh_icon()


func set_enabled(value: bool) -> void:
	if _enabled == value:
		return
	_enabled = value
	_refresh_icon()


func set_encounter_status(warning: bool, threat: bool) -> void:
	if _encounter_warning == warning and _encounter_threat == threat:
		return
	_encounter_warning = warning
	_encounter_threat = threat
	_refresh_icon()


func set_screen_frame(value: Rect2) -> void:
	if screen_frame == value:
		return
	screen_frame = value
	queue_redraw()


func advance(delta: float) -> void:
	if _sip_seconds > 0.0:
		var before: int = ceili(_sip_seconds * 4.0)
		_sip_seconds = maxf(0.0, _sip_seconds - maxf(delta, 0.0))
		if before != ceili(_sip_seconds * 4.0):
			queue_redraw()
	if _shown_icon != Icon.NONE:
		_age += maxf(delta, 0.0)
		if _fade > 0.0:
			_fade = maxf(0.0, _fade - maxf(delta, 0.0))
			self_modulate.a = _fade / FADE_SECONDS
			if _fade <= 0.0:
				_shown_icon = Icon.NONE
				self_modulate.a = 1.0
		else:
			self_modulate.a = 1.0
		if _is_dangerous(_shown_icon):
			_pulse = fposmod(_pulse + maxf(delta, 0.0), 0.8)
		queue_redraw()
	if reaction != Reaction.NONE:
		_remaining_seconds = maxf(0.0, _remaining_seconds - maxf(delta, 0.0))
		if _remaining_seconds <= 0.0:
			reaction = Reaction.NONE
			_refresh_icon()


func get_icon() -> Icon:
	if not _enabled or state == DeveloperBrain.State.CAPTURE:
		return Icon.NONE
	if _encounter_warning:
		return Icon.QUESTION
	if _encounter_threat:
		return Icon.CHASE
	if state == DeveloperBrain.State.CHASE:
		return Icon.CHASE
	if tier == DifficultyProfile.Tier.BERSERK:
		return Icon.BERSERK
	if reaction == Reaction.DETECTED:
		return Icon.CHASE
	if reaction == Reaction.LOST_AI:
		return Icon.QUESTION
	if state == DeveloperBrain.State.INVESTIGATE or state == DeveloperBrain.State.INSPECT or state == DeveloperBrain.State.REPAIR:
		return Icon.ALERT
	if reaction == Reaction.SABOTAGE:
		return Icon.SHOCK
	if reaction == Reaction.MALFUNCTION or reaction == Reaction.TIER_UP or reaction == Reaction.BERSERK:
		return Icon.FURIOUS
	if _thought_visible:
		return Icon.NONE
	match activity:
		DeveloperBrain.Activity.THINKING: return Icon.THINKING
		DeveloperBrain.Activity.COFFEE_BREAK: return Icon.COFFEE
		DeveloperBrain.Activity.TV_BREAK:
			return Icon.MUSIC if activity_device_id == &"smart_speaker" else Icon.TV
	match tier:
		DifficultyProfile.Tier.ANNOYED: return Icon.ANNOYED
		DifficultyProfile.Tier.SUSPICIOUS: return Icon.SUSPICIOUS
		DifficultyProfile.Tier.FURIOUS: return Icon.FURIOUS
	return Icon.NONE


func _refresh_icon() -> void:
	var wanted: Icon = get_icon()
	if wanted == _shown_icon and _fade <= 0.0:
		return
	if wanted == Icon.NONE:
		if not _enabled or _thought_visible or state == DeveloperBrain.State.CAPTURE:
			_shown_icon = Icon.NONE
			_fade = 0.0
			self_modulate.a = 1.0
		elif _shown_icon != Icon.NONE and _fade <= 0.0:
			_fade = FADE_SECONDS
	else:
		_shown_icon = wanted
		_age = 0.0
		_fade = 0.0
		_pulse = 0.0
		self_modulate.a = 1.0
	queue_redraw()


static func _is_dangerous(icon: Icon) -> bool:
	return icon == Icon.CHASE or icon == Icon.BERSERK


func get_caption() -> String:
	return reaction_caption(reaction)


static func reaction_caption(value: Reaction) -> String:
	match value:
		Reaction.SABOTAGE: return "WHAT?!"
		Reaction.MALFUNCTION: return "BROKEN!"
		Reaction.LOST_AI: return "WHERE?!"
		Reaction.DETECTED: return "FOUND YOU!"
		Reaction.TIER_UP: return "ENOUGH!"
		Reaction.BERSERK: return "BERSERK!"
	return ""


static func draw_expression(canvas: CanvasItem, level: DifficultyProfile.Tier, event: Reaction, ink: Color) -> void:
	# Both faces use these same local coordinates, scaled by the caller.
	var startled: bool = event == Reaction.DETECTED or event == Reaction.SABOTAGE
	var searching: bool = event == Reaction.LOST_AI
	var slant: float = float(level) * 1.5
	if startled:
		slant = -3.0
	canvas.draw_line(Vector2(-17, -12), Vector2(-4, -12 + slant), ink, 2.0)
	canvas.draw_line(Vector2(5, -12 + ( -3.0 if searching else slant)), Vector2(18, -12), ink, 2.0)
	for eye_x: float in [-9.0, 12.0]:
		canvas.draw_circle(Vector2(eye_x, 0), 2.5 if startled else 2.0, ink)
	if startled:
		canvas.draw_circle(Vector2(0, 14), 4.0, ink, false, 2.0)
	elif level == DifficultyProfile.Tier.BERSERK or event == Reaction.TIER_UP or event == Reaction.MALFUNCTION:
		canvas.draw_rect(Rect2(-9, 11, 18, 6), ink, false, 2.0)
		canvas.draw_line(Vector2(-8, 14), Vector2(8, 14), ink, 1.0)
	else:
		canvas.draw_polyline(PackedVector2Array([Vector2(-9, 14), Vector2(0, 17 - float(level) * 1.5), Vector2(9, 14)]), ink, 2.0)


func _draw() -> void:
	if _shown_icon == Icon.NONE:
		return
	var transform_to_screen: Transform2D = get_global_transform_with_canvas()
	var zoom: float = maxf(transform_to_screen.get_scale().x, 0.01)
	var bounds: Rect2 = screen_frame.grow(-4.0)
	var anchor: Vector2 = transform_to_screen.origin
	if not screen_frame.grow(10.0).has_point(anchor):
		return
	var extent: float = 10.0 if _shown_icon == Icon.BERSERK else 8.0
	var center: Vector2 = Vector2(
		clampf(anchor.x, bounds.position.x + extent * zoom, bounds.end.x - extent * zoom),
		anchor.y - 25.0 * zoom
	)
	if center.y - extent * zoom < bounds.position.y:
		center.y = anchor.y + 25.0 * zoom
	center.y = clampf(center.y, bounds.position.y + extent * zoom, bounds.end.y - extent * zoom)
	var local_center: Vector2 = transform_to_screen.affine_inverse() * center
	var pop_scale: float = lerpf(0.88, 1.0, minf(_age / POP_SECONDS, 1.0))
	var bounce: float = -1.0 if _age < 0.24 and _age >= 0.12 else 0.0
	if _is_dangerous(_shown_icon) and _pulse < 0.4:
		bounce -= 1.0
	draw_set_transform(local_center + Vector2(0, bounce), 0.0, Vector2.ONE * pop_scale * 1.15)
	_draw_icon(_shown_icon)


func _pixel(x: int, y: int, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)


func _draw_icon(icon: Icon) -> void:
	var amber: Color = Color("f2c076")
	var orange: Color = Color("f29a50")
	var red: Color = Color("ff3355")
	var cream: Color = Color("f6dfb0")
	var shadow: Color = Color("653d42")
	match icon:
		Icon.SUSPICIOUS, Icon.QUESTION:
			_pixel(-4, -6, 7, 2, shadow)
			_pixel(-3, -7, 6, 2, amber)
			_pixel(2, -5, 2, 3, amber)
			_pixel(-1, -2, 4, 2, amber)
			_pixel(-1, 0, 2, 2, amber)
			_pixel(-1, 4, 2, 2, cream)
		Icon.ALERT, Icon.CHASE:
			var color: Color = red if icon == Icon.CHASE else amber
			_pixel(-2, -7, 5, 10, shadow)
			_pixel(-1, -7, 3, 9, color)
			_pixel(-1, 4, 3, 3, color)
		Icon.THINKING:
			for x: int in [-5, -1, 3]:
				_pixel(x, 1, 2, 2, amber)
		Icon.COFFEE:
			_pixel(-5, -3, 9, 7, Color("cf7138"))
			_pixel(-5, -4, 9, 2, cream)
			_pixel(4, -2, 2, 5, amber)
			_pixel(-2, -7, 1, 2, amber)
			_pixel(1, -8, 1, 3, amber)
		Icon.TV:
			_pixel(-6, -5, 12, 9, shadow)
			_pixel(-5, -4, 10, 7, orange)
			_pixel(-3, -2, 6, 3, cream)
			_pixel(-2, 4, 4, 2, amber)
		Icon.MUSIC:
			_pixel(1, -6, 2, 8, amber)
			_pixel(3, -6, 4, 2, amber)
			_pixel(-3, 1, 5, 3, orange)
			_pixel(-5, 3, 4, 2, orange)
		Icon.ANNOYED:
			_pixel(-6, -4, 3, 2, orange)
			_pixel(-3, -2, 3, 2, orange)
			_pixel(0, -4, 3, 2, orange)
			_pixel(3, -2, 3, 2, orange)
			_pixel(-4, 2, 8, 2, amber)
		Icon.FURIOUS, Icon.BERSERK:
			var color: Color = red if icon == Icon.BERSERK else orange
			var arm: int = 7 if icon == Icon.BERSERK else 5
			_pixel(-1, -arm, 2, arm - 2, color)
			_pixel(-1, 2, 2, arm - 2, color)
			_pixel(-arm, -1, arm - 2, 2, color)
			_pixel(2, -1, arm - 2, 2, color)
			_pixel(-3, -3, 6, 6, color)
			_pixel(-1, -1, 2, 2, cream)
		Icon.SHOCK:
			_pixel(-1, -6, 2, 4, cream)
			_pixel(-1, 2, 2, 4, cream)
			_pixel(-6, -1, 4, 2, amber)
			_pixel(2, -1, 4, 2, amber)
			_pixel(-2, -2, 4, 4, orange)
