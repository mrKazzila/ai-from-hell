extends Node2D
class_name RoundController

const SANDBOX_EXIT_TARGET_ID: StringName = &"sandbox_exit"

@onready var _house: House = $House
@onready var _agent: AIAgent = $Actors/AIAgent
@onready var _hud: RoundHUD = $Interface/HUD


func _ready() -> void:
	_agent.global_position = _house.get_sandbox_entry_point().global_position
	_agent.confine_to_sandbox(_house.get_sandbox_bounds())
	_sync_hud()


func _physics_process(_delta: float) -> void:
	var interaction_intent: StringName = _agent.get_interaction_intent()
	if interaction_intent == InteractionTarget.INTERACT_ACTION:
		request_interaction()
	elif interaction_intent == InteractionTarget.MIMIC_ACTION:
		request_mimic()
	_sync_hud()


func request_interaction() -> bool:
	return _request_action(InteractionTarget.INTERACT_ACTION)


func request_mimic() -> bool:
	return _request_action(InteractionTarget.MIMIC_ACTION)


func _request_action(action: StringName) -> bool:
	var target: InteractionTarget = get_nearest_target(action)
	if target == null:
		return false

	if action == InteractionTarget.INTERACT_ACTION and target.target_id == SANDBOX_EXIT_TARGET_ID:
		if not _leave_sandbox():
			return false

	return target.request_action(action)


func get_nearest_target(action: StringName) -> InteractionTarget:
	var available_targets: Array[InteractionTarget] = []
	for target: InteractionTarget in _house.get_interaction_targets():
		var is_sandbox_target: bool = target.target_id == SANDBOX_EXIT_TARGET_ID
		if _agent.is_in_sandbox() != is_sandbox_target:
			continue
		available_targets.append(target)

	return InteractionSelector.find_nearest(available_targets, _agent, action)


func _leave_sandbox() -> bool:
	if not _agent.is_in_sandbox():
		return false

	var exit_position: Vector2 = _house.get_sandbox_exit_point().global_position
	if _agent.can_occupy_position(exit_position):
		return _agent.release_from_sandbox(exit_position)

	var fallback_position: Vector2 = _house.get_sandbox_fallback_exit_point().global_position
	return _agent.release_from_sandbox(fallback_position)


func _sync_hud() -> void:
	_hud.present_state(
		_agent.is_in_sandbox(),
		get_nearest_target(InteractionTarget.INTERACT_ACTION),
		get_nearest_target(InteractionTarget.MIMIC_ACTION)
	)