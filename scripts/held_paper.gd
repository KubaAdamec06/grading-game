class_name HeldPaper
extends Node3D
## The paper in the teacher's hand, drawn in front of the camera (always on top of the room).
## A preview, read in full by holding it up: the header, then one line per question (see
## TextFormat.held_question_line), each cut short with "…" if it would run off the sheet.

## How wide a line may be on the sheet, in label pixels (the sheet is 0.21 m wide and the
## label, drawn at 0.0004 m a pixel, starts 0.015 m in from its left edge).
const LINE_WIDTH: float = 450.0

@onready var _text: Label3D = $Text


func _ready() -> void:
	visible = false


## Shows `paper`, or hides the hand when `paper` is null.
func show_paper(paper: StudentTest) -> void:
	visible = paper != null
	if paper == null:
		_text.text = ""
		return
	var lines := PackedStringArray()
	for line in TextFormat.held_paper_header(paper):
		lines.append(_cut(line))
	for i in paper.questions.size():
		lines.append(_fitting_line(paper.questions[i], i))
	_text.text = "\n".join(lines)


## The widest line shown now, in label pixels (for tests: it must stay on the sheet).
func widest_line() -> float:
	var widest: float = 0.0
	for line in _text.text.split("\n"):
		widest = maxf(widest, _width(line))
	return widest


func line_count() -> int:
	return _text.text.split("\n").size()


## The question's line, its prompt shortened until the line fits LINE_WIDTH.
func _fitting_line(question: Question, index: int) -> String:
	var line: String = TextFormat.held_question_line(question, index)
	var chars: int = question.prompt.get_slice("\n", 0).length()
	while _width(line) > LINE_WIDTH and chars > 0:
		chars -= 1
		line = TextFormat.held_question_line(question, index, chars)
	return _cut(line)  # (A long answer can be too wide all by itself.)


## `line`, cut short with "…" if it is wider than the sheet.
func _cut(line: String) -> String:
	var cut: String = line
	var chars: int = line.length()
	while _width(cut) > LINE_WIDTH and chars > 0:
		chars -= 1
		cut = line.left(chars).strip_edges(false) + Strings.PAPER_SHORTENED
	return cut


func _width(line: String) -> float:
	var font: Font = _text.font if _text.font != null else ThemeDB.fallback_font
	return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _text.font_size).x
