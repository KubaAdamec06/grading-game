class_name GradeSpot
extends Control
## The spot for the grade in the test's top corner: a circle drawn in pen (a little uneven, its
## end overlapping its start), not a printed box. The grade is written or stamped inside it.

const COLOR := Color(0.75, 0.2, 0.2, 0.85)
const WIDTH: float = 2.5
const POINTS: int = 40
## How uneven the hand-drawn circle is (pixels) and how far past closing it overshoots.
const WOBBLE: float = 2.5
const OVERSHOOT: float = 0.35
const INSET: float = 4.0
const SEED: int = 7


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var center: Vector2 = size * 0.5
	var radius: Vector2 = size * 0.5 - Vector2.ONE * INSET
	var points := PackedVector2Array()
	var start: float = -PI * 0.6
	for i in POINTS + 1:
		var t: float = float(i) / POINTS
		var angle: float = start + t * (TAU + OVERSHOOT)
		var wobble: float = rng.randf_range(-WOBBLE, WOBBLE) * 0.5 + sin(t * TAU * 2.0) * WOBBLE * 0.5
		points.append(center + Vector2(cos(angle) * (radius.x + wobble), sin(angle) * (radius.y + wobble)))
	draw_polyline(points, COLOR, WIDTH, true)
