class_name TextFormat
extends RefCounted
## Builds player-facing text from game state. Pure, so it can be tested.


## The text printed on a paper: title, student name, final grade, then one line per question
## with the teacher's mark (if any) at the end.
static func paper_body(paper: StudentTest) -> String:
	var lines := PackedStringArray([paper.title, Strings.PAPER_NAME_FORMAT % paper.student_name,
		grade_line(paper), ""])
	for i in paper.questions.size():
		lines.append(question_line(paper.questions[i], i))
	return "\n".join(lines)


## The top of the paper in hand: title (whose class it is on a line of its own, or it would run
## off the sheet), student name, grade, then a blank line.
static func held_paper_header(paper: StudentTest) -> PackedStringArray:
	var header: PackedStringArray = paper.title.trim_suffix(")").split(" (") if paper.is_advanced \
		else PackedStringArray([paper.title])
	header.append_array([Strings.PAPER_NAME_FORMAT % paper.student_name, grade_line(paper), ""])
	return header


## One line of the paper in hand (a preview: right-click holds it up to read in full): only the
## question's first line (a quiz's A-D options are left out), cut to `max_chars` characters
## with "…" if it is longer (-1: whole), then the student's answer and the mark.
static func held_question_line(question: Question, index: int, max_chars: int = -1) -> String:
	var prompt: String = question.prompt.get_slice("\n", 0)
	if max_chars >= 0 and prompt.length() > max_chars:
		prompt = prompt.left(max_chars).strip_edges() + Strings.PAPER_SHORTENED
	var line: String = Strings.PAPER_LINE_FORMAT % [index + 1, prompt, question.student_answer]
	if question.is_marked():
		line += Strings.PAPER_MARK_SEPARATOR + mark_symbol(question.mark)
	return line


## One answer line without the mark: "1.   2 + 2 =   4".
static func answer_line(question: Question, index: int) -> String:
	return Strings.PAPER_LINE_FORMAT % [index + 1, question.prompt, question.student_answer]


## The printed part of an answer line: the number and the question ("3.   7 + 5 =").
static func prompt_line(question: Question, index: int) -> String:
	return Strings.PAPER_PROMPT_FORMAT % [index + 1, question.prompt]


## One answer line with the mark after it, if there is one.
static func question_line(question: Question, index: int) -> String:
	var line: String = answer_line(question, index)
	if question.is_marked():
		line += Strings.PAPER_MARK_SEPARATOR + mark_symbol(question.mark)
	return line


## "Grade: B", or "Grade: __" before a grade is written.
static func grade_line(paper: StudentTest) -> String:
	if paper.has_grade():
		return Strings.PAPER_GRADE_FORMAT % LetterGrade.text(paper.written_grade)
	return Strings.PAPER_GRADE_EMPTY


## Which letter goes with how many right answers out of `total`, best first:
## "A = 5 right  ·  B = 4  ·  C = 3  ·  D = 2  ·  F = 0-1".
static func grade_scale(total: int) -> String:
	var parts := PackedStringArray()
	for letter in LetterGrade.COUNT:
		var lowest: int = -1
		var highest: int = -1
		for correct in range(total, -1, -1):
			if LetterGrade.for_score(correct, total) == letter:
				highest = correct if highest < 0 else highest
				lowest = correct
		if highest < 0:
			continue  # No score gets this letter (very short tests).
		var counts: String = str(highest) if lowest == highest \
			else Strings.GRADE_SCALE_RANGE_FORMAT % [lowest, highest]
		var format: String = Strings.GRADE_SCALE_FIRST_FORMAT if parts.is_empty() else Strings.GRADE_SCALE_FORMAT
		parts.append(format % [LetterGrade.text(letter), counts])
	return Strings.GRADE_SCALE_SEPARATOR.join(parts)


