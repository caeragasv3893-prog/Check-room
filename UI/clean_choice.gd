extends HBoxContainer

signal value_changed(value: int)
var values: Array = []
var captions: Array = []
var value := 0
var display: Label
var previous: Button
var next: Button
var title := ""
var unavailable := false
var label_override := ""

func _ready() -> void:
	custom_minimum_size.y = 48
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	previous = arrow("‹", -1)
	add_child(previous)
	display = Label.new()
	display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	display.add_theme_font_override("font", UIGlobal.ui_font)
	display.add_theme_font_size_override("font_size", 18)
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	next = arrow("›", 1)
	add_child(next)
	refresh()

func arrow(caption: String, direction: int) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(48, 48)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.accessibility_name = title + (": anterior" if direction < 0 else ": seguinte")
	button.add_theme_font_size_override("font_size", 30)
	for state in ["normal", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var face := StyleBoxFlat.new()
	face.bg_color = Color("eeede8")
	for state in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, face)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("161615"))
	# A focused arrow stays legible when navigating with the keyboard.
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(1, 1, 1, 0.12)
	button.add_theme_stylebox_override("focus", focus)
	button.mouse_entered.connect(UIGlobal.play_ui_hover)
	button.focus_entered.connect(UIGlobal.play_ui_hover)
	button.pressed.connect(func():
		UIGlobal.play_ui_click()
		advance(direction)
	)
	button.gui_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			advance(-1 if event.is_action_pressed("ui_left") else 1)
			UIGlobal.play_ui_click()
			button.accept_event()
	)
	return button

func advance(direction: int) -> void:
	if unavailable or values.is_empty():
		return
	var index := values.find(value)
	index = posmod(index + direction, values.size()) if index >= 0 else (0 if direction > 0 else values.size() - 1)
	value = int(values[index])
	refresh()
	value_changed.emit(value)

func refresh() -> void:
	if not display:
		return
	var index := values.find(value)
	display.text = label_override if unavailable and not label_override.is_empty() else (str(captions[index]) if index >= 0 else "Personalizado")
	previous.disabled = unavailable
	next.disabled = unavailable
	modulate.a = 0.45 if unavailable else 1.0
