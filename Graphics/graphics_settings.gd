extends Node

signal changed
const FLASHLIGHT_PROJECTOR := preload("res://Graphics/Lanterna_Projetor.tres")
const CONFIG_PATH := "user://checkroom_graphics.cfg"
const PROFILE_NAMES := ["Muito baixo", "Baixo", "Médio", "Alto", "Ultra"]
# Screen preferences are independent of the quality profiles.
const DEFAULTS := {
	"profile": 2, "scale": 0.85, "upscale": 1, "aa": 2,
	"filter": 2, "materials": 1, "shadows": 1, "flashlight_shadows": true,
	"reflections": true, "ssr": 0, "ssao": 1, "ssil": 0,
	"glow": true, "beam": 1, "particles": 1, "lens": 1,
	"flashlight": 1, "fps_limit": 60, "show_fps": false, "brightness": 1.0
}
const PREVIOUS_PROFILES := [
	[0.50, 0, 0, 0, 0, 0, false, false, 0, 0, 0, false, 0, 0, 0, 0],
	[0.65, 1, 1, 1, 0, 0, false, false, 0, 0, 0, false, 0, 0, 1, 1],
	[0.85, 1, 1, 2, 1, 1, true, true, 0, 1, 0, true, 1, 1, 1, 1],
	[1.00, 1, 2, 3, 2, 2, true, true, 1, 2, 1, true, 2, 2, 2, 2],
	[1.25, 0, 3, 4, 2, 3, true, true, 3, 3, 3, true, 2, 3, 2, 2]
]
const LIMITS := {
	"profile": [-1, 4], "scale": [0.5, 1.25], "upscale": [0, 2], "aa": [0, 5],
	"filter": [0, 4], "materials": [0, 2], "shadows": [0, 3],
	"ssr": [0, 3], "ssao": [0, 3], "ssil": [0, 3], "beam": [0, 2],
	"particles": [0, 3], "lens": [0, 2], "flashlight": [0, 2],
	"fps_limit": [0, 240], "brightness": [0.7, 1.5]
}
const PROFILE_KEYS := ["scale", "upscale", "aa", "filter", "materials", "shadows", "flashlight_shadows", "reflections", "ssr", "ssao", "ssil", "glow", "beam", "particles", "lens", "flashlight"]
const PROFILES := [
	[0.50, 0, 0, 0, 0, 0, false, false, 0, 0, 0, false, 0, 0, 0, 0],
	[0.65, 1, 1, 1, 0, 0, false, false, 0, 0, 0, false, 0, 0, 1, 1],
	[0.85, 1, 2, 2, 1, 1, true, true, 0, 1, 0, true, 1, 1, 1, 1],
	[1.00, 1, 2, 3, 2, 2, true, true, 1, 2, 1, true, 2, 2, 2, 2],
	[1.25, 0, 3, 4, 2, 3, true, true, 3, 3, 3, true, 2, 3, 2, 2]
]
var settings: Dictionary = DEFAULTS.duplicate()
var apply_pending := false
var overlay: CanvasLayer
var fps_label: Label
var notice: Label
var notice_time := 0.0
var fps_time := 0.0
var forward_plus := false
var compatibility := false
var applied_ssao := -1
var applied_supersampling := false
var applied_ssil := -1
var applied_shadow_filter := -1
var material_resources: Array[ShaderMaterial] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var method := RenderingServer.get_current_rendering_method()
	forward_plus = method == "forward_plus"
	compatibility = method == "gl_compatibility"
	load_settings()
	for path in ["res://Assets/Texture/Lobby/Mosaico.tres", "res://Assets/Texture/Lobby/Parede.tres"]:
		var resource := load(path) as ShaderMaterial
		if resource:
			material_resources.append(resource)
	create_overlay()
	add_child(preload("res://UI/performance_overlay.gd").new())
	get_tree().node_added.connect(on_node_added)
	if "--safe-graphics" in OS.get_cmdline_user_args():
		set_profile(0)
		show_notice("MUITO BAIXO ATIVO — ESC > DEFINIÇÕES > GRÁFICOS")
	else:
		apply_all.call_deferred()

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	for key in DEFAULTS:
		var value: Variant = config.get_value("graphics", key, DEFAULTS[key])
		if typeof(DEFAULTS[key]) == TYPE_BOOL:
			if typeof(value) == TYPE_BOOL:
				settings[key] = value
		elif typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)):
			var bounds: Array = LIMITS[key]
			settings[key] = clampf(float(value), bounds[0], bounds[1]) if typeof(DEFAULTS[key]) == TYPE_FLOAT else clampi(int(value), bounds[0], bounds[1])
	# Update saved official profiles; individual custom settings remain untouched.
	var previous_profile := int(settings.profile)
	if int(config.get_value("graphics", "schema", 1)) < 2 and previous_profile >= 0:
		var matches := true
		for i in PROFILE_KEYS.size():
			if not is_equal_approx(float(settings[PROFILE_KEYS[i]]), float(PREVIOUS_PROFILES[previous_profile][i])):
				matches = false
		if matches:
			for i in PROFILE_KEYS.size():
				settings[PROFILE_KEYS[i]] = PROFILES[previous_profile][i]
	# Never leave a stale preset label on a hand-edited configuration.
	detect_profile()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "schema", 2)
	for key in settings:
		config.set_value("graphics", key, settings[key])
	if config.save(CONFIG_PATH) != OK:
		show_notice("Não foi possível guardar as definições de gráficos.")