## What the player gets told after filing a paper: "+6 points  ·  2 wrong marks".
static func result_text(result: Scoring.Result) -> String:
	var parts := PackedStringArray([Strings.RESULT_POINTS_FORMAT % result.points])
	if result.is_perfect():
		parts.append(Strings.RESULT_PERFECT)
		if result.bonus > 0:
			parts.append(Strings.RESULT_BONUS_FORMAT % result.bonus)
		if result.streak > 1:
			parts.append(Strings.RESULT_STREAK_FORMAT % result.streak)
	if not result.wrong_questions.is_empty():
		parts.append(wrong_questions_text(result.wrong_questions))
	elif result.wrong_marks == 1:
		parts.append(Strings.RESULT_ONE_WRONG_MARK)
	elif result.wrong_marks > 1:
		parts.append(Strings.RESULT_WRONG_MARKS_FORMAT % result.wrong_marks)
	if not result.grade_right:
		var grade_note: String = Strings.RESULT_WRONG_GRADE
		if LetterGrade.is_valid(result.right_grade):
			grade_note = Strings.RESULT_RIGHT_GRADE_FORMAT % LetterGrade.text(result.right_grade)
		parts.append(grade_note)
	match result.bribe:
		Scoring.Bribe.DEAL:
			parts.append(Strings.RESULT_BRIBE_DEAL)
		Scoring.Bribe.HONEST:
			parts.append(Strings.RESULT_BRIBE_HONEST_FORMAT % result.honesty_bonus if result.honesty_bonus > 0
				else Strings.RESULT_BRIBE_RETURNED)
		Scoring.Bribe.RETURNED:
			parts.append(Strings.RESULT_BRIBE_RETURNED)
		Scoring.Bribe.GIFT:
			parts.append(Strings.RESULT_BRIBE_GIFT)
	if result.cash > 0:
		parts.append(Strings.RESULT_CASH_FORMAT % result.cash)
	return Strings.RESULT_SEPARATOR.join(parts)


## What a snack machine item does, with its numbers.
static func snack_description(item: SnackMachine.Item) -> String:
	var line: String = Strings.SNACK_DESCRIPTIONS[item]
	var seconds: int = roundi(SnackMachine.boost_seconds(item))
	match item:
		SnackMachine.Item.CANDY_BAR, SnackMachine.Item.CRISPS:
			return line % roundi(SnackMachine.coffee(item) * 100.0)
		SnackMachine.Item.ICED_COFFEE:
			return line
		SnackMachine.Item.LUCKY_PRETZEL:
			return line % [roundi((Config.LUCKY_POINTS_MULTIPLIER - 1.0) * 100.0), seconds]
	return line % seconds


## The Buy button for `item`, with its price.
static func snack_buy_label(item: SnackMachine.Item) -> String:
	return Strings.SNACK_PRICE_FORMAT % SnackMachine.price(item)


## The HUD lines for the wallet and the boosts on now (empty if there's nothing to show).
static func wallet_lines(desk: DeskState) -> PackedStringArray:
	var lines := PackedStringArray()
	if desk.cash > 0:
		lines.append(Strings.HUD_WALLET_FORMAT % desk.cash)
	for item in SnackMachine.Item.values():
		var boost: int = SnackMachine.boost(item)
		if boost >= 0 and desk.is_boosted(boost):
			lines.append(Strings.HUD_BOOST_FORMAT % [Strings.SNACK_NAMES[item], ceili(desk.boosts[boost])])
	return lines


## The note at the bell when the principal found bribed papers ([papers, points off] from
## DeskState.take_scandal), or empty.
static func scandal_text(found: Array[int]) -> String:
	if found[0] <= 0:
		return ""
	if found[0] == 1:
		return Strings.PRINCIPAL_CAUGHT_ONE_FORMAT % found[1]
	return Strings.PRINCIPAL_CAUGHT_FORMAT % [found[0], found[1]]


## Which questions were marked wrong (0-based in, numbered from 1 out): "wrong mark on Q3",
## "wrong marks on Q2 and Q5", "wrong marks on Q1, Q2 and Q5". Empty for none.
static func wrong_questions_text(wrong: PackedInt32Array) -> String:
	if wrong.is_empty():
		return ""
	var names := PackedStringArray()
	for i in wrong:
		names.append(Strings.QUESTION_SHORT_FORMAT % (i + 1))
	if names.size() == 1:
		return Strings.RESULT_ONE_WRONG_QUESTION_FORMAT % names[0]
	var listed: String = Strings.LIST_SEPARATOR.join(names.slice(0, names.size() - 1)) \
		+ Strings.LIST_LAST_SEPARATOR + names[-1]
	return Strings.RESULT_WRONG_QUESTIONS_FORMAT % listed


