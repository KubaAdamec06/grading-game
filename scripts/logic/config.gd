class_name Config
extends RefCounted
## All balance and tuning numbers live here. No magic numbers elsewhere.

# --- Pile ---
## Tests in a full school year (the default pile; see YEAR_SIZES for the choice at New game).
const PILE_SIZE: int = 500
## The year lengths picked at New game (by DeskState.YearLength: short term, full year), in tests.
const YEAR_SIZES: Array[int] = [150, PILE_SIZE]
## Upgrade prices for each year length, as a share of the full-year prices: a shorter year
## earns fewer points, so the last upgrade still comes LAST_UPGRADE_EARLIEST–LATEST through it.
const YEAR_PRICE_SCALES: Array[float] = [0.28, 1.0]
## Most paper sheets drawn for a pile; a full pile shows this many.
const PILE_MAX_VISIBLE_SHEETS: int = 60

# --- Student tests (the papers) ---
const QUESTIONS_PER_TEST: int = 5
## How many of a paper's answers are right, as weights for 0, 1, ... QUESTIONS_PER_TEST right:
## the spread of grades over the year. Each paper first gets its number of right answers, then
## which ones are right is random. (With every answer right at the same chance, four right
## (a B) came up on over a third of the papers.) Here: F 13%, D 17%, C 25%, B 25%, A 20%: B and
## C still come up most (their stamps are worth a little more), just not by far.
const RIGHT_ANSWER_WEIGHTS: Array[float] = [0.04, 0.09, 0.17, 0.25, 0.25, 0.20]
## Choices per multiple-choice question (A, B, C, D).
const QUIZ_CHOICES: int = 4

# --- Pen ink ---
## Ink in a fresh pen. Each mark and each written grade uses some.
const PEN_INK_CAPACITY: int = 35
const INK_PER_MARK: int = 1
const INK_PER_GRADE: int = 1
## At or below this fraction the ink meter warns that the pen is running low.
const PEN_INK_LOW_FRACTION: float = 0.2

# --- Coffee ---
## Coffee lost per second of play: a full cup lasts 1 / this seconds (2 minutes).
const COFFEE_DRAIN_PER_SECOND: float = 2.0 / 240.0
## At or below this level the teacher gets tired: blurry view, sinking eyelids, a shaky pen.
const COFFEE_LOW_LEVEL: float = 0.3
## How far (pixels) the line wobbles off the pen's path when the mug is completely empty
## (scales with tiredness). Input never waits: tiredness shows, it doesn't stop you.
const PEN_SHAKE_MAX_PIXELS: float = 1.6
## How many pixels of line one wobble takes (a slow, hand-like waver, not jitter).
const PEN_SHAKE_WAVELENGTH: float = 30.0
## How strong the blur gets on an empty mug, in screen pixels.
const COFFEE_BLUR_MAX_PIXELS: float = 3.0

# --- Points ---
## A perfectly graded paper: every mark right and the right final grade.
const POINTS_PERFECT_TEST: int = 10
## Taken off for each answer marked wrongly.
const POINTS_PENALTY_WRONG_MARK: int = 2
## Taken off for a wrong final grade.
const POINTS_PENALTY_WRONG_GRADE: int = 6

# --- Math difficulty ---
## Progress through the pile (0..1) at which each math tier unlocks:
## 0 = tiny sums (2+2), 1 = add/subtract within 20, 2 = times tables,
## 3 = two-digit add/subtract, 4 = fractions of a number (1/3 of 12). Keep values ascending.
const MATH_TIER_UNLOCK_PROGRESS: Array[float] = [0.0, 0.1, 0.3, 0.5, 0.7]