func set_profile(index: int) -> void:
	index = clampi(index, 0, PROFILES.size() - 1)
	for i in PROFILE_KEYS.size():
		settings[PROFILE_KEYS[i]] = PROFILES[index][i]
	settings.profile = index
	apply_all()
	save_settings()
	changed.emit()

func set_option(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key) or key == "profile":
		return
	if typeof(DEFAULTS[key]) == TYPE_BOOL:
		settings[key] = bool(value)
	else:
		var bounds: Array = LIMITS[key]
		settings[key] = clampf(float(value), bounds[0], bounds[1]) if typeof(DEFAULTS[key]) == TYPE_FLOAT else clampi(int(value), bounds[0], bounds[1])
	# Reconstruction algorithms cannot downsample a supersampled image.
	if key == "scale" and float(settings.scale) > 1.0:
		settings.upscale = 0
	elif key == "upscale" and int(settings.upscale) > 0 and float(settings.scale) > 1.0:
		settings.scale = 1.0
	# FSR 2 supplies its own temporal AA; selecting another AA switches to FSR 1.
	if key == "upscale" and int(settings.upscale) == 2:
		settings.aa = 0
	elif key == "aa" and int(settings.aa) != 0 and int(settings.upscale) == 2:
		settings.upscale = 1
	detect_profile()
	apply_all()
	save_settings()
	changed.emit()

func detect_profile() -> void:
	settings.profile = -1
	for index in PROFILES.size():
		var matches := true
		for i in PROFILE_KEYS.size():
			if not is_equal_approx(float(settings[PROFILE_KEYS[i]]), float(PROFILES[index][i])):
				matches = false
				break
		if matches:
			settings.profile = index
			return

func reset_settings() -> void:
	settings = DEFAULTS.duplicate()
	apply_all()
	save_settings()
	changed.emit()

func on_node_added(node: Node) -> void:
	if node is Light3D or node is WorldEnvironment or node is ReflectionProbe or node is CPUParticles3D or node.name in [&"Bodycam", &"Feixe"]:
		if not apply_pending:
			apply_pending = true
			apply_all.call_deferred()

func get_game_viewport() -> Viewport:
	return get_viewport()

func uses_flashlight_projector() -> bool:
	return int(settings.flashlight) > 0 and not compatibility

