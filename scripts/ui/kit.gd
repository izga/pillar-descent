class_name Kit
## Shared look of the interface: chunky candy buttons, cards and labels.

const INK := Color("4a1f4f")
const PINK := Color("ff4f8b")
const GREEN := Color("3ecb6a")
const BLUE := Color("36a9f5")
const YELLOW := Color("ffb81c")
const GREY := Color("b9a9c4")
const CREAM := Color("fff7ec")


static func label(text: String, size: int, color := Color.WHITE, outline := 0) -> Label:
	var made := Label.new()
	made.text = text
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	if outline > 0:
		made.add_theme_constant_override("outline_size", outline)
		made.add_theme_color_override("font_outline_color", INK)
	return made


static func box(color: Color, radius: int, lip := 0, padding := Vector2(36, 20)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.corner_detail = 12
	style.border_width_bottom = lip
	style.border_color = color.darkened(0.26)
	style.content_margin_left = padding.x
	style.content_margin_right = padding.x
	style.content_margin_top = padding.y
	style.content_margin_bottom = padding.y + lip
	return style


static func paint(button: Button, color: Color, radius := 44) -> void:
	var up := box(color, radius, 14)
	var down := box(color.darkened(0.06), radius, 4)
	down.expand_margin_top = -10.0
	for state: String in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, up)
	button.add_theme_stylebox_override("pressed", down)
	button.add_theme_stylebox_override("disabled", box(GREY, radius, 14))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color.WHITE)


static func button(text: String, color: Color, action: Callable, font_size := 60, minimum := Vector2(0, 140)) -> Button:
	var made := Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = minimum
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_constant_override("outline_size", 10)
	made.add_theme_color_override("font_outline_color", color.darkened(0.4))
	paint(made, color)
	made.button_down.connect(func() -> void:
		made.pivot_offset = made.size / 2.0
		Sound.play("click", 1.0, -6.0)
		made.create_tween().tween_property(made, "scale", Vector2.ONE * 0.94, 0.05))
	made.button_up.connect(func() -> void:
		made.create_tween().tween_property(made, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	made.pressed.connect(action)
	return made


## A square button with an icon in the middle.
static func icon_button(kind: String, color: Color, action: Callable, pixels := 132.0) -> Button:
	var made := button("", color, action, 10, Vector2.ONE * pixels)
	made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon := Icon.make(kind, 0.0)
	icon.name = "Icon"
	made.add_child(icon)
	icon.position = Vector2(pixels * 0.24, pixels * 0.24 - 6.0)
	icon.size = Vector2.ONE * pixels * 0.52
	return made


static func rows(gap: int) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.alignment = BoxContainer.ALIGNMENT_CENTER
	made.add_theme_constant_override("separation", gap)
	return made


static func columns(gap: int) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.alignment = BoxContainer.ALIGNMENT_CENTER
	made.add_theme_constant_override("separation", gap)
	return made


static func card(content: Control, width := 860.0) -> PanelContainer:
	var made := PanelContainer.new()
	made.custom_minimum_size.x = width
	made.add_theme_stylebox_override("panel", box(CREAM, 64, 18, Vector2(56, 44)))
	made.add_child(content)
	return made


static func full(control: Control) -> Control:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


static func pop(control: Control, delay := 0.0, from := 0.3) -> void:
	control.scale = Vector2.ONE * from
	control.modulate.a = 0.0
	var tween := control.create_tween().set_parallel()
	tween.tween_callback(func() -> void: control.pivot_offset = control.size / 2.0).set_delay(delay)
	tween.tween_property(control, "modulate:a", 1.0, 0.1).set_delay(delay)
	tween.tween_property(control, "scale", Vector2.ONE, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