# --- Kinds of tests ---
## How far through the pile each kind of test first shows up (StudentTest.Kind order: math,
## multiple choice, spelling, true/false, capitals, matching). Unlocked kinds take turns.
const KIND_UNLOCK_PROGRESS: Array[float] = [0.0, 0.0, 0.05, 0.25, 0.4, 0.6]
## How many turns each kind gets in a round (same order): math stays common all year.
const KIND_WEIGHTS: Array[int] = [2, 1, 1, 1, 1, 1]
## The keyed quizzes (multiple choice and true/false) change this many times through the year;
## each time the drawer's key sheets are replaced with the new version.
const QUIZ_VERSIONS: int = 8
## Tries at a misspelling that changes the word (before just doubling the last letter).
const MISSPELL_TRIES: int = 8
## When the harder spelling word lists and the less known countries unlock (from the start of
## the year; the first list is there from the start).
const SPELLING_TIER_UNLOCK_PROGRESS: Array[float] = [0.0, 0.35, 0.7]
const CAPITALS_TIER_UNLOCK_PROGRESS: Array[float] = [0.0, 0.55, 0.8]
## A wrong capital is the big city students mistake for it this often (else another capital).
const CAPITALS_TRAP_CHANCE: float = 0.6
const MATH_TINY_MAX: int = 5
const MATH_SMALL_MAX: int = 20
const MATH_TIMES_MIN: int = 2
const MATH_TIMES_MAX: int = 10
const MATH_TWO_DIGIT_MIN: int = 10
const MATH_TWO_DIGIT_MAX: int = 99
const MATH_FRACTION_DENOM_MIN: int = 2
const MATH_FRACTION_DENOM_MAX: int = 5
const MATH_FRACTION_MULTIPLE_MAX: int = 12
## A wrong student answer is off by 1 up to this much.
const MATH_WRONG_MAX_OFFSET: int = 3

# --- Paper (metres) ---
const PAPER_WIDTH: float = 0.21
const PAPER_LENGTH: float = 0.297
const PAPER_SHEET_THICKNESS: float = 0.004
## Random sideways offset of each sheet, so a pile looks hand-stacked.
const PAPER_JITTER_OFFSET: float = 0.006
## Random twist of each sheet, in degrees.
const PAPER_JITTER_ANGLE_DEG: float = 4.0

# --- Interaction ---
## How far away (metres) the player can use things (E).
const INTERACT_REACH: float = 1.6

# --- HUD ---
## Seconds the result of a filed paper stays on screen.
const RESULT_SHOW_SECONDS: float = 3.0
## At most this many notes show at once on the result line (the newest ones).
const RESULT_MAX_LINES: int = 3
## Seconds the one-time "you can afford an upgrade" note stays on screen at the bell.
const SHOP_NOTE_SHOW_SECONDS: float = 8.0

# --- Drawer ---
## How far (metres) the drawer slides out, and how long that takes.
const DRAWER_OPEN_DISTANCE: float = 0.25
const DRAWER_SLIDE_SECONDS: float = 0.25

# --- Walking ---
const WALK_SPEED: float = 2.2
## How close to the chair (metres) the teacher must be to sit back down.
const SIT_DISTANCE: float = 0.9
const SEATED_EYE_HEIGHT: float = 1.15
const STANDING_EYE_HEIGHT: float = 1.6

# --- Upgrades ---
# Each category: a price per tier, and its effects indexed by the level owned (0 = none),
# so every effect array has one more entry than its price array.
const COFFEE_UPGRADE_PRICES: Array[int] = [25, 160, 380, 700]
## Coffee drain speed by coffee level (better beans; the mug and thermos hold more instead).
const COFFEE_DRAIN_MULTIPLIERS: Array[float] = [1.0, 0.75, 0.75, 0.75, 0.75]
## Cups the mug holds by coffee level: a mug, a bigger mug, a thermos. Each drink at the desk
## wakes the teacher right up; an empty one goes to the coffee machine in the cabinet.
const MUG_CUPS: Array[int] = [2, 2, 3, 5, 5]
## From this coffee level on the mug is the bigger one (taller and wider on the desk).
const COFFEE_BIG_MUG_LEVEL: int = 2
## From this coffee level on the mug is a thermos (looks the part).
const COFFEE_THERMOS_LEVEL: int = 3
## From this coffee level on, the mug on the desk refills itself: use it (E), no walking.
const COFFEE_DESK_MACHINE_LEVEL: int = 4
## How long the coffee in the mug takes to sink after a drink (or rise when filled), seconds.
const MUG_LEVEL_SECONDS: float = 0.7
## Below this share of a full mug the coffee is gone: only the dry bottom shows.
const MUG_EMPTY_SHARE: float = 0.01
const PEN_UPGRADE_PRICES: Array[int] = [20, 150, 400]
## Pen ink by pen level (more ink, faster writing, spare pens in reach).
const PEN_INK_CAPACITIES: Array[int] = [PEN_INK_CAPACITY, PEN_INK_CAPACITY * 2,
	PEN_INK_CAPACITY * 2, PEN_INK_CAPACITY * 2]
