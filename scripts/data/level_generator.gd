class_name LevelGenerator
## Turns the cards dealt by LevelMath into pieces. The same number always gives
## the same level. bake_levels.gd saves the first levels as .tres files, which
## can then be edited by hand. Later levels are made while playing, without end.
##
## All angles here count from where Plop lands, in the direction of the way
## down. `side` turns that into degrees around the rod.

const FIRST_SLOPE: int = LevelMath.FIRST[LevelMath.Card.SLIDE]
const FIRST_HAZARD: int = LevelMath.FIRST[LevelMath.Card.GATE]
const FIRST_BOUNCE: int = LevelMath.FIRST[LevelMath.Card.HOP]
const FIRST_CRUMBLE: int = LevelMath.FIRST[LevelMath.Card.DOOR]
## Half of Plop's width, in degrees around the rod.
const PLOP := 11.0
const GAP := -1


static func make(id: int) -> LevelData:
	var before := LevelMath.deal(id - 1, _dice(id - 1, 0)) if id > 5 else []
	for attempt in 30:
		var rng := _dice(id, attempt)
		var cards := LevelMath.deal(id, rng)
		if not before.is_empty() and LevelMath.difference(cards, before) < 0.2:
			continue
		var level := build(id, cards, LevelMath.heat(id), rng)
		if LevelRules.check(level).is_empty():
			return level
	push_error("No valid level %d" % id)
	return build(id, [LevelMath.Card.TURN], 0.0, RandomNumberGenerator.new())


static func _dice(id: int, attempt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id * 7919 + attempt * 104729)
	return rng


static func build(id: int, cards: Array, heat: float, rng: RandomNumberGenerator) -> LevelData:
	var level := LevelData.new()
	level.id = id
	level.settled_limit = 5.0 if id <= 5 else 3.5
	level.progress_limit = 15.0 if id <= 5 else 11.0
	var landing := 0.0
	# Plop lands within this many degrees of `landing`, if he just falls.
	var loose := 0.0
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var chain := 0
	var flow := 0
	for card: LevelMath.Card in cards:
		var layer := LayerData.new()
		layer.card = LevelMath.NAMES[card]
		var result := _lay(layer, card, landing, side, loose, id, heat, rng)
		landing = fposmod(landing + side * result[0], 360.0)
		loose = result[1]
		level.layers.append(layer)
		if card == LevelMath.Card.DROP:
			chain += 1
			flow += mini(chain * RunScore.FLOW_STEP, RunScore.FLOW_MAX)
		else:
			chain = 0
			side = -side if rng.randf() < 0.55 else side
	var coins := 0
	for layer in level.layers:
		coins += layer.coin_degrees.size()
	var plain := cards.size() * RunScore.PER_LAYER + RunScore.COMPLETION
	level.star_2_score = _round5(plain + coins * 2.5 + flow * 0.45)
	level.star_3_score = _round5(plain + coins * 3.5 + flow * 0.9 + cards.size() * 2.0)
	return level


static func _round5(value: float) -> int:
	return roundi(value / 5.0) * 5


