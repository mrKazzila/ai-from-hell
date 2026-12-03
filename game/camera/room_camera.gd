extends Camera2D
class_name RoomCamera

@export var config: RoomCameraConfig
var target: Node2D
var _previous_target: Vector2


func configure(agent: Node2D) -> void:
	target = agent
	if not config.follow_enabled:
		return
	zoom = Vector2.ONE * config.magnification
	position_smoothing_enabled = true
	position_smoothing_speed = config.smoothing_speed
	var frame: Rect2 = config.world_frame
	var bounds: Rect2 = config.house_bounds
	# The world is clipped to frame by the presentation layer. Extend camera
	# limits only beneath those opaque HUD gutters.
	limit_left = floori(bounds.position.x - frame.position.x / zoom.x)
	limit_top = floori(bounds.position.y - frame.position.y / zoom.y)
	limit_right = ceili(bounds.end.x + (960.0 - frame.end.x) / zoom.x)
	limit_bottom = ceili(bounds.end.y + (540.0 - frame.end.y) / zoom.y)
	_previous_target = target.global_position
	_update_target()
	reset_smoothing()
	force_update_scroll()


func _process(_delta: float) -> void:
	if target == null or not config.follow_enabled:
		return
	_update_target()
	if target.global_position.distance_to(_previous_target) > config.relocation_snap_distance:
		reset_smoothing()
	_previous_target = target.global_position


func _update_target() -> void:
	global_position = target.global_position - (config.world_frame.get_center() - Vector2(480, 270)) / zoom
