class_name LevelGenerator
## Designs a level from its number. The same number always gives the same level.
## scripts/tools/bake_levels.gd saves the first levels as .tres files, which can
## then be edited by hand. Later levels are made while playing, without end.

const FIRST_SLOPE := 3
const FIRST_HAZARD := 6
const FIRST_BOUNCE := 9
const FIRST_CRUMBLE := 12


static func make(id: int) -> LevelData:
	for attempt in 60:
		var level := _attempt(id, attempt)
		if LevelRules.check(level).is_empty():
			return level
	push_error("No valid level %d" % id)
	return _attempt(1, 0)


static func _attempt(id: int, attempt: int) -> LevelData:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id * 7919 + attempt * 104729)
	var hard := clampf((id - 1) / 29.0, 0.0, 1.0)
	var breather := id >= 10 and id % 5 == 0
	if breather:
		hard *= 0.5

	var level := LevelData.new()
	level.id = id
	level.settled_limit = 5.0 if id <= 5 else 3.5
	level.progress_limit = 15.0 if id <= 5 else 11.0
	var count := roundi(lerpf(10.0, 34.0, pow(hard, 0.8))) + rng.randi_range(0, 2)
	var gap := lerpf(110.0, 72.0, hard)

	# Rod angle under the ball if it fell straight through the gap above.
	var landing := 0.0
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var chain := 0
	var since_slope := 2
	var special := 0
	# What a player gets for falling straight through every shaft.
	var flow_bonus := 0
	var run := 0
	# The other place Plop can land after a roof. NAN when there is only one.
	var other := NAN
	for i in count:
		var layer := LayerData.new()
		var last := i == count - 1
		if chain == 0 and i > 1 and rng.randf() < (0.5 if breather or id == 1 else 0.27):
			chain = rng.randi_range(2, 4)
		if chain > 0:
			chain -= 1
			run += 1
			flow_bonus += mini(run * RunScore.FLOW_STEP, RunScore.FLOW_MAX)
			# A shaft: the next gaps are close enough to fall straight through.
			landing = _shaft(layer, landing + side * rng.randf_range(12.0, 40.0), gap, id, hard, rng, landing)
			since_slope += 1
			if chain == 0:
				run = 0
				side = -side if rng.randf() < 0.6 else side
		elif id >= FIRST_SLOPE and since_slope >= 1 and not last and rng.randf() < (0.9 if id == FIRST_SLOPE else 0.4):
			landing = _slope(layer, landing, gap, side, rng)
			since_slope = 0
			side = -side if rng.randf() < 0.5 else side
		else:
			since_slope += 1
			special += 1
			var turn := rng.randf_range(70.0, lerpf(105.0, 165.0, hard))
			landing = _plain(layer, landing, landing + side * turn, gap, id, hard, special, rng)
			side = -side if rng.randf() < 0.55 else side
		if not is_nan(other):
			_clear_spikes(layer, other)
		var slopes := layer.pieces.filter(func(piece: PieceData) -> bool: return piece.type == PieceData.Type.SLOPE)
		other = 2.0 * slopes[1].start_degrees - landing if slopes.size() == 2 else NAN
		level.layers.append(layer)

	var coins := 0
	for layer in level.layers:
		coins += layer.coin_degrees.size()
	var plain_score := count * RunScore.PER_LAYER + RunScore.COMPLETION
	level.star_2_score = _round5(plain_score + coins * 2.5 + flow_bonus * 0.45)
	level.star_3_score = _round5(plain_score + coins * 3.5 + flow_bonus * 0.9 + count * 2.0)
	return level


static func _round5(value: float) -> int:
	return roundi(value / 5.0) * 5


## One platform with a gap, plus at most one special piece where the ball lands.
static func _plain(layer: LayerData, landing: float, center: float, gap: float, id: int, hard: float, special: int, rng: RandomNumberGenerator) -> float:
	var start := center + gap / 2.0
	var width := 360.0 - gap
	# Everything below is measured from the start of the platform.
	var land := fposmod(landing - start, 360.0)
	var cuts: Array[Array] = []
	var roll := rng.randf()
	if id >= FIRST_CRUMBLE and land > 40.0 and land < width - 40.0 and (roll < 0.22 or id == FIRST_CRUMBLE and special % 2 == 0):
		cuts.append([PieceData.Type.CRUMBLE, land - 36.0, 72.0])
	elif id >= FIRST_BOUNCE and land > 34.0 and land < width - 34.0 and (roll < 0.45 or id == FIRST_BOUNCE and special % 2 == 0):
		cuts.append([PieceData.Type.BOUNCE, land - 24.0, 48.0])

	if id >= FIRST_HAZARD and rng.randf() < lerpf(0.5, 0.92, hard):
		# Spikes go on one side only, so the other way round is always safe.
		var short_side := land < width - land
		var on_left := not short_side if rng.randf() > hard * 0.45 else short_side
		var low := 14.0 if on_left else land + 52.0
		var high := land - 52.0 if on_left else width - 14.0
		var spikes := lerpf(26.0, 40.0, hard)
		if high - low > spikes:
			var at := low if on_left else high - spikes
			if rng.randf() < 0.5:
				at = rng.randf_range(low, high - spikes)
			cuts.append([PieceData.Type.HAZARD, at, spikes])
	_cut(layer, start, width, cuts)

	# Coins line the shorter safe way to the gap.
	if rng.randf() < 0.75:
		var way := angle_difference(deg_to_rad(landing), deg_to_rad(center))
		for part: float in [0.4, 0.7, 1.0]:
			var at := landing + rad_to_deg(way) * part
			if not _is_spiky(layer, at):
				layer.coin_degrees.append(fposmod(roundf(at), 360.0))
	return center


