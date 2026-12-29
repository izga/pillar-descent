class_name Hud
extends CanvasLayer
## Every screen on top of the tower: run info, home, wardrobe, levels, pause,
## win and fail. It only displays and asks. The rules live elsewhere.

signal play_pressed
signal retry_pressed
signal next_pressed
signal home_pressed
signal level_picked(id: int)
signal wardrobe_toggled(open: bool)
signal item_shown(shelf: String, id: String)

const TUTORIAL := preload("res://scripts/ui/tutorial.gd")
const WIPE := preload("res://shaders/wipe.gdshader")
const ROLL := preload("res://shaders/roll.gdshader")

var _target: Ball
var _level: LevelData
var _shown_score := 0.0
var _score := 0
var _shelf := "hat"
var _item_index := 0

var _run := Control.new()
var _home := Control.new()
var _pages := {}
var _roll := ColorRect.new()
var _wipe := ColorRect.new()
var _popups := Control.new()
var _bubble := SpeechBubble.new()
var _ring := StuckRing.new()
var _tutorial: Control = TUTORIAL.new()
var _banner := PanelContainer.new()
var _banner_title := Kit.label("", 62, Color.WHITE, 14)
var _banner_text := Kit.label("", 42, Kit.INK)
var _coins := Kit.label("0", 46, Color.WHITE, 12)
var _coin_icon := Icon.make("coin", 62)
var _bank := Kit.label("0", 50, Color.WHITE, 12)
var _level_label := Kit.label("", 44, Color.WHITE, 12)
var _progress := ProgressBar.new()
var _score_label := Kit.label("0", 128, Color.WHITE, 26)
var _top := MarginContainer.new()
var _home_top := MarginContainer.new()


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_roll.material = ShaderMaterial.new()
	_roll.material.shader = ROLL
	_roll.material.set_shader_parameter("amount", 0.0)
	for control: Control in [_roll, _ring, _tutorial, _popups, _run, _home]:
		add_child(Kit.full(control))
	_ring.hide()
	_tutorial.hide()
	add_child(_bubble)
	_build_run()
	_build_home()
	_build_banner()
	_wipe.material = ShaderMaterial.new()
	_wipe.material.shader = WIPE
	_wipe.material.set_shader_parameter("amount", 0.0)
	_wipe.color = Color("ff6fa3")
	add_child(Kit.full(_wipe))
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()


func _process(delta: float) -> void:
	if _shown_score != _score:
		_shown_score = move_toward(_shown_score, _score, maxf(60.0, absf(_score - _shown_score) * 9.0) * delta)
		_score_label.text = str(roundi(_shown_score))


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED and _run.visible and _pages.is_empty():
		_open_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()


## The Android back button closes what is on top, step by step.
func _go_back() -> void:
	if _pages.has("win") or _pages.has("fail"):
		home_pressed.emit()
	elif _pages.has("pause"):
		_resume()
	elif not _pages.is_empty():
		_close_all()
	elif _home.visible:
		get_tree().quit()
	elif _run.visible:
		_open_pause()


func follow(ball: Ball) -> void:
	_target = ball
	_ring.target = ball
	_bubble.target = ball.plop


# Run ------------------------------------------------------------------------


func start_level(level: LevelData, _best: int) -> void:
	get_tree().paused = false
	_level = level
	_close_all()
	_home.hide()
	_run.show()
	_ring.hide()
	_bubble.hide()
	_banner.hide()
	_tutorial.visible = level.id == 1
	_level_label.text = "Level %d" % level.id
	_progress.max_value = level.layers.size()
	_progress.value = 0
	_score = 0
	_shown_score = 0.0
	_score_label.text = "0"
	_coins.text = "0"


func show_score(score: RunScore) -> void:
	if score.total != _score:
		_bump(_score_label, 1.12)
	_score = score.total
	if _coins.text != str(score.coins):
		_coins.text = str(score.coins)
		_bump(_coin_icon, 1.35)


func show_progress(layers: int) -> void:
	create_tween().tween_property(_progress, "value", float(layers), 0.25).set_ease(Tween.EASE_OUT)


func show_stuck_warning(time_left: float) -> void:
	_ring.show_time(time_left)


func hide_stuck_warning() -> void:
	_ring.hide()


