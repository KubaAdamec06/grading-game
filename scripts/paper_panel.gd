class_name PaperPanel
extends CenterContainer
## The paper held up close for marking. The teacher draws on it with the mouse: a check or a
## cross in the box by each answer, the letter grade in the grade box. After a short pause
## the drawing is read (StrokeRecognizer) and becomes the mark; what can't be read stays as
## a smudge. Drawing uses ink as it goes. It looks like a real sheet: off-white and ruled,
## slightly tilted, printed questions and handwritten answers, a pen-drawn grade circle and a
## margin line for the marks. For quizzes, the answer key is the second sheet in hand.

signal mark_chosen(index: int, mark: Question.Mark)
signal grade_chosen(grade: int)
## A click (no drawing) in a box that can be stamped: an answer (0, 1, 2...) or the grade
## box (InkStroke.GRADE_REGION). See can_stamp.
signal stamp_pressed(region: int)

const PAPER_COLOR := Color(0.97, 0.96, 0.91)
const KEY_PAPER_COLOR := Color(0.94, 0.96, 1.0)
const KEY_INK_COLOR := Color(0.1, 0.15, 0.35)
## The answer key's printed header band.
const KEY_HEADER_COLOR := Color(0.18, 0.33, 0.62)
const KEY_HEADER_INK := Color(1.0, 1.0, 1.0)
const KEY_HEADER_MARGIN: int = 10
## The sheets in hand: tilted a little, with a soft shadow under them.
const PAPER_TILT_DEG: float = -0.8
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.35)
const SHADOW_SIZE: int = 14
const SHADOW_OFFSET := Vector2(6.0, 8.0)
## The students' handwriting is a bit bigger than the print.
const ANSWER_FONT_SIZE: int = 27
const PROMPT_MIN_WIDTH: float = 210.0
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
## A stamped mark or grade: big, bold-ish, inside its box (a hand-drawn one keeps its ink).
const STAMP_FONT_SIZE: int = 40
const STAMP_GRADE_COLOR := Color(0.15, 0.2, 0.55)
const ANSWER_MIN_WIDTH: float = 90.0
## On a matching test, the space between the two columns where the student's lines run.
const MATCH_GAP: float = 220.0
## Space between a printed prompt and the student's answer.
const ANSWER_GAP: float = 18.0
## A spelling test prints the dictated word small and grey, then the student's spelling.
const SPELLING_PROMPT_FONT_SIZE: int = 17
const SMALL_PRINT_COLOR := Color(0.38, 0.38, 0.45)
## A multiple-choice question's options, printed small under it.
const OPTIONS_FONT_SIZE: int = 18
const SPELLING_ANSWER_MIN_WIDTH: float = 200.0
## The student's pencil lines on a matching test.
const MATCH_LINE_COLOR := Color(0.3, 0.3, 0.38)
const MARK_MIN_WIDTH: float = 36.0
## The areas that take the pen: a mark spot by each answer, the grade circle (bigger).
const MARK_BOX_SIZE := Vector2(110.0, 46.0)
const GRADE_BOX_SIZE := Vector2(110.0, 60.0)
const SCALE_FONT_SIZE: int = 22
const ROW_SPACING: int = 14
## Wrong answers pointed out by an upgrade (Quick Maffs, see-through key).
const HINT_COLOR := Color(0.85, 0.2, 0.15)
const HINT_ANSWER_COLOR := Color(0.15, 0.45, 0.2)
const SHEET_CORNER_RADIUS: int = 1
## Rows above the questions in the paper: title, name, grade box, grade scale.
## Marks the empty Controls that are mark spots (see _spot_in).
const MARK_SPOT_META: StringName = &"mark_spot"
const FONT_COLOR: StringName = &"font_color"
## Room for "(right: 12)" on every row, so the buttons line up whether it shows or not.
const HINT_ANSWER_MIN_WIDTH: float = 130.0
## The sticky note with a bribe taped to it.
const BRIBE_NOTE_COLOR := Color(1.0, 0.78, 0.85)
## The smallest room kept for a doodler's doodles in the header.
const DOODLE_SPOT_SIZE := Vector2(70.0, 60.0)
const BRIBE_INK_COLOR := Color(0.35, 0.1, 0.2)
const BRIBE_SPACING: int = 14
## The sticky note is narrow so it fits beside the paper; its text wraps.
const BRIBE_NOTE_WIDTH: float = 250.0
const BRIBE_FONT_SIZE: int = 18
## Where the pen rests when the mouse is off the paper: outside its bottom right corner, this
## far right of the edge and up from the bottom (so it never covers the writing).
const PEN_REST_OUTSIDE := Vector2(70.0, 60.0)
## The paper (and the key behind it) shrinks to fit the screen, leaving this much room at the
## sides, and above and below (the hint line is under it: nothing covers the paper).
const PAPER_FIT_MARGIN := Vector2(24.0, 80.0)
## The second sheet in hand (the answer key) sits this far behind the test, peeking out, and
## darker; while flipping, the sheet going back slides this far aside.
const BACK_SHEET_OFFSET := Vector2(28.0, 22.0)
const BACK_SHEET_TINT := Color(0.82, 0.82, 0.82)
const FLIP_SLIDE: float = 260.0
## The sheet coming forward swings out this share as far; the sheets change places this far
## through the flip.
const FLIP_FORWARD_SWING: float = 0.3
const FLIP_SWAP_AT: float = 0.5
## Leafing to the next key: the sheet drops this far (pixels) and comes back as the next one.
const LEAF_DROP: float = 120.0
## The line's heading turns fully toward a new direction over this share of a wobble.
const HEADING_EASE_SHARE: float = 0.25

