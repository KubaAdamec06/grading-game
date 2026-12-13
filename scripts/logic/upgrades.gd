class_name Upgrades
extends RefCounted
## Upgrades bought from the shop, in tiers per category, and what they do.
## Prices and effects live in Config; names and descriptions in Strings.

enum Category { COFFEE, PENS, STAMPS, KEYS, QUICK_MAFFS, BONUSES }
## How much the teacher is helped to spot wrong answers while marking.
enum Hint { NONE, FLASH, HIGHLIGHT, ANSWER }

## The math hint for each Quick Maffs level.
const QUICK_MAFFS_HINTS: Array[Hint] = [Hint.NONE, Hint.FLASH, Hint.HIGHLIGHT, Hint.ANSWER]

## Tiers owned per category (0 = none).
var _levels: Array[int] = []


func _init() -> void:
	_levels.resize(Category.size())
	_levels.fill(0)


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
	return prices(category)[level(category)]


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
	return total


static func prices(category: Category) -> Array[int]:
	match category:
		Category.COFFEE:
			return Config.COFFEE_UPGRADE_PRICES
		Category.PENS:
			return Config.PEN_UPGRADE_PRICES
		Category.STAMPS:
			return Config.STAMP_UPGRADE_PRICES
		Category.KEYS:
			return Config.KEY_UPGRADE_PRICES
		Category.QUICK_MAFFS:
			return Config.QUICK_MAFFS_UPGRADE_PRICES
		Category.BONUSES:
			return Config.BONUS_UPGRADE_PRICES
	return []


## The name of every tier in the category, in buying order.
static func names(category: Category) -> PackedStringArray:
	match category:
		Category.COFFEE:
			return Strings.COFFEE_UPGRADE_NAMES
		Category.PENS:
			return Strings.PEN_UPGRADE_NAMES
		Category.STAMPS:
			return Strings.STAMP_UPGRADE_NAMES
		Category.KEYS:
			return Strings.KEY_UPGRADE_NAMES
		Category.QUICK_MAFFS:
			return Strings.QUICK_MAFFS_UPGRADE_NAMES
		Category.BONUSES:
			return Strings.BONUS_UPGRADE_NAMES
	return PackedStringArray()


## What every tier in the category does, in buying order.
static func descriptions(category: Category) -> PackedStringArray:
	match category:
		Category.COFFEE:
			return Strings.COFFEE_UPGRADE_DESCRIPTIONS
		Category.PENS:
			return Strings.PEN_UPGRADE_DESCRIPTIONS
		Category.STAMPS:
			return Strings.STAMP_UPGRADE_DESCRIPTIONS
		Category.KEYS:
			return Strings.KEY_UPGRADE_DESCRIPTIONS
		Category.QUICK_MAFFS:
			return Strings.QUICK_MAFFS_UPGRADE_DESCRIPTIONS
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


func write_delay_multiplier() -> float:
	return Config.PEN_WRITE_DELAY_MULTIPLIERS[level(Category.PENS)]


func has_auto_spare_pen() -> bool:
	return level(Category.PENS) >= Config.PEN_AUTO_SPARE_LEVEL


func ink_per_mark() -> int:
	return 0 if has_mark_stamps() else Config.INK_PER_MARK


func ink_per_grade() -> int:
	return 0 if has_grade_stamp() else Config.INK_PER_GRADE


## A click in an answer's box stamps a mark (no ink).
func has_mark_stamps() -> bool:
	return level(Category.STAMPS) >= Config.STAMP_MARKS_LEVEL


## A click in the grade box stamps the grade the marks add up to (no ink).
func has_grade_stamp() -> bool:
	return level(Category.STAMPS) >= Config.STAMP_GRADE_LEVEL


func has_auto_grade() -> bool:
	return level(Category.STAMPS) >= Config.STAMP_AUTO_GRADE_LEVEL


func has_key_dividers() -> bool:
	return level(Category.KEYS) >= Config.KEY_DIVIDERS_LEVEL


func has_key_ring() -> bool:
	return level(Category.KEYS) >= Config.KEY_RING_LEVEL


## The help for spotting wrong answers on a test of this kind: Quick Maffs for math,
## the see-through key for quizzes (which shows the right letter, like the top math tier).
## `max_quick_maffs_level` caps the Quick Maffs level used (-1 = no cap).
func hint_for(kind: StudentTest.Kind, max_quick_maffs_level: int = -1) -> Hint:
	if kind == StudentTest.Kind.MATH:
		var maffs: int = level(Category.QUICK_MAFFS)
		if max_quick_maffs_level >= 0:
			maffs = mini(maffs, max_quick_maffs_level)
		return QUICK_MAFFS_HINTS[maffs]
	return Hint.ANSWER if level(Category.KEYS) >= Config.KEY_OVERLAY_LEVEL else Hint.NONE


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
