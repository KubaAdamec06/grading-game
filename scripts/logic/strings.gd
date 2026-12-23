class_name Strings
extends RefCounted
## All player-facing text, in one place so it can be translated later.

const HINT_LOOK: String = "Move the mouse to look around  ·  Space: stand up  ·  Esc: pause"
const HINT_CLICK_TO_LOOK: String = "Click to look around"
const LABEL_UNGRADED: String = "To grade"
const LABEL_GRADED: String = "Graded"

# --- Interaction hints ---
const HINT_PICK_UP: String = "E: take a test"
const HINT_PUT_DOWN: String = "E: put the test on the graded pile"
const HINT_HANDS_FULL: String = "You're already holding a test"
const HINT_PILE_EMPTY: String = "No tests left to grade"
const HINT_NOTHING_IN_HAND: String = "Take a test from the left pile first"
const HINT_READ_PAPER: String = "Right-click: read and mark the test"
const HINT_NOT_FINISHED: String = "Mark every answer and write the grade first (right-click)"
const HINT_OPEN_DRAWER: String = "E: open the drawer (answer keys)"
const HINT_TAKE_KEY: String = "E: take this answer key"
const HINT_RETURN_KEY: String = "E: put the key back in the drawer"
const HINT_PUT_DOWN_KEY: String = "E: put the key down here"
const HINT_BURY_KEY: String = "E: leave the key on the graded pile (tests filed after it will bury it)"
const HINT_DIG_KEY: String = "E: dig the answer key out of the graded pile"
const HINT_DIGGING: String = "Digging the answer key out of the pile..."
const HINT_LEAFING: String = "Leafing through the keys..."
## While the key is in front and more keys lie in the stack on the desk.
const HINT_LEAF_KEYS: String = "E: next key in the stack"
const HINT_CLOSE_DRAWER: String = "E: close the drawer"
const HINT_NEW_PEN: String = "E: take a fresh pen"
const HINT_PEN_FULL: String = "Your pen is still full of ink"
const HINT_OUT_OF_INK: String = "Your pen is out of ink! Get a fresh one from the pen stand in the corner"
const HINT_REFILL_COFFEE: String = "E: refill your coffee"
const HINT_COFFEE_FULL: String = "Your mug is already full"
const HINT_COFFEE_LOW: String = "You need coffee! Press E on your mug to drink"
const HINT_COFFEE_LOW_EMPTY: String = "You need coffee, but your mug is empty: fill it at the coffee machine in your cabinet"
const HINT_COFFEE_LOW_FILL: String = "You need coffee! Fill your mug at the coffee machine in your cabinet"
const HINT_COFFEE_LOW_IN_HAND: String = "You need coffee! There's still some in the mug in your hand"
const HINT_COFFEE_LOW_DESK_MACHINE: String = "You need coffee! Press E on the mug under your desk coffee machine"
const HINT_TAKE_MUG: String = "E: take your mug (fill it at the coffee machine in your cabinet)"
const HINT_PUT_DOWN_MUG: String = "E: put your mug down"
const HINT_DRINK: String = "E: drink a cup of coffee"
const HINT_FILL_MUG: String = "E: fill your mug"
const HINT_MUG_FULL: String = "Your mug is full"
## In front of the other hints while there is coffee in the mug in hand.
const HINT_DRINK_IN_HAND: String = "F: drink your coffee"
const HINT_CATCH_PLANE: String = "E: catch the paper plane!"
const HINT_NEED_MUG: String = "Bring your mug from your desk to fill it"
const HINT_WALK: String = "WASD: walk  ·  Space (next to your chair): sit down"
const HINT_SIT: String = "Space: sit back down"
const HINT_SIT_TO_GRADE: String = "Space: sit down to grade the test"
const HINT_WALK_TO_GRADE: String = "Tests are graded at your desk: walk back to your chair (WASD)"
const HINT_MARKING: String = "Draw a check or a cross in the margin by each answer, then the grade in the circle  ·  Right-click or Esc: lower the test"
const HINT_MARKING_STAMPS: String = "Click a mark spot to stamp it, or draw by hand (a grade stamp works in the circle)  ·  Right-click or Esc: lower the test"
## Added to the marking hint for a quiz, the first few times.
const HINT_FLIP_TO_KEY: String = "Tab or mouse wheel: flip to the answer key"
## While the answer key is in front.
const HINT_KEY_IN_FRONT: String = "Answer key in front: flip back to mark (Tab or mouse wheel)  ·  Right-click or Esc: lower the test"
const HINT_SEPARATOR: String = "  ·  "

# --- Marks ---
## Drawn next to an answer. (The default font has no ✓/✗ glyphs, so these are plain characters.)
const MARK_CHECK: String = "√"
const MARK_CROSS: String = "X"

