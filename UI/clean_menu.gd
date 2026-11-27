extends CanvasLayer

const WHITE := Color("efeee9")
const SECONDARY := Color("a9a8a4")
const BUTTON_SCRIPT := preload("res://UI/clean_button.gd")
const SWITCH_SCRIPT := preload("res://UI/clean_switch.gd")
var menu_aberto := false
var quitting := false
var page := "playing"
var category := "camera"
var keyboard_navigation := false
var graphics_category := "general"
var graphics_controls: Dictionary = {}
var profile_caption: Label
const CHOICE_SCRIPT := preload("res://UI/clean_choice.gd")
var root: Control
var panel: PanelContainer
var content: VBoxContainer
var body: VBoxContainer
var details: VBoxContainer
var details_scroll: ScrollContainer
var detail_title: Label
var footer: Label
var detail_shade: ColorRect
var menu_font: FontVariation
var animation: Tween
var detail_animation: Tween
var first_focus: Control
var tabs: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	add_to_group("clean_menu")
	menu_font = FontVariation.new()
	menu_font.base_font = UIGlobal.FONTE
	menu_font.spacing_glyph = 1
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.68, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0.91), Color(0, 0, 0, 0.78), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0.04)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 1024
	texture.height = 4
	texture.fill_from = Vector2(0, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_shade = ColorRect.new()
	detail_shade.color = Color(0, 0, 0, 0.48)
	detail_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(detail_shade)
	detail_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_shade.hide()
	root.hide()
	get_window().focus_exited.connect(_ao_perder_foco)
	get_window().close_requested.connect(quit_game)
	get_tree().auto_accept_quit = false
	get_viewport().size_changed.connect(position_panel)
	GraphicsSettings.changed.connect(refresh_graphics_controls)

func _input(event: InputEvent) -> void:
	if ObjectInspection.active or Inventory.active:
		return
	if quitting:
		return
	if menu_aberto:
		if event is InputEventMouseMotion and event.relative.length_squared() > 0.0:
			set_navigation_mode(false)
		elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			set_navigation_mode(true)
			if get_viewport().gui_get_focus_owner() == null and first_focus:
				first_focus.grab_focus()
				get_viewport().set_input_as_handled()
				return
		elif event.is_action_pressed("ui_accept"):
			set_navigation_mode(true)
			if get_viewport().gui_get_focus_owner() == null and first_focus:
				first_focus.pressed.emit()
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if not menu_aberto:
			keyboard_navigation = false
			show_page("pause")
		elif page == "pause":
			close_menu()
		elif page == "graphics":
			show_page("settings")
		else:
			show_page("pause")

func set_navigation_mode(keyboard: bool, force: bool = false) -> void:
	if not force and keyboard_navigation == keyboard:
		return
	keyboard_navigation = keyboard
	for button in get_tree().get_nodes_in_group("text_menu_buttons"):
		button.call("set_keyboard_mode", keyboard)

func _ao_perder_foco() -> void:
	if not quitting and not menu_aberto and not ObjectInspection.active and not Inventory.active:
		show_page("pause")

func definir_pausa(abrir: bool) -> void:
	if abrir:
		show_page("pause")
	else:
		close_menu()

func show_page(next_page: String) -> void:
	if animation:
		animation.kill()
	if detail_animation:
		detail_animation.kill()
	for old in [panel, details_scroll, footer]:
		if is_instance_valid(old):
			old.queue_free()
	if get_viewport().gui_get_focus_owner():
		get_viewport().gui_release_focus()
	GamePresentation.pause_rendering()
	menu_aberto = true
	page = next_page
	detail_shade.visible = page != "pause"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	first_focus = null
	root.show()
	root.modulate.a = 0.0
	panel = PanelContainer.new()
	root.add_child(panel)
	var theme := Theme.new()
	theme.default_font = menu_font
	theme.default_font_size = 22
	panel.theme = theme
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 28)
	panel.add_child(content)
	footer = label_text("ESC   CONTINUAR" if page == "pause" else "ESC   VOLTAR", 14, SECONDARY)
	footer.add_theme_font_override("font", menu_font)
	root.add_child(footer)
	match page:
		"pause": build_pause()
		"settings": build_settings()
		"graphics": build_graphics()
		"controls": build_controls()
	position_panel()
	var resting_x := panel.position.x
	panel.position.x -= 12.0
	animation = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.tween_property(root, "modulate:a", 1.0, 0.18)
	animation.tween_property(panel, "position:x", resting_x, 0.22)
	set_navigation_mode(keyboard_navigation, true)
	if first_focus and keyboard_navigation:
		first_focus.call_deferred("grab_focus")