## The tired wobble, scaled by pen level (a smooth nib steadies the line).
const PEN_SHAKE_MULTIPLIERS: Array[float] = [1.0, 1.0, 0.3, 0.3]
## From this pen level on, an empty pen is swapped for a spare automatically.
const PEN_AUTO_SPARE_LEVEL: int = 3
## Stamps are bought one by one (see Upgrades.Stamp): a grade stamp per letter, the check and
## cross stamps, and the auto-stamp last, once every letter is owned. A click stamps (no ink);
## drawing by hand always still works. Every letter costs the same, but each letter already
## owned puts the next one up by STAMP_LETTER_PRICE_STEP of the price (35, 53, 70, 88, 105):
## so which letter comes first is a real choice (B and C come up most, see RIGHT_ANSWER_WEIGHTS).
const STAMP_LETTER_PRICE: int = 35
const STAMP_LETTER_PRICE_STEP: float = 0.5
const STAMP_CHECK_PRICE: int = 180
const STAMP_CROSS_PRICE: int = 120
const STAMP_AUTO_PRICE: int = 700
const KEY_UPGRADE_PRICES: Array[int] = [25, 160, 380]
## Key levels: labelled dividers (the right key in the drawer is highlighted), a key ring
## (sheets left lying around find their way back to the drawer: never lost), then a
## see-through key that marks the answers that don't match.
const KEY_DIVIDERS_LEVEL: int = 1
const KEY_RING_LEVEL: int = 2
const KEY_OVERLAY_LEVEL: int = 3
const QUICK_MAFFS_UPGRADE_PRICES: Array[int] = [30, 200, 420]
## Knowledge upgrades (flash, highlight, right answer; the punch card highlights true/false).
const SPELLING_HELP_PRICES: Array[int] = [15, 45, 90]
const GEOGRAPHY_HELP_PRICES: Array[int] = [15, 45, 90]
const MATCHING_HELP_PRICES: Array[int] = [15, 45, 90]
const TRUE_FALSE_HELP_PRICES: Array[int] = [30]
const HISTORY_HELP_PRICES: Array[int] = [15, 45, 90]
const BIOLOGY_HELP_PRICES: Array[int] = [15, 45, 90]
## The knowledge tiers that put something on the desk.
const SPELLING_DESK_DICTIONARY_LEVEL: int = 3
const GEOGRAPHY_DESK_GLOBE_LEVEL: int = 3
## How long wrong math answers flash when the test is held up (first Quick Maffs tier).
const QUICK_MAFFS_FLASH_SECONDS: float = 0.8
## How long flipping between the test and the answer key takes (the sheets slide).
const KEY_FLIP_SECONDS: float = 0.3
## The marking hint mentions the flip key until the player has flipped this many times.
const KEY_FLIP_HINT_TIMES: int = 3
## Leafing through the key stack on the desk: each sheet takes this long to turn over.
const KEY_LEAF_SECONDS: float = 0.35
## Digging a key sheet out of the graded pile: a moment, plus this per test lying on it.
const KEY_DIG_SECONDS_BASE: float = 0.5
const KEY_DIG_SECONDS_PER_SHEET: float = 0.05
## Even from the very bottom of the pile, a dig takes no longer than this.
const KEY_DIG_SECONDS_MAX: float = 6.0
const BONUS_UPGRADE_PRICES: Array[int] = [15, 130, 330]
## Bonus levels (for perfect tests only): a flat boost, then a multiplier for perfect tests
## in a row, then a bonus for grading quickly.
const BONUS_FLAT_LEVEL: int = 1
const BONUS_STREAK_LEVEL: int = 2
const BONUS_SPEED_LEVEL: int = 3
## Extra points for each perfect test (gold stars).
const BONUS_FLAT_POINTS: int = 2
## Each perfect test in a row after the first adds this much to the multiplier, up to the max.
const STREAK_MULTIPLIER_STEP: float = 0.1
const STREAK_MAX_MULTIPLIER: float = 2.0
## A perfect test filed within this many seconds of picking it up earns the speed bonus.
const SPEED_BONUS_SECONDS: float = 30.0
const SPEED_BONUS_POINTS: int = 3
## Where the last upgrade should land in a good year (fraction of the pile graded), checked
## by a test that plays a simulated year (see Economy).
const LAST_UPGRADE_EARLIEST: float = 0.7
const LAST_UPGRADE_LATEST: float = 0.8

