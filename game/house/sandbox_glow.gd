extends Node2D
## Read-only floor halo. Cage bars and actors are drawn above it.

@export var sandbox: Sandbox
@export var outline: Line2D

var _redraw_elapsed: float = 0.0


func _process(delta: float) -> void:
	_redraw_elapsed += delta
	if _redraw_elapsed < 1.0 / 12.0:
		return
	_redraw_elapsed = 0.0
	queue_redraw()


func _draw() -> void:
	if sandbox == null or outline == null:
		return
	var available: bool = sandbox.can_enter(false)
	var pulse: float = clampf((outline.width - 3.0) / 4.0, 0.0, 1.0)
	var strength: float = 0.4 if not available else (1.0 if sandbox.is_visit_active() else 0.7)
	strength = maxf(strength, pulse)
	for layer: int in range(3):
		var spread: float = 4.0 + layer * 4.0
		var color: Color = outline.default_color
		color.a = (0.12 - layer * 0.03) * strength
		draw_rect(Rect2(-48, -32, 96, 64).grow(spread), color, false, 4.0)
	# Separated corner pads remain recognizable without relying on hue.
	for side: float in [-1.0, 1.0]:
		var color: Color = outline.default_color
		color.a = 0.35 * strength
		draw_rect(Rect2(side * 40.0 - 6.0, 34.0, 12.0, 2.0), color)
