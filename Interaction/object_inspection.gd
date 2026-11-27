extends CanvasLayer

var active := false
var target: StaticBody3D
var saved_layer := 0
var original_visible := true
var overlay: Control
var viewport: SubViewport
var pivot: Node3D
var camera: Camera3D
var dragging := false
var closing := false
var motion: Tween
var zoom := 2.6
var rotation_target := Vector2.ZERO
var texture_rect: TextureRect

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
	GamePresentation.pause_rendering(false)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	target.collision_layer = 0
	source.hide()
	rotation_target = Vector2.ZERO
	zoom = 2.6
	build_overlay(object, source)
	get_window().size_changed.connect(resize_preview)
	resize_preview()
	overlay.modulate.a = 0.0
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_property(overlay,"modulate:a",1.0,0.16)
	UIGlobal.play_ui_click()

func build_overlay(object: StaticBody3D, source: Node3D) -> void:
	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.025,0.027,0.03,1.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.size = Vector2i(640,640)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	overlay.add_child(viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0,0,0,0)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.88,0.91,1)
	environment.environment.ambient_light_energy = 0.55
	viewport.add_child(environment)
	camera = Camera3D.new()
	camera.position.z = zoom
	camera.fov = 38
	viewport.add_child(camera)
	camera.make_current()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35,-35,0)
	light.light_energy = 1.25
	viewport.add_child(light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(20,140,0)
	fill.light_energy = 0.45
	viewport.add_child(fill)
	pivot = Node3D.new()
	viewport.add_child(pivot)
	var model := Node3D.new()
	pivot.add_child(model)
	var bounds := copy_visuals(source,source,model)
	var dimension := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	model.scale = Vector3.ONE * (1.05 / maxf(dimension,0.01))
	model.position = -bounds.get_center() * model.scale.x
	texture_rect = TextureRect.new()
	texture_rect.texture = viewport.get_texture()
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(texture_rect)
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
	back.text = "DEVOLVER     E / ESC"
	back.add_theme_font_override("font",UIGlobal.FONTE)
	back.add_theme_font_size_override("font_size",20)
	back.custom_minimum_size = Vector2(220,48)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -272;back.offset_top = 24;back.offset_right = -32;back.offset_bottom = 72
	back.pressed.connect(finish)
	overlay.add_child(back)

func label(text: String, size: int) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font",UIGlobal.ui_font)
	result.add_theme_font_size_override("font_size",size)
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
			model.add_child(text_clone)
			text_clone.transform = source.global_transform.affine_inverse() * child.global_transform
		if child is MeshInstance3D and child.mesh:
			var clone := MeshInstance3D.new()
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

func resize_preview() -> void:
	if not active or not is_instance_valid(overlay):return
	var size := get_viewport().get_visible_rect().size
	var side := minf(size.x-64,size.y-200)
	texture_rect.position = Vector2((size.x-side)/2,64)
	texture_rect.size = Vector2(side,side)

func _input(event: InputEvent) -> void:
	if not active or closing:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_E,KEY_ESCAPE]:
			get_viewport().set_input_as_handled();finish();return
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
	camera.position.z = lerpf(camera.position.z,zoom,1-exp(-18*delta))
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
	if is_instance_valid(target):
		if target.tree_exiting.is_connected(restore):target.tree_exiting.disconnect(restore)
		target.collision_layer=saved_layer
		target.em_exame=false
		var visual:=target.get_node_or_null(target.visual) as Node3D
		if visual:visual.visible=original_visible
	if get_window().size_changed.is_connected(resize_preview):get_window().size_changed.disconnect(resize_preview)
	if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if is_instance_valid(overlay):
		remove_child(overlay);overlay.queue_free()
	active=false;closing=false;target=null
	if is_instance_valid(GamePresentation):GamePresentation.resume_rendering()
	get_tree().paused=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if get_window().has_focus() else Input.MOUSE_MODE_VISIBLE