func hide_tutorial() -> void:
	_tutorial.hide()


func say(text: String) -> void:
	_bubble.say(text)


## Words that jump out of a place in the tower.
func popup(world: Vector3, text: String, color: Color, size := 1.0) -> void:
	for old in _popups.get_children():
		if old.get_meta("born") < Time.get_ticks_msec() - 120:
			old.queue_free()
	var made := Kit.label(text, int(70 * size), color, 20)
	made.set_meta("born", Time.get_ticks_msec())
	made.rotation = randf_range(-0.1, 0.1)
	_popups.add_child(made)
	made.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var at := get_viewport().get_camera_3d().unproject_position(world)
	# Stacked upwards when two things happen at once.
	at.y -= 235.0 + 90.0 * mini(_popups.get_child_count() - 1, 2)
	made.position = Vector2(clampf(at.x - made.size.x / 2.0, 20.0, maxf(20.0, screen.x - made.size.x - 20.0)), at.y)
	Kit.pop(made, 0.0, 0.2)
	var tween := made.create_tween()
	tween.tween_property(made, "position:y", made.position.y - 110.0, 0.95).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(made, "modulate:a", 0.0, 0.2)
	tween.tween_callback(made.queue_free)


func set_roll(on: bool) -> void:
	create_tween().tween_property(_roll.material, "shader_parameter/amount", 1.0 if on else 0.0, 0.25)
	_score_label.add_theme_color_override("font_color", Color("ffe14d") if on else Color.WHITE)


## A new world or a new piece, announced at the start of a level.
func announce(title: String, text: String) -> void:
	_banner_title.text = title
	_banner_text.text = text
	_banner.show()
	Kit.pop(_banner)
	var tween := _banner.create_tween()
	tween.tween_interval(2.6)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.3)
	tween.tween_callback(_banner.hide)


func close_wipe() -> void:
	_center_wipe()
	var tween := create_tween()
	tween.tween_property(_wipe.material, "shader_parameter/amount", 1.0, 0.22).from(0.0).set_ease(Tween.EASE_OUT)
	await tween.finished


func open_wipe() -> void:
	_center_wipe()
	create_tween().tween_property(_wipe.material, "shader_parameter/amount", 0.0, 0.32).from(1.0).set_ease(Tween.EASE_IN)


func _center_wipe() -> void:
	var screen := get_viewport().get_visible_rect().size
	_wipe.material.set_shader_parameter("aspect", screen.x / screen.y)
	if _target:
		var at := get_viewport().get_camera_3d().unproject_position(_target.global_position) / screen
		_wipe.material.set_shader_parameter("center", at.clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.7)))


func _bump(control: Control, amount: float) -> void:
	control.pivot_offset = control.size / 2.0
	control.create_tween().tween_property(control, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * amount)


func _build_run() -> void:
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		_top.add_theme_constant_override("margin_" + side, 40)
	_run.add_child(_top)
	var stack := Kit.rows(0)
	stack.alignment = BoxContainer.ALIGNMENT_BEGIN
	_top.add_child(stack)
	var bar := Kit.columns(28)
	stack.add_child(bar)
	bar.add_child(_pill(_coin_icon, _coins, 210.0))
	var middle := Kit.rows(4)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(_level_label)
	_progress.show_percentage = false
	_progress.step = 0.0
	_progress.custom_minimum_size.y = 34.0
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", _bar_box(Color(Kit.INK, 0.4)))
	_progress.add_theme_stylebox_override("fill", _bar_box(Color("ffd84d")))
	middle.add_child(_progress)
	bar.add_child(middle)
	var pause := Kit.icon_button("pause", Kit.PINK, _open_pause, 120.0)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(210, 120)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(pause)
	pause.position.x = 90.0
	bar.add_child(holder)
	stack.add_child(_score_label)


func _pill(icon: Icon, text: Label, width: float) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", Kit.box(Color(Kit.INK, 0.4), 48, 0, Vector2(18, 12)))
	pill.custom_minimum_size.x = width
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := Kit.columns(12)
	row.add_child(icon)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	pill.add_child(row)
	return pill


static func _bar_box(color: Color) -> StyleBoxFlat:
	return Kit.box(color, 17, 0, Vector2.ZERO)


