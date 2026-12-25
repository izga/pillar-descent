extends Node3D
## Runs the game: prepare a level, drop the ball, then show Win or Fail.

enum State { READY, RUNNING, FINISHED }

## Seconds before the ball drops by itself. A drag drops it sooner.
@export var drop_delay := 1.0

var state := State.READY
var level: LevelData
var score: RunScore

var _drop_timer := 0.0

@onready var rod: Rod = $Rod
@onready var ball: Ball = $Ball
@onready var base: StaticBody3D = $Base
@onready var camera: FollowCamera = $FollowCamera
@onready var loader: LevelLoader = $LevelLoader
@onready var hud: Hud = $HUD


func _ready() -> void:
	rod.drag_started.connect(_on_drag_started)
	rod.coin_collected.connect(_on_coin_collected)
	ball.layer_cleared.connect(_on_layer_cleared)
	ball.base_reached.connect(_on_base_reached)
	ball.run_failed.connect(_on_run_failed)
	ball.stuck_warning.connect(hud.show_stuck_warning)
	ball.stuck_cleared.connect(hud.hide_stuck_warning)
	hud.retry_pressed.connect(func() -> void: start_level(level.id))
	hud.next_pressed.connect(func() -> void: start_level(level.id + 1 if loader.has_level(level.id + 1) else 1))
	hud.follow(ball)
	start_level(SaveGame.highest_level if loader.has_level(SaveGame.highest_level) else 1)


func start_level(id: int) -> void:
	level = loader.load_level(id)
	score = RunScore.new()
	rod.build(level)
	rod.input_enabled = true
	base.position.y = RodSpec.layer_y(level.layers.size())
	base.reset_physics_interpolation()
	ball.prepare(rod, level)
	camera.snap()
	hud.start_level(level, SaveGame.best_score(id))
	_drop_timer = drop_delay
	state = State.READY


func _physics_process(delta: float) -> void:
	if state == State.READY:
		_drop_timer -= delta
		if _drop_timer <= 0.0:
			_drop_ball()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		start_level(level.id)


func _drop_ball() -> void:
	state = State.RUNNING
	ball.release()


func _on_drag_started() -> void:
	hud.hide_tutorial()
	if state == State.READY:
		_drop_ball()


func _on_coin_collected() -> void:
	if state == State.RUNNING:
		score.add_coin()
		hud.show_score(score)


func _on_layer_cleared(index: int, clean: bool) -> void:
	score.add_layer(clean)
	hud.show_score(score)
	hud.show_progress(index + 1)


func _on_base_reached() -> void:
	state = State.FINISHED
	rod.stop_input()
	score.add_completion()
	hud.show_score(score)
	var is_best := SaveGame.record_win(level.id, score.total, score.coins)
	hud.show_win(score.total, score.stars(level), SaveGame.best_score(level.id), is_best)


func _on_run_failed(reason: Ball.FailReason) -> void:
	state = State.FINISHED
	rod.stop_input()
	hud.show_fail(reason, ball.next_layer, level.layers.size())
