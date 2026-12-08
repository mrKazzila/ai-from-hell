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
const MAX_WIDTH: float = 188.0
const HISTORY_SIZE: int = 5

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _recent: Array[String] = []
var _until_next: float
var _remaining: float = 0.0
var _shown_state: DeveloperBrain.State
var _shown_activity: DeveloperBrain.Activity
var _shown_tier: DifficultyProfile.Tier


func _ready() -> void:
	rng.randomize()
	_until_next = rng.randf_range(2.0, 4.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_theme_font_size_override("font_size", FONT_SIZE)
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = Color("18202f")
	panel.set_border_width_all(1)
	panel.content_margin_left = 5
	panel.content_margin_right = 5
	panel.content_margin_top = 2
	panel.content_margin_bottom = 2
	add_theme_stylebox_override("normal", panel)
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
	text = choices[rng.randi_range(0, choices.size() - 1)]
	var font: Font = get_theme_font("font")
	var width: float = ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	size = Vector2(minf(MAX_WIDTH, width + 12), 23)
	if not _place_by_npc(transform_to_screen, frame, reserved):
		text = ""
		_until_next = 0.5
		return

	var ink: Color = DeveloperEmotions.TIER_COLORS[tier]
	(get_theme_stylebox("normal") as StyleBoxFlat).border_color = ink
	add_theme_color_override("font_color", ink)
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
	var above: float = (npc_transform * Vector2(0, -61)).y - size.y
	var below: float = (npc_transform * Vector2(0, 18)).y
	for y: float in [above, below]:
		var option: Rect2 = Rect2(Vector2(x, y).round(), size)
		if bounds.encloses(option) and not reserved.intersects(option):
			position = option.position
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
