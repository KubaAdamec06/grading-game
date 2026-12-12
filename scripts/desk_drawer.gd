class_name DeskDrawer
extends Node3D
## The desk drawer with the quiz answer keys. Slides out toward the player when opened;
## the key sheets inside only show while it is open.

## What lies inside (the key sheets, the bribe stash): only shown while the drawer is open.
@onready var _contents: Array[Node3D] = [$Keys, $Stash]

var _closed_position: Vector3
var _open: bool = false
var _tween: Tween


func _ready() -> void:
	_closed_position = position
	_show_contents(false)


func set_open(open: bool) -> void:
	if open == _open:
		return
	_open = open
	var target: Vector3 = _closed_position
	if open:
		target.z += Config.DRAWER_OPEN_DISTANCE
		_show_contents(true)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", target, Config.DRAWER_SLIDE_SECONDS)
	if not open:
		_tween.tween_callback(_show_contents.bind(false))


func is_open() -> bool:
	return _open


func _show_contents(shown: bool) -> void:
	for node in _contents:
		node.visible = shown
