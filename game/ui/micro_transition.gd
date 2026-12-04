extends Node
class_name MicroTransition
## Presentation only: live controls keep their position, focus and input timing.

const DURATION: float = 0.14

var _host: Control
var _panel: Control
var _closing_echo: bool
var _was_visible: bool = false
var _tween: Tween
var _echo: Panel


static func install(host: Control, panel: Control, closing_echo: bool = true) -> MicroTransition:
	var transition: MicroTransition = MicroTransition.new()
	transition._host = host
	transition._panel = panel
	transition._closing_echo = closing_echo
	host.add_child(transition)
	host.visibility_changed.connect(transition._refresh)
	if panel != host:
		panel.visibility_changed.connect(transition._refresh)
	transition._refresh()
	return transition


func _refresh() -> void:
	if not _host.is_inside_tree():
		return
	var shown: bool = _panel.is_visible_in_tree()
	if shown == _was_visible:
		return
	_was_visible = shown
	if _tween != null:
		_tween.kill()
	_clear_echo()
	_panel.modulate.a = 1.0
	if shown:
		_panel.modulate.a = 0.82
		_tween = create_tween()
		_tween.tween_property(_panel, "modulate:a", 1.0, DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif _closing_echo and _host.get_parent() != null:
		# Only an empty frame lingers; the modal is already hidden and focus restored.
		_echo = Panel.new()
		_echo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_echo.focus_mode = Control.FOCUS_NONE
		_echo.process_mode = Node.PROCESS_MODE_ALWAYS
		_echo.top_level = true
		var frame: StyleBoxFlat = StyleBoxFlat.new()
		frame.bg_color = Color.TRANSPARENT
		frame.border_color = Color("9ccbd6")
		frame.set_border_width_all(2)
		_echo.add_theme_stylebox_override("panel", frame)
		_host.get_parent().add_child(_echo)
		_echo.position = _panel.global_position
		_echo.size = _panel.size
		_echo.scale = _panel.get_global_transform().get_scale()
		_echo.modulate.a = 0.35
		_tween = _echo.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_tween.tween_property(_echo, "modulate:a", 0.0, DURATION)
		_tween.tween_callback(_clear_echo)


func _clear_echo() -> void:
	if is_instance_valid(_echo):
		_echo.queue_free()
	_echo = null


func _exit_tree() -> void:
	if _tween != null:
		_tween.kill()
	_clear_echo()
