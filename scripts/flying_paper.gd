class_name FlyingPaper
extends MeshInstance3D
## A filed test on its way from the hand to the graded pile (DeskJuice.flight_point), turning
## from upright in the hand to flat on the pile. Calls `landed` when it gets there, then goes.
## Nothing waits for it: the next test can be picked up while it flies.

signal landed

const PAPER_COLOR := Color(0.9, 0.89, 0.84)

var _from: Transform3D
var _to: Transform3D
var _elapsed: float = 0.0


## Flies from `from` (the paper in the hand: upright, its face to +Z) to `to` (flat on the pile).
func fly(from: Transform3D, to: Transform3D) -> void:
	_from = from
	_to = to
	_elapsed = 0.0
	var sheet := BoxMesh.new()
	sheet.size = Vector3(Config.PAPER_WIDTH, Config.PAPER_LENGTH, Config.PAPER_SHEET_THICKNESS * 0.25)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = PAPER_COLOR
	paper.roughness = 0.9
	sheet.material = paper
	mesh = sheet
	_place(0.0)


func progress() -> float:
	return DeskJuice.progress(_elapsed, Config.FILE_FLIGHT_SECONDS)


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = progress()
	_place(t)
	if t >= 1.0:
		set_process(false)
		landed.emit()
		queue_free()


func _place(t: float) -> void:
	var turn: Quaternion = _from.basis.get_rotation_quaternion().slerp(
		_flat(_to.basis).get_rotation_quaternion(), t * (2.0 - t))
	global_transform = Transform3D(Basis(turn), DeskJuice.flight_point(_from.origin, _to.origin, t))


## The upright sheet's basis turned to lie flat in `basis`'s plane (its face up, its top away).
static func _flat(basis: Basis) -> Basis:
	return basis.orthonormalized() * Basis(Vector3.RIGHT, -PI / 2.0)
