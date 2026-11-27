extends CanvasLayer

var active := false
var target: StaticBody3D
var saved_layer := 0
var original_visible := true
var overlay: Control
var pivot: Node3D
var camera: Camera3D
var dragging := false
var closing := false
var motion: Tween
var zoom := 2.6
var rotation_target := Vector2.ZERO
var canvas_states: Array[Dictionary] = []
var pickup: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 105

func begin(object: StaticBody3D) -> void:
	if active or not is_instance_valid(object) or get_tree().paused:
		return
	var source := object.get_node_or_null(object.visual) as Node3D
	if source == null:
		return
	active = true
	closing = false
	target = object
	target.em_exame = true
	target.tree_exiting.connect(restore, CONNECT_ONE_SHOT)
	saved_layer = target.collision_layer
	original_visible = source.visible
	camera = get_viewport().get_camera_3d()
	if camera == null:
		active = false
		target.em_exame = false
		target.tree_exiting.disconnect(restore)
		target = null
		return
	canvas_states.clear()
	for node in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
		if not node.is_in_group("clean_menu"):
			canvas_states.append({"node": weakref(node), "visible": node.visible})
			node.hide()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	target.collision_layer = 0
	source.hide()
	rotation_target = Vector2.ZERO
	zoom = 2.6
	build_overlay(object, source)
	overlay.modulate.a = 0.0
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_property(overlay,"modulate:a",1.0,0.16)
	UIGlobal.play_ui_click()

func build_overlay(object: StaticBody3D, source: Node3D) -> void:
	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pivot = Node3D.new()
	pivot.process_mode = Node.PROCESS_MODE_ALWAYS
	camera.add_child(pivot)
	pivot.position.z = -zoom * 0.25
	var model := Node3D.new()
	pivot.add_child(model)
	var bounds := copy_visuals(source,source,model)
	var dimension := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	model.scale = Vector3.ONE * (0.48 / maxf(dimension,0.01))
	model.position = -bounds.get_center() * model.scale.x
	# Lift the object from its world position into the inspection position.
	if Inventory.contains(object):
		pivot.position = Vector3(0,0,-0.85)
	else:
		pivot.global_position = source.global_position
	pickup = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	pickup.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pickup.tween_property(pivot,"position",Vector3(0,0,-zoom * 0.25),0.22)
	var light := OmniLight3D.new()
	light.position = Vector3(0.15,0.15,0.1)
	light.omni_range = 1.3
	light.light_energy = 0.7
	light.light_cull_mask = 1 << 18
	pivot.add_child(light)
	var text := VBoxContainer.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	text.offset_left = 48;text.offset_right = -48;text.offset_top = -140;text.offset_bottom = -28
	text.add_theme_constant_override("separation",8)
	overlay.add_child(text)
	var title := label(object.nome,28)
	title.add_theme_font_override("font",UIGlobal.FONTE)
	text.add_child(title)
	var description := label(object.descricao,18)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(description)
	var controls := label("ARRASTAR   Rodar     RODA   Aproximar     R   Repor",15)
	controls.modulate.a = 0.65
	text.add_child(controls)
	var back := preload("res://UI/clean_button.gd").new() as Button
	back.set("menu_font", UIGlobal.FONTE)
	back.set("font_size", 20)
	back.text = "VOLTAR     F / ESC" if Inventory.contains(object) else "DEVOLVER     E / ESC"
	back.add_theme_font_override("font",UIGlobal.FONTE)
	back.add_theme_font_size_override("font_size",20)
	back.custom_minimum_size = Vector2(220,48)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -272;back.offset_top = 24;back.offset_right = -32;back.offset_bottom = 72
	back.pressed.connect(finish)
	overlay.add_child(back)
	if not Inventory.contains(object) and Inventory.items.size() < Inventory.CAPACITY:
		var store := preload("res://UI/clean_button.gd").new() as Button
		store.set("menu_font",UIGlobal.FONTE)
		store.set("font_size",20)
		store.text="GUARDAR     G"
		store.custom_minimum_size=Vector2(220,48)
		overlay.add_child(store)
		store.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		store.offset_left=-272;store.offset_top=80;store.offset_right=-32;store.offset_bottom=128
		store.pressed.connect(Inventory.collect_inspected)

