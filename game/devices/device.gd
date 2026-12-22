extends InteractionTarget
class_name Device

const DEVICE_ART_COLUMNS: Dictionary[StringName, int] = {
	&"server": 0,
	&"work_pc": 1,
	&"router": 2,
	&"coffee_machine": 3,
	&"smart_speaker": 4,
	&"television": 5,
	&"robot_vacuum": 6,
	&"alarm_clock": 8,
	&"smart_light": 7,
}

signal inspection_requested(device_id: StringName)

@export var definition: DeviceDefinition

@onready var _feedback: DeviceFeedback = $DeviceFeedback
@onready var _visual: Sprite2D = $Visual
@onready var _router_leds: Node2D = $MimicEffects/RouterLeds
@onready var _screen_glitch: Node2D = $MimicEffects/ScreenGlitch
@onready var _speaker_ring: Line2D = $MimicEffects/SpeakerRing
@onready var _tv_static: Node2D = $MimicEffects/TVStatic
@onready var _status_label: Label = $StatusLabel
@onready var _anomaly_label: Label = $MimicAnomalyLabel
@onready var _mimic_display_label: Label = $MimicDisplayLabel
@onready var _mimic_exit_point: Marker2D = $MimicExit
@onready var _mimic_fallback_exit_point: Marker2D = $MimicFallbackExit
@onready var _inspect_point: Marker2D = $InspectPoint
@onready var _mimic_slot: MimicSlot = $MimicSlot
@onready var _sabotage_effect: SabotageEffect = $SabotageEffect
@onready var _warning_player: AudioStreamPlayer2D = $WarningPlayer

var secret_unlocked: bool = false
var _secret_visual_elapsed: float = 0.0

var interaction_count: int = 0
var _completed_sabotage_ids: Array[StringName] = []
var _repaired_sabotage_count: int = 0
var _balance: GameBalance
var _anomaly_visual_elapsed: float = 0.0
var _alarm_digits_elapsed: float = 0.0
var _context_visible: bool = false


func _ready() -> void:
	_feedback.configure(self)
	if definition != null:
		target_id = definition.device_id
		display_name = definition.display_name
		interaction_prompt = definition.interaction_prompt
		mimic_available = definition.supports_mimic
	var art_column: int = DEVICE_ART_COLUMNS.get(target_id, 0)
	_visual.region_rect = Rect2(Vector2(float(art_column * 32), 0.0), Vector2(32.0, 32.0))
	_mimic_slot.suspicion_changed.connect(_on_suspicion_changed)
	_mimic_slot.inspection_requested.connect(_on_inspection_requested)
	_mimic_slot.suspicion_warning_started.connect(_play_warning)
	_mimic_slot.stay_warning_started.connect(_on_stay_warning_started)
	_warning_player.stream = ToneGenerator.create_beep(660.0)
	_mimic_display_label.visible = false
	_mimic_display_label.text = "00:00"


