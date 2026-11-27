extends Button

signal activated

var item_name := ""
var icon_kind := 0
var occupied := false
var selected := false
var hover_amount := 0.0
var hover_motion: Tween

func _ready() -> void:
	custom_minimum_size = Vector2(84,78)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if occupied else Control.CURSOR_ARROW
	focus_mode = Control.FOCUS_ALL if occupied else Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	resized.connect(queue_redraw)
	if occupied:
		mouse_entered.connect(func():
			UIGlobal.play_ui_hover()
			animate_hover(1.0)
		)
		mouse_exited.connect(func():animate_hover(0.0))
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	else:
		disabled = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	var caption := Label.new()
	caption.text = item_name if occupied else "EMPTY"
	caption.add_theme_font_override("font",UIGlobal.FONTE)
	caption.add_theme_font_size_override("font_size",13 if occupied else 12)
	caption.add_theme_color_override("font_color",Color("f5f4ef") if occupied else Color("c4c4be"))
	caption.add_theme_color_override("font_outline_color",Color(0,0,0,0.92))
	caption.add_theme_constant_override("outline_size",3)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.max_lines_visible = 2
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	if occupied:
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_left = 4
		caption.offset_right = -4
		caption.offset_top = -34
		caption.offset_bottom = -3
	else:
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	accessibility_name = caption.text

func animate_hover(value: float) -> void:
	if hover_motion: hover_motion.kill()
	hover_motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	hover_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hover_motion.tween_method(func(amount: float): hover_amount = amount; queue_redraw(),hover_amount,value,0.18)

func _gui_input(event: InputEvent) -> void:
	if occupied and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		activated.emit()
		accept_event()

func _draw() -> void:
	var rect := Rect2(Vector2(2,2),size-Vector2(4,4))
	if not rect.has_area(): return
	# Match the menu buttons: square geometry, a left-to-right reveal and white text.
	draw_rect(rect,Color(0,0,0,0.45),false,3.0)
	draw_rect(rect,Color(1,1,1,0.14 if not occupied else 0.26),false,1.0)
	if not occupied:
		return

	var reveal_width := rect.size.x * (1.0 if selected else hover_amount)
	if reveal_width > 0.01:
		draw_rect(Rect2(rect.position,Vector2(reveal_width,rect.size.y)),Color(0.09,0.09,0.085,0.88))
	if selected:
		draw_line(Vector2(rect.position.x,rect.end.y),rect.end,Color("f5f4ef"),2.0)
	draw_set_transform(Vector2(size.x/2,23),0.0,Vector2(0.63,0.63))
	var center := Vector2.ZERO
	var ink := Color("eee9dc")
	if icon_kind == 0:
		draw_rect(Rect2(center-Vector2(28,18),Vector2(56,36)),Color(0,0,0,0.45),false,4)
		draw_rect(Rect2(center-Vector2(28,18),Vector2(56,36)),ink,false,1.5)
		draw_rect(Rect2(center-Vector2(20,9),Vector2(11,14)),ink)
		for i in 3: draw_line(center+Vector2(-1,-7+i*7),center+Vector2(20,-7+i*7),ink,1.5)
	elif icon_kind == 1:
		draw_rect(Rect2(center-Vector2(18,24),Vector2(36,48)),Color(0,0,0,0.45),false,4)
		draw_rect(Rect2(center-Vector2(18,24),Vector2(36,48)),ink,false,1.5)
		for i in 5: draw_line(center+Vector2(-10,-14+i*7),center+Vector2(10,-14+i*7),ink,1.5)
	else:
		draw_circle(center,20,ink,false,1.5)
	draw_set_transform(Vector2.ZERO)
