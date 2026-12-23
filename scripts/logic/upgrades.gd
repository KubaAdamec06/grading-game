class_name Upgrades
extends RefCounted
## Upgrades bought from the shop, and what they do: tiers per category, bought in order, and
## the stamps, bought one by one. Prices and effects live in Config; names and descriptions
## in Strings. The shop sells "items": a category's next tier (the item is the category) or
## a stamp (STAMP_ITEMS + the stamp).

enum Category {
	COFFEE, PENS, KEYS, QUICK_MAFFS, BONUSES, SPELLING_HELP, GEOGRAPHY_HELP, MATCHING_HELP, TRUE_FALSE_HELP,
	HISTORY_HELP, BIOLOGY_HELP,  # (Added later: new categories go at the end, so old saves still load.)
}
## The "Knowledge" section of the shop: help with each subject, like Quick Maffs for math.
const KNOWLEDGE: Array[Category] = [
	Category.SPELLING_HELP, Category.GEOGRAPHY_HELP, Category.HISTORY_HELP, Category.BIOLOGY_HELP,
	Category.MATCHING_HELP, Category.TRUE_FALSE_HELP,
]
## The knowledge help for each multiple-choice quiz subject (Strings.QUIZ_SUBJECTS order).
const QUIZ_SUBJECT_HELP: Array[Category] = [Category.GEOGRAPHY_HELP, Category.HISTORY_HELP, Category.BIOLOGY_HELP]
## The stamps: a grade stamp per letter (in LetterGrade order), the check and cross stamps,
## and the auto-stamp (only once every letter is owned).
enum Stamp { A, B, C, D, F, CHECK, CROSS, AUTO }
## Shop items from here on are stamps (must stay above every Category value).
const STAMP_ITEMS: int = 100
## How much the teacher is helped to spot wrong answers while marking.
enum Hint { NONE, FLASH, HIGHLIGHT, ANSWER }

## The math hint for each Quick Maffs level.
const QUICK_MAFFS_HINTS: Array[Hint] = [Hint.NONE, Hint.FLASH, Hint.HIGHLIGHT, Hint.ANSWER]
## The hint for each level of a three-tier knowledge upgrade (spelling, geography, matching).
const KNOWLEDGE_HINTS: Array[Hint] = [Hint.NONE, Hint.FLASH, Hint.HIGHLIGHT, Hint.ANSWER]
## What the T/F punch card does for true/false quizzes.
const PUNCH_CARD_HINT: Hint = Hint.HIGHLIGHT

## Tiers owned per category (0 = none).
var _levels: Array[int] = []
## The stamps owned, by Stamp.
var _stamps: Array[bool] = []
## What every price is multiplied by (Config.YEAR_PRICE_SCALES: a short year sells cheaper).
## Set by the desk from its year length; not saved here.
var price_scale: float = 1.0


func _init() -> void:
	_levels.resize(Category.size())
	_levels.fill(0)
	_stamps.resize(Stamp.size())
	_stamps.fill(false)


func level(category: Category) -> int:
	return _levels[category]


func max_level(category: Category) -> int:
	return prices(category).size()


func is_maxed(category: Category) -> bool:
	return level(category) >= max_level(category)


## Price of the next tier, or -1 when everything in the category is owned.
func next_price(category: Category) -> int:
	if is_maxed(category):
		return -1
	return _scaled(prices(category)[level(category)])


## Takes the next tier (paying is the caller's job). False if the category is maxed.
func buy(category: Category) -> bool:
	if is_maxed(category):
		return false
	_levels[category] += 1
	return true


func total_bought() -> int:
	var total: int = 0
	for owned in _levels:
		total += owned
	return total + _stamps.count(true)


# --- Stamps ---

func has_stamp(stamp: Stamp) -> bool:
	return _stamps[stamp]


## The grade stamp for `letter` (a LetterGrade).
func has_letter_stamp(letter: int) -> bool:
	return LetterGrade.is_valid(letter) and _stamps[letter]


func has_every_letter_stamp() -> bool:
	for letter in LetterGrade.COUNT:
		if not _stamps[letter]:
			return false
	return true


