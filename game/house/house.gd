extends Node2D
class_name House

const WORLD_SOLID_MASK: int = 1
const VISION_BLOCKER_MASK: int = 16


func get_sandbox_entry_point() -> Marker2D:
	return $SpawnPoints/SandboxEntry


func get_sandbox_exit_point() -> Marker2D:
	return $SpawnPoints/SandboxExit


func get_sandbox_fallback_exit_point() -> Marker2D:
	return $SpawnPoints/FallbackExit


func get_sandbox_bounds() -> Rect2:
	var sandbox_position: Vector2 = $Sandbox.global_position
	return Rect2(sandbox_position + Vector2(-40.0, -24.0), Vector2(80.0, 48.0))


func get_interaction_targets() -> Array[InteractionTarget]:
	var targets: Array[InteractionTarget] = []
	for child: Node in $InteractionTargets.get_children():
		if child is InteractionTarget:
			targets.append(child as InteractionTarget)
	return targets