func position_panel() -> void:
	if not is_instance_valid(panel):
		return
	var viewport := get_viewport().get_visible_rect().size
	var left := clampf(viewport.x * 0.065, 36, 100)
	var width := minf(500.0, viewport.x * 0.43)
	var height := 430.0 if page == "pause" else (420.0 if page in ["settings", "graphics"] else 160.0)
	panel.size = Vector2(width, height)
	panel.position = Vector2(left, maxf(44.0, viewport.y * 0.86 - height) if page == "pause" else viewport.y * 0.21)
	if is_instance_valid(details_scroll):
		details_scroll.position = Vector2(viewport.x * 0.52, viewport.y * 0.21)
		details_scroll.size = Vector2(viewport.x * 0.41, viewport.y * 0.64)
	if is_instance_valid(footer):
		footer.position = Vector2(left + 24, viewport.y * 0.93)

func close_menu() -> void:
	if not menu_aberto:
		return
	if animation:
		animation.kill()
	if detail_animation:
		detail_animation.kill()
	menu_aberto = false
	page = "playing"
	if get_viewport().gui_get_focus_owner():
		get_viewport().gui_release_focus()
	animation = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.tween_property(root, "modulate:a", 0.0, 0.12)
	animation.tween_callback(finish_close)

func finish_close() -> void:
	if menu_aberto:
		return
	if not get_window().has_focus():
		show_page("pause")
		return
	root.hide()
	GamePresentation.resume_rendering()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false

func label_text(value: String, font_size: int = 20, color: Color = WHITE, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", UIGlobal.ui_bold if bold else UIGlobal.ui_font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func box(color: Color, radius: int = 0, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func heading(title: String) -> void:
	var label := label_text(title, 18, SECONDARY)
	label.add_theme_font_override("font", menu_font)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_child(label)
	content.add_child(margin)

func action_button(text: String, action: Callable, font_size: int = 40, height: float = 80) -> Button:
	var button := BUTTON_SCRIPT.new() as Button
	button.set("menu_font", menu_font)
	button.set("font_size", font_size)
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.pressed.connect(action)
	if not first_focus:
		first_focus = button
	return button

func build_pause() -> void:
	heading("EM PAUSA")
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	content.add_child(actions)
	actions.add_child(action_button("CONTINUAR", close_menu))
	actions.add_child(action_button("DEFINIÇÕES", show_page.bind("settings")))
	actions.add_child(action_button("CONTROLOS", show_page.bind("controls")))
	actions.add_child(action_button("SAIR DO JOGO", quit_game))

func create_details(title: String) -> void:
	details_scroll = ScrollContainer.new()
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(details_scroll)
	var theme := Theme.new()
	theme.default_font = UIGlobal.ui_font
	theme.default_font_size = 20
	details_scroll.theme = theme
	details = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 30)
	details_scroll.add_child(details)
	detail_title = label_text(title, 24)
	detail_title.add_theme_font_override("font", menu_font)
	details.add_child(detail_title)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 30)
	details.add_child(body)

func build_settings() -> void:
	heading("DEFINIÇÕES")
	var categories := VBoxContainer.new()
	categories.add_theme_constant_override("separation", 6)
	content.add_child(categories)
	tabs.clear()
	for pair in [["camera", "CÂMARA"], ["audio", "SOM"], ["display", "ECRÃ"]]:
		var button := action_button(pair[1], change_category.bind(pair[0]), 32, 64)
		categories.add_child(button)
		tabs[pair[0]] = button
		button.call("set_marked", pair[0] == category)
		if pair[0] == category:
			first_focus = button
	categories.add_child(action_button("GRÁFICOS", show_page.bind("graphics"), 32, 64))
	categories.add_child(action_button("VOLTAR", show_page.bind("pause"), 24, 62))
	create_details(category_title())
	build_category()
	var reset := action_button("REPOR PREDEFINIÇÕES", reset_options, 18, 48)
	details.add_child(reset)

func category_title() -> String:
	return "CÂMARA" if category == "camera" else ("SOM" if category == "audio" else "ECRÃ")

func reset_options() -> void:
	UIGlobal.reset_settings()
	show_page("settings")

func change_category(value: String) -> void:
	category = value
	for key in tabs:
		tabs[key].call("set_marked", key == category)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	detail_title.text = category_title()
	build_category()
	if detail_animation:
		detail_animation.kill()
	body.modulate.a = 0.0
	detail_animation = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	detail_animation.tween_property(body, "modulate:a", 1.0, 0.14)

