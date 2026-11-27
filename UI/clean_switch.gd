extends Button

var progress := 0.0
var motion: Tween
var style := StyleBoxFlat.new()

func _init() -> void:
	toggle_mode = true

func _ready() -> void:
	toggle_mode = true
	flat = true
	custom_minimum_size = Vector2(44, 26)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	progress = 1.0 if button_pressed else 0.0
	style.set_corner_radius_all(12)
	style.set_border_width_all(1)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	toggled.connect(animate)
	mouse_entered.connect(UIGlobal.play_ui_hover)
	pressed.connect(UIGlobal.play_ui_click)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func animate(on: bool) -> void:
	if motion:
		motion.kill()
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_method(update_progress, progress, 1.0 if on else 0.0, 0.16)

func update_progress(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	style.bg_color = Color("38383e").lerp(Color("ededf0"), progress)
	style.border_color = Color("515158").lerp(Color("ededf0"), progress)
	draw_style_box(style, Rect2(Vector2(1, 2), Vector2(42, 22)))
	draw_circle(Vector2(12 + progress * 20, 13), 7.0, Color("bcbcc4").lerp(Color("18181c"), progress), true, -1.0, true)
	if has_focus():
		draw_arc(Vector2(12 + progress * 20, 13), 10.0, 0, TAU, 32, Color("7e7e88"), 1.0, true)
