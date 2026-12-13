class_name StampRack
extends Node3D
## A little wooden rack at the back of the desk with a peg for every stamp. It fills up as the
## stamps are bought: each owned stamp stands on its peg, its letter or mark on the front.

## The whole rack is drawn this much bigger than the sizes below (so it reads from the chair).
const RACK_SCALE: float = 1.3
const SLOT_SPACING: float = 0.034
const BAR_SIZE := Vector3(0.29, 0.018, 0.05)
const BAR_COLOR := Color(0.45, 0.28, 0.15)
## A stamp: a block base with the letter on its front, a handle and a knob on top.
const BASE_SIZE := Vector3(0.026, 0.016, 0.026)
const HANDLE_RADIUS: float = 0.006
const HANDLE_HEIGHT: float = 0.035
const KNOB_RADIUS: float = 0.011
const HANDLE_COLOR := Color(0.25, 0.15, 0.08)
const LETTER_INK := Color(0.15, 0.2, 0.55)
const CHECK_INK := Color(0.1, 0.55, 0.2)
const CROSS_INK := Color(0.8, 0.15, 0.1)
const AUTO_INK := Color(0.55, 0.15, 0.55)
const LABEL_FONT_SIZE: int = 40
const LABEL_PIXEL_SIZE: float = 0.0004
const LABEL_OUTLINE_SIZE: int = 0

var _stamps: Array[Node3D] = []


func _ready() -> void:
	scale = Vector3.ONE * RACK_SCALE
	var bar := MeshInstance3D.new()
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = BAR_SIZE
	bar_mesh.material = _material(BAR_COLOR)
	bar.mesh = bar_mesh
	bar.position.y = BAR_SIZE.y * 0.5
	add_child(bar)
	for stamp in Upgrades.Stamp.values():
		var model := _make_stamp(stamp)
		model.position = Vector3((stamp - (Upgrades.Stamp.size() - 1) * 0.5) * SLOT_SPACING, BAR_SIZE.y, 0.0)
		model.visible = false
		add_child(model)
		_stamps.append(model)


## Shows the stamps owned in `upgrades`.
func show_owned(upgrades: Upgrades) -> void:
	for stamp in _stamps.size():
		_stamps[stamp].visible = upgrades.has_stamp(stamp as Upgrades.Stamp)


## How many stamps stand in the rack (for tests).
func shown_count() -> int:
	var shown: int = 0
	for model in _stamps:
		if model.visible:
			shown += 1
	return shown


func _make_stamp(stamp: Upgrades.Stamp) -> Node3D:
	var model := Node3D.new()
	model.name = "Stamp%d" % stamp
	var ink: Color = _ink(stamp)
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = BASE_SIZE
	base_mesh.material = _material(ink.darkened(0.3))
	base.mesh = base_mesh
	base.position.y = BASE_SIZE.y * 0.5
	model.add_child(base)
	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = HANDLE_RADIUS
	handle_mesh.bottom_radius = HANDLE_RADIUS
	handle_mesh.height = HANDLE_HEIGHT
	handle_mesh.material = _material(HANDLE_COLOR)
	handle.mesh = handle_mesh
	handle.position.y = BASE_SIZE.y + HANDLE_HEIGHT * 0.5
	model.add_child(handle)
	var knob := MeshInstance3D.new()
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = KNOB_RADIUS
	knob_mesh.height = KNOB_RADIUS * 2.0
	knob_mesh.material = _material(HANDLE_COLOR)
	knob.mesh = knob_mesh
	knob.position.y = BASE_SIZE.y + HANDLE_HEIGHT
	model.add_child(knob)
	var label := Label3D.new()
	label.text = _face(stamp)
	label.font_size = LABEL_FONT_SIZE
	label.pixel_size = LABEL_PIXEL_SIZE
	label.outline_size = LABEL_OUTLINE_SIZE
	label.modulate = Color.WHITE
	label.position = Vector3(0.0, BASE_SIZE.y * 0.5, BASE_SIZE.z * 0.5 + 0.001)
	model.add_child(label)
	return model


## What is on the stamp's face: its letter, the mark, or "auto".
static func _face(stamp: Upgrades.Stamp) -> String:
	match stamp:
		Upgrades.Stamp.CHECK:
			return Strings.MARK_CHECK
		Upgrades.Stamp.CROSS:
			return Strings.MARK_CROSS
		Upgrades.Stamp.AUTO:
			return Strings.STAMP_AUTO_FACE
	return LetterGrade.text(stamp)


static func _ink(stamp: Upgrades.Stamp) -> Color:
	match stamp:
		Upgrades.Stamp.CHECK:
			return CHECK_INK
		Upgrades.Stamp.CROSS:
			return CROSS_INK
		Upgrades.Stamp.AUTO:
			return AUTO_INK
	return LETTER_INK


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