func build_category() -> void:
	match category:
		"camera":
			slider("Campo de visão", "fov", 70, 110, 1, "°")
			slider("Sensibilidade do rato", "sensitivity", 0.0008, 0.006, 0.0001, "sensitivity")
			slider("Movimento da câmara", "motion", 0, 1, 0.05, "%")
			toggle("Inverter eixo vertical", "invert_y")
		"audio":
			slider("Volume geral", "master", 0, 1, 0.05, "%")
			slider("Ambiente", "ambience", 0, 1, 0.05, "%")
			slider("Passos", "steps", 0, 1, 0.05, "%")
		"display":
			toggle("Ecrã inteiro", "fullscreen")
			toggle("Sincronização vertical", "vsync")

# Shared native slider styling for every settings category.
# Native range input, step snapping, keyboard focus and drag signals are retained.
func slider_thumb(color: Color, center_color: Color) -> ImageTexture:
	var image := Image.create_empty(12,20,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(1,1,10,18),color)
	image.fill_rect(Rect2i(5,5,2,10),center_color)
	return ImageTexture.create_from_image(image)

func make_slider(title: String, low: float, high: float, step: float, initial: float) -> HSlider:
	var control := HSlider.new()
	control.min_value = low
	control.max_value = high
	control.step = step
	control.value = initial
	control.accessibility_name = title
	control.custom_minimum_size.y = 32
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# The mouse wheel scrolls the settings page instead of changing a value.
	control.scrollable = false

	var track := box(Color(1,1,1,0.18))
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var fill := box(Color("a9a8a4"))
	var highlight := box(WHITE)
	control.add_theme_stylebox_override("slider",track)
	control.add_theme_stylebox_override("grabber_area",fill)
	control.add_theme_stylebox_override("grabber_area_highlight",highlight)
	control.add_theme_icon_override("grabber",slider_thumb(WHITE,Color("444440")))
	control.add_theme_icon_override("grabber_highlight",slider_thumb(Color.WHITE,Color("161615")))
	control.add_theme_icon_override("grabber_disabled",slider_thumb(Color("777773"),Color("363633")))
	control.mouse_entered.connect(UIGlobal.play_ui_hover)
	control.drag_started.connect(UIGlobal.play_ui_click)
	return control

func slider(title: String, key: String, low: float, high: float, step: float, suffix: String) -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 12)
	body.add_child(group)
	var labels := HBoxContainer.new()
	group.add_child(labels)
	var title_label := label_text(title)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_child(title_label)
	var value := label_text("", 18, SECONDARY)
	labels.add_child(value)
	var slider_node := make_slider(title,low,high,step,float(UIGlobal.settings[key]))
	group.add_child(slider_node)
	var display := func(number: float):
		if suffix == "%": value.text = "%d%%" % roundi(number * 100)
		elif suffix == "sensitivity": value.text = "%.1f" % (number * 1000)
		else: value.text = str(roundi(number)) + suffix
	display.call(slider_node.value)
	slider_node.value_changed.connect(func(number: float):
		UIGlobal.set_option(key, number)
		display.call(number)
	)

