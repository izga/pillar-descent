class_name RunScore
extends RefCounted
## Score for a single run.

const PER_LAYER := 10
const PER_COIN := 5
const COMPLETION := 100
const FLOW_STEP := 10
const FLOW_MAX := 50

var total := 0
var coins := 0
var _clean_layers := 0


## `clean` means the ball touched nothing since the previous layer.
func add_layer(clean: bool) -> void:
	total += PER_LAYER
	_clean_layers = _clean_layers + 1 if clean else 0
	if _clean_layers >= 2:
		total += mini((_clean_layers - 1) * FLOW_STEP, FLOW_MAX)


func add_coin() -> void:
	coins += 1
	total += PER_COIN


func add_completion() -> void:
	total += COMPLETION


func stars(level: LevelData) -> int:
	if total >= level.star_3_score:
		return 3
	return 2 if total >= level.star_2_score else 1
