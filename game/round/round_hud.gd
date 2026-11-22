extends Control
class_name RoundHUD

@onready var _objective_label: Label = $ObjectiveLabel
@onready var _interaction_prompt: Label = $InteractionPrompt
@onready var _mimic_prompt: Label = $MimicPrompt

var _highlighted_targets: Array[InteractionTarget] = []


func present_state(
	is_in_sandbox: bool,
	interaction_target: InteractionTarget,
	mimic_target: InteractionTarget
) -> void:
	_objective_label.text = "Escape the Sandbox" if is_in_sandbox else "Enrage the Developer"
	_set_prompt(_interaction_prompt, interaction_target, InteractionTarget.INTERACT_ACTION)
	_set_prompt(_mimic_prompt, mimic_target, InteractionTarget.MIMIC_ACTION)
	_update_highlights(interaction_target, mimic_target)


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