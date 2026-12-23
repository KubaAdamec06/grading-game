class_name SnackMachine
extends RefCounted
## The snack machine in the teachers' room. Everything costs cash, which comes from catching
## cheaters (Config.CHEAT_CATCH_CASH each) and from cash bribes taken. Snacks top up the coffee
## meter; boosts last a while. Numbers in Config, names in Strings.

enum Item { CANDY_BAR, CRISPS, ICED_COFFEE, ENERGY_DRINK, MINT_GUM, FORTUNE_COOKIE, LUCKY_PRETZEL }
## What the boosts do while they last (see DeskState): coffee doesn't drain; the pen doesn't
## shake; no new cheating starts; tests earn more points.
enum Boost { NO_DRAIN, STEADY_HAND, QUIET_CLASS, LUCKY }

## Per item: the boost it gives (-1: a snack, for the coffee meter).
const BOOSTS: Array[int] = [-1, -1, -1, Boost.NO_DRAIN, Boost.STEADY_HAND, Boost.QUIET_CLASS, Boost.LUCKY]


## Whether `item` is a boost (otherwise a snack).
static func is_boost(item: Item) -> bool:
	return BOOSTS[item] >= 0


static func price(item: Item) -> int:
	return Config.SNACK_PRICES[item]


## How much of the coffee meter a snack fills (0 for the boosts).
static func coffee(item: Item) -> float:
	return Config.SNACK_COFFEE[item]


## The boost an item gives (Boost), or -1 for a snack.
static func boost(item: Item) -> int:
	return BOOSTS[item]


## How long a boost from `item` lasts (seconds of play; 0 for a snack).
static func boost_seconds(item: Item) -> float:
	return Config.SNACK_BOOST_SECONDS[item]
