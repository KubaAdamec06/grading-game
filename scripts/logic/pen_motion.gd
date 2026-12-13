class_name PenMotion
extends RefCounted
## The pen held over a paper: its nib glides after the mouse, sits exactly on the line while
## writing, and lifts off the paper in between.

## Where the nib points (paper pixels).
var tip: Vector2
## 0 pressed to the paper .. 1 lifted.
var lift: float = 1.0


func _init(start: Vector2 = Vector2.ZERO) -> void:
	tip = start


## Moves on by `seconds` toward `target`. While `writing` the nib is on the line itself.
func follow(target: Vector2, writing: bool, seconds: float) -> void:
	if seconds < 0.0:
		return
	if writing:
		tip = target
		lift = move_toward(lift, 0.0, Config.PEN_PRESS_SPEED * seconds)
		return
	# Frame-rate independent glide.
	tip = tip.lerp(target, 1.0 - exp(-Config.PEN_FOLLOW_RATE * seconds))
	lift = move_toward(lift, 1.0, Config.PEN_PRESS_SPEED * seconds)
