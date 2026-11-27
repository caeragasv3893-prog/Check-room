extends Node

# Pause keeps the last game frame on the GPU; native UI has no 3D/post-processing work.
const MENU_FPS := 120
var game_viewport: SubViewport
var background_layer: CanvasLayer
var background: TextureRect
var scene: Node3D
var world_root: Node3D
var menu_active := false
var attaching := false
var resize_pending := false
var uses_separate_rendering := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	create_game_viewport()
	background_layer = CanvasLayer.new()
	background_layer.layer = -100
	add_child(background_layer)
	background = TextureRect.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background.texture = game_viewport.get_texture()
	background_layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The window only draws native UI and the already-composited game texture.
	var native := get_viewport()
	native.disable_3d = true
	native.msaa_3d = Viewport.MSAA_DISABLED
	native.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	native.use_taa = false
	native.scaling_3d_scale = 1.0
	native.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	native.size_changed.connect(sync_size)
	get_tree().scene_changed.connect(attach_current_scene)
	sync_size()
	attach_current_scene.call_deferred()

func create_game_viewport() -> void:
	game_viewport = SubViewport.new()
	game_viewport.name = "GameViewport"
	game_viewport.world_3d = get_viewport().world_3d
	game_viewport.audio_listener_enable_3d = true
	game_viewport.audio_listener_enable_2d = true
	game_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game_viewport.handle_input_locally = true
	add_child(game_viewport)

func attach_current_scene() -> void:
	attach_scene(get_tree().current_scene)

func attach_scene(next_scene: Node) -> void:
	if attaching or not next_scene is Node3D or next_scene == scene:
		return
	attaching = true
	scene = next_scene
	# F6 on a standalone player/room keeps its original native viewport and node hierarchy.
	uses_separate_rendering = scene.has_node("Player") and scene.has_node("MenuPausa")
	if not uses_separate_rendering:
		get_viewport().disable_3d = false
		background.hide()
		if is_instance_valid(game_viewport):
			game_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		scene.tree_exiting.connect(on_scene_exiting, CONNECT_ONE_SHOT)
		attaching = false
		var graphics := get_node_or_null("/root/GraphicsSettings")
		if graphics:
			graphics.call_deferred("apply_all")
		return
	var native := get_viewport()
	native.disable_3d = true
	native.msaa_3d = Viewport.MSAA_DISABLED
	native.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	native.use_taa = false
	native.scaling_3d_scale = 1.0
	native.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	background.show()
	if not is_instance_valid(game_viewport):
		create_game_viewport()
		background.texture = game_viewport.get_texture()
	var children := scene.get_children()
	# The scene root and its menus stay under the window; only its 3D branch moves.
	game_viewport.reparent(scene)
	world_root = Node3D.new()
	world_root.name = "World"
	game_viewport.add_child(world_root)
	for child in children:
		if child is Node3D:
			child.reparent(world_root)
			child.reset_physics_interpolation()
	scene.tree_exiting.connect(on_scene_exiting, CONNECT_ONE_SHOT)
	attaching = false
	sync_size()
	game_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if menu_active else SubViewport.UPDATE_ALWAYS
	var graphics := get_node_or_null("/root/GraphicsSettings")
	if graphics:
		graphics.call_deferred("apply_all")

func sync_size() -> void:
	if not is_instance_valid(game_viewport):
		return
	if menu_active:
		# Resizing a paused window must not destroy or redraw the cached background.
		resize_pending = true
		return
	var native := get_viewport()
	var pixels := Vector2i(native.get_texture().get_size())
	var logical := Vector2i(native.get_visible_rect().size)
	game_viewport.size = Vector2i(maxi(2, pixels.x), maxi(2, pixels.y))
	game_viewport.size_2d_override = logical
	game_viewport.size_2d_override_stretch = true
	resize_pending = false

func pause_rendering() -> void:
	if menu_active:
		return
	menu_active = true
	if is_instance_valid(game_viewport):
		game_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Engine.max_fps = MENU_FPS

func resume_rendering() -> void:
	if not menu_active:
		return
	menu_active = false
	sync_size()
	# Apply pending graphics once, before rendering the next game frame.
	var graphics := get_node_or_null("/root/GraphicsSettings")
	if graphics:
		graphics.call("apply_all")
	if is_instance_valid(game_viewport):
		game_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if not uses_separate_rendering or menu_active or not is_instance_valid(scene) or get_tree().paused:
		return
	# Both viewports share logical coordinates, including captured mouse deltas.
	game_viewport.push_input(event, true)
	if game_viewport.is_input_handled():
		get_viewport().set_input_as_handled()

func on_scene_exiting() -> void:
	scene = null
	world_root = null
	menu_active = false
	if get_tree():
		get_tree().paused = false
