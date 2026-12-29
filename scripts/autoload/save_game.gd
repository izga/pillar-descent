extends Node
## Autoload "SaveGame": progress and settings stored on the device.

const VERSION := 3

var path := "user://save.json"
var coins := 0
var highest_level := 1
## Level id (as text, because JSON keys are text) to best score and stars.
var best_scores := {}
var stars := {}
## Shelf name to the ids owned, and to the id in use. See shop.gd.
var owned := {"hat": ["none"], "flavour": ["none"], "trail": ["none"]}
var worn := {"hat": "none", "flavour": "none", "trail": "none"}
var full_shelves := []
var settings := {"sound": true, "music": true, "vibration": true}


func _ready() -> void:
	load_file()


func best_score(level_id: int) -> int:
	return int(best_scores.get(str(level_id), 0))


func best_stars(level_id: int) -> int:
	return int(stars.get(str(level_id), 0))


## Call only after a win. Returns true for a new best score.
func record_win(level_id: int, score: int, earned_coins: int, earned_stars := 1) -> bool:
	var is_best := score > best_score(level_id)
	if is_best:
		best_scores[str(level_id)] = score
	stars[str(level_id)] = maxi(best_stars(level_id), earned_stars)
	coins += earned_coins
	highest_level = maxi(highest_level, level_id + 1)
	save_file()
	return is_best


func owns(shelf: String, id: String) -> bool:
	return id in owned[shelf]


## Returns false if there are not enough coins.
func buy(shelf: String, id: String) -> bool:
	var price: int = Shop.find(shelf, id).price
	if owns(shelf, id) or coins < price:
		return false
	coins -= price
	owned[shelf].append(id)
	worn[shelf] = id
	save_file()
	return true


## Pays the bonus for a complete shelf, once. Returns true if it paid.
func claim_full_shelf(shelf: String) -> bool:
	if shelf in full_shelves or owned[shelf].size() < Shop.items(shelf).size():
		return false
	full_shelves.append(shelf)
	coins += Shop.FULL_SHELF
	save_file()
	return true


func wear(shelf: String, id: String) -> void:
	if owns(shelf, id):
		worn[shelf] = id
		save_file()


func set_setting(key: String, on: bool) -> void:
	settings[key] = on
	save_file()


func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or int(data.get("version", 0)) not in [1, 2, VERSION]:
		push_warning("Save file ignored: unreadable or from another version")
		return
	coins = int(data.get("coins", 0))
	highest_level = int(data.get("highest_level", 1))
	best_scores = data.get("best_scores", {})
	stars = data.get("stars", {})
	owned.merge(data.get("owned", {}), true)
	worn.merge(data.get("worn", {}), true)
	full_shelves = data.get("full_shelves", [])
	# Versions 1 and 2 only had hats.
	if data.has("hats"):
		owned.hat = data.hats
		worn.hat = data.get("hat", "none")
	settings.merge(data.get("settings", {}), true)


func save_file() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({
		"version": VERSION,
		"coins": coins,
		"highest_level": highest_level,
		"best_scores": best_scores,
		"stars": stars,
		"owned": owned,
		"worn": worn,
		"full_shelves": full_shelves,
		"settings": settings,
	}))
