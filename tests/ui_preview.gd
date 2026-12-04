extends SceneTree

var failures: int = 0
var capture: bool = false
var results_only: bool = false
var capture_directory: String = "res://build/ui_review"


func _initialize() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	results_only = "--results" in OS.get_cmdline_user_args()
	if results_only:
		capture_directory = "res://build/pol-c-review/screenshots"
	call_deferred("_run")


func _run() -> void:
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(capture_directory)
	for resolution: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		if not results_only:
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
		for outcome: int in range(1, 6):
			var anger_values: Array[int] = [100, 115, 35, 100, 60]
			var sabotage_counts: Array[int] = [6, 8, 2, 7, 4]
			var elapsed_values: Array[float] = [123.4, 158.7, 42.6, 145.0, 360.0]
			var result_data: RoundResult = RoundResult.new(outcome as RoundResult.Outcome, anger_values[outcome - 1], sabotage_counts[outcome - 1], elapsed_values[outcome - 1], outcome == 2)
			result.present(result_data)
			await _inspect(result, "result_%s" % RoundResult.Outcome.keys()[outcome].to_lower(), resolution)
		result.queue_free()
		await process_frame
	print("UI layouts: failures=%d" % failures)
	quit(1 if failures > 0 else 0)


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
