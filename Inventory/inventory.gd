extends CanvasLayer

const CAPACITY := 6
const SLOT := preload("res://Inventory/slot.gd")
var items: Array[StaticBody3D] = []
var active := false
var closing := false
var opening := false
var open_generation := 0
var selected := -1
var return_after_inspection := false
var overlay: Control
var panel: Panel
var body: VBoxContainer
var grid: GridContainer
var count_label: Label
var item_title: Label
var description: Label
var examine_button: Button
var motion: Tween
var panel_width := 460.0
var empty_hint: Label
var detail_motion: Tween
var details_section: VBoxContainer
var selection_hint: Label

func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().scene_changed.connect(track_scene)
	track_scene.call_deferred()
	get_window().size_changed.connect(layout_panel)

func track_scene() -> void:
	var scene := get_tree().current_scene
	if scene and not scene.tree_exiting.is_connected(reset):scene.tree_exiting.connect(reset,CONNECT_ONE_SHOT)

func reset() -> void:
	return_after_inspection = false
	if active:close_immediate()
	items.clear()
	selected = -1

func contains(object: StaticBody3D) -> bool:
	return object in items

func collect_inspected() -> void:
	if not ObjectInspection.active or items.size() >= CAPACITY:return
	var object: StaticBody3D = ObjectInspection.target
	if not is_instance_valid(object) or contains(object):return
	ObjectInspection.restore()
	items.append(object)
	object.hide()
	object.collision_layer = 0
	selected = -1
	object.tree_exiting.connect(remove_item.bind(object),CONNECT_ONE_SHOT)
	open()

func remove_item(object: StaticBody3D) -> void:
	items.erase(object)
	selected = mini(selected,items.size()-1)
	if active:refresh()

func _input(event: InputEvent) -> void:
	if active and event is InputEventMouseMotion:
		set_keyboard_mode(false)
	if active and event is InputEventKey and event.pressed and event.physical_keycode in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		set_keyboard_mode(true)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var toggle: bool = event.physical_keycode == KEY_BACKSLASH or event.keycode == KEY_BACKSLASH or event.unicode == 92
	if active:
		if not opening and not closing and not items.is_empty():
			if event.physical_keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
				var step := -1 if event.physical_keycode in [KEY_UP,KEY_LEFT] else 1
				if event.physical_keycode in [KEY_UP,KEY_DOWN]:step*=2
				select_item(0 if selected<0 else posmod(selected+step,items.size()))
				grid.get_child(selected).grab_focus()
				get_viewport().set_input_as_handled()
				return
			if event.physical_keycode == KEY_F or (event.physical_keycode == KEY_ENTER and (get_viewport().gui_get_focus_owner()==null or get_viewport().gui_get_focus_owner().get_script()==SLOT)):
				get_viewport().set_input_as_handled()
				examine_selected()
				return
		if toggle or event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close()
	elif toggle and not ObjectInspection.active and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open()

func set_keyboard_mode(value: bool) -> void:
	if not is_instance_valid(panel):return
	for child in panel.find_children("*","Button",true,false):
		if child.has_method("set_keyboard_mode"):child.set_keyboard_mode(value)

func open() -> void:
	if active or ObjectInspection.active or get_tree().paused:return
	if not get_viewport().get_camera_3d():return
	active = true
	closing = false
	opening = true
	open_generation += 1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	opening = false
	build_ui()
	layout_panel()
	panel.position.x = get_viewport().get_visible_rect().size.x
	overlay.modulate.a = 0.0
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(panel,"position:x",get_viewport().get_visible_rect().size.x-panel_width,0.24)
	motion.tween_property(overlay,"modulate:a",1.0,0.18)
	UIGlobal.play_ui_click()

func build_ui() -> void:
	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	overlay.add_child(panel)
	var header := label("INVENTÁRIO",30,true)
	panel.add_child(header)
	header.position=Vector2(32,32)
	count_label = label("",13)
	panel.add_child(count_label)
	count_label.position=Vector2(34,80)
	count_label.modulate.a=1.0
	var close_button := button("FECHAR  \\",close,14)
	panel.add_child(close_button)
	close_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close_button.offset_left=-138;close_button.offset_right=-16;close_button.offset_top=28;close_button.offset_bottom=72
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left=24;scroll.offset_right=-24;scroll.offset_top=120;scroll.offset_bottom=-258
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",0)
	scroll.add_child(body)
	grid=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("v_separation",12)
	grid.add_theme_constant_override("h_separation",12)
	body.add_child(grid)
	empty_hint=label("Os objetos que guardares aparecem aqui.",16)
	empty_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	empty_hint.modulate.a=1.0
	empty_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_constant_override("separation",16)
	body.add_child(empty_hint)
	details_section=VBoxContainer.new()
	var details := details_section
	panel.add_child(details)
	details.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	details.offset_left=32;details.offset_right=-32;details.offset_top=-232;details.offset_bottom=-28
	details.add_theme_constant_override("separation",12)
	var separator := HSeparator.new()
	separator.modulate.a=0.2
	details.add_child(separator)
	item_title=label("",25,true)
	item_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item_title.max_lines_visible=2
	details.add_child(item_title)
	description=label("",16)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.max_lines_visible=3
	description.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	description.modulate.a=1.0
	details.add_child(description)
	examine_button=button("EXAMINAR    F",examine_selected,22)
	details.add_child(examine_button)
	selection_hint=label("Seleciona um objeto para ver os detalhes.",16)
	panel.add_child(selection_hint)
	selection_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	selection_hint.offset_left=32;selection_hint.offset_right=-32;selection_hint.offset_top=-96;selection_hint.offset_bottom=-32
	selection_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()

