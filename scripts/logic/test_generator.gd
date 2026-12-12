class_name TestGenerator
extends RefCounted
## Makes the papers in the pile. Deterministic: the same seed and index always give the same paper.

enum MathTier { TINY_SUM, SMALL_ADD_SUBTRACT, TIMES_TABLES, TWO_DIGIT, FRACTION_OF }
## Problems on the colleague's advanced tests, in the order they are introduced.
enum AdvancedKind { EQUATION, PERCENT, POWER, DERIVATIVE }

## Seeds are mixed with plain integer math (not hash()), so a saved game rebuilds the same
## pile even after an engine upgrade.
const SEED_MULTIPLIER: int = 1000003
## Salt for the answer-key RNG, so keys don't share a stream with paper 0.
const KEY_SEED_SALT: int = -7919
## Keeps advanced tests apart from the normal pile's random numbers.
const ADVANCED_SEED_SALT: int = 104729
const PERCENT_DIVISOR: int = 100
## Keeps bribes apart from the papers' own random numbers (so adding them changed no paper).
const BRIBE_SEED_SALT: int = 15485863
## How many tiers below the hardest unlocked one can still show up on a paper.
const TIER_MIX_WIDTH: int = 1
const FIRST_LETTER_CODE: int = 65  # "A"

## A math question before a student answers it.
class MathProblem:
	var prompt: String
	var answer: int

	func _init(prompt_text: String, correct: int) -> void:
		prompt = prompt_text
		answer = correct


var _seed: int
var _total: int
## One answer key per quiz subject; each key holds one letter per question.
var _keys: Array[PackedStringArray] = []