func _process(delta: float) -> void:
	_feedback.advance(delta)
	_secret_visual_elapsed += delta
	queue_redraw()
	if not _mimic_slot.is_occupied() or definition == null:
		_visual.position = _sabotage_effect.body_offset()
		_visual.rotation = 0.0
		_visual.scale = Vector2.ONE
		_router_leds.modulate = Color.WHITE
		_screen_glitch.position = Vector2.ZERO
		_speaker_ring.scale = Vector2.ONE
		_tv_static.modulate = Color.WHITE
		_mimic_display_label.visible = false
		return

	_anomaly_visual_elapsed += delta
	match definition.mimic_anomaly:
		DeviceDefinition.MimicAnomaly.ROUTER_LEDS:
			_router_leds.modulate = Color.WHITE if int(_anomaly_visual_elapsed * 8.0) % 2 == 0 else Color(0.35, 0.55, 0.4, 1.0)
		DeviceDefinition.MimicAnomaly.SCREEN_GLITCH:
			_screen_glitch.position.x = sin(_anomaly_visual_elapsed * 37.0) * 2.0
		DeviceDefinition.MimicAnomaly.SPEAKER_RING:
			var pulse: float = 1.0 + absf(sin(_anomaly_visual_elapsed * 7.0)) * 0.1
			_speaker_ring.scale = Vector2.ONE * pulse
		DeviceDefinition.MimicAnomaly.TV_STATIC:
			_tv_static.modulate = Color.WHITE if sin(_anomaly_visual_elapsed * 31.0) > -0.3 else Color(0.55, 0.65, 0.8, 1.0)
		DeviceDefinition.MimicAnomaly.ALARM_DIGITS:
			_alarm_digits_elapsed += delta
			if _alarm_digits_elapsed >= 0.25:
				_alarm_digits_elapsed = 0.0
				_mimic_display_label.text = "%02d:%02d" % [randi_range(0, 99), randi_range(0, 99)]
			_mimic_display_label.visible = true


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
		return (
			definition != null
			and definition.supports_mimic
			and mimic_available
			and _mimic_slot.can_enter()
		)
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
			if sabotage.kind == SabotageAction.Kind.SECRET and not secret_unlocked:
				return null
			return sabotage
	return null


func is_secret_available() -> bool:
	var action: SabotageAction = get_next_sabotage()
	return action != null and action.kind == SabotageAction.Kind.SECRET


func _draw() -> void:
	draw_rect(Rect2(-10, 10, 24, 5), Color(0.06, 0.07, 0.11, 0.3))
	super._draw()
	if not is_secret_available():
		return
	# Three expanding brackets distinguish the secret from occupied Mimic LEDs.
	var pulse: float = fmod(_secret_visual_elapsed, 1.5) / 1.5
	var color: Color = Color(1.0, 0.4, 0.85, 1.0 - pulse * 0.7)
	for index: int in range(3):
		var radius: float = 18.0 + float(index) * 4.0 + pulse * 3.0
		draw_arc(Vector2.ZERO, radius, -2.7, -0.45, 16, color, 2.0)


func get_ordinary_sabotage_count(completed_only: bool = false) -> int:
	var count: int = 0
	if definition != null:
		for action: SabotageAction in definition.sabotages:
			if action.kind == SabotageAction.Kind.ORDINARY and (not completed_only or _completed_sabotage_ids.has(action.action_id)):
				count += 1
	return count


func complete_sabotage(action_id: StringName) -> bool:
	var sabotage: SabotageAction = get_next_sabotage()
	if sabotage == null or sabotage.action_id != action_id:
		return false

	_completed_sabotage_ids.append(action_id)
	interaction_count += 1
	_sabotage_effect.activate(sabotage.effect_id)
	_feedback.show_completion()
	_present_status()
	_present_mimic_anomaly(_mimic_slot.get_suspicion())
	return true


func get_completed_sabotage_count() -> int:
	return _completed_sabotage_ids.size()


func has_completed_sabotage(action_id: StringName) -> bool:
	return _completed_sabotage_ids.has(action_id)


func needs_repair() -> bool:
	return _completed_sabotage_ids.size() > _repaired_sabotage_count


func get_repair_duration() -> float:
	if definition != null and definition.repair_duration_seconds > 0.0:
		return definition.repair_duration_seconds
	return _balance.repair_duration_seconds


# Called only after this malfunction has been seen or heard.
func get_malfunction_severity() -> float:
	var severity: float = 0.0
	if definition != null:
		for index: int in range(_repaired_sabotage_count, _completed_sabotage_ids.size()):
			for sabotage: SabotageAction in definition.sabotages:
				if sabotage.action_id == _completed_sabotage_ids[index]:
					severity = maxf(severity, float(sabotage.anger_gain))
	return severity


func get_malfunction_noise_level() -> GameBalance.NoiseLevel:
	var noise_level: GameBalance.NoiseLevel = GameBalance.NoiseLevel.NONE
	if definition == null:
		return noise_level
	for index: int in range(_repaired_sabotage_count, _completed_sabotage_ids.size()):
		for sabotage: SabotageAction in definition.sabotages:
			if sabotage.action_id == _completed_sabotage_ids[index] and sabotage.noise_level > noise_level:
				noise_level = sabotage.noise_level
	return noise_level


