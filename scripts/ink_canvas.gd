class_name InkCanvas
extends Control
## The ink on a paper held up for marking: every stroke kept on the paper, and the one being
## drawn. Sits over the paper sheet; PaperPanel feeds it the mouse.

## The teacher's red pen.
const INK_COLOR := Color(0.78, 0.08, 0.08)
## Drawings that couldn't be read stay as a faint smudge.
const SMUDGE_COLOR := Color(0.6, 0.35, 0.4, 0.45)
const LINE_WIDTH: float = 5.0
## Corner-rounding passes over each line as it is drawn (see PenMotion.smoothed).
const SMOOTHING_PASSES: int = 2

var strokes: Array[InkStroke] = []
## The stroke under the pen right now, or null.
var current: InkStroke


func _draw() -> void:
	for stroke in strokes:
		_draw_stroke(stroke, SMUDGE_COLOR if stroke.smudge else INK_COLOR)
	if current != null:
		_draw_stroke(current, INK_COLOR)


func _draw_stroke(stroke: InkStroke, color: Color) -> void:
	if stroke.points.size() >= 2:
		var line: PackedVector2Array = stroke.smoothed_line(SMOOTHING_PASSES)
		draw_polyline(line, color, LINE_WIDTH, true)
		# Round ends, like a felt tip (not on see-through smudges: they would show darker).
		if color.a >= 1.0:
			draw_circle(line[0], LINE_WIDTH * 0.5, color, true, -1.0, true)
			draw_circle(line[line.size() - 1], LINE_WIDTH * 0.5, color, true, -1.0, true)
	elif stroke.points.size() == 1:
		draw_circle(stroke.points[0], LINE_WIDTH * 0.5, color)
