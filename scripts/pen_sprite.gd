class_name PenSprite
extends Control
## The teacher's red pen, drawn over the paper being marked: held at a slant like a
## right-handed writer's, nib at PenMotion.tip, lifted (with a shadow) between strokes. A
## window in the barrel shows how much ink is left.

const AXIS := Vector2(0.5, -1.0)  # From the nib up toward the end of the pen.
const LENGTH: float = 170.0
const NIB_LENGTH: float = 16.0
const GRIP_LENGTH: float = 30.0
const CAP_LENGTH: float = 26.0
const WIDTH: float = 13.0
const NIB_WIDTH: float = 8.0
const INK_WIDTH: float = 5.0
const CLIP_WIDTH: float = 3.0
## How far the shadow falls from the pen when it is lifted (the nib itself stays on the mouse,
## so a click lands right under it).
const SHADOW_OFFSET := Vector2(-10.0, 14.0)
const CLIP_LENGTH_SHARE: float = 1.6
const NIB_COLOR := Color(0.2, 0.2, 0.22)
const GRIP_COLOR := Color(0.12, 0.12, 0.14)
const BARREL_COLOR := Color(0.93, 0.93, 0.95)
const CAP_COLOR := Color(0.78, 0.08, 0.08)
const INK_COLOR := Color(0.78, 0.08, 0.08)
const EMPTY_TUBE_COLOR := Color(0.8, 0.8, 0.84)
const OUTLINE_COLOR := Color(0.25, 0.25, 0.3)
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.18)
const OUTLINE: float = 1.5

## Where the pen is (read it; move() moves it).
var motion := PenMotion.new()
## Ink left in the pen, 0..1 (the window in the barrel).
var ink: float = 1.0:
	set(value):
		ink = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2  # Over the answer key sheet in front (z 1) too: the pen stays in hand.


## Moves the pen on (see PenMotion.follow); redraws only if it moved.
func move(target: Vector2, writing: bool, seconds: float, resting: bool = false) -> void:
	var was: Vector3 = Vector3(motion.tip.x, motion.tip.y, motion.lift)
	motion.follow(target, writing, seconds, resting)
	if not was.is_equal_approx(Vector3(motion.tip.x, motion.tip.y, motion.lift)):
		queue_redraw()


func _draw() -> void:
	var axis: Vector2 = AXIS.normalized()
	var side: Vector2 = Vector2(-axis.y, axis.x)
	var nib: Vector2 = motion.tip
	# The shadow on the paper: under the pen while writing, falling away as it lifts.
	if motion.lift > 0.0:
		var shadow := Color(SHADOW_COLOR, SHADOW_COLOR.a * motion.lift)
		var shadow_tip: Vector2 = nib + SHADOW_OFFSET * motion.lift
		draw_line(shadow_tip + axis * NIB_LENGTH * 0.5, shadow_tip + axis * LENGTH, shadow, WIDTH, true)
	var grip_start: Vector2 = nib + axis * NIB_LENGTH
	var barrel_start: Vector2 = grip_start + axis * GRIP_LENGTH
	var cap_start: Vector2 = nib + axis * (LENGTH - CAP_LENGTH)
	var end: Vector2 = nib + axis * LENGTH
	# Nib: a cone down to the point.
	draw_colored_polygon(PackedVector2Array([nib, grip_start + side * NIB_WIDTH * 0.5,
		grip_start - side * NIB_WIDTH * 0.5]), NIB_COLOR)
	_draw_part(grip_start, barrel_start, WIDTH, GRIP_COLOR)
	_draw_part(barrel_start, cap_start, WIDTH, BARREL_COLOR)
	# The ink tube inside the see-through barrel.
	var tube_end: Vector2 = cap_start - axis * WIDTH * 0.5
	draw_line(barrel_start, tube_end, EMPTY_TUBE_COLOR, INK_WIDTH)
	if ink > 0.0:
		draw_line(barrel_start, barrel_start.lerp(tube_end, ink), INK_COLOR, INK_WIDTH)
	_draw_part(cap_start, end, WIDTH, CAP_COLOR)
	# The cap's clip, along the barrel.
	var clip_from: Vector2 = end + side * WIDTH * 0.5
	draw_line(clip_from, clip_from - axis * CAP_LENGTH * CLIP_LENGTH_SHARE, CAP_COLOR.darkened(0.3), CLIP_WIDTH, true)


## A rounded section of the pen from `from` to `to`, with an outline.
func _draw_part(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	draw_line(from, to, OUTLINE_COLOR, width + OUTLINE * 2.0, true)
	draw_circle(to, width * 0.5 + OUTLINE, OUTLINE_COLOR)
	draw_line(from, to, color, width, true)
	draw_circle(to, width * 0.5, color)
