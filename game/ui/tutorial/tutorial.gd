extends Control
class_name Tutorial

@onready var _hint_panel: PanelContainer = $HintPanel
@onready var _hint_label: Label = $HintPanel/Contents/HintLabel
@onready var _dismiss_button: Button = $HintPanel/Contents/DismissButton

var _enabled: bool = false
var _shown_hint_ids: Dictionary[StringName, bool] = {}
var _current_hint_id: StringName = &""


func _ready() -> void:
	_hint_panel.hide()
	MicroTransition.install(_hint_panel, _hint_panel, false)
	_dismiss_button.pressed.connect(hide_hint)


func configure(enabled: bool) -> void:
	_enabled = enabled
	if not _enabled:
		hide_hint()


func present_hint(hint_id: StringName, text: String) -> void:
	if not _enabled:
		return
	if _hint_panel.visible and _current_hint_id == hint_id:
		_hint_label.text = text
		return
	if _shown_hint_ids.has(hint_id):
		hide_hint()
		return
	_shown_hint_ids[hint_id] = true
	_current_hint_id = hint_id
	_hint_label.text = text
	_hint_panel.show()


func hide_hint() -> void:
	_hint_panel.hide()
	_current_hint_id = &""


func is_hint_visible() -> bool:
	return _hint_panel.visible


func get_hint_text() -> String:
	return _hint_label.text