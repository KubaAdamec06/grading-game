class_name SeatedPlayer
extends Node3D
## Seated first-person player: the body turns left/right (yaw), the camera tilts up/down (pitch).
## Esc frees the mouse; a left click captures it again. Looking can be switched off (marking).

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


func _ready() -> void:
	_yaw = wrapf(rotation.y, -PI, PI)
	_pitch = clampf(_camera.rotation.x, _pitch_min, _pitch_max)
	_apply_look()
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
		var look: Vector2 = LookMath.apply_mouse_motion(_yaw, _pitch, motion.screen_relative,
			Config.MOUSE_SENSITIVITY, _pitch_min, _pitch_max)
		_yaw = look.x
		_pitch = look.y
		_apply_look()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and captured:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not captured:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			_capture_mouse()
			get_viewport().set_input_as_handled()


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


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Only skip the warp event if capture actually happened (web may refuse without a click).
	_skip_next_motion = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
