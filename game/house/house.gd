extends Node2D
class_name House

const WORLD_SOLID_MASK: int = 1
const VISION_BLOCKER_MASK: int = 16

@export var balance: GameBalance

@onready var _sandbox: Sandbox = $Sandbox

var _final_hunt_active: bool = false
var _final_hunt_elapsed_seconds: float = 0.0


func _ready() -> void:
	_sandbox.balance = balance
	for device: Device in get_devices():
		device.configure(balance)
	set_process(false)


func _process(delta: float) -> void:
	if not _final_hunt_active:
		return

	_final_hunt_elapsed_seconds += delta
	present_sandbox_accent(0.65 + 0.35 * sin(_final_hunt_elapsed_seconds * TAU))


func get_sandbox_entry_point() -> Marker2D:
	return $SpawnPoints/SandboxEntry


func get_sandbox_exit_point() -> Marker2D:
	return $SpawnPoints/SandboxExit


func get_sandbox_fallback_exit_point() -> Marker2D:
	return $SpawnPoints/FallbackExit


func get_emergency_exit_point() -> Marker2D:
	return $SpawnPoints/EmergencyExit


func get_developer_start_point() -> Marker2D:
	return $SpawnPoints/DeveloperStart


func get_patrol_points() -> Array[Marker2D]:
	var patrol_points: Array[Marker2D] = []
	for child: Node in $PatrolPoints.get_children():
		if child is Marker2D:
			patrol_points.append(child as Marker2D)
	return patrol_points


func get_sandbox_bounds() -> Rect2:
	var sandbox_position: Vector2 = $Sandbox.global_position
	return Rect2(sandbox_position + Vector2(-40.0, -24.0), Vector2(80.0, 48.0))


func get_sandbox() -> Sandbox:
	return _sandbox


func find_relocation_target(
	origin: Vector2, excluded_device_id: StringName, agent: AIAgent
) -> Device:
	var nearest_device: Device
	var nearest_distance_squared: float = INF
	for device: Device in get_devices():
		if (
			device.target_id == excluded_device_id
			or not device.is_action_available(InteractionTarget.MIMIC_ACTION)
			or not device.has_safe_mimic_exit(agent)
		):
			continue
		var distance_squared: float = origin.distance_squared_to(device.global_position)
		if distance_squared < nearest_distance_squared:
			nearest_device = device
			nearest_distance_squared = distance_squared
	return nearest_device


func get_devices() -> Array[Device]:
	var devices: Array[Device] = []
	for target: InteractionTarget in get_interaction_targets():
		if target is Device:
			devices.append(target as Device)
	return devices


func present_sandbox_accent(strength: float) -> void:
	var outline: Line2D = $Sandbox/CageOutline
	outline.width = lerpf(3.0, 7.0, strength)
	outline.default_color = Color(0.3, 0.82, 0.91).lerp(Color.WHITE, strength)


func start_final_hunt_presentation(_duration: float) -> void:
	if _final_hunt_active:
		return

	_final_hunt_active = true
	_final_hunt_elapsed_seconds = 0.0
	present_sandbox_accent(1.0)
	set_process(true)


func stop_final_hunt_presentation(_result: RoundResult) -> void:
	_final_hunt_active = false
	set_process(false)


func get_interaction_targets() -> Array[InteractionTarget]:
	var targets: Array[InteractionTarget] = []
	for child: Node in $InteractionTargets.get_children():
		if child is InteractionTarget:
			targets.append(child as InteractionTarget)
	return targets