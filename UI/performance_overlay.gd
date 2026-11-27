extends CanvasLayer

var enabled := false
var counter: Label
var elapsed := 0.0
var frames := 0
var total_time := 0.0

func _ready() -> void:
	layer=120
	process_mode=Node.PROCESS_MODE_ALWAYS
	counter=Label.new()
	counter.position=Vector2(16,80)
	counter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	counter.add_theme_font_override("font",UIGlobal.ui_font)
	counter.add_theme_font_size_override("font_size",16)
	counter.add_theme_color_override("font_outline_color",Color.BLACK)
	counter.add_theme_constant_override("outline_size",3)
	add_child(counter)
	counter.hide()
	set_process(false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F9:
		set_enabled(not enabled)
		get_viewport().set_input_as_handled()

func set_enabled(value: bool) -> void:
	enabled=value
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),enabled)
	counter.visible=enabled
	set_process(enabled)
	elapsed=0;frames=0;total_time=0
	if enabled:counter.text="A medir…"

func _process(delta: float) -> void:
	elapsed+=delta;frames+=1;total_time+=delta
	if elapsed<0.5:return
	var viewport:=get_viewport()
	var rid:=viewport.get_viewport_rid()
	var cpu:=RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var gpu:=RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var profile:=int(GraphicsSettings.settings.profile)
	var quality: String=GraphicsSettings.PROFILE_NAMES[profile] if profile>=0 else "Personalizado"
	var resolution:=viewport.get_texture().get_size()
	var limit_text := str(Engine.max_fps) if Engine.max_fps > 0 else "livre"
	var avg_ms:=1000.0*total_time/maxi(frames,1)
	counter.text="PERFORMANCE · %d×%d · %s · %.0f%% 3D\nLimite %s · VSync %s\n%.0f FPS · %.2f ms/frame\nProcessos %.2f ms · Física %.2f ms\nRender CPU %.2f ms · GPU %s\nDesenhos %d · Triângulos %d\nF9 fechar" % [resolution.x,resolution.y,quality,viewport.scaling_3d_scale*100,limit_text,["off","on","adaptativo","mailbox"][DisplayServer.window_get_vsync_mode()],1000.0/maxf(avg_ms,0.001),avg_ms,Performance.get_monitor(Performance.TIME_PROCESS)*1000,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,cpu,"%.2f ms" % gpu if gpu>0 else "n/d",RenderingServer.viewport_get_render_info(rid,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),RenderingServer.viewport_get_render_info(rid,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
	elapsed=0;frames=0;total_time=0

func _exit_tree() -> void:
	if enabled and is_inside_tree():RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),false)
