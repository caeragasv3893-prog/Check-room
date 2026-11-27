extends Node

signal settings_changed
const FONTE := preload("res://Assets/Fonts/BarlowSemiCondensed-SemiBold.ttf")
const DEFAULTS := {
	"sensitivity": 0.0025, "fov": 98.0, "motion": 1.0,
	"master": 1.0, "ambience": 1.0, "steps": 1.0,
	"fullscreen": true, "vsync": true, "invert_y": false
}
var settings: Dictionary = DEFAULTS.duplicate()
var ui_font: Font
var ui_bold: Font
var hover_audio: AudioStreamPlayer
var click_audio: AudioStreamPlayer
var last_hover_msec := -1000

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tema := Theme.new()
	tema.default_font = obter_fonte()
	tema.default_font_size = 18
	get_tree().root.theme = tema
	ui_font = load("res://UI/Fonts/NotoSans-Regular.ttf")
	ui_bold = load("res://UI/Fonts/NotoSans-Bold.ttf")
	hover_audio = AudioStreamPlayer.new()
	hover_audio.stream = load("res://Sounds/UI/hover.wav")
	hover_audio.volume_db = -18.0
	hover_audio.max_polyphony = 2
	hover_audio.bus = &"Master"
	add_child(hover_audio)
	click_audio = AudioStreamPlayer.new()
	click_audio.stream = load("res://Sounds/UI/click.wav")
	click_audio.volume_db = -14.0
	click_audio.max_polyphony = 3
	click_audio.bus = &"Master"
	add_child(click_audio)
	var config := ConfigFile.new()
	if config.load("user://checkroom_clean_settings.cfg") == OK:
		for key in DEFAULTS:
			var value: Variant = config.get_value("settings", key, DEFAULTS[key])
			if typeof(value) == typeof(DEFAULTS[key]):
				settings[key] = value
	apply_settings()
	call_deferred("route_ambience")

func obter_fonte() -> Font:
	return FONTE

func set_option(key: String, value: Variant) -> void:
	settings[key] = value
	apply_settings()
	var config := ConfigFile.new()
	for item in settings:
		config.set_value("settings", item, settings[item])
	config.save("user://checkroom_clean_settings.cfg")
	settings_changed.emit()

func reset_settings() -> void:
	settings = DEFAULTS.duplicate()
	set_option("fov", DEFAULTS.fov)

func apply_settings() -> void:
	for pair in [["Master", "master"], ["Ambiente", "ambience"], ["Passos", "steps"]]:
		var index := AudioServer.get_bus_index(pair[0])
		if index >= 0:
			var gain := clampf(float(settings[pair[1]]), 0.0, 1.0)
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(gain, 0.0001)))
			AudioServer.set_bus_mute(index, gain <= 0.001)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)

func route_ambience() -> void:
	var scene := get_tree().current_scene
	if scene:
		var ambience := scene.get_node_or_null("AudioAmbiente")
		if ambience:
			assign_ambience_bus(ambience)

func assign_ambience_bus(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
		node.set("bus", &"Ambiente")
	for child in node.get_children():
		assign_ambience_bus(child)


func play_ui_hover() -> void:
	var now := Time.get_ticks_msec()
	if now - last_hover_msec < 45:
		return
	last_hover_msec = now
	if is_instance_valid(hover_audio):
		hover_audio.play()

func play_ui_click() -> void:
	if is_instance_valid(click_audio):
		click_audio.play()
