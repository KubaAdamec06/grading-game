class_name MoveMath
extends RefCounted
## Pure math for walking around the classroom.


## Walking velocity on the floor for a WASD-style input (x: right, y: back) and the body's yaw.
## Diagonal input isn't faster than straight input.
static func walk_velocity(input: Vector2, yaw: float, speed: float) -> Vector3:
	if input == Vector2.ZERO:
		return Vector3.ZERO
	var direction: Vector2 = input.limit_length(1.0)
	var local := Vector3(direction.x, 0.0, direction.y)
	return local.rotated(Vector3.UP, yaw) * speed


## True if a standing teacher at `position` is close enough to `seat` to sit down.
## Height is ignored.
static func can_sit(position: Vector3, seat: Vector3, max_distance: float) -> bool:
	return Vector2(position.x - seat.x, position.z - seat.z).length() <= max_distance