func finish_repair() -> void:
	if not needs_repair():
		return
	_repaired_sabotage_count = _completed_sabotage_ids.size()
	_sabotage_effect.deactivate()
	_present_status()
	_present_mimic_anomaly(_mimic_slot.get_suspicion())


func enter_mimic() -> bool:
	if not is_action_available(MIMIC_ACTION) or not _mimic_slot.enter():
		return false

	_anomaly_visual_elapsed = 0.0
	_alarm_digits_elapsed = 0.0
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


func get_visual_position() -> Vector2:
	return _visual.global_position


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
		if agent.can_reach_position(global_position, exit_position, true):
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
	_anomaly_label.visible = not _context_visible and (
		occupied or _mimic_slot.is_suspicion_warning_active() or _mimic_slot.is_warning_active()
	)
	var indicator_name: String = "EXIT SOON" if _mimic_slot.is_warning_active() else _get_mimic_anomaly_name() if occupied else "SUSPICION"
	_anomaly_label.text = "%s %d%%" % [indicator_name, floori(suspicion)]
	var warning_active: bool = (
		_mimic_slot.is_suspicion_warning_active() or _mimic_slot.is_warning_active()
	)
	_anomaly_label.modulate = Color("ffd166") if warning_active else Color.WHITE
	var anomaly: int = (
		definition.mimic_anomaly if definition != null else DeviceDefinition.MimicAnomaly.NONE
	)
	_router_leds.visible = occupied and anomaly == DeviceDefinition.MimicAnomaly.ROUTER_LEDS
	_screen_glitch.visible = occupied and anomaly == DeviceDefinition.MimicAnomaly.SCREEN_GLITCH
	_speaker_ring.visible = occupied and anomaly == DeviceDefinition.MimicAnomaly.SPEAKER_RING
	_tv_static.visible = occupied and anomaly == DeviceDefinition.MimicAnomaly.TV_STATIC
	if needs_repair():
		_visual.modulate = Color("79e9ff")
	elif occupied and definition != null and definition.supports_mimic:
		_visual.modulate = Color("ffd166") if warning_active else definition.mimic_anomaly_color
	elif _balance != null:
		var strength: float = suspicion / _balance.suspicion_full_threshold
		_visual.modulate = Color.WHITE.lerp(Color("ffd166"), strength)
	_mimic_display_label.visible = (
		occupied and definition != null
		and definition.mimic_anomaly == DeviceDefinition.MimicAnomaly.ALARM_DIGITS
	)


func _present_status() -> void:
	var completed_sabotage: SabotageAction = _get_last_completed_sabotage()
	if completed_sabotage != null and needs_repair():
		_status_label.text = str(completed_sabotage.effect_id).to_upper()
	elif _mimic_slot.is_occupied():
		_status_label.text = "OCCUPIED"
	else:
		_status_label.text = "OFFLINE"
	_status_label.hide()


func set_context_visible(value: bool) -> void:
	_context_visible = value
	_present_mimic_anomaly(_mimic_slot.get_suspicion())


func get_context_status() -> String:
	if is_mimic_occupied() or get_mimic_suspicion() > 0.0:
		return _anomaly_label.text
	if needs_repair():
		return "SABOTAGED"
	return ""


func _get_last_completed_sabotage() -> SabotageAction:
	if definition == null:
		return null
	var last_completed: SabotageAction
	for sabotage: SabotageAction in definition.sabotages:
		if _completed_sabotage_ids.has(sabotage.action_id):
			last_completed = sabotage
	return last_completed


func _get_mimic_anomaly_name() -> String:
	if definition == null or definition.mimic_anomaly_label.is_empty():
		return "MIMIC"
	return definition.mimic_anomaly_label


func _play_warning() -> void:
	_warning_player.play()
