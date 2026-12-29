class_name Shop
## Everything coins can buy, in shelves. All of it is only for looks: nothing
## here may ever change how Plop moves or scores.
##
## Shelves share one wallet. A new shelf needs an entry in SHELVES, a list
## here, and a line in Plop.dress() or Fx.dress() to show it.

const SHELVES: Array[String] = ["hat", "flavour", "trail"]
const TITLES := {"hat": "Hats", "flavour": "Flavours", "trail": "Trails"}
## Coins for owning everything on a shelf. Paid once.
const FULL_SHELF := 250

## Body and stripe colours.
const FLAVOURS: Array[Dictionary] = [
	{"id": "none", "name": "Classic Custard", "price": 0, "body": "ffb829", "stripe": "ffdb6b"},
	{"id": "mint", "name": "Mint to Be", "price": 60, "body": "4fd6a0", "stripe": "c9ffe6"},
	{"id": "berry", "name": "Berry Nice", "price": 110, "body": "ff6fa3", "stripe": "ffd0e0"},
	{"id": "blue", "name": "Blueberry Hill", "price": 170, "body": "5a8dff", "stripe": "bcd4ff"},
	{"id": "choc", "name": "Choc Horror", "price": 230, "body": "b0713d", "stripe": "ffe3bd"},
	{"id": "grape", "name": "Grape Escape", "price": 310, "body": "a86bff", "stripe": "e6d1ff"},
	{"id": "melon", "name": "One in a Melon", "price": 400, "body": "5cc94a", "stripe": "ff7a86"},
	{"id": "vanilla", "name": "Plain Vanilla (Rare)", "price": 520, "body": "fff1d0", "stripe": "ffd77a"},
	{"id": "gold", "name": "Solid Gold-ish", "price": 1000, "body": "ffc61a", "stripe": "fffbd6"},
]

## The rainbow of "on a roll" always replaces the trail for as long as it lasts.
const TRAILS: Array[Dictionary] = [
	{"id": "none", "name": "No Trail", "price": 0, "colors": []},
	{"id": "crumbs", "name": "Crumb Trail", "price": 70, "colors": ["d9964a", "f2c98a", "a8662c"]},
	{"id": "sugar", "name": "Sugar Rush", "price": 140, "colors": ["ffffff", "ffe6f2", "e6f6ff"]},
	{"id": "bubble", "name": "Fizzy Pop", "price": 220, "colors": ["8fe3ff", "d6f7ff", "4fc9ff"]},
	{"id": "hearts", "name": "Pink Puff", "price": 320, "colors": ["ff4f8b", "ff9dc0", "ffd0e0"]},
	{"id": "slime", "name": "Lime Slime", "price": 430, "colors": ["b8ff6b", "62d98b", "3ecb6a"]},
	{"id": "fire", "name": "Hot Stuff", "price": 600, "colors": ["ffe14d", "ff8a1f", "ff3b52"]},
	{"id": "royal", "name": "Royal Glitter", "price": 850, "colors": ["ffd84d", "b07bff", "fff3b0"]},
]


static func items(shelf: String) -> Array[Dictionary]:
	match shelf:
		"flavour": return FLAVOURS
		"trail": return TRAILS
	return Hats.LIST


static func find(shelf: String, id: String) -> Dictionary:
	for item in items(shelf):
		if item.id == id:
			return item
	return items(shelf)[0]


## The cheapest thing still to buy on any shelf, or an empty dictionary.
static func next_goal() -> Dictionary:
	var best := {}
	for shelf in SHELVES:
		for item in items(shelf):
			if not SaveGame.owns(shelf, item.id) and (best.is_empty() or item.price < best.price):
				best = item
	return best
