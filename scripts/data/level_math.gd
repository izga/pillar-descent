class_name LevelMath
## The par sheet: every number that decides how hard a level is and what is in
## it. Explained in docs/level-math.md. Nothing here knows about geometry.
##
## Each layer is one "symbol" with a risk p: the chance that the clumsy test
## player ends the run there. A level is won with P = (1-p1)(1-p2)...(1-pn), so
## the costs c = -100 ln(1-p) simply add up. A level's budget is -100 ln(target).

enum Card { DROP, TURN, GATE, HURRY, SLIDE, ROOF, HOP, DOOR }

const NAMES := ["drop", "turn", "gate", "hurry", "slide", "roof", "hop", "door"]
## Level where a card appears for the first time.
const FIRST := [1, 1, 6, 14, 3, 5, 9, 12]
## Risk cost of a card at heat 0, 0.5 and 1. Measured with "-- calibrate".
## Cards that cost nothing are the rests between the risks.
const COST := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [6.6, 10.6, 12.2], [4.9, 7.0, 14.6], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [1.0, 1.0, 1.3], [0.0, 0.0, 0.0]]
## How often a card comes up before the budget has its say.
const WEIGHT := [26.0, 16.0, 16.0, 9.0, 12.0, 6.0, 9.0, 9.0]
const LEAD_BOOST := 4.0
## Cards that can give a level its character.
const LEADS := [Card.DROP, Card.SLIDE, Card.GATE, Card.HOP, Card.DOOR, Card.HURRY]
const LEAD_NAMES := {Card.DROP: "Free fall", Card.SLIDE: "Slides", Card.GATE: "Chilli gates", Card.HOP: "Jelly hops", Card.DOOR: "Biscuit doors", Card.HURRY: "Quick turns"}

## Five levels make one tooth: warm-up, normal, twist, peak, treat.
const WIN_START := [0.94, 0.88, 0.93, 0.80, 0.95]
const WIN_END := [0.66, 0.52, 0.59, 0.36, 0.74]
## Levels until about two thirds of the way from START to END.
const RISE := 16.0
const LENGTH := [1.0, 1.05, 0.9, 1.1, 0.95]
## Tries at dealing a level. The one closest to the budget is kept.
const DEALS := 24


## 0 at level 1, towards 1 without ever reaching it.
static func rise(id: int) -> float:
	return 1.0 - exp(-(id - 1) / RISE)


## The share of first tries the clumsy test player should win.
static func target_win(id: int) -> float:
	var step := (id - 1) % 5
	return lerpf(WIN_START[step], WIN_END[step], rise(id))


static func budget(id: int) -> float:
	return -100.0 * log(target_win(id))


## How tight gaps are and how wide spikes are, 0 to 1.
static func heat(id: int) -> float:
	return clampf(rise(id) * 0.8 + [-0.05, 0.05, 0.0, 0.2, -0.15][(id - 1) % 5], 0.0, 1.0)


static func cost(card: Card, at_heat: float) -> float:
	var half := 0 if at_heat < 0.5 else 1
	return lerpf(COST[card][half], COST[card][half + 1], at_heat * 2.0 - half)


static func predicted_win(cards: Array, at_heat: float) -> float:
	var total := 0.0
	for card: Card in cards:
		total += cost(card, at_heat)
	return exp(-total / 100.0)


## The card a level is about. A new card leads its first level. After that all
## leads are dealt from a shuffled bag, so neighbours never share one.
static func lead(id: int) -> Card:
	for card: Card in LEADS:
		if FIRST[card] == id and id > 1:
			return card
	if id == 1:
		return Card.DROP
	if id < 14:
		var known := LEADS.filter(func(card: Card) -> bool: return FIRST[card] < id)
		var before := lead(id - 1)
		known.erase(before)
		if known.is_empty():
			return Card.TURN
		return known[id % known.size()]
	var turn := id - 14
	var bag := _bag(turn / LEADS.size())
	return bag[turn % LEADS.size()]