## Lays one card. Returns where Plop lands next and how far off he may be.
static func _lay(layer: LayerData, card: LevelMath.Card, landing: float, side: float, loose: float, id: int, heat: float, rng: RandomNumberGenerator) -> Array:
	var gap := roundf(lerpf(104.0, 66.0, heat))
	var spikes := roundf(lerpf(26.0, 38.0, heat))
	var spicy := id > FIRST_HAZARD
	# Nothing hot inside this distance: even a player who does nothing is safe.
	var safe := roundf(loose + PLOP + lerpf(16.0, 6.0, heat))
	var parts := []
	var coins := []
	var to := 0.0
	match card:
		LevelMath.Card.DROP:
			# Keep falling. Spikes behind the gap punish turning too far.
			to = roundf(rng.randf_range(12.0, lerpf(26.0, 40.0, heat)))
			parts = [[GAP, to - gap / 2.0, to + gap / 2.0]]
			if spicy and rng.randf() < 0.35 + 0.5 * heat:
				parts.append(_hot(to + gap / 2.0 + 12.0, spikes))
			coins = [to]
		LevelMath.Card.TURN:
			# A rest. The far wall of the gap is free of spikes on purpose.
			to = roundf(gap / 2.0 + rng.randf_range(24.0, lerpf(44.0, 90.0, heat)))
			parts = [[GAP, to - gap / 2.0, to + gap / 2.0]]
			coins = [to * 0.4, to * 0.7, to]
		LevelMath.Card.GATE:
			# The short way is spiked. The coins show the long way.
			to = roundf(rng.randf_range(188.0, lerpf(200.0, 222.0, heat)))
			parts = [[GAP, to - gap / 2.0, to + gap / 2.0]]
			var near := maxf(safe, rng.randf_range(safe, 360.0 - to - gap / 2.0 - spikes - 6.0))
			parts.append([PieceData.Type.HAZARD, -near - spikes, -near])
			coins = [to * 0.35, to * 0.55, to * 0.75, to]
		LevelMath.Card.HURRY:
			# Spikes under the hole above: turn before he lands. The coin shows where.
			to = roundf(gap / 2.0 + rng.randf_range(24.0, 40.0))
			parts = [[GAP, to - gap / 2.0, to + gap / 2.0]]
			var edge := roundf(lerpf(0.0, 14.0, heat))
			parts.append([PieceData.Type.HAZARD, edge - spikes - 12.0, edge])
			coins = [to]
		LevelMath.Card.SLIDE:
			# Shortcut: the slope does the turning, the spikes wait past the gap.
			var tilt := float(rng.randi_range(12, 18))
			var open := minf(gap, 90.0)
			parts = [[PieceData.Type.SLOPE, -50.0, 40.0, tilt], [GAP, 40.0, 40.0 + open], [GAP, -104.0, -50.0]]
			if spicy and rng.randf() < 0.3 + 0.6 * heat:
				parts.append(_hot(40.0 + open + 10.0, spikes))
			to = 40.0 + open / 2.0
			coins = [20.0, 40.0 + open * 0.5]
			loose = open / 2.0 - PLOP
			_ring(layer, parts, landing, side)
			_coins(layer, coins, landing, side)
			return [to, loose]
		LevelMath.Card.ROOF:
			# A choice: coins on the side with spikes, nothing on the calm side.
			var tilt := float(rng.randi_range(12, 17))
			parts = [[PieceData.Type.SLOPE, -62.0, 0.0, -tilt], [PieceData.Type.SLOPE, 0.0, 62.0, tilt], [GAP, 62.0, 130.0], [GAP, -130.0, -62.0]]
			if spicy:
				parts.append(_hot(140.0, spikes))
			_ring(layer, parts, landing, side)
			_coins(layer, [30.0, 80.0, 96.0], landing, side)
			return [96.0, 24.0]
		LevelMath.Card.HOP:
			# Spikes on both sides. Jelly is the only way over them.
			var jelly := lerpf(52.0, 40.0, heat)
			var wall := roundf(lerpf(30.0, 46.0, heat))
			parts = [[PieceData.Type.BOUNCE, safe - jelly, safe], [PieceData.Type.HAZARD, safe, safe + wall], [PieceData.Type.HAZARD, -safe - wall - 6.0, -safe - 6.0]]
			var start := roundf(safe + wall + lerpf(26.0, 36.0, heat))
			var open := minf(gap, 90.0)
			parts.append([GAP, start, start + open])
			to = start + open / 2.0
			coins = [to - open / 2.0 - 8.0, to]
			gap = open
		LevelMath.Card.DOOR:
			# No gap at all. The biscuit is the way down.
			var wide := roundf(lerpf(72.0, 56.0, heat))
			# One in three lies under Plop, so a chain can crunch straight on.
			to = 0.0 if rng.randf() < 0.33 else roundf(rng.randf_range(60.0, lerpf(80.0, 140.0, heat)))
			parts = [[PieceData.Type.CRUMBLE, to - wide / 2.0, to + wide / 2.0]]
			if spicy and to > 0.0:
				parts.append(_hot(to + wide / 2.0 + 12.0, spikes))
			coins = [to * 0.5, to] if to > 0.0 else []
			gap = wide
	_ring(layer, parts, landing, side)
	_coins(layer, coins, landing, side)
	return [to, gap / 2.0 - PLOP]


static func _hot(from: float, width: float) -> Array:
	return [PieceData.Type.HAZARD, from, from + width]


static func _coins(layer: LayerData, at: Array, landing: float, side: float) -> void:
	for place: float in at:
		layer.coin_degrees.append(fposmod(roundf(landing + side * place), 360.0))


## Fills everything between the parts with plain cake.
static func _ring(layer: LayerData, parts: Array, landing: float, side: float) -> void:
	for part: Array in parts:
		part[1] = roundf(part[1])
		part[2] = roundf(part[2])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return fposmod(a[1], 360.0) < fposmod(b[1], 360.0))
	landing = roundf(landing)
	for i in parts.size():
		var part: Array = parts[i]
		if part[0] != GAP:
			_piece(layer, part[0], part[1], part[2], landing, side, part[3] if part.size() > 3 else 0.0)
		var next: float = parts[(i + 1) % parts.size()][1]
		var space := fposmod(next - part[2], 360.0)
		if parts.size() == 1:
			space = 360.0 - (part[2] - part[1])
		if space > 0.5:
			# Long arcs are split: a piece holds at most 315 degrees.
			var half := roundf(space / 2.0) if space > 180.0 else space
			_piece(layer, PieceData.Type.PLATFORM, part[2], part[2] + half, landing, side)
			if half < space:
				_piece(layer, PieceData.Type.PLATFORM, part[2] + half, part[2] + space, landing, side)


static func _piece(layer: LayerData, type: PieceData.Type, from: float, to: float, landing: float, side: float, tilt := 0.0) -> void:
	var start := landing + from if side > 0.0 else landing - to
	layer.pieces.append(PieceData.make(type, start, to - from, tilt * side))
