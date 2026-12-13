class_name MatchLines
extends Control
## The student's lines on a matching test: from the end of each left-hand word to the
## right-hand word it was matched with. Drawn over the paper's rows. With the matching help,
## wrong lines flash or stay red, and at the top tier a dashed line shows the right partner.

const LINE_WIDTH: float = 2.0
## Gap between a word and the end of a line.
const WORD_GAP: float = 6.0
const DASH: float = 6.0
const HINT_COLOR := Color(0.85, 0.2, 0.15)
const PARTNER_COLOR := Color(0.15, 0.45, 0.2)

## Each line: [the left word's Label, the chosen right word's Label, wrong?, the right partner's Label].
var lines: Array = []
var color: Color = Color.BLACK
## How much the matching help shows (Upgrades.Hint).
var hint: Upgrades.Hint = Upgrades.Hint.NONE
## While a FLASH hint fades: 1 = fully red, 0 = gone.
var flash: float = 0.0:
	set(value):
		flash = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The colour line `line` is drawn in now.
func color_of(line: Array) -> Color:
	if not line[2] or hint == Upgrades.Hint.NONE:
		return color
	if hint == Upgrades.Hint.FLASH:
		return color.lerp(HINT_COLOR, flash)
	return HINT_COLOR


func _draw() -> void:
	for line in lines:
		var left: Label = line[0]
		var right: Label = line[1]
		if not is_instance_valid(left) or not is_instance_valid(right):
			continue
		var start: Vector2 = _start_of(left)
		draw_line(start, _end_at(right), color_of(line), LINE_WIDTH, true)
		var partner: Label = line[3]
		if hint == Upgrades.Hint.ANSWER and line[2] and is_instance_valid(partner):
			draw_dashed_line(start, _end_at(partner), PARTNER_COLOR, LINE_WIDTH, DASH, true, true)


## Just after the left word's text (on the paper, however it is tilted).
func _start_of(left: Label) -> Vector2:
	var font: Font = left.get_theme_font("font")
	var text_width: float = font.get_string_size(left.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		left.get_theme_font_size("font_size")).x
	return get_global_transform().affine_inverse() * left.get_global_transform() \
		* Vector2(text_width + WORD_GAP, left.size.y * 0.5)


## Just before the right word.
func _end_at(right: Label) -> Vector2:
	return get_global_transform().affine_inverse() * right.get_global_transform() \
		* Vector2(-WORD_GAP, right.size.y * 0.5)
