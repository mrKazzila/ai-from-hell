extends Node2D
## Four small floor light pools, twelve motes, one draw node below all objects.

const POOLS: Array[Rect2] = [
	Rect2(342, 42, 64, 34), Rect2(844, 172, 58, 34),
	Rect2(814, 422, 72, 36), Rect2(54, 418, 62, 32),
]
const COLORS: Array[Color] = [
	Color("8ccfe6"), Color("ffe2a8"), Color("b9c9ed"), Color("ffd3a0"),
]

var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0


func _process(delta: float) -> void:
	_elapsed = fmod(_elapsed + delta, 12.0)
	_redraw_elapsed += delta
	if _redraw_elapsed < 1.0 / 12.0:
		return
	_redraw_elapsed = 0.0
	queue_redraw()


func _draw() -> void:
	for index: int in range(POOLS.size()):
		var pool: Rect2 = POOLS[index]
		var color: Color = COLORS[index]
		for layer: int in range(3):
			color.a = 0.025
			draw_rect(pool.grow(-layer * 5.0), color)
		for mote: int in range(3):
			var phase: float = fmod(_elapsed / 12.0 + mote / 3.0 + index * 0.17, 1.0)
			color.a = sin(phase * PI) * 0.22
			var point: Vector2 = pool.position + Vector2(12 + mote * 16, pool.size.y * (1.0 - phase))
			draw_rect(Rect2(point.floor(), Vector2(1, 2)), color)
