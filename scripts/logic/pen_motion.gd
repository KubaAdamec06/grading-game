class_name PenMotion
extends RefCounted
## The pen held over a paper: its nib sits exactly on the mouse (or the line being drawn)
## with no lag, and only lifts off the paper between strokes. Away from the paper it glides
## aside to rest.

## A wobble mixes a main wave with a faster, weaker one (shares of the amplitude, how much
## faster, its phase), shifted so it starts at zero. At most MAIN + SECOND * 2 of the amplitude.
const WOBBLE_MAIN: float = 0.7
const WOBBLE_SECOND: float = 0.3
const WOBBLE_SECOND_SPEED: float = 2.3
const WOBBLE_SECOND_PHASE: float = 1.0
## Chaikin smoothing cuts each segment at these shares of its length.
const CUT_NEAR: float = 0.25
const CUT_FAR: float = 0.75

## Where the nib points (paper pixels).
var tip: Vector2
## 0 pressed to the paper .. 1 lifted.
var lift: float = 1.0


func _init(start: Vector2 = Vector2.ZERO) -> void:
	tip = start


## Moves on by `seconds` toward `target`. The nib is exactly on `target`, unless `resting`
## (the mouse is off the paper and the pen goes aside): then it glides there. While
## `writing` it presses down, otherwise it lifts.
func follow(target: Vector2, writing: bool, seconds: float, resting: bool = false) -> void:
	if seconds < 0.0:
		return
	if resting:
		# Frame-rate independent glide.
		tip = tip.lerp(target, 1.0 - exp(-Config.PEN_FOLLOW_RATE * seconds))
	else:
		tip = target
	lift = move_toward(lift, 0.0 if writing else 1.0, Config.PEN_PRESS_SPEED * seconds)


## How far (pixels, either side) a shaky hand's line wanders `travelled` pixels into a
## stroke, at full `amplitude`: a slow waver from two mixed waves, zero at the start.
static func wobble(travelled: float, amplitude: float) -> float:
	if amplitude <= 0.0 or Config.PEN_SHAKE_WAVELENGTH <= 0.0:
		return 0.0
	var phase: float = TAU * travelled / Config.PEN_SHAKE_WAVELENGTH
	return amplitude * (WOBBLE_MAIN * sin(phase) + WOBBLE_SECOND * sin(phase * WOBBLE_SECOND_SPEED
		+ WOBBLE_SECOND_PHASE) - WOBBLE_SECOND * sin(WOBBLE_SECOND_PHASE))


## The line with its corners rounded off (Chaikin: each pass cuts every corner), keeping both
## ends where they are. Fewer than three points come back as they are.
static func smoothed(points: PackedVector2Array, passes: int) -> PackedVector2Array:
	var result: PackedVector2Array = points
	for pass_index in passes:
		if result.size() < 3:
			return result
		var next := PackedVector2Array([result[0]])
		for i in result.size() - 1:
			next.append(result[i].lerp(result[i + 1], CUT_NEAR))
			next.append(result[i].lerp(result[i + 1], CUT_FAR))
		next.append(result[result.size() - 1])
		result = next
	return result