## Whether `stamp` can be bought now (not owned; the auto-stamp needs every letter first).
func can_buy_stamp(stamp: Stamp) -> bool:
	if _stamps[stamp]:
		return false
	return stamp != Stamp.AUTO or has_every_letter_stamp()


static func stamp_price(stamp: Stamp) -> int:
	match stamp:
		Stamp.CHECK:
			return Config.STAMP_CHECK_PRICE
		Stamp.CROSS:
			return Config.STAMP_CROSS_PRICE
		Stamp.AUTO:
			return Config.STAMP_AUTO_PRICE
	return Config.STAMP_LETTER_PRICE


## What `stamp` costs now in this year: stamp_price, a letter put up for every letter stamp
## already owned (Config.STAMP_LETTER_PRICE_STEP), then scaled for the year.
func stamp_cost(stamp: Stamp) -> int:
	if is_letter_stamp(stamp):
		return _scaled(roundi(stamp_price(stamp) * (1.0 + Config.STAMP_LETTER_PRICE_STEP * letter_stamps_owned())))
	return _scaled(stamp_price(stamp))


## Whether `stamp` is a grade letter's (A to F).
static func is_letter_stamp(stamp: Stamp) -> bool:
	return stamp < LetterGrade.COUNT


## How many grade letter stamps are owned.
func letter_stamps_owned() -> int:
	var owned: int = 0
	for letter in LetterGrade.COUNT:
		if _stamps[letter]:
			owned += 1
	return owned


## A full-year price `base` in this year: scaled and rounded, never below 1 point.
func _scaled(base: int) -> int:
	return maxi(roundi(base * price_scale), 1)


# --- Shop items (a category's next tier, or a stamp) ---

## Every item the shop sells: the categories, then the stamps.
static func all_items() -> Array[int]:
	var items: Array[int] = []
	for category in Category.values():
		items.append(category)
	for stamp in Stamp.values():
		items.append(STAMP_ITEMS + stamp)
	return items


static func is_stamp_item(item: int) -> bool:
	return item >= STAMP_ITEMS and item < STAMP_ITEMS + Stamp.size()


static func stamp_item(stamp: Stamp) -> int:
	return STAMP_ITEMS + stamp


## What `item` costs now, or -1 if it can't be bought (owned, maxed, locked or no such item).
func item_price(item: int) -> int:
	if is_stamp_item(item):
		var stamp: Stamp = (item - STAMP_ITEMS) as Stamp
		return stamp_cost(stamp) if can_buy_stamp(stamp) else -1
	if item < 0 or item >= Category.size():
		return -1
	return next_price(item as Category)


## Takes `item` (paying is the caller's job). False if it can't be bought.
func buy_item(item: int) -> bool:
	if item_price(item) < 0:
		return false
	if is_stamp_item(item):
		_stamps[item - STAMP_ITEMS] = true
		return true
	return buy(item as Category)


static func prices(category: Category) -> Array[int]:
	match category:
		Category.COFFEE:
			return Config.COFFEE_UPGRADE_PRICES
		Category.PENS:
			return Config.PEN_UPGRADE_PRICES
		Category.KEYS:
			return Config.KEY_UPGRADE_PRICES
		Category.QUICK_MAFFS:
			return Config.QUICK_MAFFS_UPGRADE_PRICES
		Category.BONUSES:
			return Config.BONUS_UPGRADE_PRICES
		Category.SPELLING_HELP:
			return Config.SPELLING_HELP_PRICES
		Category.GEOGRAPHY_HELP:
			return Config.GEOGRAPHY_HELP_PRICES
		Category.MATCHING_HELP:
			return Config.MATCHING_HELP_PRICES
		Category.TRUE_FALSE_HELP:
			return Config.TRUE_FALSE_HELP_PRICES
		Category.HISTORY_HELP:
			return Config.HISTORY_HELP_PRICES
		Category.BIOLOGY_HELP:
			return Config.BIOLOGY_HELP_PRICES
	return []


