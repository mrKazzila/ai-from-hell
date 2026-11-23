extends Control
class_name RoundHUD

@onready var _objective_label: Label = $ObjectiveLabel
@onready var _interaction_prompt: Label = $InteractionPrompt
@onready var _mimic_prompt: Label = $MimicPrompt
@onready var _anger_label: Label = $AngerLabel
@onready var _action_label: Label = $ActionLabel
@onready var _action_progress: ProgressBar = $ActionProgress

var _highlighted_targets: Array[InteractionTarget] = []
var _is_final_hunt_active: bool = false


func present_state(
	is_in_sandbox: bool,
	interaction_target: InteractionTarget,
	mimic_target: InteractionTarget,
	anger: int,
	action_name: String,
	action_progress: float
) -> void:
	_objective_label.text = "Escape the Sandbox" if is_in_sandbox else "Enrage the Developer"
	if _is_final_hunt_active:
		_objective_label.text = "BERSERK MODE"
	_anger_label.text = "ANGER %d%%" % anger
	_set_prompt(_interaction_prompt, interaction_target, InteractionTarget.INTERACT_ACTION)
	if not is_in_sandbox and interaction_target != null and interaction_target.target_id == RoundController.SANDBOX_EXIT_TARGET_ID:
		_interaction_prompt.text = "[E]" if _is_final_hunt_active else "[E] Enter Sandbox"
	_set_prompt(_mimic_prompt, mimic_target, InteractionTarget.MIMIC_ACTION)
	_action_label.visible = not action_name.is_empty()
	_action_label.text = "" if action_name.is_empty() else "Sabotaging: %s" % action_name
	_action_progress.visible = not action_name.is_empty()
	_action_progress.value = action_progress * 100.0
	_update_highlights(interaction_target, mimic_target)


func present_final_hunt(_duration: float) -> void:
	_is_final_hunt_active = true


func _set_prompt(label: Label, target: InteractionTarget, action: StringName) -> void:
	label.visible = target != null
	label.text = "" if target == null else target.get_action_prompt(action)


func _update_highlights(
	interaction_target: InteractionTarget, mimic_target: InteractionTarget
) -> void:
	for target: InteractionTarget in _highlighted_targets:
		if is_instance_valid(target):
			target.set_highlighted(false)
	_highlighted_targets.clear()

	if interaction_target != null:
		_highlighted_targets.append(interaction_target)
	if mimic_target != null and not _highlighted_targets.has(mimic_target):
		_highlighted_targets.append(mimic_target)

	for target: InteractionTarget in _highlighted_targets:
		target.set_highlighted(true)