class_name AnnualReview
extends RefCounted
## The playful title on the end-of-year screen, from how the year was played. The rules are
## tried in RULE_ORDER (thresholds in Config, text in Strings): the habits first (coffee and
## cheaters, bribes, speed), then accuracy, so a careful player can still earn a funnier title.
## The first that fits wins, and DEDICATED_EDUCATOR is the fallback, so there is always one.

enum Title { PERFECTIONIST, HAWK, BRIBE_CONNOISSEUR, SPEED_GRADER, SLEEPY_SAINT, DEDICATED_EDUCATOR }

const RULE_ORDER: Array[Title] = [
	Title.HAWK, Title.BRIBE_CONNOISSEUR, Title.SPEED_GRADER, Title.PERFECTIONIST, Title.SLEEPY_SAINT,
]


## The year's numbers the review looks at (so it can be tested without a whole desk).
class Stats:
	var graded: int = 0
	var accuracy_percent: int = 0
	var cups: int = 0
	var caught: int = 0
	var bribes_found: int = 0
	## Bribes eaten plus the ones kept in the drawer.
	var bribes_taken: int = 0
	var play_seconds: float = 0.0


static func stats_of(desk: DeskState) -> Stats:
	var stats := Stats.new()
	stats.graded = desk.pile.graded
	stats.accuracy_percent = desk.accuracy_percent()
	stats.cups = desk.cups_drunk
	stats.caught = desk.class_watch.caught
	stats.bribes_found = desk.bribes_found
	stats.bribes_taken = desk.bribes_eaten + desk.bribe_stash.size()
	stats.play_seconds = desk.play_seconds
	return stats


static func title_for(stats: Stats) -> Title:
	if stats.graded < Config.REVIEW_MIN_GRADED:
		return Title.DEDICATED_EDUCATOR
	for title in RULE_ORDER:
		if fits(title, stats):
			return title
	return Title.DEDICATED_EDUCATOR


## Whether the year earns `title` (the fallback always fits).
static func fits(title: Title, stats: Stats) -> bool:
	var per_100: float = 100.0 / maxf(stats.graded, 1)
	match title:
		Title.PERFECTIONIST:
			return stats.accuracy_percent >= Config.REVIEW_PERFECTIONIST_ACCURACY
		Title.HAWK:
			return stats.cups * per_100 >= Config.REVIEW_HAWK_CUPS_PER_100 \
				and stats.caught * per_100 >= Config.REVIEW_HAWK_CAUGHT_PER_100
		Title.BRIBE_CONNOISSEUR:  # (A share of the bribes found: a float compare.)
			return stats.bribes_found >= Config.REVIEW_BRIBES_MIN_FOUND \
				and stats.bribes_taken >= stats.bribes_found * Config.REVIEW_BRIBES_TAKEN_SHARE
		Title.SPEED_GRADER:
			return stats.play_seconds > 0.0 \
				and seconds_per_test(stats) <= Config.REVIEW_SPEED_SECONDS_PER_TEST
		Title.SLEEPY_SAINT:
			return stats.cups * per_100 <= Config.REVIEW_SLEEPY_CUPS_PER_100
	return true


static func seconds_per_test(stats: Stats) -> float:
	return stats.play_seconds / maxf(stats.graded, 1)


## The one-line reason for `title`, with the year's numbers.
static func reason(title: Title, stats: Stats) -> String:
	var line: String = Strings.REVIEW_REASONS[title]
	match title:
		Title.PERFECTIONIST:
			return line % stats.accuracy_percent
		Title.HAWK:
			return line % [stats.cups, stats.caught]
		Title.BRIBE_CONNOISSEUR:
			return line % [stats.bribes_taken, stats.bribes_found]
		Title.SPEED_GRADER:
			return line % roundi(seconds_per_test(stats))
		Title.SLEEPY_SAINT:
			return line % stats.cups
	return line


## "Your annual review: Caffeinated Hawk" and the reason below it.
static func text(stats: Stats) -> String:
	var title: Title = title_for(stats)
	return Strings.REVIEW_FORMAT % [Strings.REVIEW_TITLES[title], reason(title, stats)]
