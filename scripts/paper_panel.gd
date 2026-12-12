class_name PaperPanel
extends CenterContainer
## The paper held up close for marking: each answer line has Right / Wrong buttons and shows
## the teacher's mark. For quizzes, the answer key on the desk is shown beside it.
## Placeholder 2D UI until the 3D paper can be marked directly.

signal mark_chosen(index: int, mark: Question.Mark)
signal grade_chosen(grade: int)
signal pocket_pressed

const PAPER_COLOR := Color(0.97, 0.96, 0.91)
const KEY_PAPER_COLOR := Color(0.98, 0.93, 0.6)
const KEY_INK_COLOR := Color(0.3, 0.12, 0.05)
const SHEET_SPACING: int = 24
const OUT_OF_INK_COLOR := Color(1.0, 0.35, 0.3)
const NOTE_OUTLINE_SIZE: int = 6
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
const GRADE_BUTTON_MIN_WIDTH: float = 36.0
## Wrong answers pointed out by an upgrade (Quick Maffs, see-through key).
const HINT_COLOR := Color(0.85, 0.2, 0.15)
const HINT_ANSWER_COLOR := Color(0.15, 0.45, 0.2)
const SHEET_CORNER_RADIUS: int = 4
## Rows above the questions in the paper: title, name, grade.
const FIRST_QUESTION_ROW: int = 3
const FONT_COLOR: StringName = &"font_color"
## Room for "(right: 12)" on every row, so the buttons line up whether it shows or not.
const HINT_ANSWER_MIN_WIDTH: float = 130.0
## The sticky note with a bribe taped to it.
const BRIBE_NOTE_COLOR := Color(1.0, 0.78, 0.85)
const BRIBE_INK_COLOR := Color(0.35, 0.1, 0.2)
const BRIBE_SPACING: int = 14
## The sticky note is narrow so it fits beside the paper; its text wraps.
const BRIBE_NOTE_WIDTH: float = 250.0
const BRIBE_FONT_SIZE: int = 18

var _mark_labels: Array[Label] = []
var _right_buttons: Array[Button] = []
var _wrong_buttons: Array[Button] = []
var _grade_buttons: Array[Button] = []
var _grade_label: Label
var _rows: VBoxContainer
var _key_card: PanelContainer
var _key_label: Label
var _ink_note: Label
var _bribe_card: PanelContainer
var _bribe_label: Label
var _pocket_button: Button
## Per question: whether a hint points it out, and the right answer shown (if any).
var _hinted: Array[bool] = []
var _hint_answers: PackedStringArray = []
## Fades the first-tier hint flash; killed when another paper is shown.
var _flash_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", ROW_SPACING)
	add_child(column)
	var sheets := HBoxContainer.new()
	sheets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheets.add_theme_constant_override("separation", SHEET_SPACING)
	column.add_child(sheets)
	_ink_note = _make_label(Strings.OUT_OF_INK_NOTE, TEXT_FONT_SIZE)
	_ink_note.add_theme_color_override(FONT_COLOR, OUT_OF_INK_COLOR)
	_ink_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_ink_note.add_theme_constant_override("outline_size", NOTE_OUTLINE_SIZE)
	_ink_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_note.visible = false
	column.add_child(_ink_note)
	var paper := _make_sheet(PAPER_COLOR)
	paper.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sheets.add_child(paper)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", ROW_SPACING)
	paper.add_child(_rows)
	# Beside the paper: the answer key card, and under it a sticky note if a bribe is taped in.
	var side := VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.add_theme_constant_override("separation", SHEET_SPACING)
	sheets.add_child(side)
	_key_card = _make_sheet(KEY_PAPER_COLOR)
	side.add_child(_key_card)
	_bribe_card = _make_bribe_card()
	side.add_child(_bribe_card)
	_key_label = _make_label("", TEXT_FONT_SIZE)
	_key_label.add_theme_color_override(FONT_COLOR, KEY_INK_COLOR)
	_key_card.add_child(_key_label)
	visible = false