# --- Final grade ---
## Written on top of the paper: grade out of the number of questions.
const PAPER_GRADE_FORMAT: String = "Grade: %s"
const GRADE_LETTERS: PackedStringArray = ["A", "B", "C", "D", "F"]
## The grade scale under the test's header: "A = 5 right  ·  B = 4  ·  ...".
const GRADE_SCALE_FIRST_FORMAT: String = "%s = %s right"
const GRADE_SCALE_FORMAT: String = "%s = %s"
const GRADE_SCALE_SEPARATOR: String = "  ·  "
const GRADE_SCALE_RANGE_FORMAT: String = "%d-%d"
const PAPER_GRADE_EMPTY: String = "Grade: __"

# --- Answer keys ---
## Heading of a key sheet; %s is the quiz subject.
const KEY_TITLE_FORMAT: String = "Answer key: %s"
## One key line: question number, correct letter.
const KEY_LINE_FORMAT: String = "%d.   %s"
const KEY_NONE_OUT: String = "No answer key on your desk.\n\nGet this quiz's key\nfrom the desk drawer."

# --- Ink ---
const OUT_OF_INK_NOTE: String = "Out of ink! Lower the test (right-click) and get a fresh pen from the stand in the corner."

# --- Coffee ---
const COFFEE_MACHINE_SIGN: String = "COFFEE"
## Said after a cup, in turn.
const SIP_NOTES: PackedStringArray = [
	"Ahh. That's the stuff.",
	"Hot, bitter, necessary. Like a staff meeting, but good.",
	"You can read handwriting again.",
	"Somewhere, a dentist sighs.",
	"The red pen feels lighter already.",
	"Tastes like the 90s. The machine might be from then.",
	"Your eyelids have been re-elected.",
	"World's Okayest Teacher, now fully charged.",
]

# --- Perfect streaks ---
const STREAK_BANNER_FORMAT: String = "%d in a row! %s"
## One per Config.STREAK_MILESTONES.
const STREAK_CHEERS: PackedStringArray = [
	"Nice.", "The red pen is warm!", "The class noticed!", "Somebody frame this pen!",
	"Unstoppable!", "The principal is taking notes!", "Are you even blinking?!",
	"They'll name a hallway after you!", "The pen fears YOU now!", "LEGEND OF THE STAFF ROOM!",
]

# --- Paper planes ---
const PLANE_CAUGHT_FORMAT: String = "The plane says: \"%s\"  +%d points"
const PLANE_CAUGHT_IN_AIR_FORMAT: String = "Caught in mid-air! It says: \"%s\"  +%d points"
const PLANE_NOTES: PackedStringArray = [
	"If you can read this, I missed the bin.",
	"This plane was a D-. Now it's airborne.",
	"Is it lunch yet? Circle one: YES / YES",
	"Flight 101 to the teacher's desk. No refunds.",
	"Sorry. It was Leo's idea.",
	"Physics homework: complete.",
	"Your coffee smells amazing.",
	"Please forward to the back row.",
	"I practised this instead of spelling. Wurth it.",
	"Best teacher. (Please remember this in June.)",
	"HELP I am trapped in a maths lesson",
	"Paper planes made today: 14. Notes taken: 0.",
]

# --- Menus ---
const GAME_TITLE: String = "Teachers Duty"
const MENU_TAGLINE: String = "One school year. One pile of tests. Plenty of coffee."
const MENU_CONTROLS: PackedStringArray = [
	"Mouse: look around  ·  E: use things  ·  Left click: draw on the test",
	"Right click: hold the test up to mark it  ·  Tab: flip to the answer key",
	"Space: stand up / sit down  ·  WASD: walk  ·  F: eat / drink from your mug",
	"Esc: pause",
]
const MENU_START: String = "New game"
const MENU_CONTINUE: String = "Continue"
const MENU_SETTINGS: String = "Settings"
const MENU_SAVE_AND_QUIT: String = "Save and quit to menu"
const MENU_CONFIRM_NEW: String = "Yes, start over"
const MENU_CANCEL: String = "Cancel"
const CONFIRM_NEW_TITLE: String = "Start a new year?"
const CONFIRM_NEW_SUBTITLE: String = "Your saved year will be lost."
const CONFIRM_NEW_LINES: PackedStringArray = ["The saved game is overwritten. This can't be undone."]
## Picking the length of a new year (by DeskState.YearLength; sizes from Config.YEAR_SIZES).
const CHOOSE_YEAR_TITLE: String = "How long a school year?"
const CHOOSE_YEAR_SUBTITLE: String = "Every test still has to be graded."
const YEAR_LENGTH_NAMES: PackedStringArray = ["Short term", "Full year"]
const YEAR_LENGTH_LINE_FORMAT: String = "%s: %d tests, about %s"
## Rough play times, from play-testing: update them if the pacing changes a lot.
const YEAR_LENGTH_DURATIONS: PackedStringArray = ["half an hour", "two hours"]
## Shown on the title screen when the save could not be loaded.
const SAVE_DAMAGED_NOTE: String = "The saved game could not be loaded (damaged or from an older version)."
const SAVE_FAILED_NOTE: String = "The game could not be saved."