func toggle(title: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 48
	body.add_child(row)
	var label := label_text(title)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var switch := SWITCH_SCRIPT.new() as Button
	switch.button_pressed = bool(UIGlobal.settings[key])
	switch.accessibility_name = title
	row.add_child(switch)
	switch.toggled.connect(func(value: bool): UIGlobal.set_option(key, value))

func build_controls() -> void:
	heading("CONTROLOS")
	content.add_child(action_button("VOLTAR", show_page.bind("pause"), 32, 72))
	create_details("TECLADO E RATO")
	body.add_theme_constant_override("separation", 18)
	for pair in [["Mover", "W A S D"], ["Olhar", "Rato"], ["Interagir / inspecionar", "E"], ["Examinar no inventário", "F"], ["Saltar", "Espaço"], ["Correr", "Shift"], ["Agachar", "Ctrl / C"], ["Lanterna", "F"], ["Inventário", "\\"], ["Guardar objeto em exame", "G"], ["Pausa", "Esc"], ["Gráficos mínimos", "F8"]]:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 34
		body.add_child(row)
		var label := label_text(pair[0])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(label_text(pair[1], 18, SECONDARY))


func quit_game() -> void:
	if quitting:
		return
	quitting = true
	if get_tree().current_scene:
		stop_audio(get_tree().current_scene)
	get_tree().paused = false
	await get_tree().create_timer(0.08, true).timeout
	get_tree().quit()

func stop_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
		node.call("stop")
		node.set("stream", null)
	for child in node.get_children():
		stop_audio(child)

func build_graphics() -> void:
	heading("GRÁFICOS")
	var categories := VBoxContainer.new()
	categories.add_theme_constant_override("separation", 6)
	content.add_child(categories)
	tabs.clear()
	for pair in [["general", "PERFIL E ECRÃ"], ["quality", "QUALIDADE"], ["lighting", "ILUMINAÇÃO"], ["effects", "EFEITOS"]]:
		var button := action_button(pair[1], change_graphics_category.bind(pair[0]), 28, 58)
		categories.add_child(button)
		tabs[pair[0]] = button
		button.call("set_marked", pair[0] == graphics_category)
		if pair[0] == graphics_category:
			first_focus = button
	categories.add_child(action_button("VOLTAR", show_page.bind("settings"), 24, 58))
	create_details(graphics_title())
	build_graphics_category()

func graphics_title() -> String:
	return {"general": "PERFIL E ECRÃ", "quality": "QUALIDADE", "lighting": "ILUMINAÇÃO", "effects": "EFEITOS"}[graphics_category]

func change_graphics_category(value: String) -> void:
	graphics_category = value
	for key in tabs:
		tabs[key].call("set_marked", key == value)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	details_scroll.scroll_vertical = 0
	detail_title.text = graphics_title()
	build_graphics_category()
	if detail_animation:
		detail_animation.kill()
	body.modulate.a = 0.0
	detail_animation = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	detail_animation.tween_property(body, "modulate:a", 1.0, 0.14)

func graphics_note(text: String) -> void:
	var note := label_text(text, 16, SECONDARY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)

func build_graphics_category() -> void:
	graphics_controls.clear()
	profile_caption = null
	match graphics_category:
		"general":
			graphics_choice("Perfil de gráficos", "profile", GraphicsSettings.PROFILE_NAMES, [0, 1, 2, 3, 4])
			profile_caption = label_text("", 16, SECONDARY)
			profile_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.add_child(profile_caption)
			graphics_slider("Resolução 3D", "scale", 0.5, 1.25, 0.05)
			graphics_note("Baixar a resolução 3D reduz o esforço da gráfica. O menu mantém a nitidez.")
			graphics_choice("Reconstrução de imagem", "upscale", ["Bilinear", "FSR 1", "FSR 2"], [0, 1, 2], not GraphicsSettings.compatibility)
			if GraphicsSettings.compatibility:
				graphics_note("Modo de compatibilidade ativo. Usa reconstrução bilinear e efeitos compatíveis com OpenGL.")
			graphics_choice("Limite de fotogramas", "fps_limit", ["Sem limite", "30 FPS", "45 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS", "165 FPS", "240 FPS"], [0, 30, 45, 60, 90, 120, 144, 165, 240])
			graphics_toggle("Mostrar FPS", "show_fps")
			graphics_note("F8 seleciona Muito baixo. As alterações ficam guardadas e são aplicadas ao continuar.")
			body.add_child(action_button("REPOR GRÁFICOS · MÉDIO", GraphicsSettings.reset_settings, 20, 56))
		"quality":
			if GraphicsSettings.compatibility:
				graphics_choice("Suavização de contornos", "aa", ["Desligada", "MSAA 2×", "MSAA 4×", "MSAA 8×"], [0, 2, 3, 4])
			else:
				graphics_choice("Suavização de contornos", "aa", ["Desligada", "FXAA", "MSAA 2×", "MSAA 4×", "MSAA 8×", "TAA"], [0, 1, 2, 3, 4, 5])
			graphics_note("FSR 2 já inclui suavização temporal. Selecionar outro método muda a reconstrução para FSR 1.")
			graphics_choice("Filtragem de texturas", "filter", ["Desligada", "2×", "4×", "8×", "16×"], [0, 1, 2, 3, 4])
			graphics_choice("Detalhe dos materiais", "materials", ["Baixo", "Médio", "Alto"], [0, 1, 2])
			graphics_note("Baixo simplifica as normais e a rugosidade. Alto acrescenta o acabamento especular dos materiais.")
		"lighting":
			graphics_choice("Sombras do cenário", "shadows", ["Desligadas", "Baixas", "Médias", "Altas"], [0, 1, 2, 3])
			graphics_toggle("Sombras da lanterna", "flashlight_shadows")
			graphics_toggle("Reflexos das salas", "reflections")
			graphics_choice("Reflexos de ecrã · SSR", "ssr", ["Desligados", "Baixos", "Médios", "Altos"], [0, 1, 2, 3], GraphicsSettings.forward_plus)
			graphics_choice("Oclusão ambiente · SSAO", "ssao", ["Desligada", "Baixa", "Média", "Alta"], [0, 1, 2, 3], GraphicsSettings.forward_plus)
			graphics_choice("Luz indireta · SSIL", "ssil", ["Desligada", "Baixa", "Média", "Alta"], [0, 1, 2, 3], GraphicsSettings.forward_plus)
			graphics_note("Para ganhar desempenho, começa por desligar SSR, SSIL e sombras. SSR, SSAO e SSIL requerem Forward+.")
		"effects":
			graphics_toggle("Brilho das luzes", "glow", not GraphicsSettings.compatibility)
			graphics_choice("Feixes de luz", "beam", ["Desligados", "Médios", "Altos"], [0, 1, 2])
			graphics_choice("Partículas de poeira", "particles", ["Desligadas", "Poucas", "Médias", "Muitas"], [0, 1, 2, 3])
			graphics_choice("Efeito da lente", "lens", ["Desligado", "Leve", "Completo"], [0, 1, 2])
			graphics_choice("Efeitos da lanterna", "flashlight", ["Simples", "Anéis", "Anéis e halo"], [0, 1, 2], not GraphicsSettings.compatibility)
			if GraphicsSettings.compatibility:
				graphics_note("A projeção dos anéis e o brilho avançado não estão disponíveis neste renderizador.")
			graphics_slider("Luminosidade", "brightness", 0.7, 1.5, 0.05)
	refresh_graphics_controls()

func graphics_choice(title: String, key: String, captions: Array, values: Array, available: bool = true) -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 8)
	body.add_child(group)
	group.add_child(label_text(title))
	var choice := CHOICE_SCRIPT.new() as HBoxContainer
	choice.set("title", title)
	choice.set("captions", captions)
	choice.set("values", values)
	choice.set("value", int(GraphicsSettings.settings[key]))
	choice.set("unavailable", not available)
	choice.set("label_override", "Indisponível neste modo")
	group.add_child(choice)
	graphics_controls[key] = choice
	choice.connect("value_changed", func(value: int):
		if key == "profile": GraphicsSettings.set_profile(value)
		else: GraphicsSettings.set_option(key, value)
	)