var _mark_labels: Array[Label] = []
## Uses ink for a length of line: (length: float, for_grade: bool) -> float drawn. Set by main.
var draw_ink: Callable
## Whether a stroke may start: (for_grade: bool) -> bool. Set by main.
var can_draw: Callable
## Whether a click in a region stamps it (region -> bool). Unset: no stamps.
var can_stamp: Callable
## How far (pixels) a tired hand's line wobbles: () -> float. Set by main; unset: steady.
var shake: Callable
var _out_of_ink: bool = false
var _canvas: InkCanvas
## The test and the answer key, held as two sheets (see flip).
## Holds the stack in the layout (a plain Control, so the stack keeps its tilt).
var _holder: Control
var _stack: Control
## Seconds since the last stamp shook the paper (DeskJuice.shake_offset), or -1 when still.
var _shake_elapsed: float = -1.0
var _paper_sheet: PanelContainer
var _key_in_front: bool = false
## 0 the test in front .. 1 the key in front; animated by flip().
var _flip_amount: float = 0.0
var _flip_tween: Tween
var _leaf_amount: float = 0.0
var _leaf_tween: Tween
var _leaf_text: String = ""
var _mark_stamps: Array[Label] = []
var _grade_stamp: Label
var _pen: PenSprite
var _paper: StudentTest
## The question rows and the grade row: where each mark is drawn.
var _question_rows: Array[Control] = []
## The test's header (the grade may be drawn anywhere on it) and the grade circle's column.
var _grade_row: Control
var _grade_column: Control
## The stroke being drawn, and the finished ones waiting to be read as one mark.
var _stroke: InkStroke
## Where the hand guides the pen in the stroke being drawn (the line itself may wobble off it),
## and how much line that stroke has so far.
var _guided: Vector2
var _travelled: float = 0.0
## Which way the line is heading, eased over a few pixels (the wobble goes across it; a
## heading taken from each tiny mouse step would flip about and spike the line).
var _heading := Vector2.ZERO
var _pending: Array[InkStroke] = []
## Seconds since the pen was last lifted while strokes wait to be read (-1: none waiting).
var _since_lift: float = -1.0
var _rows: VBoxContainer
var _key_card: PanelContainer
var _key_label: Label
var _key_header: Control
var _ruled: RuledPaper
## The handwritten answers, by question.
var _answer_labels: Array[Label] = []
## The left-hand words of a matching test (row by row), for its lines.
var _prompt_labels: Array[Label] = []
var _match_lines: MatchLines
## Each row's printed cell (the prompt column), lined up by _align_answer_column.
var _prompt_cells: Array[Control] = []
var _ink_note: Label
var _bribe_card: PanelContainer
var _bribe_label: Label
## Per question: whether a hint points it out, and the right answer shown (if any).
var _hinted: Array[bool] = []
var _hint_answers: PackedStringArray = []
## Fades the first-tier hint flash; killed when another paper is shown.
var _flash_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_place_sheets)  # (Refit the paper to a new window size.)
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
	# The two sheets in hand: positioned by hand (see _place_sheets), so they can slide.
	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sheets.add_child(_holder)
	_stack = Control.new()
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_stack)
	_key_card = _make_sheet(KEY_PAPER_COLOR)
	_stack.add_child(_key_card)
	var key_column := VBoxContainer.new()
	key_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_column.add_theme_constant_override("separation", ROW_SPACING)
	_key_card.add_child(key_column)
	_key_header = _make_key_header()
	key_column.add_child(_key_header)
	_key_label = _make_label("", TEXT_FONT_SIZE)
	_key_label.add_theme_color_override(FONT_COLOR, KEY_INK_COLOR)
	_key_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # At the top of the sheet.
	key_column.add_child(_key_label)
	var paper := _make_sheet(PAPER_COLOR)
	_paper_sheet = paper
	_stack.add_child(paper)
	paper.resized.connect(_place_sheets)
	paper.minimum_size_changed.connect(_place_sheets, CONNECT_DEFERRED)  # (New rows, fewer rows.)
	_key_card.minimum_size_changed.connect(_place_sheets, CONNECT_DEFERRED)
	_ruled = RuledPaper.new()
	_ruled.bleed = PAPER_MARGIN
	paper.add_child(_ruled)
	paper.sort_children.connect(_ruled.queue_redraw)  # (The rules follow the rows.)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", ROW_SPACING)
	paper.add_child(_rows)
	_match_lines = MatchLines.new()
	_match_lines.color = MATCH_LINE_COLOR
	paper.add_child(_match_lines)
	paper.sort_children.connect(_match_lines.queue_redraw)  # (The lines follow the words.)
	_canvas = InkCanvas.new()
	# PASS: right-clicks still reach main (to lower the paper); left drags are taken here.
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_canvas.gui_input.connect(_on_canvas_input)
	paper.add_child(_canvas)
	# The pen itself is drawn where the mouse is, so the system cursor hides over the paper.
	_pen = PenSprite.new()
	_canvas.add_child(_pen)
	if DisplayServer.get_name() != "headless":
		var blank := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		Input.set_custom_mouse_cursor(ImageTexture.create_from_image(blank), Input.CURSOR_CROSS)
	# Beside the paper: a sticky note if a bribe is taped in.
	var side := VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.add_theme_constant_override("separation", SHEET_SPACING)
	sheets.add_child(side)
	_bribe_card = _make_bribe_card()
	side.add_child(_bribe_card)
	visible = false