# --- Settings screen ---
const SETTINGS_TITLE: String = "Settings"
const SETTINGS_SENSITIVITY: String = "Mouse sensitivity"
const SETTINGS_INVERT_Y: String = "Invert mouse up/down"
const SETTINGS_MASTER: String = "Volume"
const SETTINGS_EFFECTS: String = "Sound effects"
const SETTINGS_MUSIC: String = "Music"
const SETTINGS_FULLSCREEN: String = "Fullscreen"
const SETTINGS_HINTS: String = "Show hints"
const SETTINGS_KEYS: String = "Keys"
const SETTINGS_PRESS_KEY: String = "Press a key..."
const SETTINGS_RESET_KEYS: String = "Default keys"
const SETTINGS_BACK: String = "Back"
## How the hints write each action's default key; swapped for the key bound now (TextFormat.with_keys).
const KEY_WORDS := {&"interact": "E", &"stand_up": "Space", &"flip_key": "Tab", &"eat": "F", &"pause": "Esc"}
## What each bindable action is called on the settings screen.
const ACTION_NAMES := {&"interact": "Use things", &"stand_up": "Stand up / sit down", &"flip_key": "Flip to the answer key", &"eat": "Eat / drink", &"pause": "Pause"}
const MENU_RESUME: String = "Resume"
const MENU_QUIT: String = "Quit"
const PAUSE_TITLE: String = "Paused"
const PAUSE_SUBTITLE: String = "The tests will wait. So will the coffee."