static func _shaft(layer: LayerData, center: float, gap: float, id: int, hard: float, rng: RandomNumberGenerator, landing: float) -> float:
	var start := center + gap / 2.0
	var width := 360.0 - gap
	var cuts: Array[Array] = []
	if id >= FIRST_HAZARD + 1 and rng.randf() < lerpf(0.3, 0.7, hard):
		# On the far side of the turn: a careless swipe goes too far.
		var ahead := angle_difference(deg_to_rad(landing), deg_to_rad(center)) > 0.0
		cuts.append([PieceData.Type.HAZARD, 14.0 if ahead else width - 14.0 - 28.0, 28.0])
	_cut(layer, start, width, cuts)
	layer.coin_degrees.append(fposmod(roundf(center), 360.0))
	return center


## A slide under the landing spot that carries the ball to the gap, or a roof
## with a way down on both sides.
static func _slope(layer: LayerData, landing: float, gap: float, side: float, rng: RandomNumberGenerator) -> float:
	var tilt := float(rng.randi_range(12, 17))
	if rng.randf() < 0.3:
		var half := 62.0
		var opening := 68.0
		layer.pieces.append(PieceData.make(PieceData.Type.SLOPE, landing - half, half, -tilt))
		layer.pieces.append(PieceData.make(PieceData.Type.SLOPE, landing, half, tilt))
		layer.pieces.append(PieceData.make(PieceData.Type.PLATFORM, landing + half + opening, 360.0 - 2.0 * (half + opening)))
		for s: float in [-1.0, 1.0]:
			layer.coin_degrees.append(fposmod(roundf(landing + s * (half + 28.0)), 360.0))
		return landing + side * (half + opening / 2.0)
	var width := 80.0
	var opening := minf(gap, 90.0)
	var behind := 55.0
	var rest := 360.0 - width - opening - behind
	if side > 0.0:
		var start := landing - 42.0
		layer.pieces.append(PieceData.make(PieceData.Type.SLOPE, start, width, tilt))
		layer.pieces.append(PieceData.make(PieceData.Type.PLATFORM, start + width + opening, rest))
	else:
		var start := landing - width + 42.0
		layer.pieces.append(PieceData.make(PieceData.Type.SLOPE, start, width, -tilt))
		layer.pieces.append(PieceData.make(PieceData.Type.PLATFORM, start + width + behind, rest))
	var center := landing + side * (width - 42.0 + opening / 2.0)
	for part: float in [0.55, 1.0]:
		var at := lerpf(landing, center - side * 12.0, part)
		if part == 1.0:
			layer.coin_degrees.append(fposmod(roundf(at), 360.0))
	return center


## Splits one platform around the special pieces.
static func _cut(layer: LayerData, start: float, width: float, cuts: Array[Array]) -> void:
	cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	start = roundf(start)
	width = roundf(width)
	var at := 0.0
	for cut in cuts:
		var from := roundf(cut[1])
		if from - at > 0.0:
			layer.pieces.append(PieceData.make(PieceData.Type.PLATFORM, start + at, from - at))
		layer.pieces.append(PieceData.make(cut[0], start + from, cut[2]))
		at = from + roundf(cut[2])
	if width - at > 0.0:
		layer.pieces.append(PieceData.make(PieceData.Type.PLATFORM, start + at, width - at))


## Turns spikes near `degrees` into plain cake.
static func _clear_spikes(layer: LayerData, degrees: float) -> void:
	for piece in layer.pieces:
		if piece.type == PieceData.Type.HAZARD:
			var middle := piece.start_degrees + piece.width_degrees / 2.0
			if absf(rad_to_deg(angle_difference(deg_to_rad(middle), deg_to_rad(degrees)))) < piece.width_degrees / 2.0 + 45.0:
				piece.type = PieceData.Type.PLATFORM


static func _is_spiky(layer: LayerData, degrees: float) -> bool:
	for piece in layer.pieces:
		if piece.type == PieceData.Type.HAZARD:
			var offset := fposmod(degrees - piece.start_degrees + 12.0, 360.0)
			if offset < piece.width_degrees + 24.0:
				return true
	return false
