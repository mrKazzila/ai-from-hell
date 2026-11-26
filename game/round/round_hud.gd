extends Control
class_name RoundHUD

@onready var _objective_label: Label = $ObjectiveLabel
@onready var _berserk_notification: Label = $BerserkNotification
@onready var _interaction_prompt: Label = $InteractionPrompt
@onready var _mimic_prompt: Label = $MimicPrompt
@onready var _anger_label: Label = $AngerLabel
@onready var _anger_tier_label: Label = $AngerTierLabel
@onready var _anger_progress: ProgressBar = $AngerMeter/AngerProgress
@onready var _overdrive_progress: ProgressBar = $AngerMeter/OverdriveProgress
@onready var _action_label: Label = $ActionLabel
@onready var _action_progress: ProgressBar = $ActionProgress
@onready var _final_hunt_timer_label: Label = $FinalHuntTimerLabel
@onready var _final_hunt_sandbox_icon: Control = $FinalHuntSandboxIcon
@onready var _sandbox_timer_label: Label = $SandboxTimerLabel
@onready var _sandbox_cooldown_label: Label = $SandboxCooldownLabel
@onready var _mimic_device_label: Label = $MimicDeviceLabel
@onready var _mimic_timer_label: Label = $MimicTimerLabel
@onready var _mimic_suspicion_label: Label = $MimicSuspicionLabel
@onready var _suspicion_warning_indicator: Label = $SuspicionWarningIndicator
@onready var _detection_indicator: Label = $DetectionIndicator

var _is_final_hunt_active: bool = false
var _final_hunt_seconds_remaining: float = -1.0
var _urgency_elapsed_seconds: float = 0.0
var _berserk_notification_seconds_remaining: float = 0.0


func present_state(state: RoundHUDState) -> void:
	_objective_label.text = "Escape the Sandbox" if state.is_in_sandbox else "Enrage the Developer"
	_objective_label.visible = not _is_final_hunt_active
	_anger_label.text = "ANGER %d%%" % state.anger
	_anger_tier_label.text = _get_tier_name(state.anger_tier)
	_anger_progress.max_value = state.win_threshold
	_overdrive_progress.max_value = state.max_anger - state.win_threshold
	_anger_progress.value = state.anger
	_overdrive_progress.value = state.anger - state.win_threshold
	_set_prompt(_interaction_prompt, state.interaction_prompt)
	_set_prompt(_mimic_prompt, state.mimic_prompt)
	_action_label.visible = not state.action_name.is_empty()
	_action_label.text = "" if state.action_name.is_empty() else "Sabotaging: %s" % state.action_name
	_action_progress.visible = not state.action_name.is_empty()
	_action_progress.value = state.action_progress * 100.0
	_final_hunt_seconds_remaining = state.final_hunt_seconds_remaining
	_final_hunt_timer_label.visible = state.final_hunt_seconds_remaining >= 0.0
	_final_hunt_sandbox_icon.visible = _final_hunt_timer_label.visible
	if _final_hunt_timer_label.visible:
		_final_hunt_timer_label.text = "SANDBOX %ds" % ceili(state.final_hunt_seconds_remaining)
		var final_hunt_tint: Color = (
			Color("ffd166") if state.final_hunt_seconds_remaining <= 5.0 else Color("4dd0e1")
		)
		_final_hunt_timer_label.modulate = final_hunt_tint
		_final_hunt_sandbox_icon.modulate = final_hunt_tint
	else:
		_final_hunt_timer_label.scale = Vector2.ONE
		_final_hunt_sandbox_icon.scale = Vector2.ONE
	_present_local_timer(
		_sandbox_timer_label, "SANDBOX", state.sandbox_seconds_remaining, state.sandbox_warning_active
	)
	_sandbox_cooldown_label.visible = (
		state.sandbox_cooldown_seconds_remaining > 0.0 and not _is_final_hunt_active
	)
	if _sandbox_cooldown_label.visible:
		_sandbox_cooldown_label.text = (
			"SANDBOX ENTRY LOCKED %ds" % ceili(state.sandbox_cooldown_seconds_remaining)
		)
	_mimic_device_label.visible = not state.mimic_device_name.is_empty()
	_mimic_device_label.text = (
		"MIMIC — %s" % state.mimic_device_name if _mimic_device_label.visible else ""
	)
	_present_local_timer(
		_mimic_timer_label, "MIMIC", state.mimic_seconds_remaining, state.mimic_warning_active
	)
	_mimic_suspicion_label.visible = state.mimic_suspicion >= 0.0
	if _mimic_suspicion_label.visible:
		_mimic_suspicion_label.text = "SUSPICION %d%%" % floori(state.mimic_suspicion)
		_mimic_suspicion_label.modulate = (
			Color("ffd166") if state.suspicion_warning_active else Color.WHITE
		)
	_suspicion_warning_indicator.visible = (
			_mimic_suspicion_label.visible and state.suspicion_warning_active
	)
	_detection_indicator.visible = state.detected or not state.inspected_device_name.is_empty()
	if state.detected:
		_detection_indicator.text = "DETECTED!"
	elif _detection_indicator.visible:
		_detection_indicator.text = "INSPECTING %s" % state.inspected_device_name


func present_final_hunt(_duration: float) -> void:
	_is_final_hunt_active = true
	_urgency_elapsed_seconds = 0.0
	_berserk_notification_seconds_remaining = 2.5
	_objective_label.hide()
	_berserk_notification.show()


func _process(delta: float) -> void:
	if _berserk_notification_seconds_remaining > 0.0:
		_berserk_notification_seconds_remaining = maxf(
			_berserk_notification_seconds_remaining - maxf(delta, 0.0), 0.0
		)
		if _berserk_notification_seconds_remaining == 0.0:
			_berserk_notification.hide()
	if not _final_hunt_timer_label.visible or _final_hunt_seconds_remaining > 5.0:
		return
	_urgency_elapsed_seconds += maxf(delta, 0.0)
	var pulse_scale: float = 1.0 + 0.12 * (0.5 + 0.5 * sin(_urgency_elapsed_seconds * TAU))
	_final_hunt_timer_label.scale = Vector2.ONE * pulse_scale
	_final_hunt_sandbox_icon.scale = Vector2.ONE * pulse_scale


func _get_tier_name(tier: DifficultyProfile.Tier) -> String:
	match tier:
		DifficultyProfile.Tier.ANNOYED:
			return "ANNOYED"
		DifficultyProfile.Tier.SUSPICIOUS:
			return "SUSPICIOUS"
		DifficultyProfile.Tier.FURIOUS:
			return "FURIOUS"
		DifficultyProfile.Tier.BERSERK:
			return "BERSERK"
	return "CALM"


func _set_prompt(label: Label, prompt: String) -> void:
	label.visible = not prompt.is_empty()
	label.text = prompt


func _present_local_timer(
	label: Label, timer_name: String, seconds_remaining: float, warning_active: bool
) -> void:
	label.visible = seconds_remaining >= 0.0
	if not label.visible:
		label.text = ""
		return
	var rounded_seconds: int = ceili(seconds_remaining)
	label.text = "%s %ds%s" % [timer_name, rounded_seconds, _get_warning_suffix(timer_name, warning_active)]
	label.modulate = Color("ffd166") if warning_active else Color.WHITE


func _get_warning_suffix(timer_name: String, warning_active: bool) -> String:
	if not warning_active:
		return ""
	return " — MOVE SOON" if timer_name == "SANDBOX" else " — EXIT SOON"
