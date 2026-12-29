extends Node3D
## Runs the game: home, prepare a level, drop Plop, then show Win or Fail.
## Game rules live in ball.gd. This script turns their signals into score,
## sound, particles and jokes.

enum State { HOME, READY, RUNNING, FINISHED }

## Seconds before Plop drops by himself. A drag drops him sooner.
@export var drop_delay := 1.0

var state := State.READY
var level: LevelData
var score: RunScore
## Failed tries on this level in a row.
var tries := 0

var _drop_timer := 0.0
var _coin_step := 0
var _coin_time := 0.0
var _last_line := -10.0
var _was_dizzy := false
var _switching := false

@onready var rod: Rod = $Rod
@onready var ball: Ball = $Ball
@onready var base: StaticBody3D = $Base
@onready var cake: BaseCake = $Base/Cake
@onready var camera: FollowCamera = $FollowCamera
@onready var loader: LevelLoader = $LevelLoader
@onready var scenery: Scenery = $Scenery
@onready var fx: Fx = $Fx
@onready var hud: Hud = $HUD


func _ready() -> void:
	rod.drag_started.connect(_on_drag_started)
	rod.coin_collected.connect(_on_coin_collected)
	rod.piece_broken.connect(_on_piece_broken)
	ball.layer_cleared.connect(_on_layer_cleared)
	ball.landed.connect(_on_landed)
	ball.bounced.connect(_on_bounced)
	ball.trick.connect(_on_trick)
	ball.close_call.connect(_on_close_call)
	ball.slid.connect(_on_slid)
	ball.base_reached.connect(_on_base_reached)
	ball.run_failed.connect(_on_run_failed)
	ball.stuck_warning.connect(_on_stuck_warning)
	ball.stuck_cleared.connect(hud.hide_stuck_warning)
	hud.retry_pressed.connect(func() -> void: go_to(level.id))
	hud.next_pressed.connect(func() -> void: go_to(level.id + 1))
	hud.level_picked.connect(func(id: int) -> void: go_to(id))
	hud.home_pressed.connect(func() -> void: go_to(SaveGame.highest_level, true))
	hud.play_pressed.connect(_leave_home)
	hud.wardrobe_toggled.connect(func(open: bool) -> void: camera.closeup = 1.0 if open else 0.25)
	hud.item_shown.connect(ball.plop.dress)
	hud.item_shown.connect(fx.dress)
	hud.follow(ball)
	start_level(SaveGame.highest_level)
	show_home()


## Changes level behind a wipe.
func go_to(id: int, home := false) -> void:
	if _switching:
		return
	_switching = true
	await hud.close_wipe()
	start_level(id)
	if home:
		show_home()
	_switching = false
	hud.open_wipe()


func show_home() -> void:
	state = State.HOME
	camera.closeup = 0.25
	hud.show_home()


func start_level(id: int) -> void:
	Engine.time_scale = 1.0
	if level == null or level.id != id:
		tries = 0
	level = loader.load_level(id)
	score = RunScore.new()
	var theme := TowerTheme.for_level(id)
	scenery.set_theme(theme)
	cake.set_theme(theme)
	rod.build(level)
	rod.input_enabled = true
	base.position.y = RodSpec.layer_y(level.layers.size())
	base.reset_physics_interpolation()
	ball.prepare(rod, level)
	camera.closeup = 0.0
	camera.drop = 0.0
	camera.snap()
	hud.start_level(level, SaveGame.best_score(id))
	_set_roll(false)
	_drop_timer = drop_delay if tries == 0 else drop_delay * 0.5
	_coin_step = 0
	state = State.READY


func _process(delta: float) -> void:
	_coin_time -= delta
	fx.follow(ball.plop.global_position)
	var dizzy := ball.plop.mood == Plop.Mood.DIZZY
	if dizzy and not _was_dizzy and state == State.RUNNING:
		_talk(Lines.DIZZY, "uhoh")
	_was_dizzy = dizzy


func _physics_process(delta: float) -> void:
	if state == State.READY:
		_drop_timer -= delta
		if _drop_timer <= 0.0:
			_drop_ball()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		start_level(level.id)


func _leave_home() -> void:
	if state != State.HOME:
		return
	state = State.READY
	camera.closeup = 0.0
	hud.hide_home()
	_drop_ball()


func _drop_ball() -> void:
	state = State.RUNNING
	_announce()
	ball.release()
	Sound.say("whee")
	hud.say(Lines.pick(Lines.FALL))


func _announce() -> void:
	if tries > 0:
		return
	if Lines.NEW_PIECES.has(level.id):
		hud.announce(Lines.NEW_PIECES[level.id][0], Lines.NEW_PIECES[level.id][1])
	elif level.id % TowerTheme.LEVELS_PER_THEME == 1 and level.id > 1:
		hud.announce(TowerTheme.for_level(level.id).name, "A new place to fall down")


func _on_drag_started() -> void:
	if state == State.HOME:
		_leave_home()
	hud.hide_tutorial()
	if state == State.READY:
		_drop_ball()


## Speaks at most once every few seconds, so the jokes stay fresh.
func _talk(lines: Array, voice := "", chance := 1.0, pause := 2.6) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if randf() > chance or now - _last_line < pause:
		return
	_last_line = now
	hud.say(Lines.pick(lines))
	if voice != "":
		Sound.say(voice)


func _on_coin_collected(at: Vector3) -> void:
	if state != State.RUNNING:
		return
	score.add_coin()
	_coin_step = _coin_step + 1 if _coin_time > 0.0 else 0
	_coin_time = 1.2
	Sound.play("coin", 1.0 + 0.06 * mini(_coin_step, 8), -5.0)
	fx.crumbs(at, ["ffd84d", "fff3b0"], 7, 2.4, 0.045)
	hud.show_score(score)


