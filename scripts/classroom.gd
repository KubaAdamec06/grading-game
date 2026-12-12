class_name Classroom
extends Node3D
## The rows of students in front of the teacher's desk (seat 0 is front row, left).

## Gap between desks side to side, and between rows.
const COLUMN_SPACING: float = 1.3
const ROW_SPACING: float = 1.4

var _students: Array[Student] = []
var _seat_of_body: Dictionary = {}


func _ready() -> void:
	var middle: float = (Config.CLASS_COLUMNS - 1) * 0.5
	for row in Config.CLASS_ROWS:
		for column in Config.CLASS_COLUMNS:
			var student := Student.new()
			student.position = Vector3((column - middle) * COLUMN_SPACING, 0.0, -row * ROW_SPACING)
			add_child(student)
			# Neighbours sit toward the middle of the row.
			var seat: int = _students.size()
			student.build(seat, 1.0 if column < middle else -1.0)
			_seat_of_body[student.target] = seat
			_students.append(student)


## The seat whose student `body` belongs to, or -1.
func seat_for(body: Object) -> int:
	return _seat_of_body.get(body, -1)


func student(seat: int) -> Student:
	return _students[seat]


func seat_count() -> int:
	return _students.size()


## Shows what every seat is doing (`cheats` as in ClassWatch.cheats).
func show_cheats(cheats: Array[int]) -> void:
	for seat in mini(cheats.size(), _students.size()):
		_students[seat].set_cheat(cheats[seat] as ClassWatch.Cheat)
