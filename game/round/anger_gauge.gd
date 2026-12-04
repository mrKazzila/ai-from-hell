extends ProgressBar
## Thresholds come from the active balance snapshot; this node owns no rules.

var thresholds: Array[float] = []


func present_thresholds(values: Array[float]) -> void:
	if thresholds == values:
		return
	thresholds = values.duplicate()
	queue_redraw()


func _draw() -> void:
	for threshold: float in thresholds:
		var y: float = size.y * (1.0 - threshold / max_value)
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("182530"), 2.0)
		draw_rect(Rect2(2, y - 14, 19, 12), Color("152330"))
		draw_string(ThemeDB.fallback_font, Vector2(4, y - 3), "%d" % threshold, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffffff"))
