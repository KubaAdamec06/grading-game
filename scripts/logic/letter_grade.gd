class_name LetterGrade
extends RefCounted
## The final grade written on a test: a letter from A (all right) to F.

enum Letter { A, B, C, D, F }

const COUNT: int = 5


## The grade for `correct` right answers out of `total` (see Config.GRADE_LETTER_MIN_PERCENT).
static func for_score(correct: int, total: int) -> Letter:
	if total <= 0:
		return Letter.F
	var percent: float = 100.0 * correct / total
	for letter in Config.GRADE_LETTER_MIN_PERCENT.size():
		if percent >= Config.GRADE_LETTER_MIN_PERCENT[letter]:
			return letter as Letter
	return Letter.F


static func is_valid(letter: int) -> bool:
	return letter >= 0 and letter < COUNT


static func text(letter: int) -> String:
	return Strings.GRADE_LETTERS[letter] if is_valid(letter) else ""