## The name of every tier in the category, in buying order.
static func names(category: Category) -> PackedStringArray:
	match category:
		Category.COFFEE:
			return Strings.COFFEE_UPGRADE_NAMES
		Category.PENS:
			return Strings.PEN_UPGRADE_NAMES
		Category.KEYS:
			return Strings.KEY_UPGRADE_NAMES
		Category.QUICK_MAFFS:
			return Strings.QUICK_MAFFS_UPGRADE_NAMES
		Category.BONUSES:
			return Strings.BONUS_UPGRADE_NAMES
		Category.SPELLING_HELP:
			return Strings.SPELLING_HELP_NAMES
		Category.GEOGRAPHY_HELP:
			return Strings.GEOGRAPHY_HELP_NAMES
		Category.MATCHING_HELP:
			return Strings.MATCHING_HELP_NAMES
		Category.TRUE_FALSE_HELP:
			return Strings.TRUE_FALSE_HELP_NAMES
		Category.HISTORY_HELP:
			return Strings.HISTORY_HELP_NAMES
		Category.BIOLOGY_HELP:
			return Strings.BIOLOGY_HELP_NAMES
	return PackedStringArray()


## What every tier in the category does, in buying order.
static func descriptions(category: Category) -> PackedStringArray:
	match category:
		Category.COFFEE:
			return Strings.COFFEE_UPGRADE_DESCRIPTIONS
		Category.PENS:
			return Strings.PEN_UPGRADE_DESCRIPTIONS
		Category.KEYS:
			return Strings.KEY_UPGRADE_DESCRIPTIONS
		Category.QUICK_MAFFS:
			return Strings.QUICK_MAFFS_UPGRADE_DESCRIPTIONS
		Category.SPELLING_HELP:
			return Strings.SPELLING_HELP_DESCRIPTIONS
		Category.GEOGRAPHY_HELP:
			return Strings.GEOGRAPHY_HELP_DESCRIPTIONS
		Category.MATCHING_HELP:
			return Strings.MATCHING_HELP_DESCRIPTIONS
		Category.TRUE_FALSE_HELP:
			return Strings.TRUE_FALSE_HELP_DESCRIPTIONS
		Category.HISTORY_HELP:
			return Strings.HISTORY_HELP_DESCRIPTIONS
		Category.BIOLOGY_HELP:
			return Strings.BIOLOGY_HELP_DESCRIPTIONS
		Category.BONUSES:
			var bonuses := Strings.BONUS_UPGRADE_DESCRIPTIONS
			return PackedStringArray([
				bonuses[0] % Config.BONUS_FLAT_POINTS,
				bonuses[1] % [roundi(Config.STREAK_MULTIPLIER_STEP * 100.0), roundi(Config.STREAK_MAX_MULTIPLIER)],
				bonuses[2] % [Config.SPEED_BONUS_POINTS, roundi(Config.SPEED_BONUS_SECONDS)],
			])
	return PackedStringArray()


# --- Effects ---

func coffee_drain_multiplier() -> float:
	return Config.COFFEE_DRAIN_MULTIPLIERS[level(Category.COFFEE)]


func has_desk_coffee_machine() -> bool:
	return level(Category.COFFEE) >= Config.COFFEE_DESK_MACHINE_LEVEL


func pen_capacity() -> int:
	return Config.PEN_INK_CAPACITIES[level(Category.PENS)]


func pen_shake_multiplier() -> float:
	return Config.PEN_SHAKE_MULTIPLIERS[level(Category.PENS)]


func has_auto_spare_pen() -> bool:
	return level(Category.PENS) >= Config.PEN_AUTO_SPARE_LEVEL


## Ink a drawn mark costs: none once both the check and the cross stamp are owned (every mark
## can be stamped, so the pen never holds up marking).
func ink_per_mark() -> int:
	return 0 if has_stamp(Stamp.CHECK) and has_stamp(Stamp.CROSS) else Config.INK_PER_MARK


## Ink a written grade costs: none once every letter stamp is owned.
func ink_per_grade() -> int:
	return 0 if has_every_letter_stamp() else Config.INK_PER_GRADE


## A click in an answer's mark spot stamps a mark: true with either the check or the cross stamp.
func has_mark_stamps() -> bool:
	return has_stamp(Stamp.CHECK) or has_stamp(Stamp.CROSS)


func has_auto_grade() -> bool:
	return has_stamp(Stamp.AUTO)


func has_key_dividers() -> bool:
	return level(Category.KEYS) >= Config.KEY_DIVIDERS_LEVEL


func has_key_ring() -> bool:
	return level(Category.KEYS) >= Config.KEY_RING_LEVEL


