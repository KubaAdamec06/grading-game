class_name Strings
extends RefCounted
## All player-facing text, in one place so it can be translated later.

const HINT_LOOK: String = "Move the mouse to look around  ·  Esc frees the mouse"
const HINT_CLICK_TO_LOOK: String = "Click to look around"
const LABEL_UNGRADED: String = "To grade"
const LABEL_GRADED: String = "Graded"

# --- Interaction hints ---
const HINT_PICK_UP: String = "Click: take a test"
const HINT_PUT_DOWN: String = "Click: put the test on the graded pile"
const HINT_HANDS_FULL: String = "You're already holding a test"
const HINT_PILE_EMPTY: String = "No tests left to grade"
const HINT_NOTHING_IN_HAND: String = "Take a test from the left pile first"
const HINT_READ_PAPER: String = "Right-click: read and mark the test"
const HINT_MARKING: String = "Mark each answer right or wrong  ·  Right-click or Esc: lower the test"

# --- Marks ---
## Drawn next to an answer. (The default font has no ✓/✗ glyphs, so these are plain characters.)
const MARK_CHECK: String = "√"
const MARK_CROSS: String = "X"
const BUTTON_MARK_RIGHT: String = "√  Right"
const BUTTON_MARK_WRONG: String = "X  Wrong"

# --- Paper layout ---
const PAPER_NAME_FORMAT: String = "Name: %s"
## One answer line: question number, prompt, student's answer.
const PAPER_LINE_FORMAT: String = "%d.   %s   %s"
## Between an answer and the teacher's mark.
const PAPER_MARK_SEPARATOR: String = "      "

# --- Test papers ---
const TITLE_MATH: String = "Math test"
## Quiz subjects. Each subject is one quiz version with its own answer key in the drawer.
const QUIZ_SUBJECTS: Array[String] = ["Geography quiz", "History quiz", "Biology quiz"]
## Shown for each multiple-choice question; %d is the question number.
const QUIZ_QUESTION_FORMAT: String = "Question %d"
## Math prompts. %d placeholders are the numbers.
const MATH_ADD_FORMAT: String = "%d + %d ="
const MATH_SUBTRACT_FORMAT: String = "%d - %d ="
const MATH_MULTIPLY_FORMAT: String = "%d × %d ="
const MATH_FRACTION_FORMAT: String = "1/%d of %d ="

const STUDENT_NAMES: Array[String] = [
	"Anna", "Ben", "Chloe", "Daniel", "Ella", "Felix", "Grace", "Hugo", "Isla", "Jack",
	"Kate", "Leo", "Mia", "Noah", "Olivia", "Peter", "Quinn", "Ruby", "Sam", "Tom",
]
