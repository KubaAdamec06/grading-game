class_name DeskDrawer
extends Node3D
## The desk drawer with the quiz answer keys. Slides out toward the player when opened.

var _closed_position: Vector3
var _open: bool = false
var _tween: Tween


func _ready() -> void:
	_closed_position = position


func set_open(open: bool) -> void:
	if open == _open:
		return
	_open = open
	var target: Vector3 = _closed_position
	if open:
		target.z += Config.DRAWER_OPEN_DISTANCE
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", target, Config.DRAWER_SLIDE_SECONDS)


func is_open() -> bool:
	return _open
