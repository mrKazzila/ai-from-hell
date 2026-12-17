extends SceneTree

const OUTPUT_DIRECTORY: String = "res://build/sabotage-cooldown-review/screenshots"


func _initialize() -> void:
	call_deferred("_capture_states")


func _capture_states() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIRECTORY)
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
	var work_pc: Device = round.get_node("House/InteractionTargets/WorkPC") as Device
	agent.release_from_sandbox(work_pc.global_position)
	await physics_frame
	await physics_frame
	round.sabotage_random.seed = 731
	Input.action_press(&"interact")
	if not round.request_interaction():
		push_error("Preview could not start sabotage")
		quit(1)
		return
	round.advance_gameplay(1.5)
	Input.action_release(&"interact")
	var server: Device = round.get_node("House/InteractionTargets/Server") as Device
	agent.global_position = server.global_position
	await physics_frame
	await physics_frame
	round._sync_hud()
	await _save_screenshot("locked")
	var profile: DifficultyProfile = developer.difficulty_profile.duplicate(true) as DifficultyProfile
	profile.move_speed_multiplier = 0.0
	profile.chase_speed_multiplier = 0.0
	profile.vision_distance = 0.0
	developer.set_difficulty_profile(profile)
	round.advance_gameplay(round.sabotage_cooldown_remaining)
	await _save_screenshot("unlocked")
	round.queue_free()
	await process_frame
	quit()


func _save_screenshot(state: String) -> void:
	for frame: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var error: Error = root.get_texture().get_image().save_png(OUTPUT_DIRECTORY.path_join(state + ".png"))
	if error != OK:
		push_error("Failed to save cooldown screenshot: %s" % error_string(error))
