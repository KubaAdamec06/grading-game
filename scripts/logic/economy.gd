class_name Economy
extends RefCounted
## A simulated school year, for checking the upgrade prices against the pile (a balance tool:
## the price tests play it; the game itself doesn't): a good teacher
## grades the whole pile, buying the cheapest upgrade left whenever they can afford it.
## (Catching cheaters and the colleague's class are left out: extra points on top.)

## The pile index (0-based) of each test after which an upgrade was bought, in buying order.
## Every `mistake_every`-th test has one wrong mark (it breaks the streak); every
## `fast_every`-th is filed fast enough for the speed bonus. `price_scale`: the year length's prices.
static func purchase_points(pile_size: int, mistake_every: int, fast_every: int,
		price_scale: float = 1.0) -> Array[int]:
	var upgrades := Upgrades.new()
	upgrades.price_scale = price_scale
	var bought: Array[int] = []
	var points: int = 0
	var streak: int = 0
	for index in pile_size:
		var number: int = index + 1
		if mistake_every > 0 and number % mistake_every == 0:
			streak = 0
			points += Config.POINTS_PERFECT_TEST - Config.POINTS_PENALTY_WRONG_MARK
		else:
			streak += 1
			var fast: bool = fast_every > 0 and number % fast_every == 0
			points += upgrades.perfect_points(Config.POINTS_PERFECT_TEST, streak,
				0.0 if fast else Config.SPEED_BONUS_SECONDS * 2.0)
		while true:
			var cheapest: int = _cheapest(upgrades)
			if cheapest < 0 or upgrades.item_price(cheapest) > points:
				break
			points -= upgrades.item_price(cheapest)
			upgrades.buy_item(cheapest)
			bought.append(index)
	return bought


## The shop item that costs least right now (see Upgrades.all_items), or -1 when everything
## is owned.
static func _cheapest(upgrades: Upgrades) -> int:
	var best: int = -1
	for item in Upgrades.all_items():
		var price: int = upgrades.item_price(item)
		if price < 0:
			continue
		if best < 0 or price < upgrades.item_price(best):
			best = item
	return best
