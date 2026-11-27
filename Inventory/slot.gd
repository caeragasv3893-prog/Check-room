extends Button

signal activated

var item_name := ""
var icon_kind := 0
var occupied := false
var selected := false
var hover_amount := 0.0
var hover_motion: Tween
var frame := StyleBoxFlat.new()

func _ready() -> void:
	custom_minimum_size = Vector2(144,116)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if occupied else Control.CURSOR_ARROW
	focus_mode = Control.FOCUS_ALL if occupied else Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	frame.set_corner_radius_all(4)
	frame.set_border_width_all(1)
	frame.anti_aliasing = true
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
	caption.add_theme_font_override("font",UIGlobal.ui_font)
	caption.add_theme_font_size_override("font_size",16 if occupied else 13)
	caption.add_theme_color_override("font_color",Color("f5f4ef") if occupied else Color("b9bbb9"))
	caption.add_theme_color_override("font_outline_color",Color(0,0,0,0.92))
	caption.add_theme_constant_override("outline_size",3)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.max_lines_visible = 2
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	if occupied:
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_left = 10
		caption.offset_right = -10
		caption.offset_top = -44
		caption.offset_bottom = -6
	else:
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	accessibility_name = caption.text

func animate_hover(value: float) -> void:
	if hover_motion: hover_motion.kill()
	hover_motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	hover_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hover_motion.tween_method(func(amount: float): hover_amount = amount; queue_redraw(),hover_amount,value,0.16)

func _gui_input(event: InputEvent) -> void:
	if occupied and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		activated.emit()
		accept_event()

func _draw() -> void:
	var rect := Rect2(Vector2(2,2),size-Vector2(4,4))
	if not rect.has_area(): return
	if not occupied:
		# Empty slots are static, with restrained corner marks rather than a heavy box.
		var corners := [rect.position, Vector2(rect.end.x,rect.position.y), Vector2(rect.position.x,rect.end.y),rect.end]
		var directions := [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]
		for i in 4:
			var p: Vector2 = corners[i]
			var d: Vector2 = directions[i]
			for offset in [Vector2(d.x*11,0),Vector2(0,d.y*11)]:
				draw_line(p,p+offset,Color(0,0,0,0.65),3.0,true)
				draw_line(p,p+offset,Color(1,1,1,0.38),1.0,true)
		return

	frame.bg_color = Color(1,1,1,0.09 if selected else hover_amount*0.045)
	frame.border_color = Color(0.95,0.95,0.92,0.95 if selected else lerpf(0.28,0.57,hover_amount))
	frame.set_border_width_all(2 if selected else 1)
	# A small shadow preserves the frame against bright scenery without a panel.
	frame.shadow_color = Color(0,0,0,0.38)
	frame.shadow_size = 2
	draw_style_box(frame,rect)
	var center := Vector2(size.x/2,42)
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
