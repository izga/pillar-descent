class_name LevelData
extends Resource
## A complete rod. Edit the .tres files in res://levels in the Inspector.

@export var id := 1
## Seconds the ball may rest on a piece before the run fails.
@export var settled_limit := 3.0
## Seconds the ball may go without clearing a new layer before the run fails.
@export var progress_limit := 10.0
@export var star_2_score := 0
@export var star_3_score := 0
## Top to bottom.
@export var layers: Array[LayerData] = []
