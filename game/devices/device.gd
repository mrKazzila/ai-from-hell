extends InteractionTarget
class_name Device

signal inspection_requested(device_id: StringName)

@export var definition: DeviceDefinition

@onready var _visual: Polygon2D = $Visual
@onready var _status_label: Label = $StatusLabel
@onready var _anomaly_label: Label = $MimicAnomalyLabel
@onready var _mimic_exit_point: Marker2D = $MimicExit
@onready var _mimic_fallback_exit_point: Marker2D = $MimicFallbackExit
@onready var _inspect_point: Marker2D = $InspectPoint
@onready var _mimic_slot: MimicSlot = $MimicSlot
@onready var _warning_player: AudioStreamPlayer2D = $WarningPlayer

var interaction_count: int = 0
var _completed_sabotage_ids: Array[StringName] = []
var _balance: GameBalance


func _ready() -> void:
	if definition != null:
		target_id = definition.device_id
		display_name = definition.display_name
		interaction_prompt = definition.interaction_prompt
	_mimic_slot.suspicion_changed.connect(_on_suspicion_changed)
	_mimic_slot.inspection_requested.connect(_on_inspection_requested)
	_mimic_slot.suspicion_warning_started.connect(_play_warning)
	_mimic_slot.stay_warning_started.connect(_on_stay_warning_started)
	_warning_player.stream = ToneGenerator.create_beep(660.0)


func configure(balance: GameBalance) -> void:
	if definition == null:
		return
	_balance = balance
	_mimic_slot.configure(balance, definition.seconds_to_full_suspicion)
	_present_mimic_anomaly(_mimic_slot.get_suspicion())


func is_action_available(action: StringName) -> bool:
	if action == INTERACT_ACTION:
		return get_next_sabotage() != null
	if action == MIMIC_ACTION:
		return mimic_available and _mimic_slot.can_enter()
	return super.is_action_available(action)


func get_action_prompt(action: StringName) -> String:
	if action == INTERACT_ACTION:
		var sabotage: SabotageAction = get_next_sabotage()
		return "" if sabotage == null else "[E] Hold to %s" % sabotage.display_name
	if action == MIMIC_ACTION:
		return "[Space] Leave %s" % display_name if _mimic_slot.is_occupied() else mimic_prompt
	return super.get_action_prompt(action)


func get_next_sabotage() -> SabotageAction:
	if definition == null:
		return null

	for sabotage: SabotageAction in definition.sabotages:
		if not _completed_sabotage_ids.has(sabotage.action_id):
			return sabotage
	return null


func complete_sabotage(action_id: StringName) -> bool:
	var sabotage: SabotageAction = get_next_sabotage()
	if sabotage == null or sabotage.action_id != action_id:
		return false

	_completed_sabotage_ids.append(action_id)
	interaction_count += 1
	_present_status()
	_present_mimic_anomaly(_mimic_slot.get_suspicion())
	return true


func get_completed_sabotage_count() -> int:
	return _completed_sabotage_ids.size()


func enter_mimic() -> bool:
	if not mimic_available or not _mimic_slot.enter():
		return false

	_present_status()
	_present_mimic_anomaly(_mimic_slot.get_suspicion())
	return true


func leave_mimic() -> void:
	if not _mimic_slot.is_occupied():
		return
	_mimic_slot.leave()
	_present_status()
	_present_mimic_anomaly(_mimic_slot.get_suspicion())


func is_mimic_occupied() -> bool:
	return _mimic_slot.is_occupied()


func get_mimic_exit_position() -> Vector2:
	return _mimic_exit_point.global_position


func get_inspection_position() -> Vector2:
	return _inspect_point.global_position


func get_mimic_exit_positions(include_local_fallback: bool = false) -> Array[Vector2]:
	var exit_positions: Array[Vector2] = [
		_mimic_exit_point.global_position,
		_mimic_fallback_exit_point.global_position
	]
	if not include_local_fallback:
		return exit_positions
	for radius: int in range(24, 65, 8):
		for direction_index: int in range(8):
			var angle: float = TAU * float(direction_index) / 8.0
			exit_positions.append(global_position + Vector2.from_angle(angle) * float(radius))
	exit_positions.append(global_position)
	return exit_positions


func has_safe_mimic_exit(agent: AIAgent) -> bool:
	for exit_position: Vector2 in get_mimic_exit_positions(true):
		if agent.can_occupy_position(exit_position):
			return true
	return false


func advance_mimic(delta: float, berserk: bool) -> bool:
	return _mimic_slot.advance(delta, berserk)


func apply_mimic_stay_limit(berserk: bool) -> bool:
	return _mimic_slot.apply_stay_limit(berserk)


func get_mimic_remaining_seconds(berserk: bool) -> float:
	return _mimic_slot.get_remaining_seconds(berserk)


func get_mimic_suspicion() -> float:
	return _mimic_slot.get_suspicion()


func is_mimic_warning_active() -> bool:
	return _mimic_slot.is_warning_active()


func is_suspicion_warning_active() -> bool:
	return _mimic_slot.is_suspicion_warning_active()


func _on_suspicion_changed(value: float) -> void:
	_present_mimic_anomaly(value)


func _on_stay_warning_started() -> void:
	_present_mimic_anomaly(_mimic_slot.get_suspicion())
	_play_warning()


func _on_inspection_requested() -> void:
	inspection_requested.emit(target_id)


func _present_mimic_anomaly(suspicion: float) -> void:
	var occupied: bool = _mimic_slot.is_occupied()
	_anomaly_label.visible = occupied or suspicion > 0.0
	var indicator_name: String = "EXIT SOON" if _mimic_slot.is_warning_active() else "MIMIC" if occupied else "SUSPICION"
	_anomaly_label.text = "%s %d%%" % [indicator_name, floori(suspicion)]
	var warning_active: bool = (
		_mimic_slot.is_suspicion_warning_active() or _mimic_slot.is_warning_active()
	)
	_anomaly_label.modulate = Color("ffd166") if warning_active else Color.WHITE
	if _get_last_completed_sabotage() != null:
		_visual.color = Color("79e9ff")
	elif _balance != null:
		var strength: float = suspicion / _balance.suspicion_full_threshold
		_visual.color = Color("35576d").lerp(Color("ffd166"), strength)


func _present_status() -> void:
	var completed_sabotage: SabotageAction = _get_last_completed_sabotage()
	if completed_sabotage != null:
		_status_label.text = str(completed_sabotage.effect_id).to_upper()
	elif _mimic_slot.is_occupied():
		_status_label.text = "OCCUPIED"
	else:
		_status_label.text = "OFFLINE"


func _get_last_completed_sabotage() -> SabotageAction:
	if definition == null:
		return null
	var last_completed: SabotageAction
	for sabotage: SabotageAction in definition.sabotages:
		if _completed_sabotage_ids.has(sabotage.action_id):
			last_completed = sabotage
	return last_completed


func _play_warning() -> void:
	_warning_player.play()