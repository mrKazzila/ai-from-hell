extends Node2D
class_name RoomAmbience
## Floor pools and festive light glows drawn below House objects.

const POOLS: Array[Rect2] = [
	Rect2(342, 42, 64, 34), Rect2(844, 172, 58, 34),
	Rect2(814, 422, 72, 36), Rect2(54, 418, 62, 32),
]
const COLORS: Array[Color] = [
	Color("8ccfe6"), Color("ffe2a8"), Color("b9c9ed"), Color("ffd3a0"),
]
const FESTIVE_LIGHT_POSITIONS: Array[Vector2] = [
	Vector2(528, 72), Vector2(558, 76), Vector2(588, 73), Vector2(618, 77),
	Vector2(648, 73), Vector2(678, 69), Vector2(278, 285), Vector2(308, 289),
	Vector2(338, 284), Vector2(368, 288), Vector2(398, 284), Vector2(428, 280),
	Vector2(893, 401), Vector2(907, 407), Vector2(889, 414), Vector2(905, 419),
	Vector2(896, 427), Vector2(913, 432), Vector2(902, 382),
	Vector2(434, 180), Vector2(516, 422), Vector2(53, 302),
]
const FESTIVE_LIGHT_COLORS: Array[Color] = [
	Color("ff778c"), Color("ffd166"), Color("7ce7f3"), Color("a5e58b"),
	Color("ff9f67"), Color("d9a8ff"), Color("ffd166"), Color("7ce7f3"),
	Color("ff778c"), Color("a5e58b"), Color("ffd166"), Color("7ce7f3"),
	Color("ff778c"), Color("7ce7f3"), Color("ffd166"), Color("ff778c"),
	Color("7ce7f3"), Color("ffd166"), Color("ffdc78"),
	Color("ffb15b"), Color("ffb15b"), Color("ffb15b"),
]

var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
var _halo: GradientTexture2D = GradientTexture2D.new()


func _ready() -> void:
	_halo.width = 64
	_halo.height = 64
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.gradient = Gradient.new()
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	_halo.gradient.add_point(0.45, Color(1, 1, 1, 0.24))


func turn_off_lights() -> void:
	visible = false
	set_process(false)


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
	_draw_festive_glows()


func _draw_festive_glows() -> void:
	for index: int in range(FESTIVE_LIGHT_POSITIONS.size()):
		var pulse: float = 0.8 + 0.2 * sin(_elapsed * TAU / 3.0 + index * 0.63)
		var radius: float = 32.0 if index >= 18 else 16.0
		var extent: Vector2 = Vector2.ONE * radius
		var bounds: Rect2 = Rect2(FESTIVE_LIGHT_POSITIONS[index] - extent, extent * 2.0)
		draw_texture_rect(_halo, bounds, false, Color(FESTIVE_LIGHT_COLORS[index], pulse))
