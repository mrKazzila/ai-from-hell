extends Control

const ART_SIZE: Vector2 = Vector2(960.0, 540.0)
const UPDATE_INTERVAL: float = 1.0 / 30.0
const SIGNAL_START: Vector2 = Vector2(312, 283)
const SIGNAL_END: Vector2 = Vector2(389, 292)

@export var animation_enabled: bool = true:
	set(value):
		animation_enabled = value
		if is_node_ready():
			_update_processing()
			queue_redraw()

var _elapsed: float = 0.0
var _accumulated_delta: float = 0.0
var _monitor: PackedVector2Array = PackedVector2Array([
	Vector2(397, 244), Vector2(488, 257), Vector2(484, 297), Vector2(391, 287),
])


func _ready() -> void:
	visibility_changed.connect(_update_processing)
	resized.connect(queue_redraw)
	_update_processing()


func _update_processing() -> void:
	set_process(animation_enabled and is_visible_in_tree())
	_accumulated_delta = 0.0


func _process(delta: float) -> void:
	_accumulated_delta += delta
	if _accumulated_delta < UPDATE_INTERVAL:
		return
	# Decorative time only; discard long tab-inactive catch-up.
	_elapsed = fposmod(_elapsed + minf(_accumulated_delta, 0.1), 120.0)
	_accumulated_delta = 0.0
	queue_redraw()


func _draw() -> void:
	if not animation_enabled:
		return
	var art_scale: float = maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	draw_set_transform((size - ART_SIZE * art_scale) * 0.5, 0.0, Vector2.ONE * art_scale)
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 2.2)
	draw_colored_polygon(_monitor, Color(1.0, 0.12, 0.66, 0.035 + pulse * 0.065))
	# A short scan line follows the monitor perspective; no screen-wide flashes.
	var scan: float = fposmod(_elapsed * 0.32, 1.0)
	draw_line(_monitor[0].lerp(_monitor[3], scan), _monitor[1].lerp(_monitor[2], scan),
		Color(1.0, 0.5, 0.9, 0.15), 1.0, true)
	for index: int in range(5):
		var progress: float = fposmod(_elapsed * 0.45 + float(index) / 5.0, 1.0)
		var point: Vector2 = SIGNAL_START.lerp(SIGNAL_END, progress)
		point.y -= sin(progress * PI) * 6.0
		var opacity: float = sin(progress * PI) * 0.65
		draw_rect(Rect2(point - Vector2.ONE * 3.0, Vector2.ONE * 6.0), Color(0.2, 1.0, 1.0, opacity * 0.15))
		draw_rect(Rect2(point, Vector2(2.0, 2.0)), Color(0.65, 1.0, 1.0, opacity))
	# Small LED accents keep the vacuum and possessed screen visibly alive.
	draw_circle(Vector2(463, 384), 2.0, Color(1.0, 0.15, 0.65, 0.2 + pulse * 0.5))
	draw_circle(Vector2(144, 416), 1.5, Color(0.3, 1.0, 1.0, 0.3 + pulse * 0.5))
