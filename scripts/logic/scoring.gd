class_name Scoring
extends RefCounted
## Points for a graded paper: full points for a perfect job, minus a penalty for each wrong
## mark and a bigger one for a wrong final grade. Never below zero.

## The outcome of grading one paper.
class Result:
	var points: int
	var wrong_marks: int
	var grade_right: bool
	## Extra points from the bonus upgrades (already in `points`), and the perfect streak this
	## paper made (0 if it broke it).
	var bonus: int = 0
	var streak: int = 0

	func _init(earned: int, mistakes: int, grade_ok: bool) -> void:
		points = earned
		wrong_marks = mistakes
		grade_right = grade_ok

	func is_perfect() -> bool:
		return wrong_marks == 0 and grade_right


## Advanced tests (the colleague's class) use their own, bigger numbers.
static func score(paper: StudentTest) -> Result:
	var wrong_marks: int = paper.wrong_mark_count()
	var grade_right: bool = paper.is_grade_right()
	var perfect: int = Config.ADVANCED_POINTS_PERFECT if paper.is_advanced else Config.POINTS_PERFECT_TEST
	var per_mark: int = Config.ADVANCED_PENALTY_WRONG_MARK if paper.is_advanced \
		else Config.POINTS_PENALTY_WRONG_MARK
	var for_grade: int = Config.ADVANCED_PENALTY_WRONG_GRADE if paper.is_advanced \
		else Config.POINTS_PENALTY_WRONG_GRADE
	var points: int = perfect - wrong_marks * per_mark
	if not grade_right:
		points -= for_grade
	return Result.new(maxi(points, 0), wrong_marks, grade_right)
