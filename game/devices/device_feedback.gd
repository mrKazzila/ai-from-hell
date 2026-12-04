extends Node2D
class_name DeviceFeedback

# Presentation only; Device supplies confirmed state. No gameplay timers or signals.
var _device: Device
var _elapsed: float = 0.0
var _frame: int = 0
var _completion_remaining: float = 0.0


func configure(device: Device) -> void:
	_device = device


func advance(delta: float) -> void:
	_elapsed += delta
	_completion_remaining = maxf(0.0, _completion_remaining - delta)
	var frame: int = int(_elapsed * 10.0)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func show_completion() -> void:
	_completion_remaining = 0.6
	queue_redraw()


func _draw() -> void:
	if _device == null:
		return
	# Existing Mimic overlays and secret brackets retain their exclusive meaning.
	if not _device.is_mimic_occupied() and not _device.is_secret_available():
		var broken: bool = _device.needs_repair()
		match _device.target_id:
			&"router":
				for index: int in range(3):
					var lit: bool = (_frame / 5 + index) % 4 != 0
					draw_rect(Rect2(-8 + index * 5, 1, 3, 2), Color("738d7a") if lit and not broken else Color("34433f"))
			&"server":
				for index: int in range(2):
					var lit: bool = (_frame / 4 + index) % 3 == 0
					var color: Color = Color("d5a064") if broken else Color("7aa89d")
					draw_rect(Rect2(-4, -5 + index * 7, 3 if broken else 2, 2), color if lit else Color("293842"))
			&"television":
				draw_rect(Rect2(-10, -6, 20, 9), Color("21384d"))
				if broken:
					for index: int in range(3):
						draw_rect(Rect2(-9 + (_frame + index * 3) % 5, -5 + index * 3, 12, 1), Color("a9b5c7"))
				else:
					draw_rect(Rect2(-8 + (_frame / 10) % 3, -4, 6, 3), Color("648a96"))
					draw_rect(Rect2(1, -3, 7, 4), Color("a39177"))
	if _completion_remaining > 0.0:
		var distance: float = 17.0 + floorf((0.6 - _completion_remaining) * 8.0)
		var color: Color = Color(0.65, 0.94, 1.0, _completion_remaining / 0.6)
		for direction: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner: Vector2 = direction * distance
			draw_line(corner, corner - Vector2(direction.x * 5, 0), color, 2.0)
			draw_line(corner, corner - Vector2(0, direction.y * 5), color, 2.0)
