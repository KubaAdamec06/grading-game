class_name DoodleSpot
extends Control
## The doodles in a test's margin (Doodles), drawn in pencil side by side, each a little tilted.

const PENCIL_COLOR := Color(0.38, 0.38, 0.44, 0.85)
const LINE_WIDTH: float = 2.0
## Each doodle's size (pixels, at most the spot's height) and the gap between them.
const DOODLE_SIZE: float = 54.0
const GAP: float = 14.0
## How far each doodle leans (radians), alternating.
const TILT: float = 0.18

var kinds: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## How many doodles fit (the rest are left off).
func shown_count() -> int:
	var each: float = minf(DOODLE_SIZE, size.y)
	if each <= 0.0:
		return 0
	return mini(kinds.size(), floori((size.x + GAP) / (each + GAP)))


func _draw() -> void:
	var count: int = shown_count()
	if count <= 0:
		return
	var each: float = minf(DOODLE_SIZE, size.y)
	var width: float = count * each + (count - 1) * GAP
	var x: float = (size.x - width) * 0.5 + each * 0.5
	for i in count:
		var center := Vector2(x + i * (each + GAP), size.y * 0.5)
		var turn: float = TILT if i % 2 == 0 else -TILT
		for line in Doodles.lines(kinds[i] as Doodles.Kind):
			var points := PackedVector2Array()
			for point in line:
				points.append(center + point.rotated(turn) * each * 0.5)
			draw_polyline(points, PENCIL_COLOR, LINE_WIDTH, true)
