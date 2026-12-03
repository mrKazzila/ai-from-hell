extends SceneTree

var failures: int = 0
var checks: int = 0
var capture: bool = false


func _initialize() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	call_deferred("_run")


func check(label: String, actual: bool) -> void:
	checks += 1
	if not actual:
		failures += 1
	print("%s %s actual=%s expected=true" % ["PASS" if actual else "FAIL", label, actual])


func settle() -> void:
	for frame: int in range(4):
		await process_frame


func _run() -> void:
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for resolution: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		var round: RoundController = load("res://game/round/round.tscn").instantiate() as RoundController
		root.add_child(round)
		round.set_physics_process(false)
		var camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
		var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
		var npc: Developer = round.get_node("Actors/Developer") as Developer
		var overlay: CameraOverlay = round.get_node("Interface/CameraOverlay") as CameraOverlay
		var hud: Control = round.get_node("Interface/HUD") as Control
		await settle()
		var hud_transform: Transform2D = hud.get_global_transform_with_canvas()
		check("%s zoom and smoothing" % resolution, camera.zoom == Vector2.ONE * 1.35 and camera.position_smoothing_enabled)
		check("room width approximately 510 world px", absf(camera.config.world_frame.size.x / camera.zoom.x - 510) < 1)
		for point: Vector2 in [Vector2(112, 112), Vector2(880, 72), Vector2(880, 432), Vector2(80, 432)]:
			agent.global_position = point
			camera.configure(agent)
			await settle()
			var transform: Transform2D = agent.get_canvas_transform()
			var frame: Rect2 = camera.config.world_frame
			var world_visible: Rect2 = Rect2(transform.affine_inverse() * frame.position, frame.size / camera.zoom)
			check("%s bounded world at %s" % [resolution, point], camera.config.house_bounds.grow(1).encloses(world_visible))
			check("agent visible at %s" % point, frame.grow(-16).has_point(transform * point))
			check("HUD stays fixed", hud.get_global_transform_with_canvas().is_equal_approx(hud_transform))
			npc.global_position = Vector2(960, 512) - point
			await settle()
			check("offscreen developer warns before detection", overlay.warning_visible)
			check("warning stays in world frame", frame.has_point(overlay.marker_position))
			npc.global_position = point
			await settle()
			check("onscreen developer needs no edge warning", not overlay.warning_visible)
			agent.global_position = point + Vector2(8, 0)
			await settle()
			if capture:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://build/camera-review/%dx%d_%d_%d.png" % [resolution.x, resolution.y, point.x, point.y])
		# An interior move should advance the camera without immediately reaching its target.
		agent.global_position = Vector2(480, 256)
		camera.configure(agent)
		var before: Vector2 = camera.get_screen_center_position()
		agent.global_position += Vector2(80, 0)
		await settle()
		var after: Vector2 = camera.get_screen_center_position()
		check("smooth follow progresses without snapping", after.x > before.x and after.x < before.x + 80)
		agent.global_position = Vector2(880, 432)
		await settle()
		check("relocation immediately brings AI into view", camera.config.world_frame.grow(-16).has_point(agent.get_global_transform_with_canvas().origin))
		paused = true
		var paused_center: Vector2 = camera.get_screen_center_position()
		await settle()
		check("pause freezes camera", camera.get_screen_center_position().is_equal_approx(paused_center))
		paused = false
		round.queue_free()
		await process_frame
	print("Camera preview: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
