extends Control

const ART_SIZE: Vector2 = Vector2(960.0, 540.0)
const FLAKE_COUNT: int = 64
const UPDATE_INTERVAL: float = 1.0 / 30.0
const TITLE_CLEARANCE: Rect2 = Rect2(200.0, 8.0, 560.0, 120.0)

@export var winter_enabled: bool = true:
	set(value):
		winter_enabled = value
		if is_node_ready():
			visible = value
@export var snowfall_enabled: bool = true:
	set(value):
		snowfall_enabled = value
		if is_node_ready():
			_update_processing()
			queue_redraw()

var _flakes: PackedVector2Array = PackedVector2Array()
var _accumulated_delta: float = 0.0


func _ready() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1204
	_flakes.resize(FLAKE_COUNT)
	for index: int in range(FLAKE_COUNT):
		_flakes[index] = Vector2(random.randf_range(0.0, ART_SIZE.x), random.randf_range(0.0, ART_SIZE.y))
	visibility_changed.connect(_update_processing)
	resized.connect(queue_redraw)
	visible = winter_enabled
	_update_processing()


func _update_processing() -> void:
	set_process(winter_enabled and snowfall_enabled and is_visible_in_tree())
	_accumulated_delta = 0.0


func _process(delta: float) -> void:
	_accumulated_delta += delta
	if _accumulated_delta < UPDATE_INTERVAL:
		return
	# Cap visual catch-up after an inactive browser tab; no gameplay clock is used.
	var step: float = minf(_accumulated_delta, 0.1)
	_accumulated_delta = 0.0
	for index: int in range(FLAKE_COUNT):
		var flake: Vector2 = _flakes[index]
		flake.x = fposmod(flake.x + (4.0 + float(index % 3)) * step, ART_SIZE.x)
		flake.y = fposmod(flake.y + (14.0 + float(index % 5) * 4.0) * step, ART_SIZE.y)
		_flakes[index] = flake
	queue_redraw()


func _draw() -> void:
	# Match Backdrop's KEEP_ASPECT_COVERED transform, including resized windows.
	var art_scale: float = maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	var art_offset: Vector2 = (size - ART_SIZE * art_scale) * 0.5
	draw_set_transform(art_offset, 0.0, Vector2.ONE * art_scale)
	if not snowfall_enabled:
		return
	for index: int in range(_flakes.size()):
		var flake: Vector2 = _flakes[index]
		if not _is_outdoors(flake) or TITLE_CLEARANCE.has_point(flake):
			continue
		var width: float = 1.0 + float(index % 3)
		var opacity: float = 0.35 + float(index % 3) * 0.15
		draw_rect(Rect2(flake.round(), Vector2.ONE * width), Color(0.85, 0.94, 1.0, opacity))


func _is_outdoors(point: Vector2) -> bool:
	# Keep flakes in the sky and foreground, away from the faces and warm interior.
	var roof_y: float = 145.0 - point.x * 0.11
	return point.y < roof_y or point.y > 470.0
