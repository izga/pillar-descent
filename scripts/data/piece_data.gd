class_name PieceData
extends Resource
## One piece of a layer. Angles are in degrees around the rod: 0 faces the
## camera when a level starts, and positive angles go to the right.

## PLATFORM cake, SLOPE slide, HAZARD chilli spikes, BOUNCE jelly, CRUMBLE biscuit.
enum Type { PLATFORM, SLOPE, HAZARD, BOUNCE, CRUMBLE }

@export var type := Type.PLATFORM
@export_range(0.0, 360.0, 1.0) var start_degrees := 0.0
@export_range(1.0, 315.0, 1.0) var width_degrees := 90.0
## Slopes only. Positive rolls the ball to the right, negative to the left.
@export_range(-20.0, 20.0, 0.5) var slope_degrees := 0.0


static func make(piece_type: Type, start: float, width: float, slope := 0.0) -> PieceData:
	var piece := PieceData.new()
	piece.type = piece_type
	piece.start_degrees = fposmod(roundf(start), 360.0)
	piece.width_degrees = roundf(width)
	piece.slope_degrees = slope
	return piece


## Height of the top surface above the layer, `offset` radians from the start.
## The low end of a slope is level with a platform; the high end is raised.
func surface_height(offset: float) -> float:
	if type != Type.SLOPE:
		return 0.0
	var run := offset
	if slope_degrees > 0.0:
		run = deg_to_rad(width_degrees) - offset
	return tan(deg_to_rad(absf(slope_degrees))) * RodSpec.LANE_RADIUS * run
