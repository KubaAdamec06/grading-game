class_name Scoring
extends RefCounted
## Points for a graded paper: full points for a perfect job, minus a penalty for each wrong
## mark and a bigger one for a wrong final grade. Never below zero.

## `Result.right_grade` when the written grade was right (or isn't known).
const NO_GRADE: int = -1
## What happened with a bribe taped inside (Result.bribe): none; the deal was taken (the A it
## asked for); handed back with an honest grade; gone back with some other wrong grade; a gift
## (the paper earned its A anyway).
enum Bribe { NONE, DEAL, HONEST, RETURNED, GIFT }

## The outcome of grading one paper.
class Result:
	var points: int
	var wrong_marks: int
	var grade_right: bool
	## Extra points from the bonus upgrades (already in `points`), and the perfect streak this
	## paper made (0 if it broke it).
	var bonus: int = 0
	var streak: int = 0
	## Which questions were marked wrong (0-based), and the grade that was right if the written
	## one wasn't (LetterGrade.Letter, or NO_GRADE): what the result note tells the player.
	var wrong_questions: PackedInt32Array = PackedInt32Array()
	var right_grade: int = NO_GRADE
	## What happened with a bribe (Bribe), and the points for handing one back (in `points`).
	var bribe: int = Bribe.NONE
	var honesty_bonus: int = 0
	## Cash from a bribe that went into the wallet (dollars).
	var cash: int = 0

	func _init(earned: int, mistakes: int, grade_ok: bool) -> void:
		points = earned
		wrong_marks = mistakes
		grade_right = grade_ok

	func is_perfect() -> bool:
		return wrong_marks == 0 and grade_right


## Advanced tests (the colleague's class) use their own, bigger numbers.
static func score(paper: StudentTest) -> Result:
	var wrong_marks: int = paper.wrong_mark_count()
	# (A bribed A counts as right: nobody checks it... unless the principal does: see DeskState.)
	var grade_right: bool = paper.is_grade_right() or paper.is_bribe_deal()
	var perfect: int = Config.ADVANCED_POINTS_PERFECT if paper.is_advanced else Config.POINTS_PERFECT_TEST
	var per_mark: int = Config.ADVANCED_PENALTY_WRONG_MARK if paper.is_advanced \
		else Config.POINTS_PENALTY_WRONG_MARK
	var for_grade: int = Config.ADVANCED_PENALTY_WRONG_GRADE if paper.is_advanced \
		else Config.POINTS_PENALTY_WRONG_GRADE
	var points: int = perfect - wrong_marks * per_mark
	if not grade_right:
		points -= for_grade
	var result := Result.new(maxi(points, 0), wrong_marks, grade_right)
	for i in paper.questions.size():
		var question: Question = paper.questions[i]
		if question.is_marked() and not question.is_mark_right():
			result.wrong_questions.append(i)
	if not grade_right:
		result.right_grade = paper.right_grade()
	if paper.bribe != StudentTest.NO_BRIBE:
		if not paper.bribe_asks():
			result.bribe = Bribe.GIFT
		elif paper.is_bribe_deal():
			result.bribe = Bribe.DEAL
		elif paper.is_grade_right():
			result.bribe = Bribe.HONEST
		else:
			result.bribe = Bribe.RETURNED
	return result