## Shows `paper`: grade row, then one row per question. Call refresh() after it changes.
## `key_text` is the second sheet in hand, behind the test (the answer key being read, or a
## note that none is at hand); empty: no second sheet (math). `hint` is how much the
## teacher's upgrades point out wrong answers.
func show_paper(paper: StudentTest, key_text: String = "",
		hint: Upgrades.Hint = Upgrades.Hint.NONE) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
		_flash_tween = null
	_hinted.clear()
	_hint_answers.clear()
	_key_card.visible = not key_text.is_empty()
	_key_label.text = key_text
	_key_header.visible = key_text != Strings.KEY_NONE_OUT  # (A note, not a printed key.)
	if _flip_tween != null:
		_flip_tween.kill()
		_flip_tween = null
	_key_in_front = false
	_flip_amount = 0.0
	if _leaf_tween != null:
		_leaf_tween.kill()
		_leaf_tween = null
	_leaf_amount = 0.0
	_place_sheets()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_mark_labels.clear()
	_mark_stamps.clear()
	_question_rows.clear()
	_answer_labels.clear()
	_prompt_labels.clear()
	_prompt_cells.clear()
	# Normally main has finished the last paper's drawing; anything left is just ink.
	for stroke in _pending:
		stroke.smudge = true
	_stroke = null
	_pending.clear()
	_since_lift = -1.0
	_paper = paper
	_canvas.current = null
	_canvas.strokes = paper.strokes
	_canvas.queue_redraw()
	var header := _make_header(paper)
	_rows.add_child(header)
	var scale := _make_label(TextFormat.grade_scale(paper.questions.size()), SCALE_FONT_SIZE)
	_rows.add_child(scale)
	var flashing: Array[Label] = []
	for i in paper.questions.size():
		var row := _make_row(paper.questions[i], i, hint, flashing)
		_rows.add_child(row)
		_question_rows.append(row)
	_align_answer_column()
	if not flashing.is_empty():
		_flash(flashing)
	_match_lines.lines = _matching_lines(paper)
	_match_lines.hint = hint if paper.kind == StudentTest.Kind.MATCHING else Upgrades.Hint.NONE
	_match_lines.flash = 1.0 if _match_lines.hint == Upgrades.Hint.FLASH else 0.0
	if _match_lines.hint == Upgrades.Hint.FLASH:
		_flash_tween = create_tween()  # (Nothing else flashes on a matching test.)
		_flash_tween.tween_property(_match_lines, "flash", 0.0, Config.QUICK_MAFFS_FLASH_SECONDS)
	_match_lines.queue_redraw()
	var ruled: Array[Control] = [header]
	ruled.append_array(_question_rows)
	_ruled.ruled_rows = ruled
	_ruled.queue_redraw()
	refresh(paper)


## Updates the marks and the written grade.
func refresh(paper: StudentTest) -> void:
	# Marks and grades not drawn by hand were stamped: they show inside their box.
	if _grade_stamp != null:
		_grade_stamp.visible = paper.written_grade != StudentTest.NO_GRADE \
			and not _drawn_in(paper, InkStroke.GRADE_REGION)
		_grade_stamp.text = LetterGrade.text(paper.written_grade) if _grade_stamp.visible else ""
	for i in mini(_mark_stamps.size(), paper.questions.size()):
		var stamped: Question.Mark = paper.questions[i].mark
		_mark_stamps[i].visible = stamped != Question.Mark.NONE and not _drawn_in(paper, i)
		_mark_stamps[i].text = TextFormat.mark_symbol(stamped)
		if _mark_stamps[i].visible:
			_mark_stamps[i].add_theme_color_override(FONT_COLOR,
				CHECK_COLOR if stamped == Question.Mark.CHECK else CROSS_COLOR)
	for i in mini(_mark_labels.size(), paper.questions.size()):
		var mark: Question.Mark = paper.questions[i].mark
		_mark_labels[i].text = TextFormat.mark_symbol(mark)
		if mark != Question.Mark.NONE:
			_mark_labels[i].add_theme_color_override(FONT_COLOR,
				CHECK_COLOR if mark == Question.Mark.CHECK else CROSS_COLOR)


## The colour of answer `index` (for tests).
func answer_color(index: int) -> Color:
	return _answer_labels[index].get_theme_color(FONT_COLOR)


## Shows the note that came with the bribe taped inside the paper (empty `text` hides it).
func show_bribe(text: String) -> void:
	_bribe_card.visible = not text.is_empty()
	_bribe_label.text = text


func is_bribe_shown() -> bool:
	return _bribe_card.visible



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


## Without enough ink a note says why the pen won't write. (Whether a stroke may start at
## all is asked through `can_draw`.)
func set_ink(can_mark: bool, can_grade: bool) -> void:
	_out_of_ink = not can_mark or not can_grade
	_update_note()


