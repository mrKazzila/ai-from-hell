extends Control
## Original geometric portrait; expression follows the controller's snapshot.

var _tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM


func present(tier: DifficultyProfile.Tier) -> void:
	if _tier != tier:
		_tier = tier
		queue_redraw()


func _draw() -> void:
	var origin: Vector2 = Vector2(size.x * 0.5 - 40.0, 0.0)
	draw_set_transform(origin)
	var accent: Color = DeveloperEmotions.TIER_COLORS[_tier]
	draw_rect(Rect2(0, 0, 80, 88), Color("202e3b"))
	draw_rect(Rect2(8, 69, 64, 19), Color("607d98"))
	draw_rect(Rect2(32, 60, 16, 15), Color("bd8e72"))
	draw_rect(Rect2(18, 19, 44, 44), Color("e8b58c"))
	draw_rect(Rect2(14, 11, 52, 15), Color("342c36"))
	draw_rect(Rect2(14, 23, 8, 20), Color("342c36"))
	draw_rect(Rect2(58, 23, 8, 20), Color("342c36"))
	for eye_x: float in [23.0, 44.0]:
		draw_rect(Rect2(eye_x, 33, 15, 13), Color("182530"), false, 2.0)
		draw_rect(Rect2(eye_x + 6, 37, 3, 5), Color("182530"))
	draw_line(Vector2(38, 37), Vector2(44, 37), Color("182530"), 2.0)
	var slant: float = float(_tier) * 1.5
	draw_line(Vector2(23, 28), Vector2(36, 28 + slant), Color("342c36"), 3.0)
	draw_line(Vector2(45, 28 + slant), Vector2(58, 28), Color("342c36"), 3.0)
	draw_polyline(PackedVector2Array([Vector2(31, 54), Vector2(40, 57 - float(_tier) * 1.5), Vector2(49, 54)]), Color("653d42"), 2.0)
	draw_rect(Rect2(0, 85, 80, 3), accent)
