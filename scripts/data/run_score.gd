class_name RunScore
extends RefCounted
## Score for a single run.

const PER_LAYER := 10
const PER_COIN := 5
const COMPLETION := 100
const FLOW_STEP := 10
const FLOW_MAX := 50
const TRICK := 25
const CLOSE_CALL := 15
const SMOOTH_SLIDE := 10
## Clean layers in a row before Plop is on a roll and coins count double.
const FEVER_AT := 4

var total := 0
var coins := 0
var best_flow := 0
var _clean_layers := 0


## `clean` means the ball touched nothing since the previous layer.
## Returns the flow bonus.
func add_layer(clean: bool) -> int:
	total += PER_LAYER
	_clean_layers = _clean_layers + 1 if clean else 0
	best_flow = maxi(best_flow, _clean_layers)
	if _clean_layers < 2:
		return 0
	var bonus := mini((_clean_layers - 1) * FLOW_STEP, FLOW_MAX)
	total += bonus
	return bonus


func flow() -> int:
	return _clean_layers


func on_a_roll() -> bool:
	return _clean_layers >= FEVER_AT


## The ball touched something, so the chain is over.
func break_flow() -> void:
	_clean_layers = 0


func add_coin() -> void:
	coins += 2 if on_a_roll() else 1
	total += PER_COIN


func add_trick() -> void:
	total += TRICK


func add_close_call() -> void:
	total += CLOSE_CALL


func add_slide() -> void:
	total += SMOOTH_SLIDE


func add_completion() -> void:
	total += COMPLETION


func stars(level: LevelData) -> int:
	if total >= level.star_3_score:
		return 3
	return 2 if total >= level.star_2_score else 1
