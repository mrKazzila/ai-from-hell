extends Label
class_name DeveloperThought
## Cosmetic timing uses its own RNG and only reads the NPC's current task.

const GENERAL := ["One thing at a time.", "Where was I?", "Give me a second."]
const WORK := ["Green on my machine.", "One tiny commit.", "CI wants a word.", "Friday deploy? Monday."]
const PATROL := ["That floorboard again.", "Even the fridge hums in C.", "Who moved my cable?", "Just stretching my legs."]
const DEBUG := ["Race condition?", "Off by one. Again.", "Where did zero go?", "Try the boring fix."]
const COFFEE := ["Refill the developer.", "Decaf is a typo.", "Hotfix in a mug.", "First sip. Then logs."]
const MEDIA := ["Finally, my song.", "A rare good rerun.", "Turn it up a bit.", "Nice bass line."]
const GRUMBLE := ["This was working.", "Another flaky test.", "Who touched this?", "Can I get a minute?", "What now?"]
const FURIOUS := ["Enough already!", "Oh, come on!", "Again?!", "No more surprises!", "I JUST fixed that!", "That's the last straw!"]

const FONT_SIZE: int = 13
const MAX_WIDTH: float = 136.0
const HISTORY_SIZE: int = 5

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _recent: Array[String] = []
var _until_next: float
var _remaining: float = 0.0
var _shown_state: DeveloperBrain.State
var _shown_activity: DeveloperBrain.Activity
var _shown_tier: DifficultyProfile.Tier
var _tail_large: ColorRect
var _tail_small: ColorRect


func _ready() -> void:
	rng.randomize()
	_until_next = rng.randf_range(2.0, 4.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_size_override("font_size", FONT_SIZE)
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = Color("f6dfb0")
	panel.border_color = Color("a96d46")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(3)
	panel.content_margin_left = 4
	panel.content_margin_right = 4
	panel.content_margin_top = 2
	panel.content_margin_bottom = 2
	add_theme_stylebox_override("normal", panel)
	add_theme_color_override("font_color", Color("3c3031"))
	_tail_large = ColorRect.new()
	_tail_large.color = panel.bg_color
	_tail_large.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail_large.size = Vector2(4, 4)
	add_child(_tail_large)
	_tail_small = ColorRect.new()
	_tail_small.color = panel.bg_color
	_tail_small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail_small.size = Vector2(2, 2)
	add_child(_tail_small)
	hide()


func dismiss() -> void:
	hide()
	text = ""
	_remaining = 0.0


func advance(delta: float, npc: Developer, frame: Rect2, reserved: Rect2, safe: bool) -> void:
	_until_next = maxf(0.0, _until_next - delta)
	var state: DeveloperBrain.State = npc.brain.state
	var activity: DeveloperBrain.Activity = npc.brain.activity
	var tier: DifficultyProfile.Tier = npc.difficulty_profile.tier
	var at_break: bool = state == DeveloperBrain.State.AMBIENT and npc.brain.ambient_at_target
	var transform_to_screen: Transform2D = npc.get_global_transform_with_canvas()
	var anchor: Vector2 = transform_to_screen.origin
	if (not safe or tier == DifficultyProfile.Tier.BERSERK
			or npc.get_emotion_reaction() != DeveloperEmotions.Reaction.NONE
			or not (state == DeveloperBrain.State.WORK or state == DeveloperBrain.State.PATROL or at_break)
			or not frame.grow(-24).has_point(anchor)):
		if visible:
			dismiss()
		return
	if visible:
		_remaining -= delta
		if _remaining <= 0 or state != _shown_state or activity != _shown_activity or tier != _shown_tier:
			dismiss()
	if visible:
		if not _place_by_npc(transform_to_screen, frame, reserved):
			dismiss()
		return
	if _until_next > 0:
		return

	var choices: Array = lines_for(state, activity, tier)
	for previous: String in _recent:
		choices.erase(previous)
	var line: String = choices[rng.randi_range(0, choices.size() - 1)]
	var font: Font = get_theme_font("font")
	var width: float = ceilf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	size = Vector2(minf(MAX_WIDTH, width + 10), 23 if width + 10 <= MAX_WIDTH else 38)
	text = line
	if not _place_by_npc(transform_to_screen, frame, reserved):
		text = ""
		_until_next = 0.5
		return

	_until_next = rng.randf_range(12.0, 20.0)
	_remaining = rng.randf_range(2.0, 3.0)
	_shown_state = state
	_shown_activity = activity
	_shown_tier = tier
	_recent.append(text)
	if _recent.size() > HISTORY_SIZE:
		_recent.pop_front()
	show()


func _place_by_npc(npc_transform: Transform2D, frame: Rect2, reserved: Rect2) -> bool:
	var bounds: Rect2 = frame.grow(-4)
	var x: float = clampf(npc_transform.origin.x - size.x / 2, bounds.position.x, bounds.end.x - size.x)
	var above: float = (npc_transform * Vector2(0, -25)).y - size.y
	var below: float = (npc_transform * Vector2(0, 22)).y
	for y: float in [above, below]:
		var option: Rect2 = Rect2(Vector2(x, y).round(), size)
		if bounds.encloses(option) and not reserved.intersects(option):
			position = option.position
			var tail_x: float = clampf(npc_transform.origin.x - position.x, 8.0, size.x - 8.0)
			var below_character: bool = y == below
			_tail_large.position = Vector2(tail_x + 2, -5 if below_character else size.y + 1)
			_tail_small.position = Vector2(tail_x + 5, -8 if below_character else size.y + 6)
			return true
	return false


static func lines_for(state: DeveloperBrain.State, activity: DeveloperBrain.Activity, tier: DifficultyProfile.Tier) -> Array:
	if tier == DifficultyProfile.Tier.FURIOUS:
		return FURIOUS.duplicate()
	var context: Array = WORK if state == DeveloperBrain.State.WORK else PATROL
	match activity:
		DeveloperBrain.Activity.THINKING: context = DEBUG
		DeveloperBrain.Activity.COFFEE_BREAK: context = COFFEE
		DeveloperBrain.Activity.TV_BREAK: context = MEDIA
	if tier >= DifficultyProfile.Tier.ANNOYED:
		if activity != DeveloperBrain.Activity.NONE:
			return context + GRUMBLE.slice(3)
		return GRUMBLE + GENERAL
	return context + GENERAL
