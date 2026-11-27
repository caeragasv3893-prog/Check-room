extends Button

@export var primary := false
@export var font_size := 40
@export var menu_font: Font
@export var idle_color := Color("e8e7e3")
@export var reveal_color := Color("eeede8")
@export var reveal_text_color := Color("161615")
@export var text_inset := 24.0
@export var text_outline := false
var progress := 0.0
var hovered := false
var keyboard_mode := false
var marked := false
var motion: Tween
var target_active := false
var text_idle: Label
var text_selected: Label
var reveal: Control

func _ready() -> void:
	add_to_group("text_menu_buttons")
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	accessibility_name = text
	if menu_font == null:
		menu_font = UIGlobal.FONTE
	add_theme_font_override("font", menu_font)
	add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	text_idle = make_label(idle_color)
	add_child(text_idle)
	reveal = Control.new()
	reveal.clip_contents = true
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(reveal)
	var face := ColorRect.new()
	face.color = reveal_color
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal.add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_selected = make_label(reveal_text_color)
	reveal.add_child(text_selected)
	resized.connect(layout_text)
	mouse_entered.connect(func():
		hovered = true
		UIGlobal.play_ui_hover()
		update_active()
	)
	mouse_exited.connect(func():
		hovered = false
		update_active()
	)
	focus_entered.connect(on_keyboard_focus)
	pressed.connect(UIGlobal.play_ui_click)
	focus_exited.connect(update_active)
	layout_text()

func make_label(color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", menu_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if text_outline:
		label.add_theme_color_override("font_outline_color",Color(0,0,0,0.9))
		label.add_theme_constant_override("outline_size",3)
	return label

func layout_text() -> void:
	if not is_instance_valid(reveal):
		return
	for label in [text_idle, text_selected]:
		label.position = Vector2(text_inset, 0)
		label.size = Vector2(maxf(size.x - text_inset * 2.0, 0), size.y)
	reveal.size = Vector2(size.x * progress, size.y)
	reveal.visible = progress > 0.001
	text_idle.modulate.a = 1.0 if marked else 0.76

func set_keyboard_mode(value: bool) -> void:
	if keyboard_mode == value:
		return
	keyboard_mode = value
	update_active()

func set_marked(value: bool) -> void:
	marked = value
	layout_text()

func update_active() -> void:
	if not is_instance_valid(reveal):
		return
	var active := hovered or (keyboard_mode and has_focus())
	if target_active == active:
		return
	target_active = active
	if motion:
		motion.kill()
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_method(update_reveal, progress, 1.0 if active else 0.0, 0.18)

func update_reveal(value: float) -> void:
	progress = value
	layout_text()


func on_keyboard_focus() -> void:
	if keyboard_mode and not hovered:
		UIGlobal.play_ui_hover()
	update_active()
