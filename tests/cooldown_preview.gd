extends SceneTree

const OUTPUT_DIRECTORY: String = "res://build/hall-of-chaos-review"
var _failed: bool = false


func _initialize() -> void:
	call_deferred("_capture_states")


func _capture_states() -> void:
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIRECTORY)
	await _capture_device("SmartLight", "08-short-cooldown")
	await _capture_device("Server", "09-server-cooldown")
	quit(1 if _failed else 0)


func _capture_device(source_name: String, shot: String) -> void:
	var round: RoundController = load("res://game/round/round.tscn").instantiate() as RoundController
	round.tutorial_enabled = false
	root.add_child(round)
	for frame: int in range(120):
		if round.phase == RoundController.Phase.ACTIVE:
			break
		await physics_frame
	round.set_physics_process(false)
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	developer.global_position = Vector2(928.0, 464.0)
	var source: Device = round.get_node("House/InteractionTargets/" + source_name) as Device
	agent.release_from_sandbox(source.global_position)
	await physics_frame
	await physics_frame
	Input.action_press(&"interact")
	if not round.request_interaction():
		push_error("Preview could not start sabotage at " + source_name)
		_failed = true
	else:
		round._advance_sabotage(source.get_next_sabotage().duration)
		var work_pc: Device = round.get_node("House/InteractionTargets/WorkPC") as Device
		agent.global_position = work_pc.global_position
		await physics_frame
		await physics_frame
		round.request_interaction()
		round._sync_hud()
		await RenderingServer.frame_post_draw
		var error: Error = root.get_texture().get_image().save_png(OUTPUT_DIRECTORY.path_join(shot + ".png"))
		if error != OK:
			push_error("Failed to save cooldown screenshot: %s" % error_string(error))
			_failed = true
	Input.action_release(&"interact")
	round.queue_free()
	await process_frame