## The text on an answer key sheet: "Answer key: Geography quiz", then "1.   A" per question.
## Empty if `key_id` isn't a quiz subject.
static func key_body(key_id: int, letters: PackedStringArray) -> String:
	if key_id < 0 or key_id >= Strings.QUIZ_SUBJECTS.size():
		return ""
	var lines := PackedStringArray([Strings.KEY_TITLE_FORMAT % Strings.QUIZ_SUBJECTS[key_id], ""])
	for i in letters.size():
		lines.append(Strings.KEY_LINE_FORMAT % [i + 1, letters[i]])
	return "\n".join(lines)


## The sheet behind a quiz while marking (flip to it): the key being read, whichever subject
## it is (so a wrong key shows as itself), or a note that none is at hand. Nothing for math.
static func marking_key_text(paper: StudentTest, key_id: int, letters: PackedStringArray) -> String:
	if paper.key_id == StudentTest.NO_KEY:
		return ""
	if key_id < 0 or key_id >= Strings.QUIZ_SUBJECTS.size():
		return Strings.KEY_NONE_OUT
	return key_body(key_id, letters)


static func mark_symbol(mark: Question.Mark) -> String:
	match mark:
		Question.Mark.CHECK:
			return Strings.MARK_CHECK
		Question.Mark.CROSS:
			return Strings.MARK_CROSS
	return ""


## The hint at the bottom of the screen.
static func hint_for(action: DeskState.Action, mouse_captured: bool, holding: bool = false,
		marking: bool = false, out_of_ink: bool = false, coffee_low: bool = false,
		standing: bool = false, near_chair: bool = false, bribe_in_hand: bool = false,
		carrying: bool = false, next_room_name: String = "", paper_finished: bool = false,
		coffee_hint: String = Strings.HINT_COFFEE_LOW) -> String:
	if marking:
		return Strings.HINT_MARKING
	if not mouse_captured:
		return Strings.HINT_CLICK_TO_LOOK
	match action:
		DeskState.Action.PICK_UP:
			return Strings.HINT_PICK_UP
		DeskState.Action.WATCH_STUDENT:
			return Strings.HINT_WATCH_STUDENT
		DeskState.Action.PUT_DOWN:
			return Strings.HINT_PUT_DOWN
		DeskState.Action.HANDS_FULL:
			return Strings.HINT_HANDS_FULL
		DeskState.Action.PILE_EMPTY:
			return Strings.HINT_PILE_EMPTY
		DeskState.Action.NOTHING_IN_HAND:
			return Strings.HINT_NOTHING_IN_HAND
		DeskState.Action.NOT_FINISHED:
			return Strings.HINT_NOT_FINISHED
		DeskState.Action.OPEN_DRAWER:
			return Strings.HINT_OPEN_DRAWER
		DeskState.Action.TAKE_KEY:
			return Strings.HINT_TAKE_KEY
		DeskState.Action.RETURN_KEY:
			return Strings.HINT_RETURN_KEY
		DeskState.Action.PUT_DOWN_KEY:
			return Strings.HINT_PUT_DOWN_KEY
		DeskState.Action.BURY_KEY:
			return Strings.HINT_BURY_KEY
		DeskState.Action.DIG_KEY:
			return Strings.HINT_DIG_KEY
		DeskState.Action.DIGGING:
			return Strings.HINT_DIGGING
		DeskState.Action.LEAFING:
			return Strings.HINT_LEAFING
		DeskState.Action.CLOSE_DRAWER:
			return Strings.HINT_CLOSE_DRAWER
		DeskState.Action.NEW_PEN:
			return Strings.HINT_NEW_PEN
		DeskState.Action.PEN_FULL:
			return Strings.HINT_PEN_FULL
		DeskState.Action.REFILL_COFFEE:
			return Strings.HINT_REFILL_COFFEE
		DeskState.Action.COFFEE_FULL:
			return Strings.HINT_COFFEE_FULL
		DeskState.Action.TAKE_MUG:
			return Strings.HINT_TAKE_MUG
		DeskState.Action.PUT_DOWN_MUG:
			return Strings.HINT_PUT_DOWN_MUG
		DeskState.Action.DRINK:
			return Strings.HINT_DRINK
		DeskState.Action.FILL_MUG:
			return Strings.HINT_FILL_MUG
		DeskState.Action.CATCH_PLANE:
			return Strings.HINT_CATCH_PLANE
		DeskState.Action.MUG_FULL:
			return Strings.HINT_MUG_FULL
		DeskState.Action.NEED_MUG:
			return Strings.HINT_NEED_MUG
		DeskState.Action.PICK_UP_ADVANCED:
			return Strings.HINT_PICK_UP_ADVANCED
		DeskState.Action.PICK_UP_STACKS:
			return Strings.HINT_PICK_UP_STACKS
		DeskState.Action.PUT_DOWN_STACKS:
			return Strings.HINT_PUT_DOWN_STACKS
		DeskState.Action.CARRYING:
			return Strings.HINT_CARRYING
		DeskState.Action.WRONG_ROOM:
			return Strings.HINT_WRONG_ROOM_FORMAT % next_room_name
		DeskState.Action.OPEN_SHOP:
			return Strings.HINT_OPEN_SHOP
		DeskState.Action.OPEN_SNACKS:
			return Strings.HINT_OPEN_SNACKS
		DeskState.Action.TAKE_BRIBE:
			return Strings.HINT_TAKE_BRIBE
		DeskState.Action.PUT_DOWN_BRIBE:
			return Strings.HINT_PUT_DOWN_BRIBE
		DeskState.Action.STASH_BRIBE:
			return Strings.HINT_STASH_BRIBE
		DeskState.Action.BRIBE_ON_HOLD:
			return Strings.HINT_BRIBE_ON_HOLD
	# At the break (`next_room_name` given), where to take the tests comes first.
	if not next_room_name.is_empty():
		return (Strings.HINT_CARRY_FORMAT if carrying else Strings.HINT_BREAK_FORMAT) % next_room_name
	if standing and holding and not paper_finished:  # (A finished one just goes on the pile.)
		return Strings.HINT_SIT_TO_GRADE if near_chair else Strings.HINT_WALK_TO_GRADE
	if standing:
		return Strings.HINT_SIT if near_chair else Strings.HINT_WALK
	if out_of_ink:
		return Strings.HINT_OUT_OF_INK
	if coffee_low:
		return coffee_hint
	if bribe_in_hand:
		return Strings.HINT_HOLDING_BRIBE
	if holding:
		return Strings.HINT_READ_PAPER
	return Strings.HINT_LOOK


