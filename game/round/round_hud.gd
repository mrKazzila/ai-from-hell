extends Control
class_name RoundHUD

signal pause_requested
signal audio_settings_requested
signal fullscreen_requested

@onready var _objective_label: Label = $Progress/Contents/ObjectiveLabel
@onready var _berserk_notification: Label = $Hunt/Contents/BerserkNotification
@onready var _interaction_prompt: Label = $Context/Contents/Columns/Actions/InteractionPrompt
@onready var _mimic_prompt: Label = $Context/Contents/Columns/Actions/MimicPrompt
@onready var _anger_label: Label = $Anger/Contents/AngerLabel
@onready var _anger_tier_label: Label = $DeveloperPanel/Contents/AngerTierLabel
@onready var _anger_progress: ProgressBar = $Anger/Contents/AngerProgress
@onready var _overdrive_progress: ProgressBar = $Anger/Contents/OverdriveProgress
@onready var _action_label: Label = $Progress/Contents/ActionLabel
@onready var _action_progress: ProgressBar = $Progress/Contents/ActionProgress
@onready var _final_hunt_timer_label: Label = $Hunt/Contents/Clock/FinalHuntTimerLabel
@onready var _final_hunt_timer_icon: Control = $Hunt/Contents/Clock/FinalHuntTimerIcon
@onready var _sandbox_timer_label: Label = $Context/Contents/Columns/Shelter/SandboxTimerLabel
@onready var _sandbox_cooldown_label: Label = $Context/Contents/Columns/Shelter/SandboxCooldownLabel
@onready var _mimic_device_label: Label = $Context/Contents/Columns/Shelter/MimicDeviceLabel
@onready var _mimic_timer_label: Label = $Context/Contents/Columns/Shelter/MimicTimerLabel
@onready var _mimic_suspicion_label: Label = $Context/Contents/Columns/Shelter/MimicSuspicionLabel
@onready var _suspicion_warning_indicator: Label = $Context/Contents/Columns/Shelter/SuspicionWarningIndicator
@onready var _detection_indicator: Label = $Context/Contents/Columns/Actions/DetectionIndicator

var _short_cooldown_text: String = ""
var _short_cooldown_remaining: float = 0.0
var _mimic_exit_feedback_remaining: float = 0.0

var _completion_text: String = ""
var _completion_remaining: float = 0.0

var _last_anger: int = -1
var _anger_flash_remaining: float = 0.0
var _anger_flash_duration: float = 0.65
var _anger_fill: StyleBoxFlat
var _anger_background: StyleBoxFlat
var _anger_accent: Color = DeveloperEmotions.TIER_COLORS[0]

var _is_final_hunt_active: bool = false
var _final_hunt_seconds_remaining: float = -1.0
var _urgency_elapsed_seconds: float = 0.0
var _berserk_notification_seconds_remaining: float = 0.0


func _ready() -> void:
	MicroTransition.install(self, self, false)
	$Utilities/PauseButton.pressed.connect(pause_requested.emit)
	$Utilities/AudioButton.pressed.connect(audio_settings_requested.emit)
	$Utilities/FullscreenButton.pressed.connect(fullscreen_requested.emit)
	MicroTransition.install(_berserk_notification, _berserk_notification, false)
	MicroTransition.install(_detection_indicator, _detection_indicator, false)
	$Hunt.hide()
	_anger_background = StyleBoxFlat.new()
	_anger_background.bg_color = Color("152330")
	_anger_background.set_border_width_all(2)
	_anger_background.border_color = Color("627789")
	_anger_fill = StyleBoxFlat.new()
	_anger_fill.bg_color = _anger_accent
	_anger_progress.add_theme_stylebox_override("background", _anger_background)
	_anger_progress.add_theme_stylebox_override("fill", _anger_fill)
	var bonus_fill: StyleBoxFlat = StyleBoxFlat.new()
	bonus_fill.bg_color = Color("ffd166")
	_overdrive_progress.add_theme_stylebox_override("background", _anger_background)
	_overdrive_progress.add_theme_stylebox_override("fill", bonus_fill)