func apply_all() -> void:
	if GamePresentation.menu_active:
		# Keep preferences live, but defer expensive render-target/shader changes until Continue.
		apply_pending = true
		Engine.max_fps = GamePresentation.MENU_FPS
		refresh_fps_overlay()
		return
	apply_pending = false
	var viewport := get_game_viewport()
	if not is_instance_valid(viewport):
		apply_pending = true
		return
	var scale := float(settings.scale)
	var reconstruction := int(settings.upscale) if (forward_plus or int(settings.upscale) != 2) and not compatibility and scale <= 1.0 else 0
	# Reset the old reconstruction before crossing native resolution, then set the new one last.
	if viewport.scaling_3d_scale > 1.0 or scale > 1.0 or viewport.scaling_3d_mode == 2:
		viewport.scaling_3d_mode = 0
	var aa := int(settings.aa)
	viewport.msaa_3d = aa - 1 if aa in [2, 3, 4] else 0
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == 1 and not compatibility else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = aa == 5 and forward_plus
	viewport.scaling_3d_scale = scale
	viewport.scaling_3d_mode = reconstruction
	viewport.mesh_lod_threshold = [4.0, 2.0, 1.0][int(settings.materials)]
	if int(settings.shadows) > 0:
		viewport.positional_shadow_atlas_size = [0, 2048, 2048, 4096][int(settings.shadows)]
	elif bool(settings.flashlight_shadows):
		viewport.positional_shadow_atlas_size = 1024
	else:
		# The projector needs a depth channel even when no geometry casts shadows.
		viewport.positional_shadow_atlas_size = 512 if uses_flashlight_projector() else 0
	# Four quadrants with 1, 1, 4 and 4 slots suit the small indoor light count.
	viewport.positional_shadow_atlas_quad_0 = 1
	viewport.positional_shadow_atlas_quad_1 = 1
	viewport.positional_shadow_atlas_quad_2 = 2
	viewport.positional_shadow_atlas_quad_3 = 2
	RenderingServer.viewport_set_anisotropic_filtering_level(viewport.get_viewport_rid(), int(settings.filter))
	if applied_shadow_filter != int(settings.shadows):
		applied_shadow_filter = int(settings.shadows)
		RenderingServer.positional_soft_shadow_filter_set_quality([0, 2, 3, 4][applied_shadow_filter])
	if forward_plus:
		var supersampling := scale > 1.0
		if applied_ssao != int(settings.ssao) or supersampling != applied_supersampling:
			applied_ssao = int(settings.ssao)
			RenderingServer.environment_set_ssao_quality(maxi(0, applied_ssao - 1), supersampling or applied_ssao < 3, 0.5, 2, 50.0, 300.0)
		if applied_ssil != int(settings.ssil) or supersampling != applied_supersampling:
			applied_ssil = int(settings.ssil)
			RenderingServer.environment_set_ssil_quality(maxi(0, applied_ssil - 1), supersampling or applied_ssil < 3, 0.5, 2, 50.0, 300.0)
		applied_supersampling = supersampling
	Engine.max_fps = int(settings.fps_limit)
	for material in material_resources:
		material.set_shader_parameter("qualidade", int(settings.materials))
	if get_tree().current_scene:
		apply_nodes(get_tree().current_scene)
	refresh_fps_overlay()