## Where to get coffee when it runs low: drink from the mug, fill an empty one at the cabinet,
## or click the desk machine.
static func coffee_low_hint(desk: DeskState) -> String:
	if desk.upgrades.has_desk_coffee_machine():
		return Strings.HINT_COFFEE_LOW_DESK_MACHINE
	if desk.is_mug_in_hand():
		return Strings.HINT_COFFEE_LOW_IN_HAND if desk.mug_cups > 0 else Strings.HINT_COFFEE_LOW_FILL
	return Strings.HINT_COFFEE_LOW if desk.mug_cups > 0 else Strings.HINT_COFFEE_LOW_EMPTY


## Play time as "1 h 05 min" (an hour or more) or "12 min 03 s". Negative time counts as 0.
static func play_time(seconds: float) -> String:
	var total: int = maxi(floori(seconds), 0)
	var minutes: int = total / 60
	if minutes >= 60:
		return Strings.TIME_HOURS_FORMAT % [minutes / 60, minutes % 60]
	return Strings.TIME_MINUTES_FORMAT % [minutes, total % 60]


## The lines of the "how long a year?" menu: each length, its tests and about how long it takes.
static func year_length_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for length in DeskState.YearLength.values():
		lines.append(Strings.YEAR_LENGTH_LINE_FORMAT % [Strings.YEAR_LENGTH_NAMES[length],
			Config.YEAR_SIZES[length], Strings.YEAR_LENGTH_DURATIONS[length]])
	return lines


