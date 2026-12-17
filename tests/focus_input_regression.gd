extends SceneTree


func _initialize() -> void:
	call_deferred("_check_interrupted_input")


func _check_interrupted_input() -> void:
	var player_input: PlayerInput = PlayerInput.new()
	root.add_child(player_input)
	Input.action_press(&"move_right")
	Input.action_press(&"interact")
	if player_input.get_movement_vector() != Vector2.RIGHT:
		push_error("Movement setup did not register")
		quit(1)
		return
	if player_input.get_interaction_intent() != &"interact":
		push_error("Interaction setup did not register")
		quit(1)
		return

	player_input.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	if player_input.get_movement_vector() != Vector2.ZERO or player_input.is_interaction_held():
		push_error("Gameplay input stayed pressed after window focus loss")
		quit(1)
		return

	Input.action_press(&"interact")
	if player_input.get_interaction_intent() != &"interact":
		push_error("Interaction did not recover after focus returned")
		quit(1)
		return

	Input.action_release(&"interact")
	Input.action_release(&"move_right")

	Input.action_press(&"move_left")
	var shortcut_event: InputEventKey = InputEventKey.new()
	shortcut_event.keycode = KEY_META
	shortcut_event.pressed = true
	shortcut_event.meta_pressed = true
	Input.parse_input_event(shortcut_event)
	Input.flush_buffered_events()
	if player_input.get_movement_vector() != Vector2.ZERO:
		push_error("Gameplay input stayed pressed when Command shortcut began without focus loss")
		quit(1)
		return

	Input.action_release(&"move_left")
	print("Focus loss and Command shortcut clear gameplay input")
	quit()