func _init(game_seed: int, total_tests: int = Config.PILE_SIZE) -> void:
	_seed = game_seed
	_total = maxi(total_tests, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(game_seed, KEY_SEED_SALT)
	for subject in Strings.QUIZ_SUBJECTS.size():
		var key := PackedStringArray()
		for i in Config.QUESTIONS_PER_TEST:
			key.append(choice_letter(rng.randi_range(0, Config.QUIZ_CHOICES - 1)))
		_keys.append(key)


## Combines the game seed with a paper index into one RNG seed. Stable across engine versions.
static func mix_seed(game_seed: int, index: int) -> int:
	return game_seed * SEED_MULTIPLIER + index


## The answer key for one quiz subject (a copy, so callers can't change it).
func answer_key(key_id: int) -> PackedStringArray:
	if key_id < 0 or key_id >= _keys.size():
		return PackedStringArray()
	return _keys[key_id].duplicate()


func key_count() -> int:
	return _keys.size()


## Builds paper number `index` (0 = first paper taken from the pile).
func generate(index: int) -> StudentTest:
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(_seed, index)
	var student_name: String = Strings.STUDENT_NAMES[rng.randi_range(0, Strings.STUDENT_NAMES.size() - 1)]
	var test: StudentTest
	if kind_for_index(index) == StudentTest.Kind.MATH:
		test = _generate_math(rng, student_name, progress_for_index(index, _total))
	else:
		test = _generate_quiz(rng, student_name)
	test.bribe = bribe_for_index(index)
	return test


## What is taped inside paper `index` of the pile (Strings.BRIBE_ITEMS index), or
## StudentTest.NO_BRIBE. Uses its own random numbers, so the paper itself is unchanged.
func bribe_for_index(index: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(_seed + BRIBE_SEED_SALT, index)
	if rng.randf() >= Config.BRIBE_CHANCE:
		return StudentTest.NO_BRIBE
	return rng.randi_range(0, Strings.BRIBE_ITEMS.size() - 1)


## Test `index` of the advanced stack the colleague brings on visit `visit` (0-based).
## Same seed, visit and index give the same test.
func generate_advanced(visit: int, index: int) -> StudentTest:
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(mix_seed(_seed + ADVANCED_SEED_SALT, visit), index)
	var student_name: String = Strings.STUDENT_NAMES[rng.randi_range(0, Strings.STUDENT_NAMES.size() - 1)]
	var test := StudentTest.new(StudentTest.Kind.MATH, Strings.TITLE_ADVANCED, student_name)
	test.is_advanced = true
	var kinds: int = advanced_kinds_for_visit(visit)
	for i in Config.QUESTIONS_PER_TEST:
		var problem: MathProblem = make_advanced_problem(rng, rng.randi_range(0, kinds - 1) as AdvancedKind)
		var student: int = problem.answer
		if rng.randf() >= Config.ADVANCED_STUDENT_CORRECT_CHANCE:
			student = wrong_math_answer(rng, problem.answer)
		test.questions.append(Question.new(problem.prompt, str(problem.answer), str(student)))
	return test


## How many advanced problem kinds a visit uses (later visits repeat the last entry).
static func advanced_kinds_for_visit(visit: int) -> int:
	var table: Array[int] = Config.ADVANCED_KINDS_BY_VISIT
	var kinds: int = table[clampi(visit, 0, table.size() - 1)]
	return clampi(kinds, 1, AdvancedKind.size())


## An advanced problem. Answers are whole numbers, never negative.
static func make_advanced_problem(rng: RandomNumberGenerator, kind: AdvancedKind) -> MathProblem:
	match kind:
		AdvancedKind.EQUATION:
			var a: int = rng.randi_range(Config.ADV_EQUATION_A_MIN, Config.ADV_EQUATION_A_MAX)
			var x: int = rng.randi_range(1, Config.ADV_EQUATION_X_MAX)
			var b: int = rng.randi_range(1, Config.ADV_EQUATION_B_MAX)
			return MathProblem.new(Strings.ADV_EQUATION_FORMAT % [a, b, a * x + b], x)
		AdvancedKind.PERCENT:
			var percent: int = Config.ADV_PERCENTS[rng.randi_range(0, Config.ADV_PERCENTS.size() - 1)]
			var base: int = Config.ADV_PERCENT_BASE_STEP * rng.randi_range(1, Config.ADV_PERCENT_BASE_STEPS_MAX)
			return MathProblem.new(Strings.ADV_PERCENT_FORMAT % [percent, base], percent * base / PERCENT_DIVISOR)
		AdvancedKind.POWER:
			var base: int = rng.randi_range(Config.ADV_POWER_BASE_MIN, Config.ADV_POWER_BASE_MAX)
			var exponent: int = rng.randi_range(Config.ADV_POWER_EXP_MIN, Config.ADV_POWER_EXP_MAX)
			return MathProblem.new(Strings.ADV_POWER_FORMAT % [base, exponent], int(pow(base, exponent)))
		AdvancedKind.DERIVATIVE:
			var a: int = rng.randi_range(Config.ADV_DERIVATIVE_A_MIN, Config.ADV_DERIVATIVE_A_MAX)
			var x: int = rng.randi_range(1, Config.ADV_DERIVATIVE_X_MAX)
			# d/dx of a*x^2 is 2*a*x.
			return MathProblem.new(Strings.ADV_DERIVATIVE_FORMAT % [a, x], 2 * a * x)
	return MathProblem.new("", 0)


## The two kinds alternate through the pile: math, quiz, math, quiz...
static func kind_for_index(index: int) -> StudentTest.Kind:
	return StudentTest.Kind.MATH if posmod(index, 2) == 0 else StudentTest.Kind.QUIZ


## How far through a pile of `total_tests` paper `index` is, from 0.0 to 1.0.
static func progress_for_index(index: int, total_tests: int) -> float:
	return clampf(float(index) / float(maxi(total_tests, 1)), 0.0, 1.0)


## The hardest math tier unlocked at this progress.
static func math_tier_for_progress(progress: float) -> MathTier:
	var tier: int = 0
	for i in Config.MATH_TIER_UNLOCK_PROGRESS.size():
		if progress >= Config.MATH_TIER_UNLOCK_PROGRESS[i]:
			tier = i
	return tier as MathTier


static func choice_letter(choice: int) -> String:
	return String.chr(FIRST_LETTER_CODE + choice)


static func choice_index(letter: String) -> int:
	return letter.unicode_at(0) - FIRST_LETTER_CODE


func _generate_math(rng: RandomNumberGenerator, student_name: String, progress: float) -> StudentTest:
	var test := StudentTest.new(StudentTest.Kind.MATH, Strings.TITLE_MATH, student_name)
	var hardest: int = math_tier_for_progress(progress)
	for i in Config.QUESTIONS_PER_TEST:
		# Mix the newest tier with the one(s) before it, so difficulty ramps up gently.
		var tier := rng.randi_range(maxi(hardest - TIER_MIX_WIDTH, 0), hardest) as MathTier
		var problem: MathProblem = make_math_problem(rng, tier)
		var student: int = problem.answer
		if not _student_gets_it_right(rng):
			student = wrong_math_answer(rng, problem.answer)
		test.questions.append(Question.new(problem.prompt, str(problem.answer), str(student)))
	return test


func _generate_quiz(rng: RandomNumberGenerator, student_name: String) -> StudentTest:
	var key_id: int = rng.randi_range(0, _keys.size() - 1)
	var key: PackedStringArray = _keys[key_id]
	var test := StudentTest.new(StudentTest.Kind.QUIZ, Strings.QUIZ_SUBJECTS[key_id], student_name, key_id)
	for i in Config.QUESTIONS_PER_TEST:
		var correct: String = key[i]
		var student: String = correct
		if not _student_gets_it_right(rng):
			student = wrong_choice(rng, correct)
		test.questions.append(Question.new(Strings.QUIZ_QUESTION_FORMAT % (i + 1), correct, student))
	return test


func _student_gets_it_right(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < Config.STUDENT_CORRECT_CHANCE


## A math problem of the given tier. Answers are never negative.
static func make_math_problem(rng: RandomNumberGenerator, tier: MathTier) -> MathProblem:
	match tier:
		MathTier.TINY_SUM:
			var a: int = rng.randi_range(1, Config.MATH_TINY_MAX)
			var b: int = rng.randi_range(1, Config.MATH_TINY_MAX)
			return MathProblem.new(Strings.MATH_ADD_FORMAT % [a, b], a + b)
		MathTier.SMALL_ADD_SUBTRACT:
			return _add_or_subtract(rng, 1, Config.MATH_SMALL_MAX)
		MathTier.TIMES_TABLES:
			var a: int = rng.randi_range(Config.MATH_TIMES_MIN, Config.MATH_TIMES_MAX)
			var b: int = rng.randi_range(Config.MATH_TIMES_MIN, Config.MATH_TIMES_MAX)
			return MathProblem.new(Strings.MATH_MULTIPLY_FORMAT % [a, b], a * b)
		MathTier.TWO_DIGIT:
			return _add_or_subtract(rng, Config.MATH_TWO_DIGIT_MIN, Config.MATH_TWO_DIGIT_MAX)
		MathTier.FRACTION_OF:
			var denom: int = rng.randi_range(Config.MATH_FRACTION_DENOM_MIN, Config.MATH_FRACTION_DENOM_MAX)
			var part: int = rng.randi_range(1, Config.MATH_FRACTION_MULTIPLE_MAX)
			return MathProblem.new(Strings.MATH_FRACTION_FORMAT % [denom, denom * part], part)
	push_error("Unknown math tier: %d" % tier)
	return MathProblem.new(Strings.MATH_ADD_FORMAT % [1, 1], 2)


## Two numbers from [low, high]; subtraction always puts the bigger number first.
static func _add_or_subtract(rng: RandomNumberGenerator, low: int, high: int) -> MathProblem:
	var a: int = rng.randi_range(low, high)
	var b: int = rng.randi_range(low, high)
	if rng.randi_range(0, 1) == 0:
		return MathProblem.new(Strings.MATH_ADD_FORMAT % [a, b], a + b)
	var big: int = maxi(a, b)
	var small: int = mini(a, b)
	return MathProblem.new(Strings.MATH_SUBTRACT_FORMAT % [big, small], big - small)


## A believable wrong answer: off by 1..MATH_WRONG_MAX_OFFSET, never negative, never correct.
static func wrong_math_answer(rng: RandomNumberGenerator, correct: int) -> int:
	var offset: int = rng.randi_range(1, Config.MATH_WRONG_MAX_OFFSET)
	if rng.randi_range(0, 1) == 0 and correct - offset >= 0:
		return correct - offset
	return correct + offset


static func wrong_choice(rng: RandomNumberGenerator, correct: String) -> String:
	var correct_index: int = choice_index(correct)
	# Pick from the other choices: skip over the correct one.
	var pick: int = rng.randi_range(0, Config.QUIZ_CHOICES - 2)
	if pick >= correct_index:
		pick += 1
	return choice_letter(pick)
