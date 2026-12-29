class_name LevelRules
## Checks a level against the design rules. An empty result means it is valid.

const MIN_GAP := 45.0


static func check(level: LevelData) -> PackedStringArray:
	var problems := PackedStringArray()
	if level.layers.is_empty():
		problems.append("The level has no layers")
	for i in level.layers.size():
		for problem in _check_layer(level.layers[i]):
			problems.append("Layer %d: %s" % [i + 1, problem])
	return problems


static func _check_layer(layer: LayerData) -> PackedStringArray:
	var problems := PackedStringArray()
	var pieces := layer.pieces.duplicate()
	if pieces.is_empty():
		problems.append("no pieces")
		return problems
	pieces.sort_custom(func(a: PieceData, b: PieceData) -> bool: return a.start_degrees < b.start_degrees)

	# A biscuit counts as a way down, because it breaks.
	var has_gap := pieces.any(func(p: PieceData) -> bool: return p.type == PieceData.Type.CRUMBLE)
	var total := 0.0
	for piece: PieceData in pieces:
		total += piece.width_degrees
	if total > 360.01:
		problems.append("pieces cover %d degrees" % int(total))
	for i in pieces.size():
		var piece: PieceData = pieces[i]
		var next: PieceData = pieces[(i + 1) % pieces.size()]
		var next_start := next.start_degrees + (360.0 if i == pieces.size() - 1 else 0.0)
		var space := next_start - piece.start_degrees - piece.width_degrees
		if space < -0.01:
			problems.append("pieces overlap at %d degrees" % int(next.start_degrees))
		elif space > 0.01:
			has_gap = true
			if space < MIN_GAP:
				problems.append("gap of %d degrees is below %d" % [int(space), int(MIN_GAP)])
		else:
			# Joined pieces must meet at the same height, or the step becomes a
			# wall that shoves the ball sideways.
			var end_height := piece.surface_height(deg_to_rad(piece.width_degrees))
			if absf(end_height - next.surface_height(0.0)) > 0.01:
				problems.append("step between pieces at %d degrees" % int(next.start_degrees))
		if piece.type == PieceData.Type.SLOPE:
			if absf(piece.slope_degrees) < 10.0 or absf(piece.slope_degrees) > 20.0:
				problems.append("slope tilt must be 10 to 20 degrees")
			if piece.width_degrees < 60.0 or piece.width_degrees > 90.0:
				problems.append("slope width must be 60 to 90 degrees")
	if not has_gap:
		problems.append("no way down")
	return problems
