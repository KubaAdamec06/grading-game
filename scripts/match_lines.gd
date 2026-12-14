class_name MatchLines
extends Control
## The student's lines on a matching test, from the left column to the right-hand word each
## left word was matched with. Every line leaves the left column and reaches the right one
## level (a smooth S), each bending at its own spot, with a dot at both ends: easy to follow
## even where lines cross. With the matching help, wrong lines flash or stay red, and at the
## top tier a dashed line shows the right partner.

const LINE_WIDTH: float = 2.0
## Gap between a word and the end of a line.
const WORD_GAP: float = 8.0
const DOT_RADIUS: float = 3.0
## Points along each curve.
const CURVE_STEPS: int = 24
## Where along the gap a line does its bend: spread between these shares, one per row, so
## crossing lines cross at different places.
const BEND_FROM: float = 0.3
const BEND_TO: float = 0.7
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


## The points of line `index` (of `count`) from `start` to `end`: level at both ends, bending
## at its own share of the way across.
static func curve(start: Vector2, end: Vector2, index: int, count: int) -> PackedVector2Array:
	var bend: float = lerpf(BEND_FROM, BEND_TO, float(index) / maxf(count - 1, 1))
	var across: float = end.x - start.x
	var c1 := Vector2(start.x + across * bend, start.y)
	var c2 := Vector2(start.x + across * bend, end.y)
	var points := PackedVector2Array()
	for step in CURVE_STEPS + 1:
		var t: float = float(step) / CURVE_STEPS
		var u: float = 1.0 - t
		points.append(u * u * u * start + 3.0 * u * u * t * c1 + 3.0 * u * t * t * c2 + t * t * t * end)
	return points


func _draw() -> void:
	for index in lines.size():
		var line: Array = lines[index]
		var left: Label = line[0]
		var right: Label = line[1]
		if not is_instance_valid(left) or not is_instance_valid(right):
			continue
		var start: Vector2 = start_of(left)
		var end: Vector2 = end_at(right)
		var ink: Color = color_of(line)
		draw_polyline(curve(start, end, index, lines.size()), ink, LINE_WIDTH, true)
		draw_circle(start, DOT_RADIUS, ink)
		draw_circle(end, DOT_RADIUS, ink)
		var partner: Label = line[3]
		if hint == Upgrades.Hint.ANSWER and line[2] and is_instance_valid(partner):
			var dashed: PackedVector2Array = curve(start, end_at(partner), index, lines.size())
			for i in range(0, dashed.size() - 1, 2):  # (Every other piece: a dashed curve.)
				draw_line(dashed[i], dashed[i + 1], PARTNER_COLOR, LINE_WIDTH, true)


## Just right of the left column (every left word's cell is as wide as the widest).
func start_of(left: Label) -> Vector2:
	var cell: Control = left
	return get_global_transform().affine_inverse() * cell.get_global_transform() \
		* Vector2(cell.size.x + WORD_GAP, cell.size.y * 0.5)


## Just before the right word.
func end_at(right: Label) -> Vector2:
	return get_global_transform().affine_inverse() * right.get_global_transform() \
		* Vector2(-WORD_GAP, right.size.y * 0.5)