## Shows `paper`: grade row, then one row per question. Call refresh() after it changes.
## `key_text` is shown on a card beside it (the answer key, or a note that none is out);
## empty hides the card. `hint` is how much the teacher's upgrades point out wrong answers.
func show_paper(paper: StudentTest, key_text: String = "",
		hint: Upgrades.Hint = Upgrades.Hint.NONE) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
		_flash_tween = null
	_hinted.clear()
	_hint_answers.clear()
	_key_card.visible = not key_text.is_empty()
	_key_label.text = key_text
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_mark_labels.clear()
	_right_buttons.clear()
	_wrong_buttons.clear()
	_grade_buttons.clear()
	_rows.add_child(_make_label(paper.title, TITLE_FONT_SIZE))
	_rows.add_child(_make_label(Strings.PAPER_NAME_FORMAT % paper.student_name, TEXT_FONT_SIZE))
	_rows.add_child(_make_grade_row(paper.questions.size()))
	var flashing: Array[Label] = []
	for i in paper.questions.size():
		_rows.add_child(_make_row(paper.questions[i], i, hint, flashing))
	if not flashing.is_empty():
		_flash(flashing)
	refresh(paper)


## Updates the marks and the written grade.
func refresh(paper: StudentTest) -> void:
	_grade_label.text = TextFormat.grade_line(paper)
	for i in mini(_mark_labels.size(), paper.questions.size()):
		var mark: Question.Mark = paper.questions[i].mark
		_mark_labels[i].text = TextFormat.mark_symbol(mark)
		if mark != Question.Mark.NONE:
			_mark_labels[i].add_theme_color_override(FONT_COLOR,
				CHECK_COLOR if mark == Question.Mark.CHECK else CROSS_COLOR)


## The colour of answer `index` (for tests).
func answer_color(index: int) -> Color:
	var row: HBoxContainer = _rows.get_child(index + FIRST_QUESTION_ROW)
	return (row.get_child(0) as Label).get_theme_color(FONT_COLOR)


## Shows what is taped inside the paper (empty `text` hides the note) and whether it was
## already pocketed.
func show_bribe(text: String, pocketed: bool) -> void:
	_bribe_card.visible = not text.is_empty()
	_bribe_label.text = text
	_pocket_button.disabled = pocketed
	_pocket_button.text = Strings.BRIBE_POCKETED if pocketed else Strings.BRIBE_POCKET


func is_bribe_shown() -> bool:
	return _bribe_card.visible


## Presses "Pocket it", as a click would (for tests). Does nothing once pocketed.
func press_pocket() -> void:
	if _bribe_card.visible and not _pocket_button.disabled:
		_pocket_button.pressed.emit()


func _make_bribe_card() -> PanelContainer:
	var card := _make_sheet(BRIBE_NOTE_COLOR)
	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", BRIBE_SPACING)
	card.add_child(row)
	_bribe_label = _make_label("", BRIBE_FONT_SIZE)
	_bribe_label.add_theme_color_override(FONT_COLOR, BRIBE_INK_COLOR)
	_bribe_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bribe_label.custom_minimum_size.x = BRIBE_NOTE_WIDTH
	row.add_child(_bribe_label)
	_pocket_button = Button.new()
	_pocket_button.focus_mode = Control.FOCUS_NONE
	_pocket_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pocket_button.add_theme_font_size_override("font_size", BRIBE_FONT_SIZE)
	_pocket_button.pressed.connect(func() -> void: pocket_pressed.emit())
	row.add_child(_pocket_button)
	card.visible = false
	return card


## True if an upgrade points out answer `index` as wrong (for tests).
func is_hinted(index: int) -> bool:
	return index >= 0 and index < _hinted.size() and _hinted[index]


## The right answer shown beside answer `index`, or empty (for tests).
func hint_answer(index: int) -> String:
	return _hint_answers[index] if index >= 0 and index < _hint_answers.size() else ""


