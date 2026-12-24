extends Control
class_name HallDialog

signal close_requested
signal save_requested(nickname: String)

const TROPHY: Texture2D = preload("res://assets/ui/hall_trophy.svg")
const GOLD: Color = Color("ffd166")
const CYAN: Color = Color("73e8ed")
const GREEN: Color = Color("65d9a8")
const MUTED: Color = Color("adc5d1")
const ORANGE: Color = Color("ffae71")
const INK: Color = Color("0b1c2b")
const LINE: Color = Color("315369")
const PLACE_COLORS: Array[Color] = [GOLD, Color("d3e2f0"), Color("eda981")]
const PLACE_BACKGROUNDS: Array[Color] = [Color("332d26"), Color("243542"), Color("302b2d")]
const PANEL_WIDTH: float = 528.0
const TAB_CONTENT_HEIGHT: float = 302.0
const TAB_SUBTITLES: Array[String] = ["Best runs on this device", "All games on this device"]

var _contents: VBoxContainer
var _tabs: TabContainer
var _tab_buttons: Array[Button] = []
var _tab_subtitle: Label
var _countdown: CountdownBadge
var _countdown_waiting: Label
var _score_rows: VBoxContainer
var _nickname: LineEdit
var _save: Button
var _skip: Button
var _feedback: Label
var _hall: HallOfChaos
var _result: RoundResult
var _confirming_reset: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color("07101ae8")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "HallPanel"
	panel.custom_minimum_size.x = PANEL_WIDTH
	center.add_child(panel)
	var panel_style: StyleBoxFlat = panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	panel_style.content_margin_top = 10
	panel_style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	_contents = VBoxContainer.new()
	_contents.add_theme_constant_override("separation", 5)
	panel.add_child(_contents)
	MicroTransition.install(self, panel, false)
	hide()


func show_hall(hall: HallOfChaos) -> void:
	_clear()
	_hall = hall
	_result = null
	_confirming_reset = false
	if _hall != null:
		_hall.tick()
	_tab_subtitle = _add_heading("HALL OF CHAOS", TAB_SUBTITLES[0])
	var countdown_slot: CenterContainer = CenterContainer.new()
	countdown_slot.name = "CountdownSlot"
	countdown_slot.custom_minimum_size = Vector2(360, 18)
	_contents.add_child(countdown_slot)
	_countdown = CountdownBadge.new()
	_countdown.name = "LeaderboardCountdown"
	_countdown.explanatory = true
	_countdown.font_size = 12
	_countdown.custom_minimum_size = Vector2(264, 18)
	countdown_slot.add_child(_countdown)
	_countdown_waiting = _add_label(countdown_slot, "Waiting for the first game", 13, MUTED)
	_countdown_waiting.name = "CountdownWaiting"
	_countdown_waiting.custom_minimum_size = Vector2(360, 18)
	_countdown_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var selector: HBoxContainer = HBoxContainer.new()
	selector.alignment = BoxContainer.ALIGNMENT_CENTER
	selector.add_theme_constant_override("separation", 10)
	_contents.add_child(selector)
	var group: ButtonGroup = ButtonGroup.new()
	for caption: String in ["Top 10", "Booth Stats"]:
		var button: Button = _add_button(selector, caption, _select_tab.bind(_tab_buttons.size()))
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(148, 38)
		button.add_theme_font_size_override("font_size", 16)
		_style_tab(button)
		_tab_buttons.append(button)

	_tabs = TabContainer.new()
	_tabs.tabs_visible = false
	_tabs.use_hidden_tabs_for_min_size = true
	_tabs.custom_minimum_size.y = TAB_CONTENT_HEIGHT
	_tabs.add_theme_stylebox_override("panel", _surface(INK, 12, 14, 8, LINE))
	_contents.add_child(_tabs)
	_add_scores()
	_add_stats(hall)
	if _hall != null:
		_hall.leaderboard_changed.connect(_on_hall_changed)
		_hall.countdown_updated.connect(_update_countdown)
	_update_countdown()

	var close: Button = _add_button(_contents, "Close", close_requested.emit)
	close.name = "CloseButton"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.custom_minimum_size = Vector2(156, 40)
	_link_focus([_tab_buttons[0], _tab_buttons[1], close])
	_select_tab(0)
	show()
	_tab_buttons[0].grab_focus()


func _style_tab(button: Button) -> void:
	var inactive: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	inactive.border_color = inactive.border_color.darkened(0.25)
	button.add_theme_stylebox_override("normal", inactive)
	var active: StyleBoxFlat = button.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
	active.bg_color = Color("164453")
	active.border_color = CYAN
	active.border_width_bottom = 3
	var active_hover: StyleBoxFlat = active.duplicate() as StyleBoxFlat
	active_hover.bg_color = Color("1c5264")
	button.add_theme_stylebox_override("pressed", active)
	button.add_theme_stylebox_override("hover_pressed", active_hover)
	button.add_theme_color_override("font_pressed_color", CYAN)


