extends Node

# Gameplay uses the native viewport. The background is captured only when opening pause.
const MENU_FPS := 120
var menu_active := false
var scene: Node3D
var background_layer: CanvasLayer
var background: TextureRect
var canvas_states: Array[Dictionary] = []
var copy_states: Array[Dictionary] = []
var previous_disable_3d := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	background_layer = CanvasLayer.new()
	background_layer.layer = -100
	add_child(background_layer)
	background = TextureRect.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background_layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.hide()
	get_tree().scene_changed.connect(attach_current_scene)
	attach_current_scene.call_deferred()

func attach_current_scene() -> void:
	attach_scene(get_tree().current_scene)

func attach_scene(next_scene: Node) -> void:
	if not next_scene is Node3D or next_scene == scene:
		return
	scene = next_scene
	scene.tree_exiting.connect(on_scene_exiting, CONNECT_ONE_SHOT)

func pause_rendering(capture_background: bool = true) -> void:
	if menu_active:
		return
	var native := get_viewport()
	previous_disable_3d = native.disable_3d
	# One readback on opening; no extra viewport, full-screen copy or input proxy during play.
	if capture_background and DisplayServer.get_name() != "headless":
		var image := native.get_texture().get_image()
		if image and not image.is_empty():
			background.texture = ImageTexture.create_from_image(image)
			background.show()
	canvas_states.clear()
	copy_states.clear()
	var current := get_tree().current_scene
	if current:
		for node in current.find_children("*", "CanvasLayer", true, false):
			if not node.is_in_group("clean_menu"):
				canvas_states.append({"node": weakref(node), "visible": node.visible})
				node.hide()
		for node in current.find_children("*", "BackBufferCopy", true, false):
			copy_states.append({"node": weakref(node), "mode": node.copy_mode})
			node.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	menu_active = true
	native.disable_3d = true
	var graphics := get_node_or_null("/root/GraphicsSettings")
	if graphics:
		graphics.call("refresh_fps_overlay")
	Engine.max_fps = MENU_FPS

func restore_rendering_state() -> void:
	get_viewport().disable_3d = previous_disable_3d
	for state in canvas_states:
		var node: Node = state.node.get_ref()
		if is_instance_valid(node):
			node.visible = state.visible
	for state in copy_states:
		var node: Node = state.node.get_ref()
		if is_instance_valid(node):
			node.copy_mode = state.mode
	canvas_states.clear()
	copy_states.clear()
	background.hide()
	background.texture = null
	menu_active = false

func resume_rendering() -> void:
	if not menu_active:
		return
	restore_rendering_state()
	# Apply queued preferences to the original viewport, once, before the next game frame.
	var graphics := get_node_or_null("/root/GraphicsSettings")
	if graphics:
		graphics.call("apply_all")

func on_scene_exiting() -> void:
	if menu_active:
		restore_rendering_state()
	scene = null
	if get_tree():
		get_tree().paused = false
