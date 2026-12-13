class_name MatchLines
extends Control
## The student's lines on a matching test: from the end of each left-hand word to the
## right-hand word it was matched with. Drawn over the paper's rows.

const LINE_WIDTH: float = 2.0
## Gap between a word and the end of a line.
const WORD_GAP: float = 6.0

## Each line: [the left word's Label, the right word's Label].
var lines: Array = []
var color: Color = Color.BLACK


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var to_me: Transform2D = get_global_transform().affine_inverse()
	for line in lines:
		var left: Label = line[0]
		var right: Label = line[1]
		if not is_instance_valid(left) or not is_instance_valid(right):
			continue
		var font: Font = left.get_theme_font("font")
		var text_width: float = font.get_string_size(left.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			left.get_theme_font_size("font_size")).x
		var start: Vector2 = to_me * left.get_global_transform() * Vector2(text_width + WORD_GAP, left.size.y * 0.5)
		var end: Vector2 = to_me * right.get_global_transform() * Vector2(-WORD_GAP, right.size.y * 0.5)
		draw_line(start, end, color, LINE_WIDTH, true)
