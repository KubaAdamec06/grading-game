class_name Scoring
extends RefCounted
## Points for a graded paper: full points for a perfect job, minus a penalty for each wrong
## mark and a bigger one for a wrong final grade. Never below zero.

## The outcome of grading one paper.
class Result:
	var points: int
	var wrong_marks: int
	var grade_right: bool

	func _init(earned: int, mistakes: int, grade_ok: bool) -> void:
		points = earned
		wrong_marks = mistakes
		grade_right = grade_ok

	func is_perfect() -> bool:
		return wrong_marks == 0 and grade_right


static func score(paper: StudentTest) -> Result:
	var wrong_marks: int = paper.wrong_mark_count()
	var grade_right: bool = paper.is_grade_right()
	var points: int = Config.POINTS_PERFECT_TEST - wrong_marks * Config.POINTS_PENALTY_WRONG_MARK
	if not grade_right:
		points -= Config.POINTS_PENALTY_WRONG_GRADE
	return Result.new(maxi(points, 0), wrong_marks, grade_right)
