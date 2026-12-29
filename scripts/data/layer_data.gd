class_name LayerData
extends Resource
## One ring of pieces. Any angle not covered by a piece is a gap.

## Name of the card this layer was made from. See level_math.gd.
@export var card := ""
@export var pieces: Array[PieceData] = []
## Angle of each coin, in degrees.
@export var coin_degrees: Array[float] = []
