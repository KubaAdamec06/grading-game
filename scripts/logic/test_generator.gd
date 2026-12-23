class_name TestGenerator
extends RefCounted
## Makes the papers in the pile. Deterministic: the same seed and index always give the same paper.

enum MathTier { TINY_SUM, SMALL_ADD_SUBTRACT, TIMES_TABLES, TWO_DIGIT, FRACTION_OF }
## Problems on the colleague's advanced tests, in the order they are introduced.
enum AdvancedKind { EQUATION, PERCENT, POWER, DERIVATIVE }
## The students who turn up through the year with their own running gag (names in
## Strings.RECURRING_NAMES): doodles in the margin, absurd wrong answers, a bribe every time.
enum Recurring { DOODLER, ABSURD, BRIBER }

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
## Keeps the recurring students' choices (which papers, their gags) apart from the rest.
const RECURRING_SEED_SALT: int = 32452843
## Tries at a random paper in a recurring student's stretch of the pile before taking the first
## free one.
const RECURRING_TRIES: int = 20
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
var _keys: Array = []  # [subject][version] -> PackedStringArray of letters
## What is printed for each question of each key's quiz (the question and its options, or
## the true/false statement): [subject][version] -> PackedStringArray.
var _key_prompts: Array = []
## The recurring students' papers: pile index -> Vector2i(Recurring, which of theirs it is).
var _recurring: Dictionary = {}


## The paper being made: which of its answers are right, and how many have been used.
var _right_plan: Array[bool] = []
var _plan_at: int = 0


