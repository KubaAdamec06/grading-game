class_name InkRing
extends Control
## A ring of stamp ink that pops out of a stamped box and fades (DeskJuice.ring_size and
## ring_alpha), then frees itself.

const INK_COLOR := Color(0.78, 0.08, 0.08)
const LINE_WIDTH: float = 3.0
const POINTS: int = 32

## The stamped box's size (pixels); the ring is centred on this control's position.
var box_size: float = 40.0
var _elapsed: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func progress() -> float:
	return DeskJuice.progress(_elapsed, Config.INK_RING_SECONDS)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if progress() >= 1.0:
		queue_free()


func _draw() -> void:
	var t: float = progress()
	var color := INK_COLOR
	color.a = DeskJuice.ring_alpha(t)
	draw_arc(Vector2.ZERO, box_size * 0.5 * DeskJuice.ring_size(t), 0.0, TAU, POINTS, color, LINE_WIDTH, true)
