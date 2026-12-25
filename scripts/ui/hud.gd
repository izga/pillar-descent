class_name Hud
extends CanvasLayer
## Shows the state of the run. It only displays; the rules live elsewhere.

signal retry_pressed
signal next_pressed

const REASONS := {
	Ball.FailReason.HAZARD: "Hit a hazard",
	Ball.FailReason.STUCK: "Ball stuck",
}

@onready var top_bar: MarginContainer = $TopBar
@onready var coins_label: Label = %Coins
@onready var level_label: Label = %Level
@onready var progress: ProgressBar = %Progress
@onready var score_label: Label = %Score
@onready var best_label: Label = %Best
@onready var pause_button: Button = %PauseButton
@onready var stuck_ring: StuckRing = $StuckRing
@onready var tutorial: Control = $Tutorial
@onready var pause_panel: Control = $PausePanel
@onready var win_panel: Control = $WinPanel
@onready var fail_panel: Control = $FailPanel


func _ready() -> void:
	pause_button.pressed.connect(set_paused.bind(true))
	%ResumeButton.pressed.connect(set_paused.bind(false))
	%PauseRetryButton.pressed.connect(_retry)
	%WinRetryButton.pressed.connect(_retry)
	%NextButton.pressed.connect(next_pressed.emit)
	fail_panel.gui_input.connect(_on_fail_panel_input)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and top_bar.visible:
		set_paused(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and top_bar.visible:
		set_paused(not get_tree().paused)


func follow(ball: Ball) -> void:
	stuck_ring.target = ball


func start_level(level: LevelData, best: int) -> void:
	set_paused(false)
	win_panel.hide()
	fail_panel.hide()
	top_bar.show()
	stuck_ring.hide()
	tutorial.visible = level.id == 1
	level_label.text = "Level %d" % level.id
	progress.max_value = level.layers.size()
	progress.value = 0
	best_label.text = "Best %d" % best
	score_label.text = "0"
	coins_label.text = "Coins 0"


func show_score(score: RunScore) -> void:
	score_label.text = str(score.total)
	coins_label.text = "Coins %d" % score.coins


func show_progress(layers: int) -> void:
	progress.value = layers


func show_stuck_warning(time_left: float) -> void:
	stuck_ring.show_time(time_left)


func hide_stuck_warning() -> void:
	stuck_ring.hide()


func hide_tutorial() -> void:
	tutorial.hide()


func show_win(total: int, stars: int, best: int, is_best: bool) -> void:
	top_bar.hide()
	tutorial.hide()
	%WinStars.earned = stars
	%WinScore.text = str(total)
	%WinBest.text = "New best score" if is_best else "Best %d" % best
	win_panel.show()


func show_fail(reason: Ball.FailReason, layers: int, total_layers: int) -> void:
	top_bar.hide()
	tutorial.hide()
	%FailReason.text = REASONS[reason]
	%FailProgress.text = "%d of %d layers" % [layers, total_layers]
	fail_panel.modulate.a = 0.0
	fail_panel.show()
	create_tween().tween_property(fail_panel, "modulate:a", 1.0, 0.3)


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	pause_panel.visible = paused


func _retry() -> void:
	set_paused(false)
	retry_pressed.emit()


func _on_fail_panel_input(event: InputEvent) -> void:
	# Ignore taps until the panel is readable, so a late drag does not skip it.
	if event is InputEventMouseButton and event.pressed and fail_panel.modulate.a > 0.9:
		_retry()


## Keeps the top bar below a camera notch.
func _fit_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var to_viewport := get_viewport().get_visible_rect().size.y / DisplayServer.window_get_size().y
	var notch := DisplayServer.get_display_safe_area().position.y * to_viewport
	top_bar.add_theme_constant_override("margin_top", int(notch) + 40)
