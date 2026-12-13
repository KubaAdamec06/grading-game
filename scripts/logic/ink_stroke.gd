class_name InkStroke
extends RefCounted
## One pen stroke drawn on a test (in the paper's own pixels), kept with the paper so the
## marks are still there when it is held up again.

## A stroke outside any answer or the grade box.
const NO_REGION: int = -2
## A stroke in the grade box (answers are 0, 1, 2...).
const GRADE_REGION: int = -1

var points := PackedVector2Array()
## Which answer (or the grade box) the stroke was drawn at.
var region: int = NO_REGION
## True when what was drawn couldn't be read: it stays on the paper as a smudge.
var smudge: bool = false
var _smoothed := PackedVector2Array()
var _smoothed_count: int = -1


func _init(start: Vector2 = Vector2.ZERO, at_region: int = NO_REGION) -> void:
	points.append(start)
	region = at_region


func length() -> float:
	var total: float = 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total


## The line as drawn on the paper: `points` with its corners rounded off (see
## PenMotion.smoothed). Kept until the stroke grows, so finished strokes cost nothing to redraw.
func smoothed_line(passes: int) -> PackedVector2Array:
	if _smoothed_count != points.size():
		_smoothed = PenMotion.smoothed(points, passes)
		_smoothed_count = points.size()
	return _smoothed
