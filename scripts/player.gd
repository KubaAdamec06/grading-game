class_name Teacher
extends CharacterBody3D
## The first-person teacher. Seated at the desk by default; can stand up and walk (WASD) to
## the coffee machine and sit back down. The body turns left/right (yaw), the camera tilts
## up/down (pitch). Esc frees the mouse; a left click captures it again. Looking can be
## switched off while marking.

@onready var _camera: Camera3D = $Camera

var _yaw: float = 0.0
var _pitch: float = 0.0
## Capturing the mouse warps it to the screen centre, which can arrive as one big motion event.
## Skip that event so the view doesn't jump.
var _skip_next_motion: bool = false
var _pitch_min: float = deg_to_rad(Config.LOOK_PITCH_MIN_DEG)
var _pitch_max: float = deg_to_rad(Config.LOOK_PITCH_MAX_DEG)
## False while the player is busy with something else (marking a paper): no look, no capture.
var _look_enabled: bool = true
## Set from the settings: how far the view turns per pixel, and whether up and down swap.
var sensitivity: float = Config.MOUSE_SENSITIVITY
var invert_y: bool = false
var _seated: bool = true
var _footsteps := Footsteps.new()

## A foot came down while walking (for the footstep sound).
signal stepped


func _ready() -> void:
	_yaw = wrapf(rotation.y, -PI, PI)
	_pitch = clampf(_camera.rotation.x, _pitch_min, _pitch_max)
	_apply_look()
	_set_eye_height()
	_capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if not _look_enabled:
		return
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		if _skip_next_motion:
			_skip_next_motion = false
			get_viewport().set_input_as_handled()
			return
		var motion := event as InputEventMouseMotion
		var moved: Vector2 = motion.screen_relative
		if invert_y:
			moved.y = -moved.y
		var look: Vector2 = LookMath.apply_mouse_motion(_yaw, _pitch, moved, sensitivity, _pitch_min, _pitch_max)
		_yaw = look.x
		_pitch = look.y
		_apply_look()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and captured:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not captured:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			_capture_mouse()
			get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	var can_walk: bool = not _seated and _look_enabled \
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	velocity = MoveMath.walk_velocity(_walk_input(), _yaw, Config.WALK_SPEED) if can_walk \
		else Vector3.ZERO
	if not _seated:
		var from: Vector3 = global_position
		move_and_slide()
		var moved: Vector3 = global_position - from
		moved.y = 0.0
		if moved.length() < Config.MIN_STEP_MOVE:
			_footsteps.stop()
		elif _footsteps.walk(moved.length()):
			stepped.emit()


## Stands up at `stand_position` (next to the chair). False if already standing.
func stand_up(stand_position: Vector3) -> bool:
	if not _seated:
		return false
	_seated = false
	global_position = stand_position
	_set_eye_height()
	return true


## Sits down at `seat_position`. False if already seated.
func sit_down(seat_position: Vector3) -> bool:
	if _seated:
		return false
	_seated = true
	velocity = Vector3.ZERO
	_footsteps.stop()  # (The first step after getting up comes half a stride in.)
	global_position = seat_position
	_set_eye_height()
	return true


func is_seated() -> bool:
	return _seated


## Where the teacher looks: x is the yaw (turn), y the pitch (tilt).
func look_angles() -> Vector2:
	return Vector2(_yaw, _pitch)


## Turns the view to `yaw` and tilts it to `pitch` (within the usual limits), as if by mouse.
func look_toward(yaw: float, pitch: float) -> void:
	_yaw = wrapf(yaw, -PI, PI)
	_pitch = clampf(pitch, _pitch_min, _pitch_max)
	_apply_look()


## Turns looking on (captures the mouse) or off (frees it for clicking UI).
func set_look_enabled(enabled: bool) -> void:
	_look_enabled = enabled
	if enabled:
		_capture_mouse()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func is_look_enabled() -> bool:
	return _look_enabled


func _apply_look() -> void:
	rotation.y = _yaw
	_camera.rotation.x = _pitch


func _set_eye_height() -> void:
	_camera.position.y = Config.SEATED_EYE_HEIGHT if _seated else Config.STANDING_EYE_HEIGHT


## WASD as a 2D vector: x = right, y = back.
static func _walk_input() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Only skip the warp event if capture actually happened (web may refuse without a click).
	_skip_next_motion = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