func label(text: String, size: int) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font",UIGlobal.ui_font)
	result.add_theme_font_size_override("font_size",size)
	result.add_theme_color_override("font_shadow_color",Color(0,0,0,0.9))
	result.add_theme_constant_override("shadow_offset_x",1)
	result.add_theme_constant_override("shadow_offset_y",2)
	result.add_theme_constant_override("shadow_outline_size",3)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func copy_visuals(node: Node, source: Node3D, model: Node3D) -> AABB:
	var bounds := AABB()
	var found := false
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*","Node3D",true,false))
	for child in nodes:
		if child is Label3D:
			var text_clone := child.duplicate() as Label3D
			text_clone.layers = 1 | (1 << 18)
			model.add_child(text_clone)
			text_clone.transform = source.global_transform.affine_inverse() * child.global_transform
		if child is MeshInstance3D and child.mesh:
			var clone := MeshInstance3D.new()
			clone.layers = 1 | (1 << 18)
			clone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			clone.mesh = child.mesh
			clone.material_override = child.material_override
			for index in child.mesh.get_surface_count():
				clone.set_surface_override_material(index,child.get_surface_override_material(index))
			model.add_child(clone)
			clone.transform = source.global_transform.affine_inverse() * child.global_transform
			var box: AABB = clone.transform * child.get_aabb()
			bounds = bounds.merge(box) if found else box
			found = true
	return bounds

func _input(event: InputEvent) -> void:
	if not active or closing:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == (KEY_F if Inventory.contains(target) else KEY_E):
			get_viewport().set_input_as_handled();finish();return
		if event.physical_keycode == KEY_G:
			get_viewport().set_input_as_handled()
			Inventory.collect_inspected()
			return
		if event.physical_keycode == KEY_R:
			rotation_target=Vector2.ZERO;zoom=2.6
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:dragging=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom+(-0.16 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.16),1.7,3.7)
			get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion and dragging:
		rotation_target += Vector2(event.relative.y,event.relative.x)*0.009
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not active or closing:return
	pivot.quaternion = pivot.quaternion.slerp(Quaternion.from_euler(Vector3(rotation_target.x,rotation_target.y,0)),1-exp(-18*delta))
	if not pickup or not pickup.is_running():
		pivot.position.z = lerpf(pivot.position.z,-zoom * 0.25,1-exp(-18*delta))
	if not is_instance_valid(target):finish()

func finish() -> void:
	if not active or closing:return
	closing=true;dragging=false
	if motion:motion.kill()
	UIGlobal.play_ui_click()
	motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_property(overlay,"modulate:a",0.0,0.12)
	motion.tween_callback(restore)

func restore() -> void:
	if motion:motion.kill()
	if pickup:pickup.kill()
	if is_instance_valid(pivot):
		pivot.get_parent().remove_child(pivot)
		pivot.queue_free()
	for state in canvas_states:
		var node: Node = state.node.get_ref()
		if is_instance_valid(node):node.visible = state.visible
	canvas_states.clear()
	if is_instance_valid(target):
		if target.tree_exiting.is_connected(restore):target.tree_exiting.disconnect(restore)
		target.collision_layer=saved_layer
		target.em_exame=false
		var visual:=target.get_node_or_null(target.visual) as Node3D
		if visual:visual.visible=original_visible
	if is_instance_valid(overlay):
		remove_child(overlay);overlay.queue_free()
	active=false;closing=false;target=null
	get_tree().paused=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if get_window().has_focus() else Input.MOUSE_MODE_VISIBLE
	Inventory.inspection_closed()