func _build_banner() -> void:
	_banner.add_theme_stylebox_override("panel", Kit.box(Kit.CREAM, 44, 12, Vector2(44, 20)))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_banner.offset_top = -190.0
	_banner.offset_bottom = -190.0
	var stack := Kit.rows(4)
	stack.add_child(_banner_title)
	stack.add_child(_banner_text)
	_banner.add_child(stack)
	add_child(_banner)
	_banner.hide()


# Home -----------------------------------------------------------------------


func show_home() -> void:
	_run.hide()
	_tutorial.hide()
	_home.show()
	_refresh_home()


func hide_home() -> void:
	_home.hide()
	_run.show()
	_tutorial.visible = _level.id == 1


func _refresh_home() -> void:
	_bank.text = str(SaveGame.coins)
	for old in _home.get_children():
		if old != _home_top:
			old.queue_free()
	var title := Kit.rows(-46)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = 215.0
	title.add_child(Kit.label("Slippy", 210, Color.WHITE, 44))
	title.add_child(Kit.label("cake", 210, Color("ffe14d"), 44))
	_home.add_child(title)
	Kit.pop(title, 0.05)

	var bottom := Kit.rows(40)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_top = -120.0
	bottom.offset_bottom = -120.0
	var play := Kit.button("Level %d" % _level.id, Kit.GREEN, play_pressed.emit, 96, Vector2(620, 210))
	Kit.paint(play, Kit.GREEN, 70)
	bottom.add_child(play)
	var row := Kit.columns(44)
	row.add_child(Kit.icon_button("hat", Kit.PINK, _open_wardrobe, 160.0))
	row.add_child(Kit.icon_button("levels", Kit.BLUE, _open_levels, 160.0))
	row.add_child(Kit.icon_button("gear", Color("9b6bff"), _open_settings, 160.0))
	bottom.add_child(row)
	_home.add_child(bottom)
	Kit.pop(bottom, 0.1, 0.8)
	var pulse := play.create_tween().set_loops()
	pulse.tween_property(play, "rotation", 0.012, 0.5).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "rotation", -0.012, 0.5).set_trans(Tween.TRANS_SINE)

	# A dot on the hat button when something is affordable.
	var goal := Shop.next_goal()
	if not goal.is_empty() and SaveGame.coins >= goal.price:
		var dot := Kit.label("!", 48, Color.WHITE)
		dot.add_theme_stylebox_override("normal", Kit.box(Color("ff3b52"), 34, 0, Vector2(24, 2)))
		dot.position = Vector2(118, -22)
		row.get_child(0).add_child(dot)


func _build_home() -> void:
	_home_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_home_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home_top.add_theme_constant_override("margin_right", 40)
	_home_top.add_theme_constant_override("margin_left", 40)
	var pill := _pill(Icon.make("coin", 66), _bank, 230.0)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	_home_top.add_child(pill)
	_home.add_child(_home_top)


# Pages ----------------------------------------------------------------------


## Adds a full-screen page that catches touches. The content sits at the bottom
## so Plop stays in view, or in the middle.
func _open(page: String, content: Control, at_bottom := false, shade := 0.0) -> Control:
	_close(page)
	var back := ColorRect.new()
	back.color = Color(Kit.INK, shade)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	move_child(back, _wipe.get_index())
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if at_bottom else Control.PRESET_CENTER)
	content.grow_horizontal = Control.GROW_DIRECTION_BOTH
	content.grow_vertical = Control.GROW_DIRECTION_BEGIN if at_bottom else Control.GROW_DIRECTION_BOTH
	if at_bottom:
		content.offset_top = -70.0
		content.offset_bottom = -70.0
	back.add_child(content)
	Kit.pop(content, 0.0, 0.7)
	_pages[page] = back
	return back


func _close(page: String) -> void:
	if _pages.has(page):
		_pages[page].queue_free()
		_pages.erase(page)


func _close_all() -> void:
	if _pages.has("shop"):
		for shelf in Shop.SHELVES:
			item_shown.emit(shelf, SaveGame.worn[shelf])
		wardrobe_toggled.emit(false)
		_refresh_home()
	for page: String in _pages.keys():
		_close(page)


