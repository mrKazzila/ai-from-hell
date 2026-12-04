extends SceneTree
## Native visual/performance probe. tools/ is excluded from Web exports.

const ROUND_SCENE: PackedScene = preload("res://game/round/round.tscn")
const OUTPUT: String = "res://build/pol-d-review/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var round: RoundController = ROUND_SCENE.instantiate() as RoundController
	root.add_child(round)
	for frame: int in range(10):
		await process_frame
	round.set_physics_process(false)
	var ambience: Node2D = round.get_node("House/RoomAmbience") as Node2D
	var glow: Node2D = round.get_node("House/Sandbox/Glow") as Node2D
	var sandbox: Sandbox = round.get_node("House/Sandbox") as Sandbox
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	for pass_index: int in range(4):
		var enabled: bool = pass_index % 2 == 1
		for effect: Node2D in [ambience, glow]:
			effect.visible = enabled
			effect.set_process(enabled)
		for frame: int in range(30):
			await process_frame
		var frame_ms: Array[float] = []
		var process_ms: Array[float] = []
		var draws: Array[float] = []
		var previous: int = Time.get_ticks_usec()
		for frame: int in range(240):
			await process_frame
			var now: int = Time.get_ticks_usec()
			frame_ms.append((now - previous) / 1000.0)
			previous = now
			process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		frame_ms.sort()
		process_ms.sort()
		draws.sort()
		print("POL-D PROFILE enabled=%s frame_p50_ms=%.3f frame_p95_ms=%.3f process_p95_ms=%.3f draws_p50=%d nodes=%d" % [enabled, frame_ms[120], frame_ms[228], process_ms[228], draws[120], get_node_count()])
	if "--capture" in OS.get_cmdline_user_args():
		await _capture("sandbox_idle")
		sandbox.begin_visit()
		await _capture("sandbox_visit")
		sandbox.advance(26.0)
		await _capture("sandbox_warning")
		sandbox.end_visit()
		await _capture("sandbox_cooldown")
		sandbox.set_final_hunt_accent(true)
		await _capture("sandbox_final_hunt")
		sandbox.set_final_hunt_accent(false)
		for point: Vector2 in [Vector2(350, 130), Vector2(820, 180), Vector2(820, 410), Vector2(140, 400)]:
			agent.global_position = point
			camera.configure(agent)
			await _capture("room_%d_%d" % [point.x, point.y])
	round.queue_free()
	await process_frame
	quit()


func _capture(label: String) -> void:
	for frame: int in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	var error: Error = root.get_texture().get_image().save_png(OUTPUT + label + ".png")
	print("POL-D CAPTURE %s error=%s" % [label, error_string(error)])
