extends Button
signal activated
var item_name := ""
var icon_kind := 0
var occupied := false
var selected := false
var hover_amount := 0.0
var hover_motion: Tween

func _ready() -> void:
	custom_minimum_size = Vector2(240,100)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	for state in ["normal","hover","pressed","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(func():
		UIGlobal.play_ui_hover()
		animate_hover(1.0)
	)
	mouse_exited.connect(func():animate_hover(0.0))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)
	var caption := Label.new()
	caption.text = item_name
	caption.add_theme_font_override("font",UIGlobal.ui_font)
	caption.add_theme_font_size_override("font_size",18)
	caption.add_theme_color_override("font_color",Color("eeede8"))
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.max_lines_visible=2
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left=96;caption.offset_right=-28;caption.offset_top=8;caption.offset_bottom=-8
	accessibility_name=item_name

func animate_hover(value: float) -> void:
	if hover_motion:hover_motion.kill()
	hover_motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	hover_motion.tween_method(func(amount: float):hover_amount=amount;queue_redraw(),hover_amount,value,0.14)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		activated.emit()
		accept_event()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO,size)
	if selected:draw_rect(rect,Color(1,1,1,0.085))
	elif hover_amount>0.001:draw_rect(rect,Color(1,1,1,hover_amount*0.045))
	if selected:draw_line(Vector2(0,18),Vector2(0,size.y-18),Color("e4dfd1"),2)
	draw_line(Vector2(16,size.y-1),Vector2(size.x-16,size.y-1),Color(1,1,1,0.065))
	var center := Vector2(48,size.y/2)
	var ink := Color("dad4c2")
	if icon_kind==0:
		draw_rect(Rect2(center-Vector2(26,17),Vector2(52,34)),Color(0.73,0.68,0.49,0.20))
		draw_rect(Rect2(center-Vector2(26,17),Vector2(52,34)),ink,false,1)
		draw_rect(Rect2(center-Vector2(18,8),Vector2(10,13)),ink)
		for i in 3:draw_line(center+Vector2(-1,-6+i*6),center+Vector2(18,-6+i*6),ink,1)
	elif icon_kind==1:
		draw_rect(Rect2(center-Vector2(17,23),Vector2(34,46)),Color(0.83,0.81,0.73,0.15))
		draw_rect(Rect2(center-Vector2(17,23),Vector2(34,46)),ink,false,1)
		for i in 5:draw_line(center+Vector2(-10,-14+i*7),center+Vector2(10,-14+i*7),ink,1)
	else:draw_circle(center,18,ink,false,1)
	if selected:
		draw_polyline(PackedVector2Array([Vector2(size.x-20,47),Vector2(size.x-17,50),Vector2(size.x-20,53)]),Color(1,1,1,0.65),1,true)