# --- Upgrades ---
const BELL_FORMAT: String = "Ring! Lesson %d is over"
## Once, at the first bell the teacher can afford an upgrade.
const BELL_SHOP_NOTE: String = "You can afford an upgrade! The catalog is on the table in your cabinet."
const SHOP_TITLE: String = "The upgrades catalog"
const LESSON_REPORT_FORMAT: String = "This lesson: %d tests graded  ·  %d points earned  ·  %d cheaters caught, %d got away"
const SHOP_SUBTITLE_FORMAT: String = "You have %d points to spend"
const SHOP_CLOSE: String = "Close the catalog"
const SHOP_BUY_FORMAT: String = "Buy  ·  %d"
const SHOP_OWNED_ALL: String = "All owned"
const SHOP_LEVEL_FORMAT: String = "%s  (%d / %d)"
const SHOP_NEXT_FORMAT: String = "Next: %s. %s"
const SHOP_MAXED: String = "Nothing left to buy here."
const UPGRADE_CATEGORY_NAMES: PackedStringArray = [
	"Coffee", "Pens", "Answer keys", "Quick Maffs", "Bonuses", "Spelling", "Geography", "Matching",
	"True or false", "History", "Biology",
]
## Each category: a name and a description per tier, in the order they are bought.
const COFFEE_UPGRADE_NAMES: PackedStringArray = [
	"Better beans", "Bigger mug", "Thermos", "Desk coffee machine",
]
const COFFEE_UPGRADE_DESCRIPTIONS: PackedStringArray = [
	"Coffee lasts longer",
	"A bigger mug: three cups",
	"A thermos: five cups per trip to the machine",
	"Use the mug on your desk (E) to refill. No more walking",
]
const PEN_UPGRADE_NAMES: PackedStringArray = ["Fat cartridge", "Smooth nib", "Pen holder"]
const PEN_UPGRADE_DESCRIPTIONS: PackedStringArray = [
	"Pens hold twice the ink",
	"A steady line even when you're tired",
	"An empty pen is swapped for a spare by itself",
]
## The stamps, one by one (in Upgrades.Stamp order).
const STAMP_NAMES: PackedStringArray = [
	"A stamp", "B stamp", "C stamp", "D stamp", "F stamp", "Check stamp", "Cross stamp", "Auto-stamp",
]
## The auto-stamp's face on the stamp rack.
const STAMP_AUTO_FACE: String = "auto"
## The stamp section of the shop.
const SHOP_STAMPS_TITLE_FORMAT: String = "Stamps  (%d / %d)"
const SHOP_STAMPS_NOTE: String = "Click a mark spot or the grade circle to stamp instead of drawing: no ink. A letter stamp stamps only its own grade. The auto-stamp (once you own every letter) grades by itself."
const SHOP_STAMP_BUY_FORMAT: String = "%s  ·  %d"
const SHOP_STAMP_OWNED_FORMAT: String = "%s  ✓"
const SHOP_STAMP_LOCKED_FORMAT: String = "%s  (every letter first)"
const KEY_UPGRADE_NAMES: PackedStringArray = ["Labelled dividers", "Key ring", "See-through key"]
const KEY_UPGRADE_DESCRIPTIONS: PackedStringArray = [
	"The key for the quiz in your hand lights up in the drawer",
	"Keys you leave lying around go back to the drawer by themselves",
	"A see-through key shows which quiz answers don't match",
]
const QUICK_MAFFS_UPGRADE_NAMES: PackedStringArray = ["Hunch", "Keen eye", "Quick Maffs"]
const QUICK_MAFFS_UPGRADE_DESCRIPTIONS: PackedStringArray = [
	"Wrong math answers flash for a moment when you hold up a test",
	"Wrong math answers stay highlighted",
	"You see the right answer next to every wrong one",
]
## Knowledge: help with the subjects that have no key, the way Quick Maffs helps with math.
const SHOP_KNOWLEDGE_TITLE: String = "Knowledge"
const SHOP_KNOWLEDGE_NOTE: String = "Help with spotting wrong answers in each subject, the way Quick Maffs helps with math."
const SPELLING_HELP_NAMES: PackedStringArray = ["Red-pen eye", "Pocket dictionary", "Dictionary on the desk"]
const SPELLING_HELP_DESCRIPTIONS: PackedStringArray = [
	"Misspelt words flash for a moment when you hold up a spelling test",
	"Misspelt words stay highlighted",
	"You see the right spelling next to every wrong one",
]
const GEOGRAPHY_HELP_NAMES: PackedStringArray = ["Pocket atlas", "Wall map", "Globe on the desk"]
const GEOGRAPHY_HELP_DESCRIPTIONS: PackedStringArray = [
	"Wrong answers flash for a moment when you hold up a capitals test or a geography quiz",
	"Wrong capitals and geography answers stay highlighted",
	"You see the right answer next to every wrong one",
]
const HISTORY_HELP_NAMES: PackedStringArray = ["Timeline poster", "History textbook", "Encyclopedia on the desk"]
const HISTORY_HELP_DESCRIPTIONS: PackedStringArray = [
	"Wrong answers flash for a moment when you hold up a history quiz",
	"Wrong history answers stay highlighted",
	"You see the right answer next to every wrong one",
]
const BIOLOGY_HELP_NAMES: PackedStringArray = ["Field guide", "Anatomy poster", "Skeleton in the corner"]
const BIOLOGY_HELP_DESCRIPTIONS: PackedStringArray = [
	"Wrong answers flash for a moment when you hold up a biology quiz",
	"Wrong biology answers stay highlighted",
	"You see the right answer next to every wrong one",
]
const MATCHING_HELP_NAMES: PackedStringArray = ["Ruler", "Highlighter", "Partner list"]
const MATCHING_HELP_DESCRIPTIONS: PackedStringArray = [
	"Wrong lines on a matching test flash for a moment when you hold it up",
	"Wrong lines stay highlighted",
	"A dashed line shows each wrong line's right partner",
]
const TRUE_FALSE_HELP_NAMES: PackedStringArray = ["T/F punch card"]
const TRUE_FALSE_HELP_DESCRIPTIONS: PackedStringArray = [
	"Wrong true/false answers are highlighted, key or no key",
]
const BONUS_UPGRADE_NAMES: PackedStringArray = ["Gold stars", "Streak chart", "Stopwatch"]
## (Formatted with the numbers from Config: see Upgrades.descriptions.)
const BONUS_UPGRADE_DESCRIPTIONS: PackedStringArray = [
	"+%d points for every perfect test",
	"Perfect tests in a row multiply your points: +%d%% for each one, up to x%d",
	"+%d points for a perfect test filed within %d seconds of picking it up",
]
## The perfect streak in the HUD (with the streak chart).
const HUD_STREAK_FORMAT: String = "Perfect streak: %d  (x%.1f)"
## Shown after a wrong answer once the teacher can see the right one.
const HINT_RIGHT_ANSWER_FORMAT: String = "(right: %s)"
const HUD_CAN_BUY: String = "You can afford an upgrade (the catalog is in your cabinet)"
const LESSON_START_FORMAT: String = "Lesson %d in %s: keep an eye on them!"
const HINT_PICK_UP_STACKS: String = "E: pick up all your tests (for the next class)"
const HINT_PUT_DOWN_STACKS: String = "E: put your tests down here and start the lesson"
const HINT_CARRYING: String = "Your arms are full of tests"
const HINT_WRONG_ROOM_FORMAT: String = "Wrong room: your next class is in %s"
const HINT_OPEN_SHOP: String = "E: browse the upgrades catalog"
const HINT_OPEN_SNACKS: String = "E: use the snack machine"
# --- The snack machine (see SnackMachine; same order as its items) ---
const SNACK_SIGN: String = "SNACKS"
const SNACK_TITLE: String = "The snack machine"
const SNACK_WALLET_FORMAT: String = "You have $%d"
const SNACK_MONEY_NOTE: String = "Cash comes from catching cheaters ($1 each) and from bribes you took."
const SNACK_CASH_NOTE: String = "For your coffee meter, without the walk to the machine."
const SNACK_BOOSTS_NOTE: String = "They last a while."
const SNACK_SNACKS_TITLE: String = "Snacks"
const SNACK_BOOSTS_TITLE: String = "Boosts"
const SNACK_NAMES: PackedStringArray = ["Candy bar", "Crisps", "Iced coffee can", "Energy drink", "Mint gum",
	"Fortune cookie", "Lucky pretzel"]
