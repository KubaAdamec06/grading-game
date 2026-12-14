class_name WallClock
extends Node3D
## A round wall clock (a few plain meshes). It faces +z: put it on a wall and turn it to face
## the room. Shows the school time (LessonClock.clock_minutes) with a red mark where the bell
## rings, so the lesson time can be read off the wall instead of the screen.

const RADIUS: float = 0.22
const DEPTH: float = 0.04
const FACE_COLOR := Color(0.97, 0.96, 0.92)
const RIM_COLOR := Color(0.15, 0.15, 0.18)
const RIM_WIDTH: float = 0.025
const TICK_SIZE := Vector3(0.012, 0.035, 0.005)
const TICK_RADIUS: float = 0.18
const HAND_COLOR := Color(0.1, 0.1, 0.12)
const HOUR_HAND := Vector3(0.022, 0.11, 0.006)
const MINUTE_HAND := Vector3(0.014, 0.17, 0.006)
const BELL_COLOR := Color(0.85, 0.15, 0.12)
const BELL_MARK := Vector3(0.03, 0.05, 0.006)
const BELL_RADIUS: float = 0.165

var _hour_hand: Node3D
var _minute_hand: Node3D
var _bell_mark: Node3D
var _shown := Vector2(-1.0, -1.0)


func _ready() -> void:
	var rim := _cylinder(RADIUS + RIM_WIDTH, DEPTH, RIM_COLOR)
	rim.position.z = DEPTH * 0.5
	var face := _cylinder(RADIUS, 0.004, FACE_COLOR)
	face.position.z = DEPTH + 0.002
	for hour in 12:
		var tick := Node3D.new()
		tick.rotation.z = -hour * TAU / 12.0
		tick.position.z = DEPTH + 0.004
		add_child(tick)
		var mark := _box(TICK_SIZE, HAND_COLOR)
		mark.position.y = TICK_RADIUS
		tick.add_child(mark)
	_bell_mark = _hand(BELL_MARK, BELL_COLOR, DEPTH + 0.006, BELL_RADIUS)
	_hour_hand = _hand(HOUR_HAND, HAND_COLOR, DEPTH + 0.008, HOUR_HAND.y * 0.5)
	_minute_hand = _hand(MINUTE_HAND, HAND_COLOR, DEPTH + 0.012, MINUTE_HAND.y * 0.5)


## Shows `minutes` (from midnight) with the bell mark at `bell_minutes`.
func show_time(minutes: float, bell_minutes: float) -> void:
	var key := Vector2(minutes, bell_minutes)
	if key == _shown or _hour_hand == null:
		return
	_shown = key
	var angles: Vector2 = LessonClock.hand_angles(minutes)
	_hour_hand.rotation.z = -angles.x  # (Clockwise as seen from the front.)
	_minute_hand.rotation.z = -angles.y
	_bell_mark.rotation.z = -LessonClock.hand_angles(bell_minutes).y


## The hands' turn (for tests): x the hour hand, y the minute hand, clockwise radians.
func hand_turns() -> Vector2:
	return Vector2(-_hour_hand.rotation.z, -_minute_hand.rotation.z)


func _hand(size: Vector3, color: Color, depth: float, out: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position.z = depth
	add_child(pivot)
	var bar := _box(size, color)
	bar.position.y = out
	pivot.add_child(bar)
	return pivot


func _cylinder(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.rotation.x = PI * 0.5  # (The round side faces +z.)
	instance.material_override = _material(color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
