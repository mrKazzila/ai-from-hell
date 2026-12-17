extends Node2D
class_name House

const WORLD_SOLID_MASK: int = 1
const VISION_BLOCKER_MASK: int = 16
const BLACKOUT_TINT: Color = Color(0.48, 0.53, 0.64, 1.0)
const UNLIT_DECOR_SHADER: Shader = preload("res://game/house/unlit_decor.gdshader")

@export var balance: GameBalance

@onready var _sandbox: Sandbox = $Sandbox

func _ready() -> void:
	_sandbox.balance = balance
	for device: Device in get_devices():
		device.configure(balance)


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


func configure_developer_search(brain: DeveloperBrain) -> void:
	var points: Array[Vector2] = []
	var focus: Dictionary[Vector2, Vector2] = {}
	var rooms: Dictionary[Vector2, int] = {}
	for marker: Marker2D in $SearchPoints.get_children():
		points.append(marker.global_position)
		focus[marker.global_position] = marker.global_position + Vector2(marker.get_meta(&"look_offset"))
	for point: Vector2 in points:
		rooms[point] = int(point.x >= 464.0) + 2 * int(point.y >= 272.0)
	for marker: Marker2D in get_patrol_points():
		var point: Vector2 = marker.global_position
		rooms[point] = int(point.x >= 464.0) + 2 * int(point.y >= 272.0)
	brain.configure_search_points(points, focus, rooms)


func get_sandbox_bounds() -> Rect2:
	var sandbox_position: Vector2 = $Sandbox.global_position
	return Rect2(sandbox_position + Vector2(-14.0, -5.0), Vector2(28.0, 10.0))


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


func start_final_hunt_presentation(_duration: float) -> void:
	_sandbox.set_final_hunt_accent(true)


func stop_final_hunt_presentation(_result: RoundResult) -> void:
	_sandbox.set_final_hunt_accent(false)


func get_interaction_targets() -> Array[InteractionTarget]:
	var targets: Array[InteractionTarget] = []
	for child: Node in $InteractionTargets.get_children():
		if child is InteractionTarget:
			targets.append(child as InteractionTarget)
	return targets


func turn_off_lights() -> void:
	modulate = BLACKOUT_TINT
	# Cancel the inherited house tint so the cell and its glow stay fully lit.
	_sandbox.modulate = Color(
		1.0 / BLACKOUT_TINT.r, 1.0 / BLACKOUT_TINT.g, 1.0 / BLACKOUT_TINT.b, 1.0
	)
	var ambience: RoomAmbience = $RoomAmbience
	ambience.turn_off_lights()
	var unlit_material: ShaderMaterial = ShaderMaterial.new()
	unlit_material.shader = UNLIT_DECOR_SHADER
	$EnvironmentDetails.material = unlit_material