# --- Colleague's advanced class ---
## When the colleague knocks, as a fraction of the pile graded (one visit per entry).
const COLLEAGUE_VISIT_PROGRESS: Array[float] = [0.15, 0.4, 0.65, 0.9]
## Smaller piles (quick test runs) get no visits.
const COLLEAGUE_MIN_PILE_SIZE: int = 20
const ADVANCED_STACK_SIZE: int = 10
## His stack for each year length (DeskState.YearLength): the same share of either year
## (a short term's 4 visits x 3 = 12 of 150 tests, a full year's 4 x 10 = 40 of 500).
const YEAR_ADVANCED_STACK_SIZES: Array[int] = [3, ADVANCED_STACK_SIZE]
const ADVANCED_POINTS_PERFECT: int = 40
const ADVANCED_PENALTY_WRONG_MARK: int = 10
const ADVANCED_PENALTY_WRONG_GRADE: int = 25
const ADVANCED_STUDENT_CORRECT_CHANCE: float = 0.6
## How many advanced problem kinds each visit uses (equations, percentages, powers,
## derivatives): every visit is at least as hard as the one before.
const ADVANCED_KINDS_BY_VISIT: Array[int] = [2, 3, 3, 4]
## Quick Maffs only helps at its lowest tier on advanced tests.
const ADVANCED_QUICK_MAFFS_MAX_LEVEL: int = 1
const ADV_EQUATION_A_MIN: int = 2
const ADV_EQUATION_A_MAX: int = 9
const ADV_EQUATION_X_MAX: int = 12
const ADV_EQUATION_B_MAX: int = 20
const ADV_PERCENTS: Array[int] = [10, 20, 25, 50, 75]
## Percent-of bases are multiples of this, so every answer is a whole number.
const ADV_PERCENT_BASE_STEP: int = 20
const ADV_PERCENT_BASE_STEPS_MAX: int = 10
const ADV_POWER_BASE_MIN: int = 2
const ADV_POWER_BASE_MAX: int = 5
const ADV_POWER_EXP_MIN: int = 2
const ADV_POWER_EXP_MAX: int = 4
const ADV_DERIVATIVE_A_MIN: int = 2
const ADV_DERIVATIVE_A_MAX: int = 6
const ADV_DERIVATIVE_X_MAX: int = 5

# --- Lessons ---
## Seconds of play in one lesson; when the bell rings the upgrade shop opens.
const LESSON_SECONDS: float = 360.0
## The first lesson of the year is shorter, so the bell (and the shop note) comes within the
## first few minutes.
const FIRST_LESSON_SECONDS: float = 135.0
## The wall clocks show school time: the first lesson starts at this minute of the day (8:00),
## lessons last LESSON_CLOCK_MINUTES of clock time with BREAK_CLOCK_MINUTES between them, and
## after LESSONS_PER_DAY lessons the next day starts at 8:00 again.
const SCHOOL_DAY_START_MINUTES: int = 8 * 60
const LESSON_CLOCK_MINUTES: int = 45
const BREAK_CLOCK_MINUTES: int = 10
const LESSONS_PER_DAY: int = 6
## The break after the bell: the classes walk out into the corridor (BREAK_WALK_SECONDS),
## stand about in groups of BREAK_GROUP_SIZE, and walk back in for the last
## BREAK_WALK_SECONDS. The player's next class waits seated after that until the player comes;
## arriving early, the class hurries in.
const BREAK_SECONDS: float = 60.0
const BREAK_WALK_SECONDS: float = 8.0
const BREAK_GROUP_SIZE: int = 3

