extends Resource
class_name RoomCameraConfig

@export var follow_enabled: bool = true
@export_range(1.0, 3.0, 0.05) var magnification: float = 1.35
@export_range(1.0, 20.0, 0.5) var smoothing_speed: float = 7.0
@export var house_bounds: Rect2 = Rect2(0, 0, 960, 512)
# Logical screen area reserved for the world; the surrounding gutters contain HUD.
@export var world_frame: Rect2 = Rect2(112, 90, 688, 340)
@export var relocation_snap_distance: float = 180.0