## (Formatted with the numbers from Config: see TextFormat.snack_description.)
const SNACK_DESCRIPTIONS: PackedStringArray = [
	"A quick sugar kick: tops up your coffee by %d%%",
	"Salty and loud: tops up your coffee by %d%%",
	"Cold, sweet, strong: fills your coffee right up",
	"Your coffee doesn't run down for %d s",
	"Fresh breath, steady hand: no pen shake for %d s",
	"\"Your students will behave.\" Nobody starts cheating for %d s",
	"Everything goes your way: +%d%% points for every test for %d s",
]
const SNACK_PRICE_FORMAT: String = "Buy · $%d"
const SNACK_CLOSE: String = "Walk away"
const HUD_WALLET_FORMAT: String = "Cash: $%d"
const HUD_BOOST_FORMAT: String = "%s: %d s"
const RESULT_CASH_FORMAT: String = "+$%d in your pocket"
const HINT_BREAK_FORMAT: String = "Break! Pick up your tests from the desk and take them to %s"
const HINT_CARRY_FORMAT: String = "Take the tests to %s  ·  Coffee and the catalog are in your cabinet"
const CATALOG_SIGN: String = "Catalog"
const END_STAT_LESSONS: String = "Lessons taught: %d"
const END_STAT_UPGRADES: String = "Upgrades bought: %d"
const END_STAT_POINTS_EARNED: String = "Points earned: %d"

# --- Colleague ---
const COLLEAGUE_TITLE: String = "Knock knock!"
## What he says at each visit, in order.
const COLLEAGUE_VISIT_LINES: PackedStringArray = [
	"Mr. Novak from next door: \"Sorry to bother you! My advanced class wrote a test and I have parent evenings all week. Could you grade a few? Equations and percentages, nothing scary.\"",
	"Mr. Novak again: \"The advanced kids discovered powers and now they put exponents on everything. Help?\"",
	"Mr. Novak: \"Last time, I promise. Well, second to last. Mixed bag this time. I brought biscuits. Metaphorically.\"",
	"Mr. Novak, sheepishly: \"Final favour of the year. I may have taught them derivatives. Nobody asked me to.\"",
]
const COLLEAGUE_OFFER_FORMAT: String = "%d advanced tests  ·  %d points for a perfect one  ·  mistakes cost more"
const COLLEAGUE_HELP_NOTE: String = "Quick Maffs only helps at its lowest tier here"
const MENU_ACCEPT: String = "Sure, hand them over"
const MENU_DECLINE: String = "Sorry, I'm swamped"
const COLLEAGUE_ACCEPTED: String = "\"You're a lifesaver!\" The stack is on your desk."
const COLLEAGUE_DECLINED: String = "\"Oh. No, totally fine. I'll grade them on the bus.\" He shuffles off, sadly."
const COLLEAGUE_THANKS: String = "Mr. Novak collected his tests and left you a fresh coffee. Thanks!"
const LABEL_ADVANCED: String = "Mr. Novak"
const HINT_PICK_UP_ADVANCED: String = "E: take one of Mr. Novak's advanced tests"
const TITLE_ADVANCED: String = "Advanced math (Mr. Novak's class)"
const ADV_EQUATION_FORMAT: String = "%dx + %d = %d,  x ="
const ADV_PERCENT_FORMAT: String = "%d%% of %d ="
const ADV_POWER_FORMAT: String = "%d^%d ="
const ADV_DERIVATIVE_FORMAT: String = "d/dx of %dx^2 at x = %d:"
const END_STAT_ADVANCED: String = "Advanced tests graded for Mr. Novak: %d"

# --- The class ---
const ROOM_NAMES: PackedStringArray = ["Room A", "Room B", "Room C"]
const CABINET_SIGN: String = "Cabinet"
## The wall calendars: the term (by Seasons.Term) and the week of the school year.
const TERM_NAMES: PackedStringArray = ["Fall", "Winter", "Spring", "Finals week"]
const CALENDAR_WEEK_FORMAT: String = "Week %d of %d"
## Under the door sign of the classroom where the player's class is (or is waiting).
const YOUR_CLASS_SIGN: String = "Your class"
const HINT_WATCH_STUDENT: String = "E: catch them cheating (if they are!)"
## How each kind of cheating is described (ClassWatch.Cheat order; NONE is empty).
const CHEAT_VERBS: PackedStringArray = ["", "peeking at a neighbour", "checking a phone", "passing a note"]
const CHEAT_CAUGHT_FORMAT: String = "Caught %s %s!  +$%d"
const CHEAT_INNOCENT_FORMAT: String = "%s wasn't cheating... how embarrassing.  -%d points"
const CHEAT_MISSED_FORMAT: String = "Someone got away with cheating.  -%d points"
const END_STAT_CHEATERS: String = "Cheaters caught: %d  (got away: %d, false alarms: %d)"