func _init(game_seed: int, total_tests: int = Config.PILE_SIZE) -> void:
	_seed = game_seed
	_total = maxi(total_tests, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(game_seed, KEY_SEED_SALT)
	for subject in Strings.QUIZ_SUBJECTS.size():
		var versions: Array = []
		var version_prompts: Array = []
		for version in Config.QUIZ_VERSIONS:
			var key := PackedStringArray()
			var prompts := PackedStringArray()
			if is_true_false_key(subject):
				var statements: Array = Strings.TRUE_FALSE_STATEMENTS[subject - Strings.CHOICE_QUIZ_COUNT]
				for pick in _pick_distinct(rng, statements.size(), Config.QUESTIONS_PER_TEST):
					prompts.append(statements[pick][0])
					key.append(Strings.TRUE_LETTER if statements[pick][1] else Strings.FALSE_LETTER)
			else:
				var bank: Array = QuizBank.questions(subject)
				for pick in _pick_distinct(rng, bank.size(), Config.QUESTIONS_PER_TEST):
					var options: Array = (bank[pick] as Array).slice(1, 1 + Config.QUIZ_CHOICES)
					var right: String = options[0]
					_shuffle(rng, options)
					key.append(choice_letter(options.find(right)))
					prompts.append(Strings.QUIZ_QUESTION_WITH_OPTIONS_FORMAT % ([bank[pick][0]] + options))
			versions.append(key)
			version_prompts.append(prompts)
		_keys.append(versions)
		_key_prompts.append(version_prompts)
	_place_recurring()


## Combines the game seed with a paper index into one RNG seed. Stable across engine versions.
static func mix_seed(game_seed: int, index: int) -> int:
	return game_seed * SEED_MULTIPLIER + index


## The answer key for one quiz subject, in one version of its quiz (a copy, so callers can't
## change it). Empty for a key or version that doesn't exist.
func answer_key(key_id: int, version: int = 0) -> PackedStringArray:
	if key_id < 0 or key_id >= _keys.size() or version < 0 or version >= Config.QUIZ_VERSIONS:
		return PackedStringArray()
	return (_keys[key_id][version] as PackedStringArray).duplicate()


## Which version of the keyed quizzes paper `index` is (a new one every few weeks: the key
## sheets in the drawer are replaced with it).
func quiz_version_for_index(index: int) -> int:
	return clampi(floori(progress_for_index(index, _total) * Config.QUIZ_VERSIONS), 0, Config.QUIZ_VERSIONS - 1)


func key_count() -> int:
	return _keys.size()


## Builds paper number `index` (0 = first paper taken from the pile).
func generate(index: int) -> StudentTest:
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(_seed, index)
	var student_name: String = Strings.STUDENT_NAMES[rng.randi_range(0, Strings.STUDENT_NAMES.size() - 1)]
	var test: StudentTest
	var progress: float = progress_for_index(index, _total)
	_right_plan = plan_right_answers(rng)
	_plan_at = 0
	match kind_for_index(index, _total):
		StudentTest.Kind.MATH:
			test = _generate_math(rng, student_name, progress)
		StudentTest.Kind.QUIZ:
			test = _generate_quiz(rng, student_name, rng.randi_range(0, Strings.CHOICE_QUIZ_COUNT - 1),
				quiz_version_for_index(index))
		StudentTest.Kind.TRUE_FALSE:
			test = _generate_quiz(rng, student_name,
				rng.randi_range(Strings.CHOICE_QUIZ_COUNT, Strings.QUIZ_SUBJECTS.size() - 1), quiz_version_for_index(index))
		StudentTest.Kind.SPELLING:
			test = _generate_spelling(rng, student_name, progress)
		StudentTest.Kind.CAPITALS:
			test = _generate_capitals(rng, student_name, progress)
		_:
			test = _generate_matching(rng, student_name)
	test.bribe = bribe_for_index(index)
	_add_running_gag(test, index)
	return test


## How many papers each recurring student hands in this year.
func recurring_count() -> int:
	return roundi(_total * Config.RECURRING_SHARE)


## Which recurring student wrote paper `index` (Recurring), or StudentTest.NO_RECURRING.
func recurring_for_index(index: int) -> int:
	return (_recurring[index] as Vector2i).x if _recurring.has(index) else StudentTest.NO_RECURRING


## Where in the serial briber's story his `visit`-th paper is (0-based, of `visits`): a short
## year skips through it, but always starts at the start and ends at the end.
static func briber_note_index(visit: int, visits: int) -> int:
	var notes: int = Strings.BRIBER_NOTES.size()
	if visits <= 1:
		return 0
	return clampi(roundi(float(visit) * (notes - 1) / float(visits - 1)), 0, notes - 1)


## What is taped inside paper `index` of the pile (Strings.BRIBE_ITEMS index), or
## StudentTest.NO_BRIBE: always something from the serial briber, by chance from anyone else.
## Uses its own random numbers, so the paper itself is unchanged.
func bribe_for_index(index: int) -> int:
	if recurring_for_index(index) == Recurring.BRIBER:
		var visit: int = (_recurring[index] as Vector2i).y
		return Strings.BRIBER_ITEMS[briber_note_index(visit, recurring_count())]
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(_seed + BRIBE_SEED_SALT, index)
	if rng.randf() >= Config.BRIBE_CHANCE:
		return StudentTest.NO_BRIBE
	if rng.randf() < Config.BRIBE_CASH_SHARE:
		return BribeItems.CASH
	return rng.randi_range(BribeItems.CASH + 1, Strings.BRIBE_ITEMS.size() - 1)


## Picks the recurring students' papers: each gets recurring_count() of them, one in each equal
## stretch of the pile after Config.RECURRING_FIRST_PROGRESS, never the same paper twice. Gus
## never gets a matching test (his gag is in written answers).
func _place_recurring() -> void:
	var count: int = recurring_count()
	if count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(_seed + RECURRING_SEED_SALT, -1)
	var start: int = maxi(1, ceili(_total * Config.RECURRING_FIRST_PROGRESS))
	var span: int = _total - start
	for who in Recurring.values():
		for visit in count:
			var from: int = start + span * visit / count
			var to: int = maxi(start + span * (visit + 1) / count - 1, from)
			var index: int = -1
			for attempt in RECURRING_TRIES:
				var pick: int = rng.randi_range(from, to)
				if _can_be_recurring(pick, who):
					index = pick
					break
			if index < 0:
				for pick in range(from, to + 1):
					if _can_be_recurring(pick, who):
						index = pick
						break
			if index >= 0:
				_recurring[index] = Vector2i(who, visit)


func _can_be_recurring(index: int, who: int) -> bool:
	if _recurring.has(index):
		return false
	return who != Recurring.ABSURD or kind_for_index(index, _total) != StudentTest.Kind.MATCHING


## Signs a recurring student's paper with their name and adds their gag (from their own random
## numbers, so the questions are the ones an ordinary student would have had). The gag never
## makes a wrong answer right or a right one wrong.
func _add_running_gag(test: StudentTest, index: int) -> void:
	var who: int = recurring_for_index(index)
	if who == StudentTest.NO_RECURRING:
		return
	test.recurring = who
	test.student_name = Strings.RECURRING_NAMES[who]
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed(_seed + RECURRING_SEED_SALT, index)
	match who:
		Recurring.DOODLER:
			var count: int = rng.randi_range(Config.DOODLES_MIN, Config.DOODLES_MAX)
			for pick in _pick_distinct(rng, Doodles.Kind.size(), count):
				test.doodles.append(pick)
		Recurring.ABSURD:
			_make_answers_absurd(rng, test)
		Recurring.BRIBER:
			var visit: int = (_recurring[index] as Vector2i).y
			test.bribe_note = Strings.BRIBER_NOTES[briber_note_index(visit, recurring_count())]


## Gus's wrong answers become absurd ones (at least one: he always has one).
static func _make_answers_absurd(rng: RandomNumberGenerator, test: StudentTest) -> void:
	var answers: Array = Strings.ABSURD_ANSWERS[test.kind]
	if answers.is_empty() or test.questions.is_empty():
		return
	var wrong: Array[int] = []
	for i in test.questions.size():
		if not test.questions[i].is_student_correct():
			wrong.append(i)
	if wrong.is_empty():
		wrong.append(rng.randi_range(0, test.questions.size() - 1))
	for i in wrong:
		var question: Question = test.questions[i]
		var answer: String = answers[rng.randi_range(0, answers.size() - 1)]
		if answer == question.correct_answer:  # (Never right by accident.)
			answer = answers[(answers.find(answer) + 1) % answers.size()]
		question.student_answer = answer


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


## The kinds unlocked by paper `index` of `total_tests` take turns (math and multiple choice
## from the start, the others joining through the year: Config.KIND_UNLOCK_PROGRESS), each
## as often as its Config.KIND_WEIGHTS.
static func kind_for_index(index: int, total_tests: int = Config.PILE_SIZE) -> StudentTest.Kind:
	var turns: Array[int] = kind_turns(progress_for_index(index, total_tests))
	return turns[maxi(index, 0) % turns.size()] as StudentTest.Kind  # (Before the start: the start.)


## One round of turns among the unlocked kinds: each kind once, then again for those with a
## bigger weight (so math comes up twice a round).
static func kind_turns(progress: float) -> Array[int]:
	var kinds: Array[int] = unlocked_kinds(progress)
	var turns: Array[int] = []
	var most: int = 1
	for kind in kinds:
		most = maxi(most, Config.KIND_WEIGHTS[kind])
	for round in most:
		for kind in kinds:
			if Config.KIND_WEIGHTS[kind] > round:
				turns.append(kind)
	return turns


## The kinds of test that show up at this progress through the pile.
static func unlocked_kinds(progress: float) -> Array[int]:
	var kinds: Array[int] = []
	for kind in StudentTest.Kind.values():
		if kind < Config.KIND_UNLOCK_PROGRESS.size() and progress >= Config.KIND_UNLOCK_PROGRESS[kind]:
			kinds.append(kind)
	return kinds


## True for the subjects whose key is true/false (the multiple-choice ones come first).
static func is_true_false_key(key_id: int) -> bool:
	return key_id >= Strings.CHOICE_QUIZ_COUNT and key_id < Strings.QUIZ_SUBJECTS.size()


## The highest tier unlocked at `progress` by a table of unlock points.
static func tier_for_progress(progress: float, unlocks: Array[float]) -> int:
	var tier: int = 0
	for i in unlocks.size():
		if progress >= unlocks[i]:
			tier = i
	return tier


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


## A quiz checked with key `key_id` (version `version`): multiple choice (questions and their
## options printed) or true/false (statements printed).
func _generate_quiz(rng: RandomNumberGenerator, student_name: String, key_id: int, version: int) -> StudentTest:
	var key: PackedStringArray = _keys[key_id][version]
	var true_false: bool = is_true_false_key(key_id)
	var kind := StudentTest.Kind.TRUE_FALSE if true_false else StudentTest.Kind.QUIZ
	var test := StudentTest.new(kind, Strings.QUIZ_SUBJECTS[key_id], student_name, key_id)
	test.quiz_version = version
	for i in Config.QUESTIONS_PER_TEST:
		var correct: String = key[i]
		var student: String = correct
		if not _student_gets_it_right(rng):
			if true_false:
				student = Strings.FALSE_LETTER if correct == Strings.TRUE_LETTER else Strings.TRUE_LETTER
			else:
				student = wrong_choice(rng, correct)
		test.questions.append(Question.new(_key_prompts[key_id][version][i], correct, student))
	return test


## A spelling test: the words the teacher dictated (printed small) and the student's
## spellings, some wrong.
func _generate_spelling(rng: RandomNumberGenerator, student_name: String, progress: float) -> StudentTest:
	var test := StudentTest.new(StudentTest.Kind.SPELLING, Strings.TITLE_SPELLING, student_name)
	var hardest: int = tier_for_progress(progress, Config.SPELLING_TIER_UNLOCK_PROGRESS)
	var used: Array[String] = []
	while test.questions.size() < Config.QUESTIONS_PER_TEST:
		var words: Array = Strings.SPELLING_WORDS[rng.randi_range(maxi(hardest - TIER_MIX_WIDTH, 0), hardest)]
		var word: String = words[rng.randi_range(0, words.size() - 1)]
		if used.has(word):
			continue
		used.append(word)
		var student: String = word if _student_gets_it_right(rng) else misspell(rng, word)
		test.questions.append(Question.new(word, word, student))  # (The dictated word is printed.)
	return test


## A capitals test: well-known countries early in the year, smaller ones later.
func _generate_capitals(rng: RandomNumberGenerator, student_name: String, progress: float) -> StudentTest:
	var test := StudentTest.new(StudentTest.Kind.CAPITALS, Strings.TITLE_CAPITALS, student_name)
	var hardest: int = tier_for_progress(progress, Config.CAPITALS_TIER_UNLOCK_PROGRESS)
	var used: Array[String] = []
	while test.questions.size() < Config.QUESTIONS_PER_TEST:
		var tier: int = rng.randi_range(maxi(hardest - TIER_MIX_WIDTH, 0), hardest)
		var countries: Array = Strings.CAPITALS[tier]
		var country: Array = countries[rng.randi_range(0, countries.size() - 1)]
		if used.has(country[0]):
			continue
		used.append(country[0])
		var student: String = country[1]
		if not _student_gets_it_right(rng):
			student = wrong_capital(rng, country, countries)
		test.questions.append(Question.new(Strings.CAPITALS_PROMPT_FORMAT % country[0], country[1], student))
	return test


## A matching test: words on the left, their partners shuffled on the right, and the
## student's lines between them (the wrong ones pass their partners round).
func _generate_matching(rng: RandomNumberGenerator, student_name: String) -> StudentTest:
	var chosen: Array = Strings.MATCHING_SETS[rng.randi_range(0, Strings.MATCHING_SETS.size() - 1)]
	var test := StudentTest.new(StudentTest.Kind.MATCHING, Strings.MATCHING_TITLE_FORMAT % chosen[0], student_name)
	var pairs: Array = chosen[1]
	var picks: Array[int] = _pick_distinct(rng, pairs.size(), Config.QUESTIONS_PER_TEST)
	var lines: Array[int] = []  # Which pick each left word's line runs to.
	var wrong: Array[int] = []
	for i in picks.size():
		lines.append(i)
		if not _student_gets_it_right(rng):
			wrong.append(i)
	if wrong.size() == 1:  # (One line alone can't be wrong: its partner's line is wrong too.)
		wrong.append(posmod(wrong[0] + rng.randi_range(1, picks.size() - 1), picks.size()))
	for k in wrong.size():  # The wrong ones pass their partners round: every one ends up wrong.
		lines[wrong[k]] = wrong[(k + 1) % wrong.size()]
	for i in picks.size():
		test.questions.append(Question.new(pairs[picks[i]][0], pairs[picks[i]][1], pairs[picks[lines[i]]][1]))
	var order: Array[int] = []
	for i in picks.size():
		order.append(i)
	for i in range(order.size() - 1, 0, -1):  # (A shuffle from this paper's own numbers.)
		var j: int = rng.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept
	test.match_order = PackedInt32Array(order)
	return test


## Shuffles `items` in place with `rng` (the same seed always gives the same order).
static func _shuffle(rng: RandomNumberGenerator, items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var kept = items[i]
		items[i] = items[j]
		items[j] = kept


## `count` different numbers from 0 to `size` - 1 (all of them if size is smaller).
static func _pick_distinct(rng: RandomNumberGenerator, size: int, count: int) -> Array[int]:
	var left: Array[int] = []
	for i in size:
		left.append(i)
	var picks: Array[int] = []
	while picks.size() < count and not left.is_empty():
		picks.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return picks


## A believable misspelling of `word` (never the word itself): two letters swapped, a
## doubled letter halved or a single one doubled, a vowel changed, or "ie" and "ei" mixed up.
static func misspell(rng: RandomNumberGenerator, word: String) -> String:
	for attempt in Config.MISSPELL_TRIES:
		var out: String = _misspell_once(rng, word)
		if out != word and not out.is_empty():
			return out
	return word + word.right(1)


static func _misspell_once(rng: RandomNumberGenerator, word: String) -> String:
	var length: int = word.length()
	match rng.randi_range(0, 3):
		0:  # Two letters next to each other swapped.
			var at: int = rng.randi_range(1, length - 2)  # (Not the first letter.)
			return word.substr(0, at) + word[at + 1] + word[at] + word.substr(at + 2)
		1:  # A doubled letter halved, or a single one doubled.
			for i in range(1, length):
				if word[i] == word[i - 1]:
					return word.substr(0, i) + word.substr(i + 1)
			var at: int = rng.randi_range(1, length - 1)
			return word.substr(0, at) + word[at] + word.substr(at)
		2:  # A vowel changed.
			var vowels: Array[int] = []
			for i in range(1, length):
				if Strings.VOWELS.contains(word[i]):
					vowels.append(i)
			if vowels.is_empty():
				return word
			var at: int = vowels[rng.randi_range(0, vowels.size() - 1)]
			var other: String = Strings.VOWELS[rng.randi_range(0, Strings.VOWELS.length() - 1)]
			return word.substr(0, at) + other + word.substr(at + 1)
		_:  # "ie" and "ei" mixed up.
			if word.contains("ie"):
				return word.replace("ie", "ei")
			if word.contains("ei"):
				return word.replace("ei", "ie")
	return word


## A wrong capital for `country`: the big city students mistake for it, or another capital.
static func wrong_capital(rng: RandomNumberGenerator, country: Array, countries: Array) -> String:
	if rng.randf() < Config.CAPITALS_TRAP_CHANCE:
		return country[2]
	var pick: Array = countries[rng.randi_range(0, countries.size() - 2)]
	if pick[0] == country[0]:
		pick = countries[countries.size() - 1]
	return pick[1]


func _student_gets_it_right(_rng: RandomNumberGenerator) -> bool:
	if _plan_at >= _right_plan.size():
		return true
	_plan_at += 1
	return _right_plan[_plan_at - 1]


## Which of a paper's answers are right (in question order): first how many, from
## Config.RIGHT_ANSWER_WEIGHTS (so the grades spread out as set), then which, at random.
static func plan_right_answers(rng: RandomNumberGenerator) -> Array[bool]:
	var weights: Array[float] = Config.RIGHT_ANSWER_WEIGHTS
	var total: float = 0.0
	for weight in weights:
		total += weight
	var roll: float = rng.randf() * total
	var right: int = weights.size() - 1
	for count in weights.size():
		roll -= weights[count]
		if roll < 0.0:
			right = count
			break
	var plan: Array[bool] = []
	for i in Config.QUESTIONS_PER_TEST:
		plan.append(i < right)
	_shuffle(rng, plan)
	return plan


## The share of all answers that students get right, on average (from the weights).
static func expected_right_share() -> float:
	var total: float = 0.0
	var right: float = 0.0
	for count in Config.RIGHT_ANSWER_WEIGHTS.size():
		total += Config.RIGHT_ANSWER_WEIGHTS[count]
		right += Config.RIGHT_ANSWER_WEIGHTS[count] * count
	return right / (total * Config.QUESTIONS_PER_TEST)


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