# --- On the screen ---
## When the points change they show for this long, fading out over the last POINTS_FADE_SECONDS;
## the change floats up beside them for POINTS_FLOAT_SECONDS.
const POINTS_SHOW_SECONDS: float = 4.0
const POINTS_FADE_SECONDS: float = 1.0
const POINTS_FLOAT_SECONDS: float = 1.5
## Each hint shows this many times, then no more (warnings like low coffee always show).
const HINT_SHOW_TIMES: int = 3
## A hint counts as shown once it has been on screen this long (a glance doesn't count).
const HINT_COUNT_SECONDS: float = 1.0

# --- The class ---
## Students sit in rows in front of the teacher's desk.
const CLASS_ROWS: int = 3
const CLASS_COLUMNS: int = 4
## Seconds between one cheat attempt starting and the next (random in this range). Playtest:
## fewer, so each one matters more (see CHEAT_MISSED_PENALTY).
const CHEAT_INTERVAL_MIN: float = 45.0
const CHEAT_INTERVAL_MAX: float = 90.0
## Seconds between innocent noises (a whisper, a beep, a rustle with no cheating behind it),
## while the teacher is in the room. With the cheats they sound about as often as cheats
## alone used to, so a sound may be a false alarm. (Keep it at the cheat interval.)
const DECOY_INTERVAL_MIN: float = 45.0
const DECOY_INTERVAL_MAX: float = 90.0
## How long a cheat lasts before the student gets away with it.
const CHEAT_SECONDS: float = 8.0
## While the teacher is out of the room, new cheats start this many times as often.
const CHEAT_ABSENT_SPEEDUP: float = 3.0
## At most this many students cheat at the same time.
const CHEAT_MAX_AT_ONCE: int = 2
## Catching a cheater pays cash, not points (for the snack machine).
const CHEAT_CATCH_CASH: int = 1
## (A cheater who gets away costs points; catching one pays cash: watching the class matters.)
const CHEAT_MISSED_PENALTY: int = 25
const CHEAT_FALSE_ACCUSATION_PENALTY: int = 5
## How far the teacher can point at a student (desk things use INTERACT_REACH).
const WATCH_REACH: float = 9.0

## How long a student caught cheating stays wide-eyed (seconds).
const CAUGHT_FACE_SECONDS: float = 2.0

# --- Annual review (AnnualReview) ---
## Below this many graded tests the year was too short to judge: the fallback title.
const REVIEW_MIN_GRADED: int = 10
## Red-Pen Perfectionist: at least this share of marks and grades right (percent).
const REVIEW_PERFECTIONIST_ACCURACY: int = 97
## Caffeinated Hawk: at least this many cups and cheaters caught per 100 tests graded.
const REVIEW_HAWK_CUPS_PER_100: float = 8.0
const REVIEW_HAWK_CAUGHT_PER_100: float = 2.0
## Bribe Connoisseur: at least this many bribes found, and this share of them eaten or kept.
const REVIEW_BRIBES_MIN_FOUND: int = 3
const REVIEW_BRIBES_TAKEN_SHARE: float = 0.75
## Speed Grader: at most this many seconds a test on average.
const REVIEW_SPEED_SECONDS_PER_TEST: float = 30.0
## Sleepy Saint: at most this many cups per 100 tests (graded half asleep).
const REVIEW_SLEEPY_CUPS_PER_100: float = 2.0

