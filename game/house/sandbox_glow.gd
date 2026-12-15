extends Node2D
class_name SandboxGlow

@export var sandbox: Sandbox
@export var outline: Line2D

var _agent: AIAgent
var _redraw_elapsed: float = 0.0
var _elapsed_seconds: float = 0.0


func configure_agent(agent: AIAgent) -> void:
	_agent = agent
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed_seconds = fmod(_elapsed_seconds + delta, 4.0)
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
	var accent: Color = outline.default_color
	var rim: PackedVector2Array = outline.points
	for width: float in [36.0, 26.0, 18.0]:
		draw_polyline(rim, Color(accent, 0.07 * strength), width)
	draw_set_transform(Vector2(0, 4))
	draw_colored_polygon(rim, Color("101928"))
	draw_polyline(rim, Color("101928"), 14)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(rim, Color("10293d"))
	draw_polyline(rim, Color("172337"), 13)
	draw_polyline(rim, Color("506980"), 9)
	draw_polyline(rim, Color("152939"), 6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.78, 0.74))
	draw_polyline(rim, Color(accent, 0.52 * strength), 2)
	draw_set_transform(Vector2.ZERO)
	for x: int in [-6, -1, 4]:
		draw_rect(Rect2(x, 24, 3, 2), accent)
	for side: float in [-1.0, 1.0]:
		var x: float = side * 36.0
		draw_rect(Rect2(x - 4, -8, 8, 16), Color("142236"))
		draw_rect(Rect2(x - 2, -5, 4, 10), accent.lightened(0.4))
		draw_circle(Vector2(x, 0), 9, Color(accent, 0.22 * strength))
	if _agent != null and _agent.is_in_sandbox():
		_draw_agent_projection(to_local(_agent.global_position), accent, strength)


func _draw_agent_projection(origin: Vector2, accent: Color, strength: float) -> void:
	for radius: int in [30, 24, 18]:
		draw_circle(origin, radius, Color(accent, 0.18 * strength))
	for y: int in range(-20, 13, 3):
		var intensity: float = 0.3 + 0.2 * sin(y * 0.3 + _elapsed_seconds * PI)
		draw_rect(Rect2(origin + Vector2(-17, y), Vector2(34, 1)), Color(accent, intensity * strength))
