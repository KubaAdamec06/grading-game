class_name HudStyle
extends RefCounted
## The look of the HUD's text: in the same handwriting as the papers, on things that could be
## on a teacher's desk (a sticky note for the points) or on a soft dark tag (hints and notes),
## instead of outlined debug text. Each label shrinks to fit its text.

const NOTE_PAPER := Color(1.0, 0.91, 0.52)
const NOTE_INK := Color(0.24, 0.17, 0.1)
const TAG_BACK := Color(0.09, 0.07, 0.06, 0.62)
const TAG_TEXT := Color(1.0, 0.96, 0.88)
const NOTE_TEXT := Color(1.0, 0.88, 0.55)
const SHADOW := Color(0.0, 0.0, 0.0, 0.28)
const NOTE_FONT_SIZE: int = 24
const TAG_FONT_SIZE: int = 21
## The handwriting runs small for its size: this much bigger matches the old text.
const HINT_FONT_SIZE: int = 20


## The points: a sticky note in the top corner, tilted a hair.
static func sticky_note(label: Label) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = NOTE_PAPER
	box.set_corner_radius_all(2)
	box.corner_radius_bottom_right = 10  # (A curled corner.)
	box.content_margin_left = 14.0
	box.content_margin_right = 16.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 10.0
	box.shadow_color = SHADOW
	box.shadow_size = 3
	box.shadow_offset = Vector2(2.0, 3.0)
	_plain(label, NOTE_INK, NOTE_FONT_SIZE, box)
	label.rotation_degrees = -1.5
	label.reset_size()


## A hint or a note: light handwriting on a soft dark tag.
static func tag(label: Label, color: Color = TAG_TEXT, font_size: int = TAG_FONT_SIZE) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = TAG_BACK
	box.set_corner_radius_all(8)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 6.0
	_plain(label, color, font_size, box)
	if is_equal_approx(label.anchor_left, label.anchor_right):
		label.reset_size()


## The hint line: a tag centred at the bottom, as wide as its text.
static func hint_line(label: Label) -> void:
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.offset_left = 0.0
	label.offset_right = 0.0
	tag(label, TAG_TEXT, HINT_FONT_SIZE)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.reset_size()


static func _plain(label: Label, color: Color, font_size: int, box: StyleBox) -> void:
	label.add_theme_font_override("font", PaperFonts.handwriting())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_stylebox_override("normal", box)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF  # (Its width is its text's, so no wrapping.)