# --- Bribes ---
## What can be taped inside a test, and the note that comes with each (same order).
const BRIBE_ITEMS: PackedStringArray = [
	"a crumpled $5 bill",
	"a chocolate bar",
	"a slightly squashed cupcake",
	"a shiny red apple",
	"a coupon for a free car wash",
	"a drawing of you as a superhero",
	"two movie tickets",
	"a friendship bracelet",
]
const BRIBE_NOTES: PackedStringArray = [
	"For the extra credit. You know the one.",
	"Brain food! Please don't mark question 3 wrong.",
	"My mom made it. She says I studied very hard.",
	"Classic, right?",
	"It's my dad's. He doesn't know.",
	"You are the best teacher in the universe (please).",
	"They were for last week but it's the thought that counts.",
	"I made it in maths class. Don't tell anyone.",
]
const BRIBE_FOUND_FORMAT: String = "Taped inside: %s"
const BRIBE_NOTE_FORMAT: String = "\"%s\"  - %s"
const EXIT_SIGN: String = "EXIT"
const BRIBE_ON_DESK: String = "It fell out onto your desk."
## Every bribe wants the same thing (see Config.BRIBE_HONESTY_BONUS).
const BRIBE_ASK: String = "They're hoping for an A. Give it and the bribe is yours; grade honestly and it goes back."
const HINT_BRIBE_ON_HOLD: String = "Not yours yet: grade the test first"
const RESULT_BRIBE_DEAL: String = "you kept the bribe"
const RESULT_BRIBE_HONEST_FORMAT: String = "bribe handed back +%d"
const RESULT_BRIBE_RETURNED: String = "bribe handed back"
const RESULT_BRIBE_GIFT: String = "they earned that A: the bribe's yours"
const BRIBE_EATEN_NOTE: String = "Sugar rush! Your coffee meter perks up."
## At the bell, when the principal re-checked the bribed papers (papers, points off).
const PRINCIPAL_CAUGHT_ONE_FORMAT: String = "The principal re-checked a bribed test. That A wasn't earned: -%d points."
const PRINCIPAL_CAUGHT_FORMAT: String = "The principal re-checked %d bribed tests. Those A's weren't earned: -%d points."
const BRIBE_FELL_OUT_FORMAT: String = "Something fell out of the test: %s"
const HINT_TAKE_BRIBE: String = "E: pick it up"
const HINT_PUT_DOWN_BRIBE: String = "E: put it down here"
const HINT_STASH_BRIBE: String = "E: put it in the drawer"
const HINT_HOLDING_BRIBE: String = "E: put it down (on the desk, a shelf, or in the open drawer)"
const HINT_EAT_BRIBE: String = "F: eat it"
const END_STAT_BRIBES: String = "Bribes in the drawer: %d, eaten: %d (of %d found)"

# --- End of the year ---
## The ending scene, one line after another (then the stats).
const ENDING_LINES: PackedStringArray = [
	"That was the last test of the school year.",
	"The bell rings one last time...",
	"School's out! The class goes wild.",
	"You lean back and finish your coffee. See you in September!",
]
const ENDING_SKIP: String = "Click or E: skip"
## Chalk on each classroom's blackboard (one per room), and the posters (SchoolProps.Poster
## order): a title and the small print under it.
const BLACKBOARD_NOTES: PackedStringArray = [
	"Today: Fractions\n1/2 + 1/4 = 3/4\nHomework: p. 42",
	"Test today!\n2 + 2 = 4\nNo phones, please :)",
	"Capitals of Europe\nParis, Rome, Berlin...\nQuiz on Friday",
]
const POSTER_TITLES: PackedStringArray = ["READ!", "Times tables", "Our World", "Science!", "KEEP CALM"]
const POSTER_BODIES: PackedStringArray = [
	"", "2 x 2 = 4\n3 x 3 = 9\n4 x 5 = 20\n6 x 7 = 42", "", "", "AND\nGRADE ON",
]

const END_TITLE: String = "School's out!"
## The annual review on the stats screen (AnnualReview.Title order): a title and why.
const REVIEW_FORMAT: String = "Your annual review: %s\n%s"
const REVIEW_TITLES: PackedStringArray = [
	"Red-Pen Perfectionist", "Caffeinated Hawk", "Bribe Connoisseur", "Speed Grader", "Sleepy Saint",
	"Dedicated Educator",
]
const REVIEW_REASONS: PackedStringArray = [
	"%d%% of your marks and grades were spot on.",
	"%d cups of coffee and %d cheaters caught. Nothing gets past you.",
	"You took %d of the %d bribes you found. Purely for science.",
	"Only %d seconds a test, on average. Blink and it's graded.",
	"Just %d cups of coffee all year, and you still made it.",
	"You graded every test they gave you. The school thanks you.",
]
const END_STAT_YEAR: String = "Year: %s (%d tests)"
const END_STAT_GRADED: String = "Tests graded: %d"
const END_STAT_PERFECT: String = "Perfect tests: %d"
const END_STAT_ACCURACY: String = "Accuracy: %d%%"
const END_STAT_COFFEE: String = "Cups of coffee: %d"
const END_STAT_PENS: String = "Pens used up: %d  ·  Paper planes caught: %d"
const END_STAT_TIME: String = "Time spent grading: %s"
const TIME_HOURS_FORMAT: String = "%d h %02d min"
const TIME_MINUTES_FORMAT: String = "%d min %02d s"
const END_BUTTON_NEW_YEAR: String = "Start a new school year"