func _open_pause() -> void:
	if _pages.has("pause"):
		return
	get_tree().paused = true
	var stack := Kit.rows(34)
	stack.add_child(Kit.label("Snack break", 84, Kit.INK))
	stack.add_child(Kit.button("Keep falling", Kit.GREEN, _resume, 64, Vector2(0, 160)))
	stack.add_child(Kit.button("Start over", Kit.BLUE, func() -> void:
		_resume()
		retry_pressed.emit()))
	stack.add_child(Kit.button("Home", Kit.PINK, func() -> void:
		_resume()
		home_pressed.emit()))
	stack.add_child(_toggles())
	_open("pause", Kit.card(stack, 780.0), false, 0.5)


func _resume() -> void:
	get_tree().paused = false
	_close("pause")


func _open_settings() -> void:
	var stack := Kit.rows(40)
	stack.add_child(Kit.label("Settings", 84, Kit.INK))
	stack.add_child(_toggles())
	stack.add_child(Kit.button("Done", Kit.GREEN, _close_all, 64))
	_open("settings", Kit.card(stack, 780.0), false, 0.5)


func _toggles() -> Control:
	var row := Kit.columns(40)
	for key: String in ["sound", "music", "vibration"]:
		var toggle := Kit.icon_button(key, Kit.GREEN, func() -> void: pass, 150.0)
		var show_state := func() -> void:
			var on: bool = SaveGame.settings[key]
			Kit.paint(toggle, Kit.GREEN if on else Kit.GREY)
			toggle.get_node("Icon").modulate.a = 1.0 if on else 0.5
		toggle.pressed.connect(func() -> void:
			SaveGame.set_setting(key, not SaveGame.settings[key])
			Sound.refresh_music()
			Sound.buzz(30)
			show_state.call())
		show_state.call()
		row.add_child(toggle)
	return row


func _open_levels() -> void:
	var stack := Kit.rows(28)
	var head := Kit.columns(20)
	var title := Kit.label("Levels", 84, Kit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(title)
	head.add_child(Kit.icon_button("close", Kit.PINK, _close_all, 116.0))
	stack.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 1180)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var worlds := Kit.rows(16)
	worlds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(worlds)
	var count := maxi(30, ceili(SaveGame.highest_level / 5.0) * 5 + 5)
	var row: HBoxContainer
	var current: Control
	for id in range(1, count + 1):
		var theme := TowerTheme.for_level(id)
		if id % TowerTheme.LEVELS_PER_THEME == 1:
			worlds.add_child(Kit.label(theme.name, 46, Kit.INK))
			row = Kit.columns(18)
			worlds.add_child(row)
		var open := id <= SaveGame.highest_level
		var tile := Kit.button(str(id) if open else "", TowerTheme.color(theme, "top").lerp(Color("7a3f8f"), 0.25), func() -> void: level_picked.emit(id), 58, Vector2(148, 168))
		for state: String in ["normal", "hover", "pressed"]:
			var style: StyleBoxFlat = tile.get_theme_stylebox(state)
			style.content_margin_bottom = 62.0
			style.content_margin_top = 8.0
			style.content_margin_left = 4.0
			style.content_margin_right = 4.0
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		tile.disabled = not open
		if open:
			var stars := StarRow.new()
			stars.earned = SaveGame.best_stars(id)
			stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stars.size = Vector2(148, 40)
			stars.position = Vector2(0, 104)
			tile.add_child(stars)
		else:
			var lock := Icon.make("lock", 62, Color(1, 1, 1, 0.8))
			lock.position = Vector2(43, 44)
			lock.size = Vector2.ONE * 62
			tile.add_child(lock)
		row.add_child(tile)
		if id == SaveGame.highest_level:
			current = row
	stack.add_child(scroll)
	_open("levels", Kit.card(stack, 960.0), false, 0.5)
	if current:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(scroll):
			scroll.scroll_vertical = maxi(0, int(current.position.y) - 400)


# Wardrobe -------------------------------------------------------------------


func _open_wardrobe() -> void:
	# Nothing else on screen but Plop and his mirror.
	for child in _home.get_children():
		child.visible = child == _home_top
	wardrobe_toggled.emit(true)
	_show_shelf(_shelf)


func _show_shelf(shelf: String) -> void:
	# Put back what he wears before trying on something else.
	item_shown.emit(_shelf, SaveGame.worn[_shelf])
	_shelf = shelf
	var list := Shop.items(shelf)
	for i in list.size():
		if list[i].id == SaveGame.worn[shelf]:
			_item_index = i
	_show_item()