func graphics_toggle(title: String, key: String, available: bool = true) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 48
	body.add_child(row)
	var label := label_text(title)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var switch := SWITCH_SCRIPT.new() as Button
	switch.button_pressed = bool(GraphicsSettings.settings[key])
	switch.disabled = not available
	switch.accessibility_name = title
	row.modulate.a = 1.0 if available else 0.45
	row.add_child(switch)
	graphics_controls[key] = switch
	switch.toggled.connect(func(value: bool): GraphicsSettings.set_option(key, value))

func graphics_slider(title: String, key: String, low: float, high: float, step: float) -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 12)
	body.add_child(group)
	var labels := HBoxContainer.new()
	group.add_child(labels)
	var label := label_text(title)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_child(label)
	var value := label_text("", 18, SECONDARY)
	labels.add_child(value)
	var control := make_slider(title,low,high,step,float(GraphicsSettings.settings[key]))
	group.add_child(control)
	control.set_meta("value_label", value)
	graphics_controls[key] = control
	control.value_changed.connect(func(number: float): GraphicsSettings.set_option(key, number))

func refresh_graphics_controls() -> void:
	if page != "graphics" or not is_instance_valid(body):
		return
	for key in graphics_controls:
		var control: Control = graphics_controls[key]
		if not is_instance_valid(control):
			continue
		var value: Variant = GraphicsSettings.settings[key]
		if control is HSlider:
			control.set_value_no_signal(float(value))
			control.get_meta("value_label").text = "%d%%" % roundi(float(value) * 100)
		elif control is Button:
			control.set_pressed_no_signal(bool(value))
		else:
			control.set("value", int(value))
			control.call("refresh")
	if is_instance_valid(profile_caption):
		var index := int(GraphicsSettings.settings.profile)
		profile_caption.text = "Personalizado — alteraste opções individuais." if index < 0 else ["Máximo desempenho, efeitos reduzidos.", "Para computadores com gráfica integrada.", "Equilíbrio entre qualidade e desempenho. Predefinido.", "Mais sombras, reflexos e detalhe.", "Qualidade máxima; exige mais da gráfica."][index]
	# Display the effective AA in Compatibility, where FXAA and TAA are unavailable.
	if GraphicsSettings.compatibility and graphics_controls.has("aa") and int(GraphicsSettings.settings.aa) in [1, 5]:
		graphics_controls.aa.set("value", 0)
		graphics_controls.aa.call("refresh")