func _select_tab(index: int) -> void:
	_tabs.current_tab = index
	_tab_subtitle.text = TAB_SUBTITLES[index]
	_tab_buttons[index].set_pressed_no_signal(true)


func _link_focus(buttons: Array[Button]) -> void:
	for index: int in buttons.size():
		var button: Button = buttons[index]
		button.focus_next = button.get_path_to(buttons[posmod(index + 1, buttons.size())])
		button.focus_previous = button.get_path_to(buttons[posmod(index - 1, buttons.size())])


func _add_scores() -> void:
	_score_rows = VBoxContainer.new()
	_score_rows.name = "Scores"
	_score_rows.add_theme_constant_override("separation", 1)
	_tabs.add_child(_score_rows)
	_populate_scores()


func _populate_scores() -> void:
	if _score_rows == null:
		return
	for child: Node in _score_rows.get_children():
		_score_rows.remove_child(child)
		child.queue_free()
	_score_rows.alignment = BoxContainer.ALIGNMENT_BEGIN
	_add_score_row(_score_rows, ["#", "PLAYER", "RESULT", "TIME"], -1)
	_add_separator(_score_rows)
	if _hall == null or _hall.entries.is_empty():
		var empty: VBoxContainer = VBoxContainer.new()
		empty.name = "EmptyState"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.add_theme_constant_override("separation", 0)
		_score_rows.add_child(empty)
		_add_label(empty, "No records yet.", 17, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_add_label(empty, "Be the first to cause chaos!", 15, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	for index: int in _hall.entries.size():
		var entry: Dictionary = _hall.entries[index]
		var category: String = entry["outcome"]
		var time: String = RoundResult.format_time(entry["elapsed_tenths"], true)
		_add_score_row(_score_rows, [str(index + 1), entry["nickname"], category.replace("_", " "), time], index, _victory_color(category))


func _on_hall_changed() -> void:
	if not visible or _result != null:
		return
	_populate_scores()
	_update_countdown()


func _update_countdown() -> void:
	if _countdown == null or _result != null:
		return
	if _hall == null or not _hall.has_active_period():
		_countdown.hide()
		_countdown_waiting.show()
		return
	_countdown_waiting.hide()
	_countdown.set_countdown(_hall.remaining_seconds())


static func countdown_color(remaining: int) -> Color:
	return CountdownBadge.countdown_color(remaining)


func show_submission(hall: HallOfChaos, result: RoundResult, rank: int) -> void:
	_clear()
	_hall = hall
	_result = result
	_add_heading("HALL OF CHAOS  /  TOP 10", "YOUR RANK  #%d" % rank)
	_add_label(_contents, "Enter nickname", 16, CYAN)
	_nickname = LineEdit.new()
	_nickname.name = "Nickname"
	_nickname.placeholder_text = "%d–%d letters or digits" % [HallOfChaos.MIN_NICKNAME_LENGTH, HallOfChaos.MAX_NICKNAME_LENGTH]
	_nickname.custom_minimum_size.y = 38
	_contents.add_child(_nickname)
	_feedback = _add_label(_contents, _nickname_validation_message(), 15, MUTED)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_contents.add_child(buttons)
	_save = _add_button(buttons, "Save Score", _try_save)
	_save.name = "SaveScore"
	_save.disabled = true
	_save.focus_mode = Control.FOCUS_NONE
	_skip = _add_button(buttons, "Skip", close_requested.emit)
	_skip.name = "SkipScore"
	_nickname.text_changed.connect(_update_nickname)
	_update_submission_focus()
	show()
	call_deferred("_focus_nickname")


func _update_nickname(value: String) -> void:
	var normalized: String = HallOfChaos.normalize_nickname(value)
	_save.disabled = normalized.is_empty()
	_save.focus_mode = Control.FOCUS_NONE if _save.disabled else Control.FOCUS_ALL
	_feedback.text = _nickname_validation_message() if _save.disabled else ""
	_update_submission_focus()
	if _save.disabled:
		return
	var category: String = HallOfChaos.win_category(_result.outcome)
	for entry: Dictionary in _hall.entries:
		if entry["nickname"] == normalized and entry["outcome"] == category:
			var previous: int = entry["elapsed_tenths"]
			var current: int = _result.elapsed_tenths()
			var comparison: String = "  •  TIME MATCHED"
			if current < previous:
				comparison = "  •  FASTER RUN"
			elif current > previous:
				comparison = "  •  SLOWER RUN"
			_feedback.text = "NICKNAME BEST  %s%s" % [RoundResult.format_time(previous, true), comparison]
			return
	_feedback.text = "No saved time for this nickname in this category."


func _update_submission_focus() -> void:
	if _nickname == null or _save == null or _skip == null:
		return
	var save_available: bool = not _save.disabled
	_nickname.focus_next = _nickname.get_path_to(_save if save_available else _skip)
	_nickname.focus_previous = _nickname.get_path_to(_skip)
	_save.focus_next = _save.get_path_to(_skip)
	_save.focus_previous = _save.get_path_to(_nickname)
	_skip.focus_next = _skip.get_path_to(_nickname)
	_skip.focus_previous = _skip.get_path_to(_save if save_available else _nickname)


func _focus_nickname() -> void:
	if visible and _result != null and is_instance_valid(_nickname) and _nickname.is_inside_tree():
		_nickname.grab_focus()


func _nickname_validation_message() -> String:
	return "Use %d–%d ASCII letters or digits." % [HallOfChaos.MIN_NICKNAME_LENGTH, HallOfChaos.MAX_NICKNAME_LENGTH]


func _try_save() -> void:
	if visible and not _save.disabled:
		save_requested.emit(_nickname.text)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	if _result == null and _hall != null and key.ctrl_pressed and key.shift_pressed and key.keycode == KEY_BACKSPACE:
		get_viewport().set_input_as_handled()
		if not _confirming_reset:
			_open_reset_confirmation()
	elif (key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT) and get_viewport().gui_get_focus_owner() in _tab_buttons:
		get_viewport().set_input_as_handled()
		var focused_index: int = _tab_buttons.find(get_viewport().gui_get_focus_owner())
		var index: int = 1 - focused_index
		_select_tab(index)
		_tab_buttons[index].grab_focus()
	elif _result != null and _nickname.has_focus() and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		_try_save()
	elif event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if _confirming_reset:
			show_hall(_hall)
		else:
			close_requested.emit()


func _open_reset_confirmation() -> void:
	_confirming_reset = true
	_clear()
	_add_heading("RESET BOOTH DATA?", "Delete all saved scores and booth statistics on this device?")
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_contents.add_child(buttons)
	var cancel: Button = _add_button(buttons, "Cancel", func() -> void: show_hall(_hall))
	var confirm: Button = _add_button(buttons, "Reset Booth Data", _confirm_reset)
	confirm.name = "ConfirmReset"
	cancel.grab_focus()


func _confirm_reset() -> void:
	if _hall.reset() == OK:
		show_hall(_hall)
		return
	_clear()
	_add_heading("RESET FAILED", "Local storage could not be cleared.")
	_add_button(_contents, "Back", func() -> void: show_hall(_hall)).grab_focus()


func _clear() -> void:
	if _hall != null:
		if _hall.leaderboard_changed.is_connected(_on_hall_changed):
			_hall.leaderboard_changed.disconnect(_on_hall_changed)
		if _hall.countdown_updated.is_connected(_update_countdown):
			_hall.countdown_updated.disconnect(_update_countdown)
	_tabs = null
	_tab_subtitle = null
	_countdown = null
	_countdown_waiting = null
	_score_rows = null
	_nickname = null
	_save = null
	_skip = null
	_feedback = null
	_tab_buttons.clear()
	for child: Node in _contents.get_children():
		_contents.remove_child(child)
		child.queue_free()


func _add_heading(title: String, subtitle: String) -> Label:
	var header: VBoxContainer = VBoxContainer.new()
	header.add_theme_constant_override("separation", 2)
	_contents.add_child(header)
	var heading: HBoxContainer = HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(heading)
	var icon: TextureRect = TextureRect.new()
	icon.texture = TROPHY
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	heading.add_child(icon)
	_add_label(heading, title, 26, GOLD)
	var label: Label = _add_label(header, subtitle, 16, MUTED)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _add_stats(hall: HallOfChaos) -> void:
	var stats: VBoxContainer = VBoxContainer.new()
	stats.name = "Stats"
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 6)
	_tabs.add_child(stats)
	if hall == null:
		return

	_add_metric(stats, "COMPLETED GAMES", hall.total_games(), Color.WHITE, 30)
	var sides: HBoxContainer = HBoxContainer.new()
	sides.add_theme_constant_override("separation", 10)
	stats.add_child(sides)
	_add_side(sides, "AI WINS", hall.ai_wins(), CYAN, Color("102d3a"))
	_add_side(sides, "DEV WINS", hall.counts[HallOfChaos.DEFEAT], ORANGE, Color("302731"))
	_add_win_rate(stats, hall)

	_add_separator(stats)
	var breakdown: GridContainer = GridContainer.new()
	breakdown.columns = 2
	breakdown.add_theme_constant_override("v_separation", 1)
	breakdown.add_theme_constant_override("h_separation", 16)
	stats.add_child(breakdown)
	_add_breakdown_row(breakdown, "Regular wins", hall, HallOfChaos.REGULAR)
	_add_breakdown_row(breakdown, "Secret wins", hall, HallOfChaos.SECRET)
	_add_breakdown_row(breakdown, "Perfect wins", hall, HallOfChaos.PERFECT)

	var total: int = hall.total_games()
	if total >= 10:
		var perfect: int = hall.counts[HallOfChaos.PERFECT]
		var message: String = "%d out of %d runs ended in a PERFECT WIN." % [perfect, total]
		if perfect == 0:
			message = "No PERFECT WIN in %d completed runs yet." % total
		var note: PanelContainer = PanelContainer.new()
		note.add_theme_stylebox_override("panel", _surface(Color("252c32"), 6, 8, 4))
		stats.add_child(note)
		var text: Label = _add_label(note, message, 14, GOLD)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _add_metric(parent: Control, caption: String, value: int, color: Color, size_px: int) -> void:
	var metric: VBoxContainer = VBoxContainer.new()
	metric.add_theme_constant_override("separation", 0)
	parent.add_child(metric)
	_add_label(metric, caption, 13, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_label(metric, str(value), size_px, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _add_side(parent: Control, caption: String, value: int, accent: Color, surface_color: Color) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _surface(surface_color, 8, 8, 4))
	parent.add_child(card)
	_add_metric(card, caption, value, accent, 25)


func _add_win_rate(parent: Control, hall: HallOfChaos) -> void:
	var caption: HBoxContainer = HBoxContainer.new()
	parent.add_child(caption)
	var title: Label = _add_label(caption, "AI WIN RATE", 13, MUTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_label(caption, "%.1f%%" % hall.win_rate(), 15, CYAN)
	var comparison: ProgressBar = ProgressBar.new()
	comparison.name = "WinRate"
	comparison.show_percentage = false
	comparison.custom_minimum_size.y = 8
	comparison.max_value = maxi(1, hall.total_games())
	comparison.step = 1
	comparison.value = hall.ai_wins()
	var track: Color = Color("324653") if hall.total_games() == 0 else ORANGE
	comparison.add_theme_stylebox_override("background", _surface(track, 3, 0, 0))
	comparison.add_theme_stylebox_override("fill", _surface(CYAN, 3, 0, 0))
	parent.add_child(comparison)


func _add_breakdown_row(parent: Control, caption: String, hall: HallOfChaos, category: String) -> void:
	var label: Label = _add_label(parent, caption, 16, _victory_color(category))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_label(parent, str(hall.counts[category]), 16, Color.WHITE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _add_score_row(parent: VBoxContainer, cells: Array[String], rank: int, result_color: Color = MUTED) -> void:
	var panel: PanelContainer = PanelContainer.new()
	parent.add_child(panel)
	var background: Color = Color.TRANSPARENT
	var rank_color: Color = MUTED
	if rank >= 0 and rank < PLACE_COLORS.size():
		background = PLACE_BACKGROUNDS[rank]
		rank_color = PLACE_COLORS[rank]
	elif rank >= 0 and rank % 2 == 1:
		background = Color("102536")
	panel.add_theme_stylebox_override("panel", _surface(background, 4, 8, 1))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var widths: Array[int] = [32, 210, 144, 84]
	var colors: Array[Color] = [rank_color, Color.WHITE, result_color, Color.WHITE]
	for index: int in cells.size():
		var label: Label = _add_label(row, cells[index], 14 if rank < 0 else 16, MUTED if rank < 0 else colors[index])
		label.custom_minimum_size.x = widths[index]
		if index == 0:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif index == 2:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif index == 3:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


static func _victory_color(category: String) -> Color:
	match category:
		HallOfChaos.PERFECT:
			return GOLD
		HallOfChaos.SECRET:
			return CYAN
	return GREEN


func _add_separator(parent: Control) -> void:
	var line: ColorRect = ColorRect.new()
	line.color = LINE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


static func _surface(color: Color, radius: int, horizontal: int, vertical: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	if border.a > 0.0:
		style.set_border_width_all(1)
		style.border_color = border
	return style


func _add_label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_button(parent: Control, caption: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.custom_minimum_size.y = 34
	button.pressed.connect(action)
	parent.add_child(button)
	return button