# --- Points ---
const POINTS_FORMAT: String = "Points: %d"
## The change floating up beside the points: "+12", or "-30" after buying.
const POINTS_GAIN_FORMAT: String = "+%d"
const POINTS_CHANGE_FORMAT: String = "%d"
## Shown after filing a paper.
const RESULT_POINTS_FORMAT: String = "+%d points"
const RESULT_PERFECT: String = "Perfect!"
const RESULT_BONUS_FORMAT: String = "incl. %d bonus"
const RESULT_STREAK_FORMAT: String = "streak %d"
const RESULT_ONE_WRONG_MARK: String = "1 wrong mark"
const RESULT_WRONG_MARKS_FORMAT: String = "%d wrong marks"
const RESULT_WRONG_GRADE: String = "wrong grade"
## Which marks were wrong ("wrong mark on Q3", "wrong marks on Q2 and Q5": the teacher's mark,
## not the student's answer) and the grade that was right.
const QUESTION_SHORT_FORMAT: String = "Q%d"
const RESULT_ONE_WRONG_QUESTION_FORMAT: String = "wrong mark on %s"
const RESULT_WRONG_QUESTIONS_FORMAT: String = "wrong marks on %s"
const LIST_SEPARATOR: String = ", "
const LIST_LAST_SEPARATOR: String = " and "
const RESULT_RIGHT_GRADE_FORMAT: String = "the grade should have been %s"
const RESULT_SEPARATOR: String = "  ·  "

# --- Paper layout ---
const PAPER_NAME_LABEL: String = "Name: "
const PAPER_NAME_FORMAT: String = PAPER_NAME_LABEL + "%s"
## The questions as printed on the test, without the student's answer.
const PAPER_PROMPT_FORMAT: String = "%d.   %s"
## The printed header of an answer key sheet.
const KEY_SHEET_HEADER: String = "ANSWER KEY"
## One answer line: question number, prompt, student's answer.
const PAPER_LINE_FORMAT: String = "%d.   %s   %s"
## Between an answer and the teacher's mark.
const PAPER_MARK_SEPARATOR: String = "      "
## Ends a question cut short on the paper in hand.
const PAPER_SHORTENED: String = "…"

# --- Test papers ---
const TITLE_MATH: String = "Math test"
## Subjects checked with an answer key from the drawer, one key each: the multiple-choice quizzes
## first (CHOICE_QUIZ_COUNT of them), then the true/false quizzes.
const QUIZ_SUBJECTS: Array[String] = [
	"Geography quiz", "History quiz", "Biology quiz", "Science T/F quiz", "History T/F quiz",
]
const CHOICE_QUIZ_COUNT: int = 3
## A multiple-choice question as printed: the question, then options A-D on the next line.
const QUIZ_QUESTION_WITH_OPTIONS_FORMAT: String = "%s\nA %s     B %s     C %s     D %s"
## The options are indented this much under their question (spaces).
const QUIZ_OPTIONS_INDENT: String = "        "
## Math prompts. %d placeholders are the numbers.
const MATH_ADD_FORMAT: String = "%d + %d ="
const MATH_SUBTRACT_FORMAT: String = "%d - %d ="
const MATH_MULTIPLY_FORMAT: String = "%d × %d ="
const MATH_FRACTION_FORMAT: String = "1/%d of %d ="

## The recurring students (TestGenerator.Recurring order: the doodler, the one with absurd
## answers, the serial briber). Not in STUDENT_NAMES, so nobody else has their names.
const RECURRING_NAMES: PackedStringArray = ["Vincent", "Gus", "Archie"]
## Gus's wrong answers, by StudentTest.Kind (none on matching tests: those are lines). Short, to
## fit the answer column, and never a right answer.
const ABSURD_ANSWERS: Array = [
	["fish", "a lot", "purple", "yes", "eleventy", "2 (maybe)", "banana"],
	["E", "Z", "all", "?"],
	["dunno", "(skipped)", "the word", "pass", "bananana"],
	["maybe", "T-ish", "yes", "who knows"],
	["Eiffel Tower", "Big Ben", "pizza", "far away", "the capital"],
	[],
]
## The serial briber's notes, one a visit, a little story across the year (signed with his
## name like every note), and what he tapes inside each time (Strings.BRIBE_ITEMS indexes,
## same order). A short year skips through the story, from its start to its end.
const BRIBER_NOTES: PackedStringArray = [
	"Hi! Here's an apple. Teachers like apples, right?",
	"Did you like the apple? This one is chocolate. Just saying.",
	"My mum says bribery is wrong. This is a gift. A GIFT.",
	"I saved my pocket money for three weeks for this.",
	"I drew you. You're the one with the cape.",
	"If I get an A, I'll name my hamster after you.",
	"The hamster is called Mr Grades now. Please don't let him down.",
	"I started a fan club for you. I'm the president. And the only member.",
	"Movie tickets! I already saw it, but you'll love the ending.",
	"Mr Grades and I wrote you a song. It's mostly squeaking.",
	"Last weeks of school! Remember me when you're famous.",
	"Have a great summer! P.S. Mr Grades says hi. P.P.S. Was it an A?",
]
const BRIBER_ITEMS: Array[int] = [3, 1, 2, 0, 5, 7, 4, 7, 6, 1, 5, 3]

