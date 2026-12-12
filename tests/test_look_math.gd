extends GutTest

const SENS: float = 0.01
const P_MIN: float = deg_to_rad(-80.0)
const P_MAX: float = deg_to_rad(70.0)


func _look(yaw: float, pitch: float, motion: Vector2) -> Vector2:
	return LookMath.apply_mouse_motion(yaw, pitch, motion, SENS, P_MIN, P_MAX)


func test_no_motion_changes_nothing() -> void:
	var r := _look(0.3, -0.2, Vector2.ZERO)
	assert_almost_eq(r.x, 0.3, 0.0001)
	assert_almost_eq(r.y, -0.2, 0.0001)


func test_mouse_right_turns_right() -> void:
	var r := _look(0.0, 0.0, Vector2(10, 0))
	assert_almost_eq(r.x, -0.1, 0.0001)
	assert_almost_eq(r.y, 0.0, 0.0001)


func test_mouse_down_looks_down() -> void:
	var r := _look(0.0, 0.0, Vector2(0, 10))
	assert_almost_eq(r.y, -0.1, 0.0001)


func test_pitch_clamped_looking_down() -> void:
	var r := _look(0.0, 0.0, Vector2(0, 100000))
	assert_almost_eq(r.y, P_MIN, 0.0001)


func test_pitch_clamped_looking_up() -> void:
	var r := _look(0.0, 0.0, Vector2(0, -100000))
	assert_almost_eq(r.y, P_MAX, 0.0001)


func test_yaw_wraps_around() -> void:
	var r := _look(PI - 0.05, 0.0, Vector2(-10, 0))
	assert_true(r.x >= -PI and r.x < PI, "yaw stays in [-PI, PI)")
	assert_almost_eq(r.x, -PI + 0.05, 0.0001)
