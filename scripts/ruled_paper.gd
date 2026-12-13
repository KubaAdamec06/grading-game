class_name RuledPaper
extends Control
## The printed lines on a test sheet, drawn behind the writing: a faint rule under each line
## of the test, a red margin down the left, and a thin margin line on the right where the
## marks go (beside the mark spots). The panel tells it which rows and spots to follow.

const RULE_COLOR := Color(0.55, 0.68, 0.85, 0.55)
const LEFT_MARGIN_COLOR := Color(0.9, 0.45, 0.45, 0.6)
const MARK_MARGIN_COLOR := Color(0.5, 0.55, 0.7, 0.7)
## The red margin's distance from the sheet's left edge (pixels).
const LEFT_MARGIN_X: float = 18.0
const LINE_WIDTH: float = 1.0

## How far the sheet reaches past this node on each side (its margin): the lines run edge to edge.
var bleed: float = 0.0
## Draw a rule under each of these (rows of the test, any Controls on the sheet).
var ruled_rows: Array[Control] = []
## The mark spots: the right margin line runs down their left edge, from the first to the last.
var mark_spots: Array[Control] = []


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
	var spots: Array[Control] = []
	for spot in mark_spots:
		if is_instance_valid(spot) and spot.is_inside_tree():
			spots.append(spot)
	if spots.is_empty():
		return
	var x: float = INF
	for spot in spots:
		x = minf(x, _local(spot).position.x)  # (A long answer pushes its spot right.)
	draw_line(Vector2(x, _local(spots[0]).position.y), Vector2(x, _local(spots.back()).end.y),
		MARK_MARGIN_COLOR, LINE_WIDTH)


## `control`'s rectangle in this node's coordinates (both lie on the same, maybe tilted, sheet).
func _local(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_transform() \
		* Rect2(Vector2.ZERO, control.size)
