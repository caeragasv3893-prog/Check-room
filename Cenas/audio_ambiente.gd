extends Node3D

@export_group("Ambiente")
@export var audio_ativo := true
@export var volume_ventilacao := -3.0
@export var volume_condutas := -10.0
@export var volume_luzes := -16.0
@export var volume_ruidos := -14.0
@export var ruidos_distantes := true

@onready var ventilacao: AudioStreamPlayer = $Ventilacao
@onready var condutas: Node3D = $Condutas
@onready var luzes: Node3D = $Luzes
@onready var ruido: AudioStreamPlayer3D = $RuidoDistante
@onready var temporizador: Timer = $Temporizador

const RUIDOS: Array[AudioStream] = [
	preload("res://Sounds/Ambiente/conduta_evento_01.ogg"),
	preload("res://Sounds/Ambiente/conduta_evento_02.ogg"),
	preload("res://Sounds/Ambiente/conduta_evento_03.ogg")
]

const POSICOES: Array[Vector3] = [
	Vector3(-5.4, 3.7, -2.5),
	Vector3(0.7, 3.7, -7.8),
	Vector3(-4.7, 3.7, -11.4)
]

func _ready() -> void:
	if not audio_ativo:
		return
	iniciar_loop(ventilacao, volume_ventilacao)
	print("[AudioAmbiente] Ventilacao a reproduzir: ", ventilacao.playing, " | volume: ", ventilacao.volume_db, " dB")
	for fonte in condutas.get_children():
		iniciar_loop(fonte, volume_condutas)
	for fonte in luzes.get_children():
		iniciar_loop(fonte, volume_luzes)
	temporizador.timeout.connect(reproduzir_ruido)
	if ruidos_distantes:
		temporizador.start(randf_range(24.0, 48.0))

func iniciar_loop(fonte: Node, volume: float) -> void:
	var audio := fonte.get("stream") as AudioStreamOggVorbis
	if audio == null:
		push_warning("AudioAmbiente: recurso OGG em falta no no " + str(fonte.name))
		return
	var copia := audio.duplicate() as AudioStreamOggVorbis
	copia.loop = true
	fonte.set("stream", copia)
	fonte.set("volume_db", volume)
	fonte.call("play", 0.0 if fonte == ventilacao else randf_range(0.0, maxf(0.0, copia.get_length() - 0.1)))

func reproduzir_ruido() -> void:
	if not audio_ativo or not ruidos_distantes:
		return
	ruido.position = POSICOES.pick_random()
	ruido.stream = RUIDOS.pick_random()
	ruido.volume_db = volume_ruidos + randf_range(-3.0, 1.0)
	ruido.pitch_scale = randf_range(0.92, 1.08)
	ruido.play()
	temporizador.start(randf_range(28.0, 60.0))
