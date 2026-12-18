extends SceneTree

var failures: int = 0
var capture: bool = false
var results_only: bool = false
var character_only: bool = false
var icons_only: bool = false
var hints_only: bool = false
var capture_directory: String = "res://build/ui_review"


func _initialize() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	character_only = "--character" in OS.get_cmdline_user_args()
	icons_only = "--icons" in OS.get_cmdline_user_args()
	hints_only = "--hints" in OS.get_cmdline_user_args()
	if hints_only:
		capture_directory = "res://build/hint-review/screenshots"
	if icons_only:
		capture_directory = "res://build/hud-icon-review/after"
	results_only = "--results" in OS.get_cmdline_user_args()
	if results_only:
		capture_directory = "res://build/secret-perfect-review/screenshots"
	if character_only:
		capture_directory = "res://build/pol-c-character-review/screenshots"
	call_deferred("_run")


func _run() -> void:
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(capture_directory)
	if hints_only:
		root.size = Vector2i(960, 540)
		var screen: ResultScreen = load("res://game/round/result_screen.tscn").instantiate() as ResultScreen
		root.add_child(screen)
		var result_data: RoundResult = RoundResult.new(RoundResult.Outcome.AGENT_CAPTURED, 35, 2, 42.6)
		screen.present(result_data)
		await _inspect(screen, "defeat_without_hint", root.size)
		screen.offer_hint(HintSelector.choose(result_data, ""))
		await _inspect(screen, "defeat_with_hint", root.size)
		screen._open_hint()
		await _inspect(screen, "hint_modal", root.size)
		print("Hint layouts: failures=%d" % failures)
		quit(1 if failures > 0 else 0)
		return
	for resolution: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		if icons_only and resolution == Vector2i(1920, 1080):
			continue
		root.size = resolution
		if icons_only:
			await _inspect_hunt(resolution)
		if character_only:
			await _inspect_character(resolution)
			continue
		if not results_only and not icons_only:
			var menu: MainMenu = load("res://game/ui/main_menu/main_menu.tscn").instantiate() as MainMenu
			root.add_child(menu)
			await _inspect(menu, "main_menu", resolution)
			for modal_name: String in ["HowToPlay", "Credits", "AudioSettings"]:
				var modal: Control = menu.get_node(modal_name) as Control
				modal.show()
				await _inspect(menu, modal_name, resolution)
				modal.hide()
			menu.queue_free()
			await process_frame
			var round: RoundController = load("res://game/round/round.tscn").instantiate() as RoundController
			root.add_child(round)
			for frame: int in range(8):
				await physics_frame
			await _inspect(round.get_node("Interface/HUD") as Control, "hud", resolution)
			round.request_pause()
			var pause: PauseMenu = round.get_node("Interface/PauseMenu") as PauseMenu
			await _inspect(pause, "pause", resolution)
			paused = false
			round.queue_free()
			await process_frame
		var result: ResultScreen = load("res://game/round/result_screen.tscn").instantiate() as ResultScreen
		root.add_child(result)
		for outcome: int in range(1, 7):
			if icons_only and outcome not in [RoundResult.Outcome.PERFECT_WIN, RoundResult.Outcome.SECRET_WIN]:
				continue
			var anger_values: Array[int] = [100, 115, 35, 100, 60, 115]
			var sabotage_counts: Array[int] = [7, 8, 2, 7, 4, 7]
			var elapsed_values: Array[float] = [123.4, 158.7, 42.6, 145.0, 360.0, 151.2]
			var result_data: RoundResult = RoundResult.new(outcome as RoundResult.Outcome, anger_values[outcome - 1], sabotage_counts[outcome - 1], elapsed_values[outcome - 1], outcome in [2, 6])
			result.present(result_data)
			await _inspect(result, "result_%s" % RoundResult.Outcome.keys()[outcome].to_lower(), resolution)
		result.queue_free()
		await process_frame
	if character_only:
		await _inspect_developer_reference()
	print("UI layouts: failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _inspect_hunt(resolution: Vector2i) -> void:
	var hud: RoundHUD = load("res://game/round/round_hud.tscn").instantiate() as RoundHUD
	root.add_child(hud)
	var state: RoundHUDState = RoundHUDState.new()
	state.total_sabotages = 8
	state.completed_sabotages = 7
	state.secret_completed = true
	state.anger = 115
	state.final_hunt_seconds_remaining = 22.0
	hud.present_final_hunt(25.0)
	hud.present_state(state)
	await _inspect(hud, "final_hunt_22s", resolution)
	state.final_hunt_seconds_remaining = 4.0
	hud.present_state(state)
	await _inspect(hud, "final_hunt_04s", resolution)
	hud.queue_free()
	await process_frame


func _inspect(screen: Control, title: String, resolution: Vector2i) -> void:
	for frame: int in range(4):
		await process_frame
	_check_bounds(screen, Rect2(0, 0, 960, 540))
	if capture:
		await RenderingServer.frame_post_draw
		var error: Error = root.get_texture().get_image().save_png("%s/%s_%dx%d.png" % [capture_directory, title, resolution.x, resolution.y])
		if error != OK:
			failures += 1
	print("Layout inspected: %s %s" % [title, resolution])


func _check_bounds(node: Node, bounds: Rect2) -> void:
	if node is Control:
		var control: Control = node as Control
		if not control.is_visible_in_tree():
			return
		if not bounds.grow(1).encloses(control.get_global_rect()):
			push_error("Outside viewport: %s %s" % [control.get_path(), control.get_global_rect()])
			failures += 1
		if control is ScrollContainer:
			return
		if control is Label and (control as Label).get_line_count() > (control as Label).get_visible_line_count():
			push_error("Clipped label: %s" % control.get_path())
			failures += 1
	for child: Node in node.get_children():
		_check_bounds(child, bounds)


func _inspect_character(resolution: Vector2i) -> void:
	var round: RoundController = load("res://game/round/round.tscn").instantiate() as RoundController
	root.add_child(round)
	round.set_physics_process(false)
	var hud: RoundHUD = round.get_node("Interface/HUD") as RoundHUD
	var developer: Developer = round.get_node("Actors/Developer") as Developer
	var emotions: DeveloperEmotions = developer.get_node("Emotions") as DeveloperEmotions
	var house: House = round.get_node("House") as House
	# Preview fixtures only: put the actor in view without running its brain.
	developer.global_position = Vector2(280, 190)
	var state: RoundHUDState = RoundHUDState.new()
	state.total_sabotages = 8
	for profile: DifficultyProfile in house.balance.difficulty_profiles:
		if profile.anger_min > 0 and not profile.is_berserk():
			state.anger_thresholds.append(profile.anger_min)
	for value: int in [0, 25, 50, 75, 100, 115]:
		state.anger = value
		state.anger_tier = house.balance.get_difficulty_profile(value).tier
		emotions.set_tier(state.anger_tier)
		emotions.advance(DeveloperEmotions.REACTION_SECONDS)
		state.emotion_reaction = emotions.reaction
		hud.present_state(state)
		hud._process(2.0)
		await _inspect(hud, "anger_%d" % value, resolution)
	for event: int in range(1, DeveloperEmotions.Reaction.size()):
		emotions.react(event as DeveloperEmotions.Reaction)
		state.emotion_reaction = emotions.reaction
		state.developer_reaction = emotions.get_caption()
		hud.present_state(state)
		await _inspect(hud, "reaction_%d" % event, resolution)
		emotions.advance(DeveloperEmotions.REACTION_SECONDS)
	round.queue_free()
	await process_frame


func _inspect_developer_reference() -> void:
	root.size = Vector2i(960, 540)
	var sheet: ColorRect = ColorRect.new()
	sheet.color = Color("101923")
	sheet.size = Vector2(960, 540)
	root.add_child(sheet)
	for event: int in range(DeveloperEmotions.Reaction.size()):
		var title: Label = Label.new()
		title.text = "DEFAULT" if event == 0 else DeveloperEmotions.reaction_caption(event as DeveloperEmotions.Reaction)
		title.position = Vector2(112 + event * 118, 10)
		title.add_theme_font_size_override("font_size", 12)
		sheet.add_child(title)
	for tier: int in range(DifficultyProfile.Tier.size()):
		var label: Label = Label.new()
		label.text = DeveloperEmotions.TIER_NAMES[tier]
		label.position = Vector2(8, 77 + tier * 99)
		label.add_theme_font_size_override("font_size", 12)
		sheet.add_child(label)
		for event: int in range(DeveloperEmotions.Reaction.size()):
			var portrait = preload("res://game/round/developer_portrait.gd").new()
			portrait.position = Vector2(124 + event * 118, 39 + tier * 99)
			portrait.size = Vector2(80, 88)
			sheet.add_child(portrait)
			portrait.present(tier as DifficultyProfile.Tier, event as DeveloperEmotions.Reaction)
	await _inspect(sheet, "developer_reference", Vector2i(960, 540))
	sheet.queue_free()
	await process_frame