func present_state(state: RoundHUDState) -> void:
	$Progress/Contents/SabotageCount.text = "SABOTAGE  %d / %d" % [state.completed_sabotages, state.total_sabotages] + ("  SECRET" if state.secret_completed else "")
	$Progress/Contents/SabotageProgress.max_value = maxi(state.total_sabotages, 1)
	$Progress/Contents/SabotageProgress.value = state.completed_sabotages
	$DeveloperPanel/Contents/Portrait.present(state.anger_tier, state.emotion_reaction)
	$DeveloperPanel/Contents/ReactionLabel.text = state.developer_reaction
	$Hunt.visible = state.final_hunt_seconds_remaining >= 0.0
	var interaction_prompt: String = state.interaction_prompt
	if _short_cooldown_remaining > 0.0 and not interaction_prompt.is_empty() and state.action_name.is_empty() and state.sabotage_cooldown_remaining <= 0.0:
		interaction_prompt = _short_cooldown_text
	var mimic_prompt: String = state.mimic_prompt
	if _mimic_exit_feedback_remaining > 0.0 and not mimic_prompt.is_empty():
		mimic_prompt = "NO SAFE EXIT — WAIT FOR CLEAR SPACE"
	$Context.visible = not interaction_prompt.is_empty() or not state.mimic_prompt.is_empty() or state.sandbox_seconds_remaining >= 0.0 or state.sandbox_cooldown_seconds_remaining > 0.0 or state.mimic_suspicion >= 0.0 or state.detected or not state.inspected_device_name.is_empty()
	_objective_label.text = "Escape the Sandbox" if state.is_in_sandbox else "Enrage the Developer"
	var show_completion: bool = _completion_remaining > 0.0 and state.action_name.is_empty() and not state.detected and state.inspected_device_name.is_empty() and _berserk_notification_seconds_remaining <= 0.0
	_objective_label.visible = not _is_final_hunt_active and state.action_name.is_empty() and not show_completion
	_present_anger_feedback(state)
	_anger_label.text = "ANGER %d%%" % state.anger
	_anger_tier_label.text = _get_tier_name(state.anger_tier)
	_anger_progress.max_value = state.win_threshold
	_overdrive_progress.max_value = state.max_anger - state.win_threshold
	_anger_progress.value = state.anger
	_overdrive_progress.value = state.anger - state.win_threshold
	_set_prompt(_interaction_prompt, interaction_prompt)
	var cooldown_visible: bool = state.sabotage_cooldown_remaining > 0.0
	$Context/Contents/Columns/Actions/InteractionPrompt/CooldownLock.visible = cooldown_visible
	$Context/Contents/Columns/Actions/CooldownProgress.visible = cooldown_visible
	$Context/Contents/Columns/Actions/CooldownProgress.value = state.sabotage_cooldown_progress * 100.0
	if cooldown_visible:
		_interaction_prompt.text = "     " + state.interaction_prompt
	_set_prompt(_mimic_prompt, mimic_prompt)
	_action_label.visible = not state.action_name.is_empty() or show_completion
	_action_label.text = _completion_text if show_completion else state.action_name
	_action_progress.visible = not state.action_name.is_empty()
	_action_progress.value = state.action_progress * 100.0
	_final_hunt_seconds_remaining = state.final_hunt_seconds_remaining
	_final_hunt_timer_label.visible = state.final_hunt_seconds_remaining >= 0.0
	_final_hunt_timer_icon.visible = _final_hunt_timer_label.visible
	if _final_hunt_timer_label.visible:
		_final_hunt_timer_label.text = "FINAL HUNT  %02ds" % ceili(state.final_hunt_seconds_remaining)
		var final_hunt_tint: Color = (
			Color("ff8178") if state.final_hunt_seconds_remaining <= 5.0 else Color("4dd0e1")
		)
		_final_hunt_timer_label.modulate = final_hunt_tint
		_final_hunt_timer_icon.modulate = final_hunt_tint
	else:
		_final_hunt_timer_label.scale = Vector2.ONE
		_final_hunt_timer_icon.scale = Vector2.ONE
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


static func cooldown_text(seconds: float) -> String:
	return "HACK COOLDOWN — %.1fs" % (ceilf(seconds * 10.0 - 0.00001) / 10.0 if seconds > 0.1 else 0.1)


func present_short_cooldown(seconds: float) -> void:
	_short_cooldown_text = cooldown_text(seconds)
	_short_cooldown_remaining = 0.35


func present_mimic_exit_blocked() -> void:
	_mimic_exit_feedback_remaining = 2.0


func present_final_hunt(_duration: float) -> void:
	_is_final_hunt_active = true
	_urgency_elapsed_seconds = 0.0
	_berserk_notification_seconds_remaining = 2.5
	_objective_label.hide()
	_berserk_notification.show()


func _process(delta: float) -> void:
	_short_cooldown_remaining = maxf(0.0, _short_cooldown_remaining - delta)
	_mimic_exit_feedback_remaining = maxf(0.0, _mimic_exit_feedback_remaining - delta)
	_completion_remaining = maxf(0.0, _completion_remaining - delta)
	if _anger_flash_remaining > 0.0:
		_anger_flash_remaining = maxf(0.0, _anger_flash_remaining - maxf(delta, 0.0))
		var strength: float = _anger_flash_remaining / _anger_flash_duration
		_anger_fill.bg_color = _anger_accent.lerp(Color.WHITE, strength * 0.65)
		_anger_background.border_color = Color("627789").lerp(_anger_accent, strength)
		_anger_label.modulate = Color.WHITE.lerp(_anger_accent, strength)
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
	_final_hunt_timer_icon.scale = Vector2.ONE * pulse_scale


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


func _present_anger_feedback(state: RoundHUDState) -> void:
	_anger_accent = DeveloperEmotions.TIER_COLORS[state.anger_tier]
	_anger_tier_label.modulate = _anger_accent
	_anger_progress.present_thresholds(state.anger_thresholds)
	if _last_anger >= 0 and state.anger > _last_anger:
		_anger_flash_duration = 1.1 if _last_anger < state.win_threshold and state.anger >= state.win_threshold else 0.65
		_anger_flash_remaining = _anger_flash_duration
	_last_anger = state.anger
	if _anger_flash_remaining <= 0.0:
		_anger_fill.bg_color = _anger_accent


func present_sabotage(effect_id: StringName, anger_delta: int) -> void:
	var title: String
	match effect_id:
		&"coffee_overflow": title = "COFFEE OVERFLOW"
		&"build_broken": title = "BUILD FAILED"
		&"volume_maxed": title = "VOLUME MAXED"
		&"database_dropped": title = "DATABASE DROPPED"
		&"disco_lights": title = "DISCO LIGHTS"
		&"vacuum_rampage": title = "VACUUM RAMPAGE"
		&"tv_haunted": title = "TV HAUNTED"
		&"alarm_midnight": title = "MIDNIGHT ALARM"
		_: return
	_completion_text = "%s!  +%d%%" % [title, anger_delta]
	_completion_remaining = 1.3