func _update_note() -> void:
	_ink_note.visible = _out_of_ink


func is_out_of_ink_shown() -> bool:
	return _ink_note.visible and _out_of_ink


## The sheet text behind the test (the key being read or a "no key" note), or "" with none.
func key_text() -> String:
	return _key_label.text if _key_card.visible else ""


## Swaps the test and the answer key in hand (a quick slide, see Config.KEY_FLIP_SECONDS).
## False if there is no second sheet (a math test). No marking while the key is in front.
func flip() -> bool:
	if _paper == null or not _key_card.visible:
		return false
	finish_drawing()  # A mark half drawn is read before the test goes back.
	_key_in_front = not _key_in_front
	if _flip_tween != null:
		_flip_tween.kill()
	var target: float = 1.0 if _key_in_front else 0.0
	var seconds: float = Config.KEY_FLIP_SECONDS * absf(target - _flip_amount)
	_flip_tween = create_tween()
	_flip_tween.tween_method(_set_flip, _flip_amount, target, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return true


## Turns the key sheet over to the next one in the stack, showing `next_text` (a short drop
## and back, Config.KEY_LEAF_SECONDS).
func leaf_key(next_text: String) -> void:
	if _leaf_tween != null:
		_leaf_tween.kill()
		_key_label.text = _leaf_text
	_leaf_text = next_text
	_leaf_tween = create_tween()
	_leaf_tween.tween_method(_set_leaf, 0.0, 1.0, Config.KEY_LEAF_SECONDS)


func _set_leaf(amount: float) -> void:
	_leaf_amount = amount
	if amount >= 0.5:
		_key_label.text = _leaf_text
		_key_header.visible = _leaf_text != Strings.KEY_NONE_OUT
	_place_sheets()


## True while the sheets are still sliding.
func is_flipping() -> bool:
	return _flip_tween != null and _flip_tween.is_running()


## True once the key is (or is coming) in front.
func is_key_in_front() -> bool:
	return _key_in_front


## True while the test is all the way in front: only then can it be marked.
func can_mark() -> bool:
	return not _key_in_front and _flip_amount <= 0.0


## How far the flip has got (0 the test in front .. 1 the key), for tests.
func flip_amount() -> float:
	return _flip_amount


func _set_flip(amount: float) -> void:
	_flip_amount = amount
	_place_sheets()


## Lays out the two sheets for the flip so far: the one in front at the top left, the other
## behind it (offset, darker); the sheet going back swings out aside on its way. The key sheet
## is as big as the test.
func _place_sheets() -> void:
	if _stack == null:
		return
	# Sized to what is on them now (a plain Control never shrinks its children by itself).
	_paper_sheet.size = _paper_sheet.get_combined_minimum_size()
	var paper_size: Vector2 = _paper_sheet.size
	_key_card.custom_minimum_size = paper_size
	_key_card.size = _key_card.get_combined_minimum_size()
	_holder.custom_minimum_size = paper_size + BACK_SHEET_OFFSET
	# Held a little askew (both sheets together; the pen and marks follow).
	_stack.size = _holder.custom_minimum_size
	_stack.pivot_offset = _stack.size * 0.5
	_stack.rotation = deg_to_rad(PAPER_TILT_DEG)
	# A tall test (a quiz with its options) is held a little further away, so it fits the screen.
	var room: Vector2 = get_viewport_rect().size - PAPER_FIT_MARGIN * 2.0
	var tilt: float = absf(_stack.rotation)
	var turned := Vector2(_stack.size.x * cos(tilt) + _stack.size.y * sin(tilt),
		_stack.size.x * sin(tilt) + _stack.size.y * cos(tilt))  # (The tilted paper's bounding box.)
	var fit: float = minf(1.0, minf(room.x / maxf(turned.x, 1.0), room.y / maxf(turned.y, 1.0)))
	_stack.scale = Vector2.ONE * fit
	var t: float = _flip_amount
	var swing := Vector2(FLIP_SLIDE * sin(PI * t), 0.0)
	_paper_sheet.position = Vector2.ZERO.lerp(BACK_SHEET_OFFSET, t) - swing
	_key_card.position = BACK_SHEET_OFFSET.lerp(Vector2.ZERO, t) + swing * FLIP_FORWARD_SWING
	_key_card.position.y += LEAF_DROP * sin(PI * _leaf_amount)
	# Half way through, the sheets change places.
	var key_on_top: bool = t >= FLIP_SWAP_AT
	_key_card.z_index = 1 if key_on_top else 0
	_paper_sheet.self_modulate = Color.WHITE.lerp(BACK_SHEET_TINT, t)
	_ruled.modulate = _paper_sheet.self_modulate
	_key_card.modulate = BACK_SHEET_TINT.lerp(Color.WHITE, t)  # (Not the test: the pen is on it.)


## As if the letter `grade` was drawn in the grade box and read (for tests; no ink used).
func press_grade(grade: int) -> void:
	if visible and LetterGrade.is_valid(grade):
		grade_chosen.emit(grade)


## The text shown as question `index`'s mark (for tests).
func mark_text(index: int) -> String:
	return _mark_labels[index].text if index >= 0 and index < _mark_labels.size() else ""


## As if `mark` was drawn by question `index` and read (for tests; no ink used).
func press(index: int, mark: Question.Mark) -> void:
	if visible and index >= 0 and index < _question_rows.size():
		mark_chosen.emit(index, mark)


## The top of the test: the printed title and "Name:" with the student's handwritten name on
## the left, the pen-drawn grade circle in the corner.
func _make_header(paper: StudentTest) -> HBoxContainer:
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _make_label(paper.title, TITLE_FONT_SIZE)
	title.add_theme_font_override("font", PaperFonts.title())
	titles.add_child(title)
	var name_line := HBoxContainer.new()
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_child(_make_label(Strings.PAPER_NAME_LABEL, TEXT_FONT_SIZE))
	name_line.add_child(_handwritten(paper.student_name))
	titles.add_child(name_line)
	header.add_child(titles)
	if not paper.doodles.is_empty():  # (A doodler's paper: pencil doodles between name and grade.)
		var doodles := DoodleSpot.new()
		doodles.name = "Doodles"
		doodles.kinds = paper.doodles
		doodles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		doodles.custom_minimum_size = DOODLE_SPOT_SIZE
		header.add_child(doodles)
	_grade_column = _make_grade_column()
	header.add_child(_grade_column)
	_grade_row = header
	return header


## The grade circle: the grade is drawn or stamped in it (the only grade spot on the paper).
func _make_grade_column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spot := GradeSpot.new()
	spot.custom_minimum_size = GRADE_BOX_SIZE
	var stamps: Array[Label] = []
	spot.add_child(_make_stamp(stamps))
	_grade_stamp = stamps[0]
	_grade_stamp.add_theme_color_override(FONT_COLOR, STAMP_GRADE_COLOR)
	column.add_child(spot)
	return column


## The printed part of a row (its cell in the prompt column): the question, a multiple-choice
## question with its options small under it, or a spelling test's dictated word, small.
func _make_prompt(question: Question, index: int) -> Control:
	var text: String = TextFormat.prompt_line(question, index)
	var label: Label
	var cell: Control
	if _paper.kind == StudentTest.Kind.QUIZ and question.prompt.contains("\n"):
		var lines: PackedStringArray = text.split("\n", true, 1)
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_theme_constant_override("separation", 0)
		label = _make_label(lines[0], TEXT_FONT_SIZE)
		stack.add_child(label)
		var options := _make_label(lines[1].indent(Strings.QUIZ_OPTIONS_INDENT), OPTIONS_FONT_SIZE)
		options.add_theme_color_override(FONT_COLOR, SMALL_PRINT_COLOR)
		stack.add_child(options)
		cell = stack
	elif _paper.kind == StudentTest.Kind.SPELLING:
		label = _make_label(text, SPELLING_PROMPT_FONT_SIZE)
		label.add_theme_color_override(FONT_COLOR, SMALL_PRINT_COLOR)
		cell = label
	else:
		label = _make_label(text, TEXT_FONT_SIZE)
		cell = label
	cell.custom_minimum_size.x = PROMPT_MIN_WIDTH
	_prompt_labels.append(label)
	_prompt_cells.append(cell)
	return cell


## Every prompt cell as wide as the widest, so the answers line up in one column.
func _align_answer_column() -> void:
	var widest: float = PROMPT_MIN_WIDTH
	for cell in _prompt_cells:
		cell.custom_minimum_size.x = 0.0
		widest = maxf(widest, cell.get_combined_minimum_size().x)
	for cell in _prompt_cells:
		cell.custom_minimum_size.x = widest


## One question's row: the printed question, the student's handwritten answer, any upgrade
## hint, then the mark spot in the right margin.
func _make_row(question: Question, index: int, hint: Upgrades.Hint,
		flashing: Array[Label]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spelling: bool = _paper.kind == StudentTest.Kind.SPELLING
	row.add_child(_make_prompt(question, index))
	var answer: Label
	if _paper.kind == StudentTest.Kind.MATCHING and index < _paper.match_order.size():
		# The right column is printed (shuffled); the student's lines join the columns.
		row.add_child(_make_gap(MATCH_GAP))
		answer = _make_label(_paper.questions[_paper.match_order[index]].correct_answer, TEXT_FONT_SIZE)
	else:
		row.add_child(_make_gap(ANSWER_GAP))
		answer = _handwritten(question.student_answer)
	answer.custom_minimum_size.x = SPELLING_ANSWER_MIN_WIDTH if spelling else ANSWER_MIN_WIDTH
	row.add_child(answer)
	_answer_labels.append(answer)
	var hinted: bool = TextFormat.shows_hint(question, hint)
	var right_answer: String = TextFormat.hint_answer_text(question, hint)
	_hinted.append(hinted)
	_hint_answers.append(right_answer)
	# (On a matching test the help is drawn on the lines instead: see _matching_lines.)
	var matching: bool = _paper.kind == StudentTest.Kind.MATCHING
	if hinted and not matching:
		answer.add_theme_color_override(FONT_COLOR, HINT_COLOR)
		if hint == Upgrades.Hint.FLASH:
			flashing.append(answer)
	if hint == Upgrades.Hint.ANSWER and not matching:
		var shown := _make_label(right_answer, TEXT_FONT_SIZE)
		shown.custom_minimum_size.x = HINT_ANSWER_MIN_WIDTH
		shown.add_theme_color_override(FONT_COLOR, HINT_ANSWER_COLOR)
		row.add_child(shown)
	var spot := _make_spot(MARK_BOX_SIZE)
	spot.add_child(_make_stamp(_mark_stamps))
	row.add_child(spot)
	var mark_label := _make_label("", MARK_FONT_SIZE)
	mark_label.custom_minimum_size.x = MARK_MIN_WIDTH
	mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(mark_label)
	_mark_labels.append(mark_label)
	if _paper.kind == StudentTest.Kind.MATCHING:
		# The mark goes with the left word (its line), not with the shuffled right word.
		row.move_child(spot, 0)
		row.move_child(mark_label, 1)
	return row


## Empty space of `width` in a row.
func _make_gap(width: float) -> Control:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.x = width
	return gap


## A matching test's lines: each left word to the printed right word its student answer is,
## whether that line is wrong, and the printed word it should have gone to.
func _matching_lines(paper: StudentTest) -> Array:
	var found: Array = []
	if paper.kind != StudentTest.Kind.MATCHING:
		return found
	var rows: int = mini(paper.match_order.size(), _answer_labels.size())
	for i in mini(paper.questions.size(), _prompt_labels.size()):
		var question: Question = paper.questions[i]
		var chosen: Label = null
		var partner: Label = null
		for row in rows:
			var printed: String = paper.questions[paper.match_order[row]].correct_answer
			if printed == question.student_answer:
				chosen = _answer_labels[row]
			if paper.match_order[row] == i:
				partner = _answer_labels[row]
		if chosen != null:
			found.append([_prompt_labels[i], chosen, not question.is_student_correct(), partner])
	return found


## A sheet of paper with a soft shadow under it.
func _make_sheet(color: Color) -> PanelContainer:
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin_all(PAPER_MARGIN)
	style.set_corner_radius_all(SHEET_CORNER_RADIUS)
	style.shadow_color = SHADOW_COLOR
	style.shadow_size = SHADOW_SIZE
	style.shadow_offset = SHADOW_OFFSET
	sheet.add_theme_stylebox_override("panel", style)
	return sheet


## The answer key's printed header band: "ANSWER KEY" in white on colour.
func _make_key_header() -> PanelContainer:
	var band := PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = KEY_HEADER_COLOR
	style.set_content_margin_all(KEY_HEADER_MARGIN)
	band.add_theme_stylebox_override("panel", style)
	var label := _make_label(Strings.KEY_SHEET_HEADER, TITLE_FONT_SIZE)
	label.add_theme_font_override("font", PaperFonts.title())
	label.add_theme_color_override(FONT_COLOR, KEY_HEADER_INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(label)
	return band


## Words written by the student, in handwriting.
func _handwritten(text: String) -> Label:
	var label := _make_label(text, ANSWER_FONT_SIZE)
	label.add_theme_font_override("font", PaperFonts.handwriting())
	return label


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override(FONT_COLOR, INK_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## A stamp inside a box (hidden until something is stamped), added to `into`.
func _make_stamp(into: Array[Label]) -> Label:
	var stamp_label := _make_label("", STAMP_FONT_SIZE)
	stamp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp_label.visible = false
	into.append(stamp_label)
	return stamp_label


## True if something in `region` was drawn by hand (not a smudge): then it isn't a stamp.
static func _drawn_in(paper: StudentTest, region: int) -> bool:
	for stroke in paper.strokes:
		if stroke.region == region and not stroke.smudge:
			return true
	return false


## Whether answer `index` (or the grade, InkStroke.GRADE_REGION) shows a stamp (for tests).
func is_stamped(region: int) -> bool:
	if region == InkStroke.GRADE_REGION:
		return _grade_stamp != null and _grade_stamp.visible
	return region >= 0 and region < _mark_stamps.size() and _mark_stamps[region].visible


## An empty spot to draw a mark in: nothing printed (the margin line runs beside it), just
## the area that takes the pen.
func _make_spot(spot_size: Vector2) -> Control:
	var spot := Control.new()
	spot.custom_minimum_size = spot_size
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.set_meta(MARK_SPOT_META, true)
	return spot


# --- Drawing ---

func _process(delta: float) -> void:
	if _shake_elapsed >= 0.0:
		_shake_elapsed += delta
		var t: float = DeskJuice.progress(_shake_elapsed, Config.STAMP_SHAKE_SECONDS)
		_stack.position = DeskJuice.shake_offset(t)
		if t >= 1.0:
			_stack.position = Vector2.ZERO
			_shake_elapsed = -1.0
	if visible and _canvas.size != Vector2.ZERO:  # (Not before the paper is laid out.)
		_pen.move(_pen_target(), _stroke != null, delta, _pen_resting())
	if _since_lift >= 0.0:
		_since_lift += delta
		if _since_lift >= read_wait():
			read_drawing()


## How long after the pen is lifted the drawing is read: a moment, or longer for a lone straight
## line by an answer (the first half of a cross, the second line still to come).
func read_wait() -> float:
	if _pending.size() == 1 and StrokeRecognizer.is_straight(_pending[0].points):
		var region: int = _pending[0].region
		if region != InkStroke.NO_REGION and region != InkStroke.GRADE_REGION:
			return Config.STROKE_CROSS_WAIT_SECONDS
	return Config.STROKE_GROUP_SECONDS


## Where the pen goes: where the hand guides it while drawing, else to the mouse over the
## paper, else aside.
func _pen_target() -> Vector2:
	if _stroke != null:
		return _guided
	var mouse: Vector2 = _canvas.get_local_mouse_position()
	if Rect2(Vector2.ZERO, _canvas.size).has_point(mouse):
		return mouse
	return Vector2(_canvas.size.x + PEN_REST_OUTSIDE.x, _canvas.size.y - PEN_REST_OUTSIDE.y)


## The mouse is off the paper and the pen goes aside (gliding, not jumping).
func _pen_resting() -> bool:
	return _stroke == null and not Rect2(Vector2.ZERO, _canvas.size).has_point(_canvas.get_local_mouse_position())


## Where the pen's nib is (canvas pixels).
func pen_tip() -> Vector2:
	return _pen.motion.tip


func pen_lift() -> float:
	return _pen.motion.lift


## How much ink the pen shows in its barrel window, 0..1.
func set_pen_ink(fraction: float) -> void:
	_pen.ink = fraction


func pen_ink() -> float:
	return _pen.ink


## Moves the pen on by `seconds` as a frame would (for tests).
func move_pen(seconds: float) -> void:
	_pen.move(_pen_target(), _stroke != null, seconds, _pen_resting())


## Where answer `index` starts on the paper (paper pixels, whatever its tilt; for tests).
func answer_spot(index: int) -> Vector2:
	return _paper_sheet.get_global_transform().affine_inverse() * _answer_labels[index].get_global_transform().origin


## The paper's own rectangle, in canvas pixels (for tests).
func paper_rect() -> Rect2:
	return Rect2(Vector2.ZERO, _canvas.size)


## Where the pen goes now (the line, the mouse or its rest spot).
func pen_target() -> Vector2:
	return _pen_target()


func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			if not _key_in_front:  # (No pen on the key: leafing through the stack is E.)
				begin_stroke(button.position)
		else:
			end_stroke()
		_canvas.accept_event()
	elif event is InputEventMouseMotion and _stroke != null:
		draw_to((event as InputEventMouseMotion).position)
		_canvas.accept_event()


## Puts the pen down at `at` (canvas pixels). Does nothing without a paper, while tired or
## without ink.
func begin_stroke(at: Vector2) -> void:
	if _paper == null or _stroke != null or not can_mark():
		return
	var region: int = region_at(at)
	if not _pending.is_empty() and region != _pending[0].region:
		read_drawing()  # A new box: the last mark is done.
	var for_grade: bool = region == InkStroke.GRADE_REGION
	if not can_draw.is_valid() or not can_draw.call(for_grade):
		# No drawing (an empty pen): a stamp still works.
		if _stampable(region):
			stamp(region)
		return
	_stroke = InkStroke.new(at, region)
	_guided = at
	_travelled = 0.0
	_heading = Vector2.ZERO
	_since_lift = -1.0
	_canvas.current = _stroke
	_canvas.queue_redraw()


## Moves the pen to `to`, using ink. The line stops where the pen runs dry. A tired hand's line
## wobbles a little off the path (see shake); the pen itself stays on it.
func draw_to(to: Vector2) -> void:
	if _stroke == null:
		return
	var length: float = _guided.distance_to(to)
	if length <= 0.0:
		return
	var drawn: float = draw_ink.call(length, _stroke.region == InkStroke.GRADE_REGION) if draw_ink.is_valid() else 0.0
	if drawn > 0.0:
		var step: Vector2 = (to - _guided) / length
		var turn: float = minf(minf(drawn, length) / (Config.PEN_SHAKE_WAVELENGTH * HEADING_EASE_SHARE), 1.0)
		_heading = step if _heading == Vector2.ZERO else _heading.lerp(step, turn).normalized()
		_guided = _guided.lerp(to, minf(drawn / length, 1.0))
		_travelled += minf(drawn, length)
		var amount: float = shake.call() if shake.is_valid() else 0.0
		_stroke.points.append(_guided + Vector2(-_heading.y, _heading.x) * PenMotion.wobble(_travelled, amount))
	if drawn < length:
		end_stroke()
		return
	_canvas.queue_redraw()


## Lifts the pen. A real stroke (not a tap) waits a moment for the rest of its mark.
func end_stroke() -> void:
	if _stroke == null:
		return
	var stroke: InkStroke = _stroke
	_stroke = null
	_canvas.current = null
	if stroke.length() >= Config.STROKE_MIN_LENGTH:
		_paper.strokes.append(stroke)
		_pending.append(stroke)
	elif _stampable(stroke.region):
		stamp(stroke.region)  # A click, not a line: stamped.
	if not _pending.is_empty():
		_since_lift = 0.0
	_canvas.queue_redraw()


func _stampable(region: int) -> bool:
	return can_mark() and region != InkStroke.NO_REGION and can_stamp.is_valid() and can_stamp.call(region)


## Stamps `region` (also for tests): whatever was drawn in that box is replaced. A drawing
## in that box not read yet is dropped (the stamp acts on what the box showed); one in another
## box is read and handed over first (it may be the last mark the grade stamp needs).
func stamp(region: int) -> void:
	if _paper == null or region == InkStroke.NO_REGION:
		return
	if not _pending.is_empty() and _pending[0].region == region:
		for stroke in _pending:
			_paper.strokes.erase(stroke)
		_pending.clear()
		_since_lift = -1.0
	read_drawing()
	if not _stampable(region):
		_canvas.strokes = _paper.strokes
		_canvas.queue_redraw()
		return
	var kept: Array[InkStroke] = []
	for stroke in _paper.strokes:
		if stroke.smudge or stroke.region != region:
			kept.append(stroke)
	_paper.strokes = kept
	_canvas.strokes = kept
	_canvas.queue_redraw()
	stamp_pressed.emit(region)


## Reads the strokes drawn since the last mark: a check or cross by an answer, a letter in
## the grade box. The new mark replaces whatever was drawn in that box before; anything
## that can't be read is left as a smudge.
func read_drawing() -> void:
	_since_lift = -1.0
	if _pending.is_empty() or _paper == null:
		return
	var drawing: Array[PackedVector2Array] = []
	var bounds := Rect2(_pending[0].points[0], Vector2.ZERO)
	for stroke in _pending:
		drawing.append(stroke.points)
		for point in stroke.points:
			bounds = bounds.expand(point)
	# The box the drawing mostly sits in, not where it happened to start.
	var region: int = region_at(bounds.get_center())
	var allowed: Array[StrokeRecognizer.Shape] = StrokeRecognizer.GRADE_SHAPES \
		if region == InkStroke.GRADE_REGION else StrokeRecognizer.MARK_SHAPES
	# Outside the boxes, or too small to count (tiny marks would save ink): a smudge.
	var too_small: bool = maxf(bounds.size.x, bounds.size.y) < Config.STROKE_MIN_DRAWING_SIZE
	var shape: StrokeRecognizer.Shape = StrokeRecognizer.Shape.NONE \
		if region == InkStroke.NO_REGION or too_small else StrokeRecognizer.recognize(drawing, allowed)
	var read: Array[InkStroke] = _pending.duplicate()
	_pending.clear()
	if shape == StrokeRecognizer.Shape.NONE:
		for stroke in read:
			stroke.smudge = true
	else:
		var kept: Array[InkStroke] = []
		for stroke in _paper.strokes:
			if stroke.smudge or stroke.region != region or read.has(stroke):
				kept.append(stroke)
		for stroke in read:
			stroke.region = region
		_paper.strokes = kept
		_canvas.strokes = kept
		var value: int = StrokeRecognizer.letter_for(shape) if region == InkStroke.GRADE_REGION \
			else StrokeRecognizer.mark_for(shape)
		if region == InkStroke.GRADE_REGION:
			grade_chosen.emit(value)
		else:
			mark_chosen.emit(region, value as Question.Mark)
	_canvas.queue_redraw()


## Finishes any stroke and reads what waits (before the paper is lowered).
func finish_drawing() -> void:
	end_stroke()
	read_drawing()


## Which answer row (index), the grade row, or neither, is under `at` (canvas pixels).
func region_at(at: Vector2) -> int:
	for i in _question_rows.size():
		if _row_rect(_question_rows[i]).has_point(at):
			return i
	if _grade_row != null and _row_rect(_grade_row).has_point(at):
		return InkStroke.GRADE_REGION
	return InkStroke.NO_REGION


## A stamp landed on `region`: the paper shakes and a ring of ink pops out of the box.
func show_stamp(region: int) -> void:
	_shake_elapsed = 0.0
	var box: Rect2 = grade_box_rect() if region == InkStroke.GRADE_REGION else mark_box_rect(region)
	if box.size == Vector2.ZERO:
		return
	var ring := InkRing.new()
	ring.name = "InkRing"
	ring.box_size = maxf(box.size.x, box.size.y)
	ring.position = box.get_center()
	_canvas.add_child(ring)


func is_shaking() -> bool:
	return _shake_elapsed >= 0.0


## Where answer `index`'s box is (canvas pixels), for drawing in tests. Empty if none.
func mark_box_rect(index: int) -> Rect2:
	if index < 0 or index >= _question_rows.size():
		return Rect2()
	return _box_rect(_question_rows[index])


func grade_box_rect() -> Rect2:
	return _box_rect(_grade_column) if _grade_column != null else Rect2()


func is_waiting_to_read() -> bool:
	return not _pending.is_empty()


## The mark spot (or grade circle) in `row`, or null.
func _spot_in(row: Control) -> Control:
	for child in row.get_children():
		if child is GradeSpot or (child as Node).has_meta(MARK_SPOT_META):
			return child
	return null


func _box_rect(row: Control) -> Rect2:
	var spot: Control = _spot_in(row)
	return _on_canvas(spot) if spot != null else Rect2()


## A row's area on the canvas, reaching halfway into the gaps around it.
func _row_rect(row: Control) -> Rect2:
	return _on_canvas(row).grow_individual(0.0, ROW_SPACING * 0.5, 0.0, ROW_SPACING * 0.5)


## `control`'s rectangle in canvas coordinates (both lie on the same tilted sheet).
func _on_canvas(control: Control) -> Rect2:
	return _canvas.get_global_transform().affine_inverse() * control.get_global_transform() \
		* Rect2(Vector2.ZERO, control.size)
