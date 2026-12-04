extends Control
## Original geometric portrait; expression follows the controller's snapshot.
## Identity and palette: res://assets/sprites/developer_reference.md.

const HOODIE: Color = Color("cf7138")
const HOODIE_LIGHT: Color = Color("f29a50")
const HOODIE_SHADOW: Color = Color("8d452b")
const SKIN: Color = Color("e2a577")
const HAIR: Color = Color("332735")
const INK: Color = Color("202b3b")
const SHIRT: Color = Color("252a38")
const DRAWSTRING: Color = Color("f2c076")

var _reaction: DeveloperEmotions.Reaction = DeveloperEmotions.Reaction.NONE

var _tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM


func present(tier: DifficultyProfile.Tier, reaction: DeveloperEmotions.Reaction = DeveloperEmotions.Reaction.NONE) -> void:
	if _tier != tier or _reaction != reaction:
		_reaction = reaction
		_tier = tier
		queue_redraw()


func _draw() -> void:
	var origin: Vector2 = Vector2(size.x * 0.5 - 40.0, 0.0)
	draw_set_transform(origin)
	var accent: Color = DeveloperEmotions.TIER_COLORS[_tier]
	draw_rect(Rect2(0, 0, 80, 88), Color("202e3b"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(8, 88), Vector2(8, 75), Vector2(22, 65), Vector2(58, 65), Vector2(72, 75), Vector2(72, 88)
	]), HOODIE)
	draw_rect(Rect2(22, 63, 36, 11), HOODIE_SHADOW)
	draw_rect(Rect2(28, 67, 24, 10), SHIRT)
	draw_rect(Rect2(32, 60, 16, 11), SKIN)
	draw_line(Vector2(22, 65), Vector2(34, 77), HOODIE_LIGHT, 4.0)
	draw_line(Vector2(58, 65), Vector2(46, 77), HOODIE_LIGHT, 4.0)
	draw_line(Vector2(29, 75), Vector2(29, 83), DRAWSTRING, 2.0)
	draw_line(Vector2(51, 75), Vector2(51, 83), DRAWSTRING, 2.0)
	draw_rect(Rect2(18, 19, 44, 44), SKIN)
	draw_rect(Rect2(14, 11, 52, 15), HAIR)
	draw_rect(Rect2(14, 23, 8, 20), HAIR)
	draw_rect(Rect2(58, 23, 8, 20), HAIR)
	draw_colored_polygon(PackedVector2Array([Vector2(19, 13), Vector2(25, 6), Vector2(36, 11), Vector2(48, 7), Vector2(57, 14)]), HAIR)
	for eye_x: float in [31.0, 52.0]:
		draw_circle(Vector2(eye_x, 40), 9.0, INK, false, 2.0)
	draw_line(Vector2(40, 39), Vector2(43, 39), INK, 2.0)
	draw_set_transform(origin + Vector2(40, 40))
	DeveloperEmotions.draw_expression(self, _tier, _reaction, Color("653d42"))
	draw_set_transform(origin)
	draw_rect(Rect2(0, 85, 80, 3), accent)