const STUDENT_NAMES: Array[String] = [
	"Anna", "Ben", "Chloe", "Daniel", "Ella", "Felix", "Grace", "Hugo", "Isla", "Jack",
	"Kate", "Leo", "Mia", "Noah", "Olivia", "Peter", "Quinn", "Ruby", "Sam", "Tom",
]

# --- More kinds of tests ---
const TITLE_SPELLING: String = "Spelling test"
## Vowels a misspelling may swap in.
const VOWELS: String = "aeiou"
const TITLE_CAPITALS: String = "Capital cities"
## A capitals question; %s is the country.
const CAPITALS_PROMPT_FORMAT: String = "Capital of %s:"
## A matching test's title; %s is what is matched.
const MATCHING_TITLE_FORMAT: String = "Match: %s"
## A true/false answer as the student writes it (the key uses the same letters).
const TRUE_LETTER: String = "T"
const FALSE_LETTER: String = "F"

## Words for spelling tests, easy to hard (a list unlocks as the year goes on).
const SPELLING_WORDS: Array = [
	["apple", "happy", "garden", "rabbit", "yellow", "summer", "school", "little", "window",
		"friend", "bottle", "letter", "dinner", "pencil", "spoon", "sister", "flower", "orange"],
	["because", "believe", "different", "favourite", "library", "February", "beautiful",
		"tomorrow", "surprise", "difficult", "important", "remember", "chocolate", "special",
		"straight", "thought", "through", "weird"],
	["necessary", "rhythm", "embarrass", "accommodate", "conscience", "occasionally",
		"definitely", "separate", "millennium", "questionnaire", "mischievous", "privilege",
		"recommend", "restaurant", "parallel", "guarantee", "committee", "receive"],
]
## Countries for capitals tests, well known to obscure: [country, capital, a big city
## students mistake for the capital].
const CAPITALS: Array = [
	[["France", "Paris", "Marseille"], ["Italy", "Rome", "Milan"], ["Spain", "Madrid", "Barcelona"],
		["Germany", "Berlin", "Munich"], ["Japan", "Tokyo", "Osaka"],
		["the United Kingdom", "London", "Manchester"], ["Russia", "Moscow", "St Petersburg"],
		["Egypt", "Cairo", "Alexandria"], ["China", "Beijing", "Shanghai"],
		["the United States", "Washington", "New York"]],
	[["Australia", "Canberra", "Sydney"], ["Canada", "Ottawa", "Toronto"],
		["Brazil", "Brasilia", "Rio de Janeiro"], ["Turkey", "Ankara", "Istanbul"],
		["India", "New Delhi", "Mumbai"], ["Switzerland", "Bern", "Zurich"],
		["Poland", "Warsaw", "Krakow"], ["the Netherlands", "Amsterdam", "Rotterdam"],
		["Czechia", "Prague", "Brno"], ["Argentina", "Buenos Aires", "Cordoba"]],
	[["Morocco", "Rabat", "Casablanca"], ["New Zealand", "Wellington", "Auckland"],
		["Nigeria", "Abuja", "Lagos"], ["Vietnam", "Hanoi", "Ho Chi Minh City"],
		["Pakistan", "Islamabad", "Karachi"], ["Kazakhstan", "Astana", "Almaty"],
		["Slovenia", "Ljubljana", "Maribor"], ["Tanzania", "Dodoma", "Dar es Salaam"],
		["Myanmar", "Naypyidaw", "Yangon"], ["Iceland", "Reykjavik", "Akureyri"],
		["Estonia", "Tallinn", "Tartu"]],
]
## Statements for the true/false quizzes, one list per true/false subject (in QUIZ_SUBJECTS
## order): [statement, true?].
const TRUE_FALSE_STATEMENTS: Array = [
	[["The Sun is a star.", true], ["Spiders have six legs.", false], ["Whales are mammals.", true],
		["Sound is faster than light.", false], ["Ice floats on water.", true],
		["Bats are blind.", false], ["The Moon makes its own light.", false],
		["Adults have 206 bones.", true], ["Penguins can fly.", false],
		["Plants need sunlight.", true]],
	[["Columbus sailed in 1492.", true], ["The pyramids are in Egypt.", true],
		["World War II ended in 1945.", true], ["The Titanic sank in 1912.", true],
		["Vikings wore horned helmets.", false], ["The Great Wall is in Japan.", false],
		["Shakespeare wrote Hamlet.", true], ["Rome was built in a day.", false],
		["Cleopatra ruled Egypt.", true], ["Man first walked on the Moon in 1959.", false]],
]
## Matching tests: [what is matched, [left, right] pairs].
const MATCHING_SETS: Array = [
	["animal babies", [["cow", "calf"], ["dog", "puppy"], ["cat", "kitten"], ["sheep", "lamb"],
		["horse", "foal"], ["frog", "tadpole"], ["bear", "cub"], ["kangaroo", "joey"],
		["goose", "gosling"], ["deer", "fawn"]]],
	["opposites", [["hot", "cold"], ["early", "late"], ["empty", "full"], ["heavy", "light"],
		["loud", "quiet"], ["open", "closed"], ["rich", "poor"], ["wet", "dry"], ["fast", "slow"],
		["up", "down"]]],
]