## The first Quick Maffs tier: wrong answers start red and fade back to ink.
func _flash(labels: Array[Label]) -> void:
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_label_colors.bind(labels), HINT_COLOR, INK_COLOR,
		Config.QUICK_MAFFS_FLASH_SECONDS)


static func _set_label_colors(color: Color, labels: Array[Label]) -> void:
	for label in labels:
		if is_instance_valid(label):
			label.add_theme_color_override(FONT_COLOR, color)


## Without enough ink, the Right/Wrong buttons (or the grade buttons) stop working and a
## note says why. While `busy` (a tired teacher still writing the last mark) every button
## waits, without a note.
func set_ink(can_mark: bool, can_grade: bool, busy: bool = false) -> void:
	_ink_note.visible = not can_mark or not can_grade
	for button in _right_buttons + _wrong_buttons:
		button.disabled = not can_mark or busy
	for button in _grade_buttons:
		button.disabled = not can_grade or busy


func is_out_of_ink_shown() -> bool:
	return _ink_note.visible


## The key card text, or "" when the card is hidden (for tests).
func key_text() -> String:
	return _key_label.text if _key_card.visible else ""


## The grade line as shown (for tests).
func grade_text() -> String:
	return _grade_label.text


## Presses the grade button for `grade` (for tests).
func press_grade(grade: int) -> void:
	if grade >= 0 and grade < _grade_buttons.size():
		_grade_buttons[grade].pressed.emit()


## The text shown as question `index`'s mark (for tests).
func mark_text(index: int) -> String:
	return _mark_labels[index].text if index >= 0 and index < _mark_labels.size() else ""


## Presses question `index`'s Right or Wrong button (for tests).
func press(index: int, mark: Question.Mark) -> void:
	var buttons: Array[Button] = _right_buttons if mark == Question.Mark.CHECK else _wrong_buttons
	if index >= 0 and index < buttons.size():
		buttons[index].pressed.emit()


## "Grade: __ / 5   Write the grade: [0] [1] ... [5]"
func _make_grade_row(question_count: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade_label = _make_label("", TEXT_FONT_SIZE)
	_grade_label.custom_minimum_size.x = ANSWER_MIN_WIDTH
	row.add_child(_grade_label)
	row.add_child(_make_label(Strings.GRADE_BUTTONS_LABEL, TEXT_FONT_SIZE))
	for grade in question_count + 1:
		var button := Button.new()
		button.text = str(grade)
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.x = GRADE_BUTTON_MIN_WIDTH
		button.pressed.connect(func() -> void: grade_chosen.emit(grade))
		row.add_child(button)
		_grade_buttons.append(button)
	return row


func _make_row(question: Question, index: int, hint: Upgrades.Hint,
		flashing: Array[Label]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var answer := _make_label(TextFormat.answer_line(question, index), TEXT_FONT_SIZE)
	answer.custom_minimum_size.x = ANSWER_MIN_WIDTH
	row.add_child(answer)
	var hinted: bool = TextFormat.shows_hint(question, hint)
	var right_answer: String = TextFormat.hint_answer_text(question, hint)
	_hinted.append(hinted)
	_hint_answers.append(right_answer)
	if hinted:
		answer.add_theme_color_override(FONT_COLOR, HINT_COLOR)
		if hint == Upgrades.Hint.FLASH:
			flashing.append(answer)
	if hint == Upgrades.Hint.ANSWER:
		var shown := _make_label(right_answer, TEXT_FONT_SIZE)
		shown.custom_minimum_size.x = HINT_ANSWER_MIN_WIDTH
		shown.add_theme_color_override(FONT_COLOR, HINT_ANSWER_COLOR)
		row.add_child(shown)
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


func _make_sheet(color: Color) -> PanelContainer:
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin_all(PAPER_MARGIN)
	style.set_corner_radius_all(SHEET_CORNER_RADIUS)
	sheet.add_theme_stylebox_override("panel", style)
	return sheet


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override(FONT_COLOR, INK_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, index: int, mark: Question.Mark) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: mark_chosen.emit(index, mark))
	return button
