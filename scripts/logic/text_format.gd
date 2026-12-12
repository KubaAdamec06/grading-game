class_name TextFormat
extends RefCounted
## Builds player-facing text from game state. Pure, so it can be tested.


## The text printed on a paper: title, student name, then one line per question with the
## teacher's mark (if any) at the end.
static func paper_body(paper: StudentTest) -> String:
	var lines := PackedStringArray([paper.title, Strings.PAPER_NAME_FORMAT % paper.student_name, ""])
	for i in paper.questions.size():
		lines.append(question_line(paper.questions[i], i))
	return "\n".join(lines)


## One answer line without the mark: "1.   2 + 2 =   4".
static func answer_line(question: Question, index: int) -> String:
	return Strings.PAPER_LINE_FORMAT % [index + 1, question.prompt, question.student_answer]


## One answer line with the mark after it, if there is one.
static func question_line(question: Question, index: int) -> String:
	var line: String = answer_line(question, index)
	if question.is_marked():
		line += Strings.PAPER_MARK_SEPARATOR + mark_symbol(question.mark)
	return line


static func mark_symbol(mark: Question.Mark) -> String:
	match mark:
		Question.Mark.CHECK:
			return Strings.MARK_CHECK
		Question.Mark.CROSS:
			return Strings.MARK_CROSS
	return ""


## The hint at the bottom of the screen.
static func hint_for(action: DeskState.Action, mouse_captured: bool, holding: bool = false,
		marking: bool = false) -> String:
	if marking:
		return Strings.HINT_MARKING
	if not mouse_captured:
		return Strings.HINT_CLICK_TO_LOOK
	match action:
		DeskState.Action.PICK_UP:
			return Strings.HINT_PICK_UP
		DeskState.Action.PUT_DOWN:
			return Strings.HINT_PUT_DOWN
		DeskState.Action.HANDS_FULL:
			return Strings.HINT_HANDS_FULL
		DeskState.Action.PILE_EMPTY:
			return Strings.HINT_PILE_EMPTY
		DeskState.Action.NOTHING_IN_HAND:
			return Strings.HINT_NOTHING_IN_HAND
	return Strings.HINT_READ_PAPER if holding else Strings.HINT_LOOK
