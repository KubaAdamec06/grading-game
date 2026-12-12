class_name PaperPanel
extends CenterContainer
## The paper held up close for marking: each answer line has Right / Wrong buttons and shows
## the teacher's mark. Placeholder 2D UI until the 3D paper can be marked directly.

signal mark_chosen(index: int, mark: Question.Mark)

const PAPER_COLOR := Color(0.97, 0.96, 0.91)
const INK_COLOR := Color(0.1, 0.1, 0.25)
const CHECK_COLOR := Color(0.1, 0.55, 0.2)
const CROSS_COLOR := Color(0.8, 0.15, 0.1)
const PAPER_MARGIN: int = 32
const TITLE_FONT_SIZE: int = 28
const TEXT_FONT_SIZE: int = 22
const MARK_FONT_SIZE: int = 30
const ANSWER_MIN_WIDTH: float = 300.0
const MARK_MIN_WIDTH: float = 48.0
const ROW_SPACING: int = 14

var _mark_labels: Array[Label] = []
var _right_buttons: Array[Button] = []
var _wrong_buttons: Array[Button] = []
var _rows: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER_COLOR
	style.set_content_margin_all(PAPER_MARGIN)
	style.set_corner_radius_all(4)
	paper.add_theme_stylebox_override("panel", style)
	add_child(paper)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", ROW_SPACING)
	paper.add_child(_rows)
	visible = false


## Shows `paper` with one row per question. Call refresh_marks() after marks change.
func show_paper(paper: StudentTest) -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_mark_labels.clear()
	_right_buttons.clear()
	_wrong_buttons.clear()
	_rows.add_child(_make_label(paper.title, TITLE_FONT_SIZE))
	_rows.add_child(_make_label(Strings.PAPER_NAME_FORMAT % paper.student_name, TEXT_FONT_SIZE))
	for i in paper.questions.size():
		_rows.add_child(_make_row(paper.questions[i], i))
	refresh_marks(paper)


func refresh_marks(paper: StudentTest) -> void:
	for i in mini(_mark_labels.size(), paper.questions.size()):
		var mark: Question.Mark = paper.questions[i].mark
		_mark_labels[i].text = TextFormat.mark_symbol(mark)
		if mark != Question.Mark.NONE:
			_mark_labels[i].add_theme_color_override("font_color",
				CHECK_COLOR if mark == Question.Mark.CHECK else CROSS_COLOR)


## The text shown as question `index`'s mark (for tests).
func mark_text(index: int) -> String:
	return _mark_labels[index].text if index >= 0 and index < _mark_labels.size() else ""


## Presses question `index`'s Right or Wrong button (for tests).
func press(index: int, mark: Question.Mark) -> void:
	var buttons: Array[Button] = _right_buttons if mark == Question.Mark.CHECK else _wrong_buttons
	if index >= 0 and index < buttons.size():
		buttons[index].pressed.emit()


func _make_row(question: Question, index: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var answer := _make_label(TextFormat.answer_line(question, index), TEXT_FONT_SIZE)
	answer.custom_minimum_size.x = ANSWER_MIN_WIDTH
	row.add_child(answer)
	var mark_label := _make_label("", MARK_FONT_SIZE)
	mark_label.custom_minimum_size.x = MARK_MIN_WIDTH
	mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(mark_label)
	_mark_labels.append(mark_label)
	var right := _make_button(Strings.BUTTON_MARK_RIGHT, index, Question.Mark.CHECK)
	var wrong := _make_button(Strings.BUTTON_MARK_WRONG, index, Question.Mark.CROSS)
	row.add_child(right)
	row.add_child(wrong)
	_right_buttons.append(right)
	_wrong_buttons.append(wrong)
	return row


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, index: int, mark: Question.Mark) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: mark_chosen.emit(index, mark))
	return button
