class_name TextFormat
extends RefCounted
## Builds player-facing text from game state. Pure, so it can be tested.


## The text printed on a paper: title, student name, then one line per question.
static func paper_body(paper: StudentTest) -> String:
	var lines := PackedStringArray([paper.title, Strings.PAPER_NAME_FORMAT % paper.student_name, ""])
	for i in paper.questions.size():
		var question: Question = paper.questions[i]
		lines.append(Strings.PAPER_LINE_FORMAT % [i + 1, question.prompt, question.student_answer])
	return "\n".join(lines)


## The hint at the bottom of the screen.
static func hint_for(action: DeskState.Action, mouse_captured: bool) -> String:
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
	return Strings.HINT_LOOK