static func _bag(number: int) -> Array:
	var bag := _shuffled(number)
	# Bag 0 starts with the card that is new in level 14.
	if number == 0:
		bag.erase(Card.HURRY)
		bag.push_front(Card.HURRY)
	# Compare middles only: the swap below never touches the last card.
	elif bag[0] == _shuffled(number - 1)[-1] or number == 1 and bag[0] == _bag(0)[-1]:
		var first: Card = bag[0]
		bag[0] = bag[1]
		bag[1] = first
	return bag


static func _shuffled(number: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(number * 6151 + 17)
	var bag := LEADS.duplicate()
	for i in range(bag.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: Card = bag[i]
		bag[i] = bag[j]
		bag[j] = kept
	return bag


## Deals many hands and keeps the one closest to the budget.
static func deal(id: int, rng: RandomNumberGenerator) -> Array:
	var count := maxi(10, roundi(lerpf(11.0, 27.0, rise(id)) * LENGTH[(id - 1) % 5]) + rng.randi_range(-1, 1))
	# Volatility: low spreads the risk evenly, high gives calm runs and spikes.
	var spread := rng.randf_range(1.5, 6.0)
	var best := []
	var best_error := INF
	for i in DEALS:
		var cards := _hand(id, count, spread, rng)
		var total := 0.0
		for card: Card in cards:
			total += cost(card, heat(id))
		var error := absf(total - budget(id)) + 4.0 * maxi(0, _wanted(id, count) - cards.count(lead(id)))
		if error < best_error:
			best_error = error
			best = cards
	return best


## The lead card must show up often enough to be noticed.
static func _wanted(id: int, count: int) -> int:
	return ceili(count * (0.35 if lead(id) in [Card.DROP, Card.TURN] else 0.22)) if id > 1 else 3


static func _hand(id: int, count: int, spread: float, rng: RandomNumberGenerator) -> Array:
	var cards := []
	var left := budget(id)
	for i in count:
		var need := left / (count - i)
		var weights := []
		var sum := 0.0
		for card: Card in Card.values():
			var weight := 0.0
			if id >= FIRST[card] and allowed(card, cards, i == count - 1):
				weight = WEIGHT[card] * (LEAD_BOOST if card == lead(id) else 1.0)
				weight *= exp(-pow((cost(card, heat(id)) - need) / spread, 2.0) / 2.0) + 0.02
			weights.append(weight)
			sum += weight
		var roll := rng.randf() * sum
		var picked: Card = Card.TURN
		for card: Card in Card.values():
			roll -= weights[card]
			if roll < 0.0:
				picked = card
				break
		cards.append(picked)
		left -= cost(picked, heat(id))
	return cards


## What may follow what. This is where pacing and fairness live.
static func allowed(card: Card, before: Array, last: bool) -> bool:
	if before.is_empty():
		return card in [Card.TURN, Card.DROP]
	var previous: Card = before[-1]
	# Plop can leave a roof on either side, so only cards that are safe
	# wherever he lands may follow.
	if previous == Card.ROOF:
		return card in [Card.TURN, Card.DOOR]
	match card:
		Card.HURRY:
			# He must see it coming, so a rest always comes first.
			return previous == Card.TURN and not last
		Card.SLIDE, Card.ROOF:
			return previous not in [Card.SLIDE, Card.HOP] and not last
		Card.HOP:
			return previous not in [Card.HOP, Card.HURRY] and not last
		Card.DROP:
			# At most four in a row. The fourth is where the rainbow starts.
			return before.slice(-4) != [Card.DROP, Card.DROP, Card.DROP, Card.DROP]
	return before.slice(-2) != [card, card]


## Share of each card in a hand. Used to compare neighbouring levels.
static func mix(cards: Array) -> Array:
	return Card.values().map(func(card: Card) -> float: return float(cards.count(card)) / cards.size())


## 0 for the same mix of cards, 1 for nothing in common.
static func difference(a: Array, b: Array) -> float:
	var one := mix(a)
	var two := mix(b)
	var sum := 0.0
	for i in one.size():
		sum += absf(one[i] - two[i])
	return sum / 2.0