func refresh() -> void:
	if not active or not is_instance_valid(grid):return
	for child in grid.get_children():grid.remove_child(child);child.queue_free()
	count_label.text = "%d / %d     OBJETOS GUARDADOS" % [items.size(),CAPACITY]
	empty_hint.visible=items.is_empty()
	for index in CAPACITY:
		var slot := SLOT.new()
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		if index<items.size():
			slot.occupied=true
			slot.item_name=items[index].nome
			slot.icon_kind=items[index].icone_inventario
			slot.selected=index==selected
			slot.pressed.connect(select_item.bind(index))
			slot.focus_entered.connect(select_item.bind(index))
			slot.activated.connect(examine_selected)
		grid.add_child(slot)
	details_section.visible=selected>=0 and selected<items.size()
	selection_hint.visible=not details_section.visible and not items.is_empty()
	if selected>=0 and selected<items.size():
		item_title.text=items[selected].nome
		description.text=items[selected].descricao
		examine_button.show()
	else:
		item_title.text="Ainda não tens objetos"
		description.text="Examina um objeto com E e guarda-o com G."
		examine_button.hide()

func select_item(index: int) -> void:
	if not active or opening or closing or index<0 or index>=items.size() or selected==index:return
	selected=index
	UIGlobal.play_ui_click()
	# Keep focus on the clicked slot while updating selection and details.
	for i in grid.get_child_count():
		grid.get_child(i).selected=i==selected
		grid.get_child(i).queue_redraw()
	details_section.show()
	selection_hint.hide()
	item_title.text=items[selected].nome
	description.text=items[selected].descricao
	examine_button.show()
	if detail_motion:detail_motion.kill()
	item_title.modulate.a=0.5
	detail_motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	detail_motion.tween_property(item_title,"modulate:a",1.0,0.12)

func examine_selected() -> void:
	if closing or selected<0 or selected>=items.size():return
	var object := items[selected]
	close_immediate()
	return_after_inspection=true
	ObjectInspection.begin(object)
	if not ObjectInspection.active:return_after_inspection=false

func inspection_closed() -> void:
	if not return_after_inspection:return
	return_after_inspection=false
	if not items.is_empty() and is_instance_valid(items[0]) and not items[0].is_queued_for_deletion():
		open.call_deferred()

func close() -> void:
	if not active or closing:return
	if opening:
		close_immediate()
		return
	closing=true
	if motion:motion.kill()
	UIGlobal.play_ui_click()
	motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	motion.tween_property(panel,"position:x",get_viewport().get_visible_rect().size.x,0.18)
	motion.tween_property(overlay,"modulate:a",0.0,0.18)
	motion.chain().tween_callback(close_immediate)

func close_immediate() -> void:
	open_generation += 1
	if motion:motion.kill()
	if detail_motion:detail_motion.kill()
	if is_instance_valid(overlay):remove_child(overlay);overlay.queue_free()
	active=false;closing=false;opening=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if get_window().has_focus() else Input.MOUSE_MODE_VISIBLE

func layout_panel() -> void:
	if not active or not is_instance_valid(panel):return
	var size := get_viewport().get_visible_rect().size
	panel_width=minf(460,size.x)
	panel.size=Vector2(panel_width,size.y)
	if motion and motion.is_running():motion.kill();overlay.modulate.a=1
	panel.position=Vector2(size.x-panel_width,0)
	if closing:close_immediate()

func label(text: String, size: int, heading: bool=false) -> Label:
	var result := Label.new()
	result.text=text
	result.add_theme_font_override("font",UIGlobal.FONTE if heading else UIGlobal.ui_font)
	result.add_theme_font_size_override("font_size",size)
	result.add_theme_color_override("font_color",Color("f5f4ef"))
	result.add_theme_color_override("font_outline_color",Color(0,0,0,0.95))
	result.add_theme_constant_override("outline_size",3)
	result.add_theme_color_override("font_shadow_color",Color(0,0,0,0.65))
	result.add_theme_constant_override("shadow_offset_y",1)
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return result

# Inventory actions use their own visual states; the pause menu is unchanged.
func button(text: String, action: Callable, size: int) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(0,48)
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.add_theme_font_override("font",UIGlobal.FONTE)
	result.add_theme_font_size_override("font_size",size)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		result.add_theme_color_override(state,Color("f5f4ef"))
	result.add_theme_color_override("font_outline_color",Color(0,0,0,0.95))
	result.add_theme_constant_override("outline_size",3)
	result.add_theme_stylebox_override("normal",action_style(0.0,0.34))
	result.add_theme_stylebox_override("hover",action_style(0.065,0.68))
	result.add_theme_stylebox_override("pressed",action_style(0.12,0.88))
	result.add_theme_stylebox_override("hover_pressed",action_style(0.12,0.88))
	var focus := action_style(0.0,0.9)
	focus.draw_center = false
	result.add_theme_stylebox_override("focus",focus)
	result.mouse_entered.connect(UIGlobal.play_ui_hover)
	result.pressed.connect(UIGlobal.play_ui_click)
	result.pressed.connect(action)
	return result

func action_style(fill_alpha: float, border_alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1,1,1,fill_alpha)
	style.border_color = Color(0.95,0.95,0.92,border_alpha)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.shadow_color = Color(0,0,0,0.35)
	style.shadow_size = 2
	return style
