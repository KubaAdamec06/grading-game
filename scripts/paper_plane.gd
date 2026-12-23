class_name PaperPlane
extends Node3D
## The folded paper plane on its way to the teacher's desk, or lying on it (PaperPlanes knows
## which). Clickable the whole time, with a bigger click box in the air, so it can be caught.

const PAPER_COLOR := Color(0.96, 0.95, 0.9)
const FOLD_COLOR := Color(0.72, 0.76, 0.86)
const LENGTH: float = 0.2
const HALF_SPAN: float = 0.075
const KEEL: float = 0.032
const CLICK_LAYER: int = 1
const CLICK_RADIUS: float = 0.1
## In the air it is caught from this many times as far off.
const AIR_CLICK_SCALE: float = 1.8
## On the desk its click box shrinks, so the bribes and the pile beside it can still be used.
const DESK_CLICK_SCALE: float = 0.5
## How far ahead (share of the flight) it looks to see which way it is heading.
const HEADING_STEP: float = 0.01
## How far it leans into its swaying (radians per metre sideways per step).
const BANK: float = 14.0
const BANK_MAX: float = 0.6
## How it lies on the desk once landed.
const REST_TURN: float = 0.15

## Clicked to catch it.
var body: StaticBody3D
var _shape: CollisionShape3D


func _ready() -> void:
	_add_side(PAPER_COLOR, [Vector3(0.0, 0.0, -LENGTH * 0.5), Vector3(-HALF_SPAN, 0.012, LENGTH * 0.5),
		Vector3(-0.008, 0.0, LENGTH * 0.5), Vector3(0.0, 0.0, -LENGTH * 0.5),
		Vector3(0.008, 0.0, LENGTH * 0.5), Vector3(HALF_SPAN, 0.012, LENGTH * 0.5)])
	_add_side(FOLD_COLOR, [Vector3(0.0, 0.0, -LENGTH * 0.5), Vector3(-0.008, 0.0, LENGTH * 0.5),
		Vector3(0.0, -KEEL, LENGTH * 0.5), Vector3(0.0, 0.0, -LENGTH * 0.5),
		Vector3(0.0, -KEEL, LENGTH * 0.5), Vector3(0.008, 0.0, LENGTH * 0.5)])
	body = StaticBody3D.new()
	body.collision_mask = 0
	_shape = CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = CLICK_RADIUS
	_shape.shape = ball
	body.add_child(_shape)
	add_child(body)
	put_away()


## Out of sight: no plane.
func put_away() -> void:
	visible = false
	body.collision_layer = 0


## Shows it `share` (0..1) of the way from `from` to `to` (world space), heading along its path.
func show_flight(from: Vector3, to: Vector3, share: float) -> void:
	visible = true
	body.collision_layer = CLICK_LAYER
	global_position = PaperPlanes.flight_point(from, to, share)
	if share >= 1.0:
		rotation = Vector3(0.0, REST_TURN, 0.0)
		_shape.scale = Vector3.ONE * DESK_CLICK_SCALE
		return
	_shape.scale = Vector3.ONE * AIR_CLICK_SCALE
	var ahead: Vector3 = PaperPlanes.flight_point(from, to, share + HEADING_STEP) \
		- PaperPlanes.flight_point(from, to, share)
	if ahead.length() > 0.00001:
		look_at(global_position + ahead, Vector3.UP)
		rotation.z = clampf(-ahead.x * BANK, -BANK_MAX, BANK_MAX)


func _add_side(color: Color, points: Array[Vector3]) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in points:
		tool.add_vertex(point)
	tool.generate_normals()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = color
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paper)
	var side := MeshInstance3D.new()
	side.mesh = tool.commit()
	add_child(side)
