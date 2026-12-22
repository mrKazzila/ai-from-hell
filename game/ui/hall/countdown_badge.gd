extends PanelContainer
class_name CountdownBadge

const CREAM: Color = Color("fff1d6")
const GOLD: Color = Color("ffd166")
const ORANGE: Color = Color("ffae71")
const NAVY: Color = Color("101e32")
const CLOCK_PIXELS: Array[String] = [
	"....o....",
	"...ooo...",
	"..offfo..",
	".offhffo.",
	".offhhho.",
	".offfffo.",
	"..offfo..",
	"...ooo...",
	"....o....",
]

var explanatory: bool = false
var font_size: int = 11

var _time_label: Label
var _displayed_text: String = ""
var _displayed_color: Color = Color.TRANSPARENT

var text: String:
	get:
		return _time_label.text if _time_label != null else ""

var text_color: Color:
	get:
		return _displayed_color


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = NAVY
	panel_style.set_border_width_all(1)
	panel_style.border_color = GOLD
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 5
	panel_style.content_margin_right = 5
	panel_style.content_margin_top = 1
	panel_style.content_margin_bottom = 1
	panel_style.shadow_color = Color("080d18c0")
	panel_style.shadow_size = 2
	panel_style.shadow_offset = Vector2(0, 2)
	add_theme_stylebox_override("panel", panel_style)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var icon: TextureRect = TextureRect.new()
	icon.texture = _clock_texture()
	icon.custom_minimum_size = Vector2(12, 12)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	_time_label = Label.new()
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_time_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_time_label.add_theme_font_size_override("font_size", font_size)
	var bold_font: FontVariation = FontVariation.new()
	bold_font.base_font = get_theme_default_font()
	bold_font.variation_embolden = 0.5
	_time_label.add_theme_font_override("font", bold_font)
	_time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_time_label)
	hide()


func set_countdown(remaining: int) -> void:
	var compact_time: String = format_compact_time(remaining)
	if compact_time.is_empty():
		hide()
		return
	var value: String = "Leaderboard resets in %s" % compact_time if explanatory else compact_time
	var color: Color = countdown_color(remaining)
	if value != _displayed_text:
		_time_label.text = value
		_displayed_text = value
	if color != _displayed_color:
		_time_label.add_theme_color_override("font_color", color)
		_displayed_color = color
	if not visible:
		show()


static func format_compact_time(remaining: int) -> String:
	var safe_remaining: int = maxi(0, remaining)
	if safe_remaining >= 3600:
		@warning_ignore("integer_division")
		return "%dh %02dm" % [safe_remaining / 3600, (safe_remaining % 3600) / 60]
	if safe_remaining >= 60:
		@warning_ignore("integer_division")
		return "%dm" % (safe_remaining / 60)
	if safe_remaining > 0:
		return "%ds" % safe_remaining
	return ""


static func countdown_color(remaining: int) -> Color:
	if remaining > 1800:
		return CREAM
	if remaining >= 300:
		return GOLD
	return ORANGE


static func _clock_texture() -> Texture2D:
	var image: Image = Image.create(9, 9, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y: int in CLOCK_PIXELS.size():
		for x: int in CLOCK_PIXELS[y].length():
			var pixel: String = CLOCK_PIXELS[y].substr(x, 1)
			match pixel:
				"o":
					image.set_pixel(x, y, GOLD)
				"f":
					image.set_pixel(x, y, CREAM)
				"h":
					image.set_pixel(x, y, NAVY)
	return ImageTexture.create_from_image(image)