func _show_item() -> void:
	var list := Shop.items(_shelf)
	var item := list[_item_index]
	item_shown.emit(_shelf, item.id)
	_bank.text = str(SaveGame.coins)
	var stack := Kit.rows(22)
	var tabs := Kit.columns(14)
	for shelf in Shop.SHELVES:
		var tab := Kit.button(Shop.TITLES[shelf], Kit.PINK if shelf == _shelf else Kit.GREY, _show_shelf.bind(shelf), 40, Vector2(0, 100))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
	stack.add_child(tabs)
	var note := "%d of %d" % [SaveGame.owned[_shelf].size() - 1, list.size() - 1]
	note += "   ·   shelf complete" if _shelf in SaveGame.full_shelves else "   ·   all of them: +%d coins" % Shop.FULL_SHELF
	stack.add_child(Kit.label(note, 36, Color(Kit.INK, 0.7)))
	var row := Kit.columns(20)
	row.add_child(Kit.icon_button("left", Kit.BLUE, _step_item.bind(-1), 130.0))
	var title := Kit.label(item.name, 56, Kit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.y = 160.0
	row.add_child(title)
	row.add_child(Kit.icon_button("right", Kit.BLUE, _step_item.bind(1), 130.0))
	stack.add_child(row)
	if SaveGame.owns(_shelf, item.id):
		var worn: bool = SaveGame.worn[_shelf] == item.id
		stack.add_child(Kit.button("Using it" if worn else "Use", Kit.GREY if worn else Kit.GREEN, func() -> void:
			SaveGame.wear(_shelf, item.id)
			Sound.say("ooh")
			_show_item()))
	else:
		var buy := Kit.button("      %d" % item.price, Kit.YELLOW, _buy.bind(item), 64)
		buy.disabled = SaveGame.coins < item.price
		var coin := Icon.make("coin", 74)
		buy.add_child(coin)
		coin.position = Vector2(270, 26)
		coin.size = Vector2.ONE * 74
		stack.add_child(buy)
	stack.add_child(Kit.button("Back", Kit.PINK, _close_all, 52, Vector2(0, 116)))
	var had := _pages.has("shop")
	_open("shop", Kit.card(stack), true)
	if had:
		# Only the first time slides in; browsing should be instant.
		var card: Control = _pages["shop"].get_child(0)
		card.scale = Vector2.ONE
		card.modulate.a = 1.0
		Kit.pop(title, 0.0, 0.85)


func _step_item(by: int) -> void:
	_item_index = posmod(_item_index + by, Shop.items(_shelf).size())
	_show_item()


func _buy(item: Dictionary) -> void:
	if not SaveGame.buy(_shelf, item.id):
		return
	var full := SaveGame.claim_full_shelf(_shelf)
	Sound.play("unlock")
	Sound.say("yay")
	Sound.buzz(50)
	_show_item()
	say("The whole shelf!" if full else "I'm gorgeous!")


# End of a run ---------------------------------------------------------------


func show_win(_id: int, score: RunScore, stars: int, best: int, is_best: bool, bank_before: int) -> void:
	_run.hide()
	_tutorial.hide()
	var stack := Kit.rows(18)
	var title := Kit.label(Lines.pick(Lines.WIN), 82, Kit.PINK)
	stack.add_child(title)
	var row := StarRow.new()
	row.custom_minimum_size.y = 190.0
	stack.add_child(row)
	var total := Kit.label("0", 120, Kit.INK)
	stack.add_child(total)
	var note := "New best!" if is_best else "Best %d" % best
	if stars < 3:
		note += "   ·   %d for %s stars" % [_level.star_2_score if stars == 1 else _level.star_3_score, "two" if stars == 1 else "three"]
	stack.add_child(Kit.label(note, 42, Color(Kit.INK, 0.75)))
	stack.add_child(_hat_progress(bank_before))
	stack.add_child(Kit.button("Next", Kit.GREEN, next_pressed.emit, 80, Vector2(0, 180)))
	stack.add_child(_small_buttons())
	# Plop gets a moment to celebrate first.
	await get_tree().create_timer(0.55).timeout
	if _run.visible or _home.visible:
		stack.queue_free()
		return
	_open("win", Kit.card(stack), true)
	row.star_landed.connect(func(i: int) -> void:
		Sound.play("star", 1.0 + i * 0.16, -3.0)
		Sound.buzz(18))
	row.reveal(stars)
	total.create_tween().tween_method(func(value: float) -> void: total.text = str(roundi(value)), 0.0, float(score.total), 0.8).set_delay(0.2)


## Coins earned and how far the next item is. Always something close to reach.
func _hat_progress(before: int) -> Control:
	var goal := Shop.next_goal()
	var stack := Kit.rows(8)
	var row := Kit.columns(12)
	row.add_child(Icon.make("coin", 60))
	row.add_child(Kit.label("+%d" % (SaveGame.coins - before), 56, Color("c97a00")))
	stack.add_child(row)
	if goal.is_empty():
		return stack
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.max_value = goal.price
	bar.value = mini(before, goal.price)
	bar.custom_minimum_size.y = 34.0
	bar.add_theme_stylebox_override("background", _bar_box(Color("ecdff0")))
	bar.add_theme_stylebox_override("fill", _bar_box(Kit.PINK))
	stack.add_child(bar)
	var ready: bool = SaveGame.coins >= goal.price
	stack.add_child(Kit.label("%s is ready in the shop" % goal.name if ready else "%d more for %s" % [goal.price - SaveGame.coins, goal.name], 40, Kit.INK))
	bar.ready.connect(func() -> void:
		bar.create_tween().tween_property(bar, "value", float(mini(SaveGame.coins, goal.price)), 0.8).set_delay(0.7))
	return stack


func _small_buttons() -> Control:
	var row := Kit.columns(40)
	row.add_child(Kit.icon_button("retry", Kit.BLUE, retry_pressed.emit, 130.0))
	row.add_child(Kit.icon_button("home", Kit.PINK, home_pressed.emit, 130.0))
	return row


func show_fail(reason: Ball.FailReason, layers: int, total_layers: int, tries: int) -> void:
	_run.hide()
	_tutorial.hide()
	var part := float(layers) / total_layers
	var jokes := Lines.FAIL_HAZARD if reason == Ball.FailReason.HAZARD else Lines.FAIL_STUCK
	if part > 0.75:
		jokes = Lines.FAIL_CLOSE
	var stack := Kit.rows(26)
	var title := Kit.label(Lines.pick(jokes), 72, Kit.PINK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.max_value = 1.0
	bar.custom_minimum_size.y = 44.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Kit.box(Color("ecdff0"), 22, 0, Vector2.ZERO))
	bar.add_theme_stylebox_override("fill", Kit.box(Kit.YELLOW, 22, 0, Vector2.ZERO))
	stack.add_child(bar)
	var left := total_layers - layers
	stack.add_child(Kit.label("Only %d %s to go" % [left, "layer" if left == 1 else "layers"], 46, Kit.INK))
	stack.add_child(Kit.button("Again", Kit.GREEN, retry_pressed.emit, 84, Vector2(0, 180)))
	var row := Kit.columns(30)
	row.add_child(Kit.icon_button("home", Kit.PINK, home_pressed.emit, 120.0))
	if tries > 1:
		row.add_child(Kit.label("Try number %d" % (tries + 1), 40, Color(Kit.INK, 0.6)))
	stack.add_child(row)
	await get_tree().create_timer(0.55, true, false, true).timeout
	if _run.visible or _home.visible:
		stack.queue_free()
		return
	var page := _open("fail", Kit.card(stack), true)
	bar.create_tween().tween_property(bar, "value", part, 0.5).set_ease(Tween.EASE_OUT)
	# Tapping anywhere above the card retries too, but not with a late swipe.
	var opened := Time.get_ticks_msec()
	page.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and Time.get_ticks_msec() - opened > 350:
			retry_pressed.emit())


## Keeps the top bar below a camera notch.
func _fit_safe_area() -> void:
	var notch := 0.0
	if OS.has_feature("mobile"):
		var to_viewport := get_viewport().get_visible_rect().size.y / DisplayServer.window_get_size().y
		notch = DisplayServer.get_display_safe_area().position.y * to_viewport
	for bar: MarginContainer in [_top, _home_top]:
		bar.add_theme_constant_override("margin_top", int(notch) + 36)
