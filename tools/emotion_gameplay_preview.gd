extends SceneTree
## Captures presentation states in the real Round scene at its normal camera zoom.

const OUTPUT_DIR: String = "res://build/emotion-r1-review"


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var round: RoundController = load("res://game/round/round.tscn").instantiate() as RoundController
	round.tutorial_enabled = false
	root.add_child(round)
	for frame: int in 8:
		await physics_frame
	round.set_physics_process(false)
	round.phase = RoundController.Phase.ACTIVE
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var agent: AIAgent = round.get_node("Actors/AIAgent") as AIAgent
	var emotions: DeveloperEmotions = developer.get_node("Emotions") as DeveloperEmotions
	var thought: DeveloperThought = round.get_node("Interface/DeveloperThought") as DeveloperThought
	var camera: RoomCamera = round.get_node("Camera2D") as RoomCamera
	agent.global_position = developer.global_position + Vector2(82, 30)
	for frame: int in 45:
		await process_frame
	print("Gameplay camera zoom: %s" % camera.zoom)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	await _shot("suspicious", emotions, thought, camera, DeveloperEmotions.Icon.SUSPICIOUS)
	await _shot("angry", emotions, thought, camera, DeveloperEmotions.Icon.FURIOUS)
	await _shot("thinking", emotions, thought, camera, DeveloperEmotions.Icon.THINKING)
	round.set_process(false)
	await _shot("thought", emotions, thought, camera, DeveloperEmotions.Icon.NONE)
	round.set_process(true)
	await _shot("chase", emotions, thought, camera, DeveloperEmotions.Icon.CHASE)
	await _shot("final_hunt", emotions, thought, camera, DeveloperEmotions.Icon.BERSERK)
	round.queue_free()
	quit()


func _shot(name: String, emotions: DeveloperEmotions, thought: DeveloperThought, camera: RoomCamera, expected: DeveloperEmotions.Icon) -> void:
	emotions.reset()
	thought.dismiss()
	thought._until_next = 999.0
	match name:
		"suspicious":
			emotions.set_tier(DifficultyProfile.Tier.SUSPICIOUS)
			emotions.advance(DeveloperEmotions.REACTION_SECONDS)
		"angry":
			emotions.set_tier(DifficultyProfile.Tier.FURIOUS)
			emotions.advance(DeveloperEmotions.REACTION_SECONDS)
		"thinking":
			emotions.set_context(DeveloperBrain.State.AMBIENT, &"")
			emotions.set_activity(DeveloperBrain.Activity.THINKING)
		"thought":
			thought._until_next = 0.0
			thought.advance(0.016, emotions.get_parent() as Developer, camera.config.world_frame, Rect2(), true)
		"chase": emotions.set_context(DeveloperBrain.State.CHASE, &"")
		"final_hunt":
			emotions.set_tier(DifficultyProfile.Tier.BERSERK)
			emotions.advance(DeveloperEmotions.REACTION_SECONDS)
	emotions.advance(0.2)
	for frame: int in 4:
		await process_frame
	if emotions.get_icon() != expected:
		push_error("Unexpected icon in %s: icon=%d tier=%d state=%d enabled=%s thought=%s" % [name, emotions.get_icon(), emotions.tier, emotions.state, emotions._enabled, emotions._thought_visible])
	if name == "thought" and not thought.visible:
		var npc: Developer = emotions.get_parent() as Developer
		push_error("Thought bubble missing: brain=%d tier=%d reaction=%d anchor=%s frame=%s next=%s size=%s minimum=%s" % [npc.brain.state, npc.difficulty_profile.tier, npc.get_emotion_reaction(), npc.get_global_transform_with_canvas().origin, camera.config.world_frame, thought._until_next, thought.size, thought.get_combined_minimum_size()])
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT_DIR, name])
	var frame: Rect2 = camera.config.world_frame
	var world_image: Image = root.get_texture().get_image().get_region(Rect2i(Vector2i(frame.position), Vector2i(frame.size)))
	var error: Error = world_image.save_png(path)
	print("Gameplay preview %s: %s" % [name, error_string(error)])
