extends SceneTree
## Local visual review sheet. Run with the pinned Godot editor and --script.

const OUTPUT_PATH: String = "res://build/emotion-review/contact_sheet.png"
const LABELS: Array[String] = [
	"CALM", "ANNOYED", "SUSPICIOUS", "FURIOUS",
	"FINAL HUNT", "STARTLED", "LOST AI", "INVESTIGATING",
	"CHASE", "THINKING", "COFFEE", "TV",
	"MUSIC"
]
const EXPECTED: Array[int] = [
	DeveloperEmotions.Icon.NONE, DeveloperEmotions.Icon.ANNOYED,
	DeveloperEmotions.Icon.SUSPICIOUS, DeveloperEmotions.Icon.FURIOUS,
	DeveloperEmotions.Icon.BERSERK, DeveloperEmotions.Icon.SHOCK,
	DeveloperEmotions.Icon.QUESTION, DeveloperEmotions.Icon.ALERT,
	DeveloperEmotions.Icon.CHASE, DeveloperEmotions.Icon.THINKING,
	DeveloperEmotions.Icon.COFFEE, DeveloperEmotions.Icon.TV,
	DeveloperEmotions.Icon.MUSIC
]
var failures: int = 0


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var background: ColorRect = ColorRect.new()
	background.color = Color("18202f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	for index: int in LABELS.size():
		var developer: Developer = load("res://game/developer/developer.tscn").instantiate() as Developer
		var column: int = index % 4
		var row: int = index / 4
		developer.position = Vector2(135 + column * 230, 110 + row * 116)
		developer.scale = Vector2.ONE * 1.35
		root.add_child(developer)
		var emotions: DeveloperEmotions = developer.get_node("Emotions") as DeveloperEmotions
		emotions.set_screen_frame(Rect2(0, 0, 960, 540))
		_configure(emotions, index)
		emotions.advance(0.2)
		_check("preview %s" % LABELS[index], emotions.get_icon() == EXPECTED[index])
		var label: Label = Label.new()
		label.text = LABELS[index]
		label.position = Vector2(45 + column * 230, 132 + row * 116)
		label.size = Vector2(180, 24)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color("f2c076"))
		label.add_theme_font_size_override("font_size", 13)
		root.add_child(label)
	for frame: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/emotion-review"))
	var error: Error = root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTPUT_PATH))
	print("Emotion contact sheet: %s (%s)" % [OUTPUT_PATH, error_string(error)])
	_check_transitions()
	print("Emotion presentation: failures=%d" % failures)
	quit(0 if error == OK and failures == 0 else 1)


func _check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error("Emotion check failed: " + label)


func _check_transitions() -> void:
	var emotions: DeveloperEmotions = DeveloperEmotions.new()
	root.add_child(emotions)
	emotions.set_context(DeveloperBrain.State.AMBIENT, &"coffee_machine")
	emotions.set_activity(DeveloperBrain.Activity.COFFEE_BREAK)
	_check("coffee activity", emotions.get_icon() == DeveloperEmotions.Icon.COFFEE)
	emotions.set_context(DeveloperBrain.State.INVESTIGATE, &"")
	_check("investigation replaces activity", emotions.get_icon() == DeveloperEmotions.Icon.ALERT)
	emotions.react(DeveloperEmotions.Reaction.LOST_AI)
	_check("lost AI replaces alert", emotions.get_icon() == DeveloperEmotions.Icon.QUESTION)
	emotions.set_context(DeveloperBrain.State.CHASE, &"")
	emotions.set_thought_visible(true)
	_check("chase outranks thought", emotions.get_icon() == DeveloperEmotions.Icon.CHASE)
	emotions.set_context(DeveloperBrain.State.CAPTURE, &"")
	_check("capture clears indicator", emotions.get_icon() == DeveloperEmotions.Icon.NONE and emotions._shown_icon == DeveloperEmotions.Icon.NONE)
	emotions.reset()
	emotions.react(DeveloperEmotions.Reaction.SABOTAGE)
	emotions.advance(DeveloperEmotions.REACTION_SECONDS)
	_check("reaction begins smooth fade", emotions.get_icon() == DeveloperEmotions.Icon.NONE and emotions._fade > 0.0)
	emotions.advance(DeveloperEmotions.FADE_SECONDS)
	_check("reaction fully disappears", emotions._shown_icon == DeveloperEmotions.Icon.NONE)
	emotions.reset()
	_check("restart resets presentation", emotions.get_icon() == DeveloperEmotions.Icon.NONE and emotions.reaction == DeveloperEmotions.Reaction.NONE)
	emotions.queue_free()


func _configure(emotions: DeveloperEmotions, index: int) -> void:
	var tier: DifficultyProfile.Tier = DifficultyProfile.Tier.CALM
	match index:
		1: tier = DifficultyProfile.Tier.ANNOYED
		2: tier = DifficultyProfile.Tier.SUSPICIOUS
		3: tier = DifficultyProfile.Tier.FURIOUS
		4: tier = DifficultyProfile.Tier.BERSERK
	emotions.set_tier(tier)
	emotions.advance(DeveloperEmotions.REACTION_SECONDS)
	match index:
		5: emotions.react(DeveloperEmotions.Reaction.SABOTAGE)
		6:
			emotions.set_context(DeveloperBrain.State.INVESTIGATE, &"")
			emotions.react(DeveloperEmotions.Reaction.LOST_AI)
		7: emotions.set_context(DeveloperBrain.State.INVESTIGATE, &"")
		8: emotions.set_context(DeveloperBrain.State.CHASE, &"")
		9:
			emotions.set_context(DeveloperBrain.State.AMBIENT, &"")
			emotions.set_activity(DeveloperBrain.Activity.THINKING)
		10:
			emotions.set_context(DeveloperBrain.State.AMBIENT, &"coffee_machine")
			emotions.set_activity(DeveloperBrain.Activity.COFFEE_BREAK)
		11:
			emotions.set_context(DeveloperBrain.State.AMBIENT, &"television")
			emotions.set_activity(DeveloperBrain.Activity.TV_BREAK)
		12:
			emotions.set_context(DeveloperBrain.State.AMBIENT, &"smart_speaker")
			emotions.set_activity(DeveloperBrain.Activity.TV_BREAK)
