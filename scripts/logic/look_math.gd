class_name LookMath
extends RefCounted
## Pure math for first-person mouse look.


## Applies a mouse motion (pixels) to a yaw/pitch pair (radians).
## Returns Vector2(yaw, pitch). Moving the mouse right turns right (yaw decreases),
## moving it down looks down (pitch decreases). Pitch is clamped; yaw wraps to [-PI, PI).
static func apply_mouse_motion(yaw: float, pitch: float, motion: Vector2, sensitivity: float,
		pitch_min: float, pitch_max: float) -> Vector2:
	var new_yaw: float = wrapf(yaw - motion.x * sensitivity, -PI, PI)
	var new_pitch: float = clampf(pitch - motion.y * sensitivity, pitch_min, pitch_max)
	return Vector2(new_yaw, new_pitch)
