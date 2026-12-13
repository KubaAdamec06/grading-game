class_name RuledPaper
extends Control
## The printed lines on a test sheet, drawn behind the writing: a faint rule under each line
## of the test and a red margin down the left. The panel tells it which rows to follow.

const RULE_COLOR := Color(0.55, 0.68, 0.85, 0.55)
const LEFT_MARGIN_COLOR := Color(0.9, 0.45, 0.45, 0.6)
## The red margin's distance from the sheet's left edge (pixels).
const LEFT_MARGIN_X: float = 18.0
const LINE_WIDTH: float = 1.0

## How far the sheet reaches past this node on each side (its margin): the lines run edge to edge.
var bleed: float = 0.0
## Draw a rule under each of these (rows of the test, any Controls on the sheet).
var ruled_rows: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var left_x: float = LEFT_MARGIN_X - bleed
	draw_line(Vector2(left_x, -bleed), Vector2(left_x, size.y + bleed), LEFT_MARGIN_COLOR, LINE_WIDTH)
	for row in ruled_rows:
		if not is_instance_valid(row) or not row.is_inside_tree():
			continue
		var y: float = _local(row).end.y
		draw_line(Vector2(-bleed, y), Vector2(size.x + bleed, y), RULE_COLOR, LINE_WIDTH)


## `control`'s rectangle in this node's coordinates (both lie on the same, maybe tilted, sheet).
func _local(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_transform() \
		* Rect2(Vector2.ZERO, control.size)