# --- Desk and stamp juice (DeskJuice) ---
## From this perfect streak on, a stamp lands with a deeper, louder thud.
const STAMP_BIG_STREAK: int = 5
## A filed test flies onto the graded pile: how long (s) and how high its arc goes (m). The next
## test can be picked up meanwhile.
const FILE_FLIGHT_SECONDS: float = 0.28
const FILE_ARC_HEIGHT: float = 0.12
## The graded pile squashes when the paper lands: for how long (s), and by how much at most
## (a share of its height).
const PILE_BOUNCE_SECONDS: float = 0.16
const PILE_BOUNCE_SQUASH: float = 0.18
## Each stamp shakes the paper: for how long (s), how far (pixels) and how many wobbles.
const STAMP_SHAKE_SECONDS: float = 0.16
const STAMP_SHAKE_PIXELS: float = 5.0
const STAMP_SHAKE_WAVES: float = 3.0
## A ring of ink pops out of each stamp and fades: for how long (s), and its size from start to
## end (times the stamped box's size).
const INK_RING_SECONDS: float = 0.4
const INK_RING_START: float = 0.55
const INK_RING_END: float = 1.1

## A sip: the mug goes up to the mouth and back down again in this long (s).
const SIP_SECONDS: float = 1.5
## A perfect test landing on the graded pile throws this many gold stars, one more for each
## perfect test in a row (up to the max), for this long (s).
const STARS_BASE: int = 5
const STARS_MAX: int = 20
const STAR_BURST_SECONDS: float = 0.9
## Perfect tests in a row that are celebrated (a banner from Strings.STREAK_CHEERS, one each),
## and how long the banner stays (s).
const STREAK_MILESTONES: Array[int] = [3, 5, 10, 15, 20, 30, 40, 50, 75, 100]
const STREAK_BANNER_SECONDS: float = 1.4
## From this streak on the class hops along with a milestone: how high (m), for how long (s)
## each student, and how much later each next seat starts (s).
const CLASS_HOP_STREAK: int = 10
const CLASS_HOP_HEIGHT: float = 0.14
const CLASS_HOP_SECONDS: float = 0.45
const CLASS_HOP_DELAY: float = 0.07

# --- Paper planes (PaperPlanes) ---
## Someone throws a paper plane at the desk this often (seconds of class).
const PLANE_INTERVAL_MIN: float = 70.0
const PLANE_INTERVAL_MAX: float = 140.0
## How long it flies, and how long it then lies on the desk before it's swept away (s).
const PLANE_FLIGHT_SECONDS: float = 4.0
const PLANE_REST_SECONDS: float = 45.0
## Points for picking it up off the desk, and for catching it in mid-air.
const PLANE_POINTS: int = 3
const PLANE_POINTS_IN_AIR: int = 8
## Its flight: how high the arc goes (m), and how often and how far (m) it sways.
const PLANE_ARC_HEIGHT: float = 0.45
const PLANE_SWAYS: float = 1.5
const PLANE_SWAY_WIDTH: float = 0.3

# --- Recurring students (TestGenerator.Recurring) ---
## Each recurring student hands in this share of the pile (0.024: 12 papers in a full year,
## 4 in a short term; none in a tiny test pile). Their papers are spread through the year.
const RECURRING_SHARE: float = 0.024
## They first turn up after this share of the year.
const RECURRING_FIRST_PROGRESS: float = 0.02
## How many doodles the doodler draws on a paper.
const DOODLES_MIN: int = 1
const DOODLES_MAX: int = 2

# --- Bribes ---
## Chance that a test in the pile has something taped inside (about 20 a year).
const BRIBE_CHANCE: float = 0.04
## How many pocketed bribes the drawer shows (more still count, they just pile up unseen).
const BRIBE_STASH_MAX_VISIBLE: int = 32
## The bribes that can be eaten (Strings.BRIBE_ITEMS indexes): the chocolate bar, the cupcake
## and the apple.
const BRIBE_FOOD_KINDS: Array[int] = [1, 2, 3]
## Every bribe hopes for an A. Writing it keeps the bribe (no wrong-grade penalty: that's the
## deal); writing the honest grade hands it back, for this bonus. Until the test is filed the
## bribe is on hold: it can't be eaten or put in the drawer.
const BRIBE_HONESTY_BONUS: int = 10
## Eating a bribe tops up the coffee meter by this much (per BRIBE_FOOD_KINDS kind: the
## chocolate bar, the cupcake, the apple). Cash and the rest are only for the drawer.
const BRIBE_FOOD_COFFEE: Dictionary = {1: 0.3, 2: 0.45, 3: 0.2}
## At every bell the principal may re-check that lesson's bribed papers: the chance grows by
## this much for each (up to the max). Caught: this many points off for each. Either way, they
## are never checked again.
const BRIBE_SUSPICION_PER_DEAL: float = 0.2
const BRIBE_SUSPICION_MAX: float = 0.8
const BRIBE_CAUGHT_PENALTY: int = 40
## Cash: this share of the bribes are a $5 bill (the rest any other item). Cash taken (the deal,
## or a gift) goes straight into the teacher's wallet, for the snack machine.
const BRIBE_CASH_SHARE: float = 0.4
const BRIBE_CASH_VALUE: int = 5

