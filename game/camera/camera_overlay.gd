extends Control
class_name CameraOverlay

var camera: RoomCamera
var developer: Developer
var warning_visible: bool = false
var marker_position: Vector2
var _direction: Vector2


func configure(room_camera: RoomCamera, npc: Developer) -> void:
	camera = room_camera
	developer = npc
	visible = camera.config.follow_enabled
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if camera == null or not visible:
		return
	var screen_position: Vector2 = developer.get_global_transform_with_canvas().origin
	var frame: Rect2 = camera.config.world_frame.grow(-24.0)
	warning_visible = not frame.has_point(screen_position)
	_direction = frame.get_center().direction_to(screen_position)
	var half_size: Vector2 = frame.size * 0.5
	var edge_scale: float = minf(
		half_size.x / maxf(absf(_direction.x), 0.001),
		half_size.y / maxf(absf(_direction.y), 0.001)
	)
	marker_position = frame.get_center() + _direction * edge_scale
	queue_redraw()


func _draw() -> void:
	if camera == null:
		return
	var frame: Rect2 = camera.config.world_frame
	var gutter: Color = Color("101722")
	draw_rect(Rect2(0, 0, 960, frame.position.y), gutter)
	draw_rect(Rect2(0, frame.end.y, 960, 540 - frame.end.y), gutter)
	draw_rect(Rect2(0, frame.position.y, frame.position.x, frame.size.y), gutter)
	draw_rect(Rect2(frame.end.x, frame.position.y, 960 - frame.end.x, frame.size.y), gutter)
	draw_rect(frame, Color("466075"), false, 2.0)
	if not warning_visible:
		return
	var side: Vector2 = _direction.orthogonal()
	draw_circle(marker_position, 19.0, Color("241923"))
	draw_colored_polygon(PackedVector2Array([
		marker_position + _direction * 15.0,
		marker_position - _direction * 5.0 + side * 8.0,
		marker_position - _direction * 5.0 - side * 8.0,
	]), Color("ffb45c"))
	var label_position: Vector2 = marker_position - _direction * 34.0
	label_position.x = clampf(label_position.x - 12.0, frame.position.x + 4.0, frame.end.x - 32.0)
	draw_string(ThemeDB.fallback_font, label_position + Vector2(0, 5), "DEV", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffce8c"))
