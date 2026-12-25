extends Node
## Autoload "SaveGame": progress stored on the device.

const VERSION := 1

var path := "user://save.json"
var coins := 0
var highest_level := 1
## Level id (as text, because JSON keys are text) to best score.
var best_scores := {}


func _ready() -> void:
	load_file()


func best_score(level_id: int) -> int:
	return int(best_scores.get(str(level_id), 0))


## Call only after a win. Returns true for a new best score.
func record_win(level_id: int, score: int, earned_coins: int) -> bool:
	var is_best := score > best_score(level_id)
	if is_best:
		best_scores[str(level_id)] = score
	coins += earned_coins
	highest_level = maxi(highest_level, level_id + 1)
	_save_file()
	return is_best


func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or int(data.get("version", 0)) != VERSION:
		push_warning("Save file ignored: unreadable or from another version")
		return
	coins = int(data.get("coins", 0))
	highest_level = int(data.get("highest_level", 1))
	best_scores = data.get("best_scores", {})


func _save_file() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({
		"version": VERSION,
		"coins": coins,
		"highest_level": highest_level,
		"best_scores": best_scores,
	}))
