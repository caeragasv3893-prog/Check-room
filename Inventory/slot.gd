extends Button
signal activated
var item_name := ""
var icon_kind := 0
var occupied := false
var selected := false
var hover_amount := 0.0
var hover_motion: Tween

func _ready() -> void:
	custom_minimum_size=Vector2(144,116)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if occupied else Control.CURSOR_ARROW
	focus_mode=Control.FOCUS_ALL if occupied else Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(func():
		if occupied:UIGlobal.play_ui_hover();animate_hover(1.0)
	)
	mouse_exited.connect(func():animate_hover(0.0))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)
	if not occupied:return
	var caption:=Label.new()
	caption.text=item_name
	caption.add_theme_font_override("font",UIGlobal.ui_font)
	caption.add_theme_font_size_override("font_size",16)
	caption.add_theme_color_override("font_color",Color("eeede8"))
	caption.add_theme_color_override("font_shadow_color",Color.BLACK)
	caption.add_theme_constant_override("shadow_outline_size",4)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.max_lines_visible=2
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left=8;caption.offset_right=-8;caption.offset_top=-44;caption.offset_bottom=-4
	accessibility_name=item_name

func animate_hover(value: float) -> void:
	if hover_motion:hover_motion.kill()
	hover_motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	hover_motion.tween_method(func(amount: float):hover_amount=amount;queue_redraw(),hover_amount,value,0.14)

func _gui_input(event: InputEvent) -> void:
	if occupied and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		activated.emit();accept_event()

func _draw() -> void:
	var rect:=Rect2(Vector2(2,2),size-Vector2(4,4))
	draw_rect(rect.grow(1),Color(0,0,0,0.5),false,3)
	draw_rect(rect,Color(1,1,1,0.9 if selected else (0.28+hover_amount*0.4)),false,1.5 if selected else 1.0)
	var center:=Vector2(size.x/2,42)
	if not occupied:
		draw_line(center-Vector2(4,0),center+Vector2(4,0),Color(1,1,1,0.28))
		return
	var ink:=Color("eee9dc")
	if icon_kind==0:
		draw_rect(Rect2(center-Vector2(28,18),Vector2(56,36)),Color(0,0,0,0.45),false,4)
		draw_rect(Rect2(center-Vector2(28,18),Vector2(56,36)),ink,false,1.5)
		draw_rect(Rect2(center-Vector2(20,9),Vector2(11,14)),ink)
		for i in 3:draw_line(center+Vector2(-1,-7+i*7),center+Vector2(20,-7+i*7),ink,1.5)
	elif icon_kind==1:
		draw_rect(Rect2(center-Vector2(18,24),Vector2(36,48)),Color(0,0,0,0.45),false,4)
		draw_rect(Rect2(center-Vector2(18,24),Vector2(36,48)),ink,false,1.5)
		for i in 5:draw_line(center+Vector2(-10,-14+i*7),center+Vector2(10,-14+i*7),ink,1.5)
	else:draw_circle(center,20,ink,false,1.5)