func _on_layer_cleared(index: int, clean: bool) -> void:
	var bonus := score.add_layer(clean)
	var flow := score.flow()
	if bonus > 0:
		Sound.play_step(flow - 1)
		Sound.buzz(15)
		var word: String = "On a roll!" if flow == RunScore.FEVER_AT else Lines.FLOW[clampi(flow - 2, 0, Lines.FLOW.size() - 1)]
		hud.popup(ball.global_position, "%s +%d" % [word, bonus], Color(Candy.SPRINKLES[(flow - 2) % 4]).lerp(Color.WHITE, 0.25), 1.0 + minf(flow, 6) * 0.09)
	else:
		Sound.play("whoosh", randf_range(0.9, 1.2), -12.0)
	_set_roll(score.on_a_roll())
	hud.show_score(score)
	hud.show_progress(index + 1)
	if index == level.layers.size() - 1:
		# The last fall is worth watching.
		Engine.time_scale = 0.65
		Sound.say("whee")


func _set_roll(on: bool) -> void:
	if on and not ball.plop.on_a_roll:
		Sound.play("fever", 1.0, -4.0)
	ball.plop.on_a_roll = on
	fx.set_trail(on)
	hud.set_roll(on)
	Sound.set_groove(on)


func _on_landed(speed: float, type: PieceData.Type) -> void:
	ball.plop.squash(speed)
	if type == PieceData.Type.CRUMBLE:
		Sound.play("crunch", 1.3, -8.0)
		_talk(Lines.CRUMBLE, "uhoh", 0.8)
		return
	score.break_flow()
	_set_roll(false)
	if type == PieceData.Type.BOUNCE:
		return
	Sound.play("land", randf_range(0.9, 1.15), -4.0)
	Sound.buzz(8)
	var foot := ball.global_position + Vector3.DOWN * 0.25
	fx.crumbs(foot, TowerTheme.for_level(level.id).icing, 6, 1.6, 0.05)
	if speed > 2.5:
		_talk(Lines.LAND, "oof", 0.35)


func _on_bounced() -> void:
	Sound.play("boing", randf_range(0.9, 1.15), -4.0)
	Sound.buzz(12)
	_talk(Lines.BOUNCE, "ooh", 0.5)


func _on_trick() -> void:
	score.add_trick()
	hud.popup(ball.global_position, "Boing-through! +%d" % RunScore.TRICK, Color("b8ff6b"))
	Sound.play("star", 1.2, -4.0)


func _on_close_call() -> void:
	score.add_close_call()
	hud.popup(ball.global_position + Vector3.UP * 0.5, "Close one! +%d" % RunScore.CLOSE_CALL, Color("ff8d7a"))
	ball.plop.scare()
	_talk(Lines.CLOSE, "uhoh", 0.6)


func _on_slid() -> void:
	score.add_slide()
	hud.popup(ball.global_position, "Smooth slide! +%d" % RunScore.SMOOTH_SLIDE, Color("8fe3ff"))
	Sound.play("whoosh", 1.4, -6.0)
	hud.show_score(score)


func _on_piece_broken(at: Vector3) -> void:
	Sound.play("crunch", 1.0, -1.0)
	Sound.buzz(20)
	fx.crumbs(at, ["d9964a", "a8662c", "4a2415"], 22, 3.0, 0.1)


func _on_stuck_warning(time_left: float) -> void:
	hud.show_stuck_warning(time_left)
	_talk(Lines.SLEEPY, "yawn", 1.0, 3.5)


func _on_base_reached() -> void:
	state = State.FINISHED
	Engine.time_scale = 1.0
	rod.stop_input()
	camera.drop = 1.5
	score.add_completion()
	hud.show_score(score)
	tries = 0
	var stars := score.stars(level)
	var before := SaveGame.coins
	var is_best := SaveGame.record_win(level.id, score.total, score.coins + stars * 5, stars)
	_set_roll(false)
	ball.plop.squash(6.0)
	ball.plop.end(Plop.Mood.JOY)
	cake.wobble()
	cake.toss_cherry(ball.plop)
	camera.shake(0.6)
	fx.confetti(ball.global_position)
	fx.crumbs(ball.global_position, ["fffaf0", "ffd0e0"], 24, 4.5, 0.12)
	Sound.play("splash")
	Sound.play("win", 1.0, -3.0)
	Sound.say("yay")
	Sound.buzz(60)
	hud.show_win(level.id, score, stars, SaveGame.best_score(level.id), is_best, before)


func _on_run_failed(reason: Ball.FailReason) -> void:
	state = State.FINISHED
	rod.stop_input()
	camera.drop = 1.5
	tries += 1
	_set_roll(false)
	if reason == Ball.FailReason.HAZARD:
		ball.plop.end(Plop.Mood.HURT)
		fx.crumbs(ball.global_position, ["ffb81c", "ff3b52", "ffffff"], 20, 4.0, 0.08)
		camera.shake(1.0)
		Sound.play("pop")
		Sound.say("ow")
		Sound.buzz(120)
		_slow_motion()
	else:
		ball.plop.end(Plop.Mood.ASLEEP)
		Sound.play("sad", 1.0, -7.0)
	hud.show_fail(reason, ball.next_layer, level.layers.size(), tries)


## A blink of slow motion makes the hit readable.
func _slow_motion() -> void:
	Engine.time_scale = 0.3
	await get_tree().create_timer(0.22, true, false, true).timeout
	if state == State.FINISHED:
		Engine.time_scale = 1.0