# --- The snack machine (teachers' room) ---
## Per SnackMachine.Item: the price (in cash), how much a snack fills the coffee meter, and
## how long a boost lasts (seconds of play).
const SNACK_PRICES: Array[int] = [2, 3, 5, 4, 4, 6, 8]
const SNACK_COFFEE: Array[float] = [0.25, 0.4, 1.0, 0.0, 0.0, 0.0, 0.0]
const SNACK_BOOST_SECONDS: Array[float] = [0.0, 0.0, 0.0, 120.0, 120.0, 90.0, 120.0]
## A boost bought again while it lasts adds its time, up to this many times its length.
const SNACK_BOOST_MAX_STACK: float = 2.0
## The lucky pretzel: points for tests filed while it lasts are multiplied by this.
const LUCKY_POINTS_MULTIPLIER: float = 1.5

# --- Sound ---
const SOUND_MIX_RATE: int = 22050
const SOUND_VOLUME_DB: float = -6.0
## How many sounds can play at once.
const SOUND_VOICES: int = 6
## Footsteps: one every this many metres walked.
const FOOTSTEP_METRES: float = 0.75
## The music plays quietly (dB under the music volume setting), one track after another, and
## drops by MUSIC_DUCK_DB while the bell rings, coming back over MUSIC_DUCK_RELEASE_SECONDS.
const MUSIC_VOLUME_DB: float = -14.0
const MUSIC_DUCK_DB: float = 14.0
const MUSIC_DUCK_RELEASE_SECONDS: float = 3.0
## Students chattering in the corridor at the break: how loud, and how far it carries.
const CHATTER_VOLUME_DB: float = -8.0
const CHATTER_UNIT_SIZE: float = 2.5
## The chatter swells up and dies down over this long as the classes go out and come in.
const CHATTER_FADE_SECONDS: float = 3.0
## The chatter comes from head height, each class from a different part of the recording
## (this many seconds further in; the recording is longer than ROOM_COUNT of these).
const CHATTER_HEIGHT: float = 1.5
const CHATTER_OFFSET_SECONDS: float = 8.0
## Less than this (metres in a physics frame) is standing still, e.g. pressing into a wall.
const MIN_STEP_MOVE: float = 0.001
## The music goes down over this long when the bell starts (not at once, so it doesn't click).
const MUSIC_DUCK_ATTACK_SECONDS: float = 0.15

# --- Mouse look ---
## Radians of turn per pixel of mouse motion.
const MOUSE_SENSITIVITY: float = 0.0025

# --- Settings ---
## The mouse sensitivity setting multiplies MOUSE_SENSITIVITY, between these.
const SENSITIVITY_SCALE_MIN: float = 0.25
const SENSITIVITY_SCALE_MAX: float = 3.0
## Volume settings (0 = silent, 1 = full) when nothing is set yet.
const DEFAULT_MASTER_VOLUME: float = 1.0
const DEFAULT_EFFECTS_VOLUME: float = 1.0
const DEFAULT_MUSIC_VOLUME: float = 0.6
## A volume slider at its lowest (above 0, which mutes) is this many decibels down.
const SILENT_VOLUME_DB: float = -60.0
## How far the seated player can look down / up, in degrees.
const LOOK_PITCH_MIN_DEG: float = -80.0
const LOOK_PITCH_MAX_DEG: float = 70.0

