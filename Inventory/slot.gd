extends Button

var item_name := ""
var icon_kind := 0
var occupied := false
var selected := false

func _ready() -> void:
	custom_minimum_size = Vector2(140,104)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if occupied else Control.CURSOR_ARROW
	focus_mode = Control.FOCUS_ALL if occupied else Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(func():
		if occupied: UIGlobal.play_ui_hover()
		queue_redraw()
	)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)
	var caption := Label.new()
	caption.text = item_name
	caption.add_theme_font_override("font",UIGlobal.ui_font)
	caption.add_theme_font_size_override("font_size",14)
	caption.add_theme_color_override("font_color",Color("e6e4de"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left=8;caption.offset_right=-8;caption.offset_top=-29;caption.offset_bottom=-8
	accessibility_name = item_name if occupied else "Espaço livre"

func _draw() -> void:
	var hot := occupied and (is_hovered() or has_focus())
	draw_rect(Rect2(Vector2.ONE,size-Vector2.ONE*2),Color(1,1,1,0.09 if hot else 0.025))
	draw_rect(Rect2(Vector2.ONE,size-Vector2.ONE*2),Color(1,1,1,0.85 if selected else (0.3 if hot else 0.10)),false,1)
	var center := Vector2(size.x/2,39)
	if not occupied:
		draw_line(center-Vector2(4,0),center+Vector2(4,0),Color(1,1,1,0.12))
		return
	var ink := Color("d8d3c5")
	if icon_kind == 0:
		draw_rect(Rect2(center-Vector2(27,17),Vector2(54,34)),ink,false,1.5)
		draw_rect(Rect2(center-Vector2(19,9),Vector2(10,12)),ink)
		for i in 3:draw_line(center+Vector2(-2,-7+i*6),center+Vector2(19,-7+i*6),ink,1)
	elif icon_kind == 1:
		draw_rect(Rect2(center-Vector2(18,24),Vector2(36,48)),ink,false,1.5)
		for i in 5:draw_line(center+Vector2(-10,-14+i*7),center+Vector2(10,-14+i*7),ink,1)
	else:
		draw_circle(center,20,ink,false,1.5)
