class_name WallCalendar
extends Node3D
## A paper calendar pinned to a wall (facing +z): a red top strip, the term in big letters and
## the week of the school year under it (see Seasons.calendar_lines).

const PAPER_SIZE := Vector3(1.05, 0.75, 0.01)
const PAPER_COLOR := Color(0.97, 0.95, 0.88)
const STRIP_HEIGHT: float = 0.11
const STRIP_COLOR := Color(0.72, 0.16, 0.14)
## Two rings at the top, as on a hanging calendar.
const RING_SIZE := Vector3(0.03, 0.07, 0.02)
const RING_SPREAD: float = 0.25
const RING_COLOR := Color(0.25, 0.25, 0.28)
const INK_COLOR := Color(0.12, 0.12, 0.16)
## Big, thick letters: the calendar is read from the teacher's desk across the room.
const TERM_FONT_SIZE: int = 64
const TERM_PIXEL_SIZE: float = 0.004
const TERM_OUTLINE: int = 6
const TERM_Y: float = -0.02
## A long term name ("Finals week") wraps onto a second line within this width.
const TERM_WIDTH: float = 1.0
## The longest word of a term name that fits on one line at this size.
const TERM_MAX_LETTERS: int = 7
const WEEK_FONT_SIZE: int = 40
const WEEK_PIXEL_SIZE: float = 0.003
const WEEK_OUTLINE: int = 3
const WEEK_Y: float = -0.25

var _term: Label3D
var _week: Label3D


func _ready() -> void:
	_box(Vector3.ZERO, PAPER_SIZE, PAPER_COLOR)
	_box(Vector3(0.0, (PAPER_SIZE.y - STRIP_HEIGHT) * 0.5, PAPER_SIZE.z),
		Vector3(PAPER_SIZE.x, STRIP_HEIGHT, PAPER_SIZE.z), STRIP_COLOR)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * RING_SPREAD, PAPER_SIZE.y * 0.5, PAPER_SIZE.z * 2.0), RING_SIZE, RING_COLOR)
	_term = _label(TERM_Y, TERM_FONT_SIZE, TERM_PIXEL_SIZE, TERM_OUTLINE)
	_term.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_term.width = TERM_WIDTH / TERM_PIXEL_SIZE
	_week = _label(WEEK_Y, WEEK_FONT_SIZE, WEEK_PIXEL_SIZE, WEEK_OUTLINE)


## Shows `lines`: the term, then (if any) the week.
func show_lines(lines: PackedStringArray) -> void:
	var term: String = lines[0] if lines.size() > 0 else ""
	var week: String = lines[1] if lines.size() > 1 else ""
	_term.text = term
	_week.text = week


func term_text() -> String:
	return _term.text


func week_text() -> String:
	return _week.text


func _label(y: float, font_size: int, pixel: float, outline: int) -> Label3D:
	var label := Label3D.new()
	label.position = Vector3(0.0, y, PAPER_SIZE.z)
	label.font_size = font_size
	label.pixel_size = pixel
	label.modulate = INK_COLOR
	label.outline_modulate = INK_COLOR  # (A thick outline in the same ink: bolder letters.)
	label.outline_size = outline
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	add_child(label)
	return label


func _box(center: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center
	add_child(instance)