func apply_nodes(node: Node) -> void:
	if node is WorldEnvironment and node.environment:
		var environment: Environment = node.environment
		environment.ssr_enabled = forward_plus and int(settings.ssr) > 0
		environment.ssr_max_steps = [16, 24, 40, 64][int(settings.ssr)]
		environment.ssao_enabled = forward_plus and int(settings.ssao) > 0
		environment.ssao_intensity = 0.70
		environment.ssao_detail = 0.25
		environment.ssao_power = 1.0
		environment.ssil_enabled = forward_plus and int(settings.ssil) > 0
		environment.glow_enabled = not compatibility and bool(settings.glow)
		environment.tonemap_exposure = 1.25 * float(settings.brightness)
		# Compatibility lacks AgX exposure; adjustments keep the brightness control usable.
		environment.adjustment_brightness = float(settings.brightness) if compatibility else 1.0
	elif node is Light3D:
		if not node.has_meta("graphics_original_shadow"):
			node.set_meta("graphics_original_shadow", node.shadow_enabled)
			node.set_meta("graphics_original_caster_mask", node.shadow_caster_mask)
		# PCF avoids the grainy PCSS penumbra in low-resolution shadow maps.
		node.light_size = 0.0
		node.shadow_normal_bias = 0.8
		node.shadow_bias = 0.08
		node.shadow_blur = 1.4
		node.shadow_caster_mask = int(node.get_meta("graphics_original_caster_mask"))
		if int(settings.shadows) < 2:
			node.shadow_caster_mask &= ~(1 << 19)
		if node.name == &"Lanterna":
			var projected := uses_flashlight_projector()
			node.shadow_enabled = bool(settings.flashlight_shadows) or projected
			if not bool(settings.flashlight_shadows):
				# Godot requires shadow data for projectors. Zero casters keeps real shadows off.
				node.shadow_caster_mask = 0
			node.light_projector = FLASHLIGHT_PROJECTOR if projected else null
		elif node.name == &"HaloDifuso":
			node.visible = int(settings.flashlight) == 2
		else:
			node.shadow_enabled = bool(node.get_meta("graphics_original_shadow")) and int(settings.shadows) > 0
	elif node is ReflectionProbe:
		node.visible = bool(settings.reflections)
		node.enable_shadows = int(settings.shadows) > 0
		node.mesh_lod_threshold = get_game_viewport().mesh_lod_threshold
	elif node is CPUParticles3D and node.name == &"Poeira":
		var count: int = [1, 30, 60, 90][int(settings.particles)]
		node.visible = int(settings.particles) > 0
		node.emitting = int(settings.particles) > 0
		if node.amount != count:
			node.amount = count
	elif node is MeshInstance3D and node.name == &"Feixe":
		node.visible = int(settings.beam) > 0
		if node.mesh and node.mesh.surface_get_material(0) is ShaderMaterial:
			node.mesh.surface_get_material(0).set_shader_parameter("samples", 12 if int(settings.beam) < 2 else 24)
	elif node is CanvasLayer and node.name == &"Bodycam":
		node.visible = int(settings.lens) > 0
		var capture := node.get_node_or_null("Captura") as BackBufferCopy
		if capture:
			capture.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if int(settings.lens) > 0 else BackBufferCopy.COPY_MODE_DISABLED
		var lens := node.get_node_or_null("Lente") as ColorRect
		if lens and lens.material is ShaderMaterial:
			lens.material.set_shader_parameter("blur_borda", 1.8 if int(settings.lens) == 2 else 0.0)
	for child in node.get_children():
		apply_nodes(child)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		set_profile(0)
		show_notice("MUITO BAIXO ATIVO — ESC > DEFINIÇÕES > GRÁFICOS")
		get_viewport().set_input_as_handled()

func create_overlay() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 110
	add_child(overlay)
	fps_label = Label.new()
	fps_label.position = Vector2(16, 12)
	fps_label.add_theme_font_size_override("font_size", 16)
	fps_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	fps_label.add_theme_constant_override("shadow_outline_size", 4)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(fps_label)
	notice = Label.new()
	notice.position = Vector2(16, 42)
	notice.add_theme_font_size_override("font_size", 16)
	notice.add_theme_color_override("font_shadow_color", Color.BLACK)
	notice.add_theme_constant_override("shadow_outline_size", 4)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(notice)

func show_notice(message: String) -> void:
	if notice:
		notice.text = message
		notice_time = 4.0
		notice.modulate.a = 1.0
		notice.show()

func _process(delta: float) -> void:
	if bool(settings.show_fps):
		fps_time += delta
		if fps_time >= 0.25:
			fps_time = 0.0
			refresh_fps_overlay()
	if notice_time > 0.0:
		notice_time -= delta
		notice.modulate.a = minf(1.0, notice_time)
		if notice_time <= 0.0:
			notice.hide()

func refresh_fps_overlay() -> void:
	if not fps_label:
		return
	fps_label.visible = bool(settings.show_fps)
	if GamePresentation.menu_active:
		# Keep live menu FPS separate from the last gameplay counter in the captured frame.
		fps_label.position = Vector2(maxf(16.0, get_viewport().get_visible_rect().size.x - 180.0), 12)
		fps_label.text = "Menu · %d FPS" % Engine.get_frames_per_second()
	else:
		fps_label.position = Vector2(16, 12)
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
