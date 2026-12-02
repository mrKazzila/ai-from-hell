extends Node2D
class_name DeveloperEmotions

enum Reaction { NONE, SABOTAGE, MALFUNCTION, LOST_AI }

const REACTION_SECONDS: float = 0.9
const TIER_COLORS: Array[Color] = [
	Color("9de0c1"), Color("ffd166"), Color("ffa94d"), Color("ff735c"), Color("ff3355")
]
const TIER_NAMES: Array[String] = ["CALM", "ANNOYED", "SUSPICIOUS", "FURIOUS", "BERSERK"]

var tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM
var reaction: Reaction = Reaction.NONE
var _remaining_seconds: float = 0.0


func set_tier(value: DifficultyProfile.Tier) -> void:
	tier = value
	queue_redraw()


func react(value: Reaction) -> void:
	reaction = value
	_remaining_seconds = REACTION_SECONDS
	queue_redraw()


func advance(delta: float) -> void:
	if reaction == Reaction.NONE:
		return
	_remaining_seconds = maxf(0.0, _remaining_seconds - maxf(delta, 0.0))
	if _remaining_seconds <= 0.0:
		reaction = Reaction.NONE
		queue_redraw()


func _draw() -> void:
	var color: Color = TIER_COLORS[tier]
	draw_style_box(_bubble_style(), Rect2(-14.0, -41.0, 28.0, 22.0))
	draw_circle(Vector2(-5.0, -32.0), 1.5, color)
	draw_circle(Vector2(5.0, -32.0), 1.5, color)
	var brow_slant: float = float(tier) * 0.8
	draw_line(Vector2(-9.0, -37.0), Vector2(-2.0, -37.0 + brow_slant), color, 2.0)
	draw_line(Vector2(2.0, -37.0 + brow_slant), Vector2(9.0, -37.0), color, 2.0)
	var mouth_y: float = -25.0
	var bend: float = 2.0 - float(tier)
	draw_polyline(PackedVector2Array([
		Vector2(-6.0, mouth_y), Vector2(0.0, mouth_y + bend), Vector2(6.0, mouth_y)
	]), color, 2.0)
	var caption: String = TIER_NAMES[tier]
	match reaction:
		Reaction.SABOTAGE:
			caption = "WHAT?!"
		Reaction.MALFUNCTION:
			caption = "BROKEN!"
		Reaction.LOST_AI:
			caption = "WHERE?!"
	draw_string(ThemeDB.fallback_font, Vector2(-22.0, -45.0), caption,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, color)


func _bubble_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("18202fee")
	style.set_corner_radius_all(3)
	return style
