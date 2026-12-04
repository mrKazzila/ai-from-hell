extends PanelContainer
class_name DeviceCaption

var target: InteractionTarget
var camera: RoomCamera
var agent: AIAgent
var developer: Developer
var _title: Label
var _actions: Label
var _status: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("152431f5")
	style.border_color = Color("689ca4")
	style.set_border_width_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	add_theme_stylebox_override("panel", style)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 2)
	add_child(rows)
	_title = _add_label(rows, 11, Color("bce8e7"))
	_actions = _add_label(rows, 10, Color("f0eee3"))
	_status = _add_label(rows, 10, Color("ffd166"))
	hide()


func _add_label(rows: VBoxContainer, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	rows.add_child(label)
	return label


func present(selected: InteractionTarget, interaction: String, mimic: String) -> void:
	if target != selected:
		if is_instance_valid(target) and target is Device:
			(target as Device).set_context_visible(false)
		target = selected
		if target is Device:
			(target as Device).set_context_visible(true)
	visible = target != null
	if not visible:
		return
	_title.text = target.display_name.to_upper()
	_actions.text = interaction.replace("Hold to ", "HOLD: ").to_upper()
	if not mimic.is_empty():
		if not _actions.text.is_empty():
			_actions.text += "\n"
		# The controller supplies only prompts for actions routed to this target.
		_actions.text += "[SPACE] LEAVE" if target is Device and (target as Device).is_mimic_occupied() else "[SPACE] MIMIC"
	_status.text = (target as Device).get_context_status() if target is Device else ""
	_status.visible = not _status.text.is_empty()
	size = get_combined_minimum_size()
	_position_caption()


func _process(_delta: float) -> void:
	if visible:
		_position_caption()


func _position_caption() -> void:
	if not is_instance_valid(target) or camera == null:
		return
	var frame: Rect2 = camera.config.world_frame.grow(-6)
	var anchor: Vector2 = target.get_global_transform_with_canvas().origin
	var candidates: Array[Vector2] = [
		anchor - Vector2(size.x * 0.5, size.y + 26),
		anchor + Vector2(-size.x * 0.5, 28),
		anchor + Vector2(44, -size.y * 0.5),
		anchor - Vector2(size.x + 44, size.y * 0.5),
	]
	var best_overlap: float = INF
	for candidate: Vector2 in candidates:
		candidate = Vector2(
			clampf(candidate.x, frame.position.x, frame.end.x - size.x),
			clampf(candidate.y, frame.position.y, frame.end.y - size.y)
		).round()
		var bounds: Rect2 = Rect2(candidate, size)
		var overlap: float = 0.0
		if agent != null and agent.visible:
			var actor: Vector2 = agent.get_global_transform_with_canvas().origin
			overlap += bounds.intersection(Rect2(actor - Vector2(20, 26), Vector2(40, 50))).get_area()
		if developer != null:
			# Reserve the NPC, detection marker and emotion above its head.
			var npc: Vector2 = developer.get_global_transform_with_canvas().origin
			overlap += bounds.intersection(Rect2(npc - Vector2(38, 90), Vector2(76, 116))).get_area()
		if overlap < best_overlap:
			best_overlap = overlap
			position = candidate
		if is_zero_approx(overlap):
			break