## The end-of-year stats, one per line.
static func year_stats(desk: DeskState) -> PackedStringArray:
	return PackedStringArray([
		Strings.END_STAT_YEAR % [Strings.YEAR_LENGTH_NAMES[desk.year_length], desk.pile.total],
		Strings.END_STAT_GRADED % desk.pile.graded,
		Strings.END_STAT_LESSONS % desk.lesson.number,
		Strings.END_STAT_PERFECT % desk.perfect_count,
		Strings.END_STAT_ACCURACY % desk.accuracy_percent(),
		Strings.END_STAT_POINTS_EARNED % desk.points_earned,
		Strings.END_STAT_UPGRADES % desk.upgrades.total_bought(),
		Strings.END_STAT_ADVANCED % desk.colleague.graded_total,
		Strings.END_STAT_BRIBES % [desk.bribe_stash.size(), desk.bribes_eaten, desk.bribes_found],
		Strings.END_STAT_CHEATERS % [desk.class_watch.caught, desk.class_watch.missed,
			desk.class_watch.false_alarms],
		Strings.END_STAT_COFFEE % desk.cups_drunk,
		Strings.END_STAT_PENS % [desk.pens_used, desk.planes.caught],
		Strings.END_STAT_TIME % play_time(desk.play_seconds),
	])


## "Coffee  (1 / 4)": the category and how many tiers are owned.
static func shop_level_line(category: Upgrades.Category, upgrades: Upgrades) -> String:
	return Strings.SHOP_LEVEL_FORMAT % [Strings.UPGRADE_CATEGORY_NAMES[category],
		upgrades.level(category), upgrades.max_level(category)]


## What the next tier is and does, or a note that the category is complete.
static func shop_next_line(category: Upgrades.Category, upgrades: Upgrades) -> String:
	if upgrades.is_maxed(category):
		return Strings.SHOP_MAXED
	var tier: int = upgrades.level(category)
	return Strings.SHOP_NEXT_FORMAT % [Upgrades.names(category)[tier],
		Upgrades.descriptions(category)[tier]]


static func shop_buy_label(category: Upgrades.Category, upgrades: Upgrades) -> String:
	if upgrades.is_maxed(category):
		return Strings.SHOP_OWNED_ALL
	return Strings.SHOP_BUY_FORMAT % upgrades.next_price(category)


## "Stamps  (3 / 8)": how many of the stamps are owned.
static func shop_stamps_title(upgrades: Upgrades) -> String:
	var owned: int = 0
	for stamp in Upgrades.Stamp.values():
		if upgrades.has_stamp(stamp):
			owned += 1
	return Strings.SHOP_STAMPS_TITLE_FORMAT % [owned, Upgrades.Stamp.size()]


## A stamp's shop button: "B stamp  ·  50", "B stamp  ✓" once owned, or a note that the
## auto-stamp needs every letter first.
static func shop_stamp_label(stamp: Upgrades.Stamp, upgrades: Upgrades) -> String:
	var stamp_name: String = Strings.STAMP_NAMES[stamp]
	if upgrades.has_stamp(stamp):
		return Strings.SHOP_STAMP_OWNED_FORMAT % stamp_name
	if not upgrades.can_buy_stamp(stamp):
		return Strings.SHOP_STAMP_LOCKED_FORMAT % stamp_name
	return Strings.SHOP_STAMP_BUY_FORMAT % [stamp_name, upgrades.stamp_cost(stamp)]


## True if `hint` points out this answer (only wrong answers are pointed out).
static func shows_hint(question: Question, hint: Upgrades.Hint) -> bool:
	return hint != Upgrades.Hint.NONE and not question.is_student_correct()


## "(right: 7)" after a wrong answer when the hint shows answers; otherwise empty.
static func hint_answer_text(question: Question, hint: Upgrades.Hint) -> String:
	if hint != Upgrades.Hint.ANSWER or not shows_hint(question, hint):
		return ""
	return Strings.HINT_RIGHT_ANSWER_FORMAT % question.correct_answer


## What the colleague's stack is worth, for the knock dialog.
static func colleague_offer(stack_size: int) -> PackedStringArray:
	return PackedStringArray([
		Strings.COLLEAGUE_OFFER_FORMAT % [stack_size, Config.ADVANCED_POINTS_PERFECT],
		Strings.COLLEAGUE_HELP_NOTE,
	])


## What is taped inside `paper` and its note, or empty if nothing is.
static func bribe_text(paper: StudentTest) -> String:
	if paper.bribe == StudentTest.NO_BRIBE:
		return ""
	return "%s\n%s\n%s\n%s" % [Strings.BRIBE_FOUND_FORMAT % Strings.BRIBE_ITEMS[paper.bribe],
		Strings.BRIBE_NOTE_FORMAT % [paper.bribe_note if not paper.bribe_note.is_empty()
			else Strings.BRIBE_NOTES[paper.bribe], paper.student_name],
		Strings.BRIBE_ON_DESK, Strings.BRIBE_ASK]


