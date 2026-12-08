extends Node2D
class_name DeveloperEmotions
## Presentation only. Advanced by Developer's existing, pausable game step.

enum Reaction { NONE, SABOTAGE, MALFUNCTION, LOST_AI, DETECTED, TIER_UP, BERSERK }

const REACTION_SECONDS: float = 0.9
const TIER_COLORS: Array[Color] = [
	Color("9de0c1"), Color("ffd166"), Color("ffa94d"), Color("ff735c"), Color("ff3355")
]
const TIER_NAMES: Array[String] = ["CALM", "ANNOYED", "SUSPICIOUS", "FURIOUS", "BERSERK"]

var tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM
var reaction: Reaction = Reaction.NONE
var activity: DeveloperBrain.Activity = DeveloperBrain.Activity.NONE
var _sip_seconds: float = 0.0
var _remaining_seconds: float = 0.0


func set_tier(value: DifficultyProfile.Tier) -> void:
	var increased: bool = value > tier
	tier = value
	if increased:
		react(Reaction.BERSERK if tier == DifficultyProfile.Tier.BERSERK else Reaction.TIER_UP)
	queue_redraw()


func react(value: Reaction) -> void:
	# Keep the threshold announcement visible if discovery occurs in the same step.
	if reaction == Reaction.BERSERK and _remaining_seconds > 0.0:
		return
	reaction = value
	_remaining_seconds = REACTION_SECONDS
	queue_redraw()


func set_activity(value: DeveloperBrain.Activity) -> void:
	if activity == value:
		return
	activity = value
	_sip_seconds = 1.4 if value == DeveloperBrain.Activity.COFFEE_BREAK else 0.0
	queue_redraw()


func advance(delta: float) -> void:
	if _sip_seconds > 0.0:
		var before: int = ceili(_sip_seconds * 4.0)
		_sip_seconds = maxf(0.0, _sip_seconds - maxf(delta, 0.0))
		if before != ceili(_sip_seconds * 4.0):
			queue_redraw()
	if reaction == Reaction.NONE:
		return
	var previous_frame: int = ceili(_remaining_seconds * 12.0)
	_remaining_seconds = maxf(0.0, _remaining_seconds - maxf(delta, 0.0))
	if _remaining_seconds <= 0.0:
		reaction = Reaction.NONE
	if previous_frame != ceili(_remaining_seconds * 12.0):
		queue_redraw()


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
	var color: Color = TIER_COLORS[tier]
	var lift: float = -2.0 if reaction != Reaction.NONE and fmod(_remaining_seconds, 0.25) > 0.125 else 0.0
	draw_set_transform(Vector2(0, lift))
	draw_rect(Rect2(-15, -43, 30, 25), Color("18202fee"))
	draw_rect(Rect2(-15, -43, 30, 25), color, false, 1.0)
	draw_set_transform(Vector2(0, -32 + lift), 0.0, Vector2.ONE * 0.55)
	draw_expression(self, tier, reaction, color)
	draw_set_transform(Vector2(0, lift))
	var caption: String = get_caption() if reaction != Reaction.NONE else TIER_NAMES[tier]
	var font: Font = ThemeDB.fallback_font
	if activity != DeveloperBrain.Activity.NONE and reaction == Reaction.NONE:
		match activity:
			DeveloperBrain.Activity.COFFEE_BREAK:
				var hand_y: float = 2 if _sip_seconds > 0.4 else 6
				draw_rect(Rect2(7, hand_y, 7, 6), Color("f5dabd"))
				draw_rect(Rect2(14, hand_y + 1, 3, 3), Color("f5dabd"), false, 1)
				draw_line(Vector2(8, hand_y), Vector2(13, hand_y), Color("644030"), 1)
			DeveloperBrain.Activity.TV_BREAK:
				draw_circle(Vector2(11, -9), 2.5, color)
				draw_line(Vector2(13, -9), Vector2(13, -17), color, 2)
				draw_line(Vector2(13, -17), Vector2(17, -15), color, 2)
			DeveloperBrain.Activity.THINKING:
				for x: int in range(3):
					draw_circle(Vector2(8 + x * 4, -13), 1.4, color)
	var width: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(-width * 0.5, -47), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