## The help for spotting wrong answers on a test of this kind: Quick Maffs for math, the
## knowledge upgrades for spelling, capitals, matching and each multiple-choice quiz subject
## (`quiz_subject`: a quiz's key_id), the see-through key for keyed quizzes (which shows the
## right letter, like the top math tier) and the punch card for true/false; the stronger wins.
## `max_quick_maffs_level` caps the Quick Maffs level used (-1 = no cap).
func hint_for(kind: StudentTest.Kind, max_quick_maffs_level: int = -1, quiz_subject: int = -1) -> Hint:
	if kind == StudentTest.Kind.MATH:
		var maffs: int = level(Category.QUICK_MAFFS)
		if max_quick_maffs_level >= 0:
			maffs = mini(maffs, max_quick_maffs_level)
		return QUICK_MAFFS_HINTS[maffs]
	var overlay: Hint = Hint.ANSWER if level(Category.KEYS) >= Config.KEY_OVERLAY_LEVEL else Hint.NONE
	match kind:
		StudentTest.Kind.SPELLING:
			return KNOWLEDGE_HINTS[level(Category.SPELLING_HELP)]
		StudentTest.Kind.CAPITALS:
			return KNOWLEDGE_HINTS[level(Category.GEOGRAPHY_HELP)]
		StudentTest.Kind.MATCHING:
			return KNOWLEDGE_HINTS[level(Category.MATCHING_HELP)]
		StudentTest.Kind.TRUE_FALSE:
			var punch: Hint = PUNCH_CARD_HINT if level(Category.TRUE_FALSE_HELP) > 0 else Hint.NONE
			return maxi(punch, overlay) as Hint  # (The stronger help: the see-through key shows answers.)
		StudentTest.Kind.QUIZ:
			if quiz_subject >= 0 and quiz_subject < QUIZ_SUBJECT_HELP.size():
				var knowledge: Hint = KNOWLEDGE_HINTS[level(QUIZ_SUBJECT_HELP[quiz_subject])]
				return maxi(knowledge, overlay) as Hint
	return overlay


func has_streak_bonus() -> bool:
	return level(Category.BONUSES) >= Config.BONUS_STREAK_LEVEL


## The multiplier for the `streak`-th perfect test in a row (1 = the first): 1.0 without the
## streak chart.
func streak_multiplier(streak: int) -> float:
	if not has_streak_bonus() or streak <= 1:
		return 1.0
	return minf(1.0 + Config.STREAK_MULTIPLIER_STEP * (streak - 1), Config.STREAK_MAX_MULTIPLIER)


## What a perfect test worth `base` points really earns with the bonus upgrades: the flat
## boost and the speed bonus (filed `seconds` after picking it up) are added, then the whole
## is multiplied by the streak (`streak` = this test's place in the run of perfect tests).
func perfect_points(base: int, streak: int, seconds: float) -> int:
	var bonuses: int = level(Category.BONUSES)
	var points: int = base
	if bonuses >= Config.BONUS_FLAT_LEVEL:
		points += Config.BONUS_FLAT_POINTS
	if bonuses >= Config.BONUS_SPEED_LEVEL and seconds <= Config.SPEED_BONUS_SECONDS:
		points += Config.SPEED_BONUS_POINTS
	return roundi(points * streak_multiplier(streak))


# --- Saving ---

func save_state() -> Dictionary:
	return {"levels": _levels.duplicate(), "stamps": _stamps.duplicate()}


func load_state(data: Dictionary, reader: SaveReader) -> void:
	var saved = data.get("levels")
	if saved is Array and (saved as Array).size() < Category.size():
		# A save from before the newer categories: they start unbought.
		var padded: Array = (saved as Array).duplicate()
		while padded.size() < Category.size():
			padded.append(0)
		data = data.duplicate()
		data["levels"] = padded
	var levels: Array[int] = reader.integers(data, "levels", 0, 99, Category.size())
	var stamps: Array[bool] = reader.booleans(data, "stamps", Stamp.size())
	if not reader.ok:
		return
	for category in Category.size():
		if levels[category] > max_level(category as Category):
			reader.fail("upgrade %d is past its top tier" % category)
			return
	_levels = levels
	_stamps = stamps