## The HUD note after accusing the student in `seat` (of classroom `room`), who was cheating as `kind` (or not).
static func accusation_text(seat: int, kind: ClassWatch.Cheat,
		room: int = SchoolLayout.FIRST_ROOM) -> String:
	var name: String = ClassWatch.student_name(seat, room)
	if kind == ClassWatch.Cheat.NONE:
		return Strings.CHEAT_INNOCENT_FORMAT % [name, Config.CHEAT_FALSE_ACCUSATION_PENALTY]
	return Strings.CHEAT_CAUGHT_FORMAT % [name, Strings.CHEAT_VERBS[kind], Config.CHEAT_CATCH_CASH]


## The HUD note when `count` cheats got away.
static func missed_cheat_text(count: int) -> String:
	return Strings.CHEAT_MISSED_FORMAT % (count * Config.CHEAT_MISSED_PENALTY)


## The note when the bell rings.
static func bell_text(lesson: LessonClock) -> String:
	return Strings.BELL_FORMAT % lesson.number


## The note when the next lesson starts in `room`.
static func lesson_start_text(lesson: LessonClock, room: int) -> String:
	return Strings.LESSON_START_FORMAT % [lesson.number, Strings.ROOM_NAMES[room]]


## What happened in the lesson that just ended.
static func lesson_report(desk: DeskState) -> String:
	var lesson: LessonClock = desk.lesson
	return Strings.LESSON_REPORT_FORMAT % [desk.pile.graded - lesson.graded_at_start,
		desk.points_earned - lesson.earned_at_start, desk.class_watch.caught - lesson.caught_at_start,
		desk.class_watch.missed - lesson.missed_at_start]


static var _key_pattern: RegEx
static var _key_pattern_source: String = ""


## `text` with the default key names in it ("E", "Space", "Tab", "Esc") swapped for `words`
## (default name -> the name of the key bound now). One pass, so swapped keys don't swap back.
static func with_keys(text: String, words: Dictionary) -> String:
	if words.is_empty():
		return text
	var names := PackedStringArray()
	for word in words:
		names.append(word)
	var source: String = "\\b(" + "|".join(names) + ")\\b"
	if source != _key_pattern_source:  # (Built once per set of swapped keys, not every frame.)
		_key_pattern_source = source
		_key_pattern = RegEx.create_from_string(source)
	var pattern: RegEx = _key_pattern
	var result: String = ""
	var at: int = 0
	for found in pattern.search_all(text):
		result += text.substr(at, found.get_start() - at) + str(words[found.get_string()])
		at = found.get_end()
	return result + text.substr(at)


## For with_keys: for each action not on its default key, its default name -> its key now.
static func key_words(settings: GameSettings) -> Dictionary:
	var words := {}
	for action in Strings.KEY_WORDS:
		var now: int = settings.key_for(action)
		if now != GameSettings.DEFAULT_KEYS[action]:
			words[Strings.KEY_WORDS[action]] = OS.get_keycode_string(now as Key)
	return words


## Hints that are warnings or say where to go: they always show (while hints are on), not
## only the first few times.
static func is_lasting_hint(hint: String) -> bool:
	if hint in [Strings.HINT_CLICK_TO_LOOK, Strings.HINT_OUT_OF_INK, Strings.HINT_COFFEE_LOW,
			Strings.HINT_COFFEE_LOW_EMPTY, Strings.HINT_COFFEE_LOW_FILL,
			Strings.HINT_COFFEE_LOW_IN_HAND, Strings.HINT_CATCH_PLANE,
			Strings.HINT_COFFEE_LOW_DESK_MACHINE, Strings.HINT_PILE_EMPTY, Strings.HINT_CARRYING]:
		return true
	for room in Strings.ROOM_NAMES:
		if hint in [Strings.HINT_WRONG_ROOM_FORMAT % room, Strings.HINT_CARRY_FORMAT % room,
				Strings.HINT_BREAK_FORMAT % room]:
			return true
	return false