# --- Ending scene ---
## Each line of the ending scene stays this long (the scene is one line per entry).
const ENDING_LINE_SECONDS: float = 2.6
## The bell rings when this line comes up, and the class starts cheering at the next.
const ENDING_BELL_LINE: int = 1
const ENDING_CHEER_LINE: int = 2
## Cheering students hop this high (metres), this fast (radians a second), each a bit out
## of step with the one before.
const ENDING_CHEER_HEIGHT: float = 0.16
const ENDING_CHEER_SPEED: float = 9.0
const ENDING_CHEER_SEAT_PHASE: float = 0.9
## Test papers thrown in the air when the cheering starts.
const ENDING_PAPER_COUNT: int = 36
## Clicks this soon after the last test is filed don't skip the scene (a quick double click).
const ENDING_SKIP_DELAY: float = 0.8

# --- Hand-drawn marks ---
## Letter grades by share of right answers: A from the first percent up, then B, C, D;
## below the last it's an F. With 5 questions: 5 = A, 4 = B, 3 = C, 2 = D, 0-1 = F.
const GRADE_LETTER_MIN_PERCENT: Array[int] = [90, 75, 55, 35]
## Drawing this many pixels of line uses one unit of ink (see PEN_INK_CAPACITY).
const STROKE_LENGTH_PER_INK: float = 80.0
## Strokes shorter than this are taps, not drawing (ignored; their drop of ink stays in the pen's
## credit for the next stroke).
const STROKE_MIN_LENGTH: float = 6.0
## After lifting the pen, wait this long for another stroke of the same mark (a cross or an
## A has several) before reading what was drawn.
const STROKE_GROUP_SECONDS: float = 0.55
## A single straight line by an answer may be the first half of a cross: it waits this long for
## the second line before it is read.
const STROKE_CROSS_WAIT_SECONDS: float = 1.5
## A stroke this straight (end-to-end distance over length) counts as a straight line...
const STROKE_STRAIGHT_SHARE: float = 0.95
## ...if it also strays no further than this share of its length from the line between its ends
## (a shallow check dips further than that).
const STROKE_STRAIGHT_MAX_BEND: float = 0.06
## A mark or letter smaller than this (its longest side, in pixels) is a smudge: tiny marks
## would save ink.
const STROKE_MIN_DRAWING_SIZE: float = 20.0
## How unlike its best match a drawing may be and still count (StrokeRecognizer distance).
const STROKE_MATCH_MAX_DISTANCE: float = 3.5

# --- Falling asleep (low coffee) ---
## With the mug empty the eyelids sink this far (1 = shut): just a slit left. Less tired,
## less far.
const DROWSY_MAX_CLOSURE: float = 0.92
## How fast the lids sink (closure per second, faster when more tired).
const DROWSY_DROOP_SPEED: float = 0.12
## Even barely tired, the lids sink at least this share of their full speed.
const DROWSY_DROOP_MIN_FACTOR: float = 0.5
## Less tired than this and the eyes just stay open (no flickering half-blinks).
const DROWSY_MIN_TIREDNESS: float = 0.05
## They hang at their lowest for this long (more tired, longer) before the teacher jerks awake.
const DROWSY_HOLD_SECONDS: float = 0.9
## How fast they pop open again (closure per second).
const DROWSY_OPEN_SPEED: float = 3.5

# --- The pen on the paper ---
## How quickly the pen follows the mouse over the paper (higher = snappier; per second).
const PEN_FOLLOW_RATE: float = 18.0
## How quickly the pen is pressed down or lifted (0 down .. 1 up, per second).
const PEN_PRESS_SPEED: float = 12.0

# --- Seasons (how far the year is, shown in the room) ---
## Where each school term starts, as a share of the year graded (Seasons.Term order: fall,
## winter, spring, finals week). Keep values ascending; the first is 0.
const TERM_STARTS: Array[float] = [0.0, 0.3, 0.6, 0.95]
## Where the light through the windows is pure autumn, winter, spring and summer (shares of the
## year graded, ascending). Between two of them it blends smoothly; before the first and after
## the last it stays put.
const SEASON_LIGHT_PEAKS: Array[float] = [0.05, 0.4, 0.72, 0.97]
## The wall calendars count the school year in this many weeks.
const SCHOOL_WEEKS: int = 36
