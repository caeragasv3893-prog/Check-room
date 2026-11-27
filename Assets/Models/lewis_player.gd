extends Node3D

@export_group("Avatar visto por outras cameras")
@export var modelo_path := "res://Assets/Models/Lewis_UAL1.glb"
@export var deslocamento := Vector3(0.0, -1.0, 0.12)
@export var escala_modelo := 1.0
@export var near_camera := 0.04

@export_group("Locomocao")
@export var velocidade_referencia := 5.0
@export var suavidade_direcao := 9.0
@export var ritmo_caminhada := 1.18
@export var transicao := 0.18
@export var duracao_impulso := 0.22
@export var duracao_aterragem := 0.44
@export var debug_animacoes := false

@export var velocidade_strafe := 2.3
@export var suavidade_corpo := 17.0
@export var limite_atraso_yaw := 12.0

const DIRECOES := {
	"Forward": Vector2(0, 1),
	"Backward": Vector2(0, -1),
	"Left": Vector2(-1, 0),
	"Right": Vector2(1, 0),
	"ForwardLeft": Vector2(-0.707107, 0.707107),
	"ForwardRight": Vector2(0.707107, 0.707107),
	"BackwardLeft": Vector2(-0.707107, -0.707107),
	"BackwardRight": Vector2(0.707107, -0.707107)
}
const ESTADOS := {"Takeoff": "Jump_Start", "Air": "Jump_Loop", "Land": "Jump_Land", "Interact": "Interact"}

var jogador: CharacterBody3D
var camera: Camera3D
var modelo: Node3D
var animador: AnimationPlayer
var arvore: AnimationTree
var maquina: AnimationNodeStateMachinePlayback
var clips: Dictionary = {}
var movimento := Vector2.ZERO
var estado := "Locomotion"
var tempo_estado := 0.0
var estava_no_chao := false
var teve_contacto := false
var velocidade_y_anterior := 0.0
var interacao_pendente := false
var ritmo := 1.0
var corrida := 0.0
var velocidade_visual := 0.0
var yaw_corpo := 0.0
var peso_movimento := 0.0


func _ready() -> void:
	jogador = get_parent() as CharacterBody3D
	if jogador == null:
		set_process(false)
		return
	camera = jogador.get_node_or_null("Camera3D") as Camera3D
	var cena := load(modelo_path) as PackedScene
	if cena == null:
		push_error("Lewis: nao foi possivel importar " + modelo_path)
		set_process(false)
		return
	modelo = cena.instantiate() as Node3D
	if modelo == null:
		set_process(false)
		return
	modelo.name = "Lewis"
	add_child(modelo)
	modelo.position = deslocamento
	modelo.scale = Vector3.ONE * escala_modelo
	preparar_nos(modelo, false)
	if camera != null:
		camera.set_cull_mask_value(20, false)
		camera.near = near_camera
	# O corpo e a camera usam a mesma posicao interpolada, mas o corpo nao herda pitch/roll da camera.
	var origem := global_transform
	top_level = true
	global_transform = origem
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 20
	yaw_corpo = jogador.global_rotation.y
	if animador == null:
		push_error("Lewis: AnimationPlayer em falta.")
		set_process(false)
		return
	for nome in animador.get_animation_list():
		clips[String(nome).get_file().to_lower()] = nome
	# Godot removes recognized _Loop suffixes when importing glTF animations.
	for pair in [["idle_loop", "idle"], ["walk_loop", "walk"], ["jog_fwd_loop", "jog_fwd"], ["sprint_loop", "sprint"], ["jump_loop", "jump"], ["crouch_idle_loop", "crouch_idle"], ["crouch_fwd_loop", "crouch_fwd"]]:
		if not clips.has(pair[0]) and clips.has(pair[1]):
			clips[pair[0]] = clips[pair[1]]
	var ciclos: Array[String] = ["Idle_Loop", "Crouch_Idle_Loop", "Crouch_Fwd_Loop", "Sprint_Loop"]
	for sufixo in DIRECOES:
		ciclos.append(nome_direcional("Walk", String(sufixo)))
		ciclos.append(nome_direcional("Jog", String(sufixo)))
	for clip in ciclos:
		if not clips.has(clip.to_lower()):
			push_error("Lewis: clip em falta: " + clip)
			set_process(false)
			return
		animador.get_animation(clips[clip.to_lower()]).loop_mode = Animation.LOOP_LINEAR
	for nome_estado in ESTADOS:
		var clip: String = ESTADOS[nome_estado]
		if not clips.has(clip.to_lower()):
			push_error("Lewis: clip em falta: " + clip)
			set_process(false)
			return
		var animacao := animador.get_animation(clips[clip.to_lower()])
		animacao.loop_mode = Animation.LOOP_LINEAR if nome_estado == "Air" else Animation.LOOP_NONE
	construir_arvore()
	if debug_animacoes:
		print("[Lewis] ", animador.get_animation_list())


func preparar_nos(no: Node, _cabeca: bool) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		var local: bool = jogador.get("jogador_local")
		malha.layers = (1 << 19) if local else 1
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		malha.extra_cull_margin = 0.5
	if no is AnimationPlayer:
		animador = no as AnimationPlayer
	if no is Camera3D or no is Light3D:
		no.queue_free()
		return
	for filho in no.get_children():
		preparar_nos(filho, false)


func criar_clip(nome: String) -> AnimationNodeAnimation:
	var no := AnimationNodeAnimation.new()
	no.animation = clips[nome.to_lower()]
	return no


func ligar_estados(sm: AnimationNodeStateMachine, origem: StringName, destino: StringName) -> void:
	var ligacao := AnimationNodeStateMachineTransition.new()
	ligacao.xfade_time = transicao
	ligacao.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
	sm.add_transition(origem, destino, ligacao)


func sincronizar_blend(no: AnimationNode) -> void:
	if "sync_mode" in no:
		no.set("sync_mode", 2)
	elif "sync" in no:
		no.set("sync", true)


func nome_direcional(prefixo: String, direcao: String) -> String:
	if direcao == "Forward":
		return "Walk_Loop" if prefixo == "Walk" else "Jog_Fwd_Loop"
	return prefixo + "_" + direcao + "_Hybrid"


func criar_direcional(prefixo: String) -> AnimationNodeBlendSpace2D:
	var espaco := AnimationNodeBlendSpace2D.new()
	espaco.min_space = Vector2(-1, -1)
	espaco.max_space = Vector2(1, 1)
	sincronizar_blend(espaco)
	espaco.add_blend_point(criar_clip("Idle_Loop"), Vector2.ZERO, -1, &"Idle")
	for sufixo in DIRECOES:
		espaco.add_blend_point(criar_clip(nome_direcional(prefixo, String(sufixo))), DIRECOES[sufixo], -1, StringName(sufixo))
	return espaco


func construir_arvore() -> void:
	animador.stop()
	var sm := AnimationNodeStateMachine.new()
	var locomocao := AnimationNodeBlendTree.new()
	var mistura := AnimationNodeBlend2.new()
	var movimento_mix := AnimationNodeBlend2.new()
	sincronizar_blend(mistura)
	sincronizar_blend(movimento_mix)
	locomocao.add_node("Strafe", criar_direcional("Walk"), Vector2(0, 0))
	locomocao.add_node("Run", criar_direcional("Jog"), Vector2(0, 140))
	locomocao.add_node("SpeedBlend", mistura, Vector2(240, 60))
	locomocao.add_node("Idle", criar_clip("Idle_Loop"), Vector2(0, 300))
	locomocao.add_node("MotionBlend", movimento_mix, Vector2(460, 120))
	locomocao.add_node("SprintClip", criar_clip("Sprint_Loop"), Vector2(460, 300))
	locomocao.add_node("SprintBlend", AnimationNodeBlend2.new(), Vector2(680, 120))
	locomocao.add_node("Pace", AnimationNodeTimeScale.new(), Vector2(900, 120))
	locomocao.connect_node("SpeedBlend", 0, "Strafe")
	locomocao.connect_node("SpeedBlend", 1, "Run")
	locomocao.connect_node("MotionBlend", 0, "Idle")
	locomocao.connect_node("MotionBlend", 1, "SpeedBlend")
	locomocao.connect_node("SprintBlend", 0, "MotionBlend")
	locomocao.connect_node("SprintBlend", 1, "SprintClip")
	locomocao.connect_node("Pace", 0, "SprintBlend")
	locomocao.connect_node("output", 0, "Pace")
	sm.add_node("Locomotion", locomocao, Vector2(0, 0))
	var i := 0
	for nome_estado in ESTADOS:
		var clip: String = ESTADOS[nome_estado]
		var ramo := AnimationNodeBlendTree.new()
		ramo.add_node("Clip", criar_clip(clip), Vector2(0, 0))
		ramo.add_node("Pace", AnimationNodeTimeScale.new(), Vector2(250, 0))
		ramo.connect_node("Pace", 0, "Clip")
		ramo.connect_node("output", 0, "Pace")
		sm.add_node(nome_estado, ramo, Vector2(350, i * 110))
		i += 1
	var crouch := AnimationNodeBlendSpace1D.new()
	crouch.add_blend_point(criar_clip("Crouch_Idle_Loop"), 0.0, -1, &"Idle")
	crouch.add_blend_point(criar_clip("Crouch_Fwd_Loop"), 1.0, -1, &"Move")
	sm.add_node("Crouch", crouch, Vector2(350, 500))
	var nomes := ["Locomotion", "Takeoff", "Air", "Land", "Interact", "Crouch"]
	for origem in nomes:
		for destino in nomes:
			if origem != destino:
				ligar_estados(sm, origem, destino)
	arvore = AnimationTree.new()
	arvore.name = "LewisAnimationTree"
	arvore.tree_root = sm
	arvore.root_node = animador.root_node
	arvore.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animador.get_parent().add_child(arvore)
	arvore.anim_player = arvore.get_path_to(animador)
	arvore.active = true
	maquina = arvore.get("parameters/playback") as AnimationNodeStateMachinePlayback
	maquina.start("Locomotion")
	arvore.set("parameters/Locomotion/Pace/scale", 1.0)
	arvore.set("parameters/Takeoff/Pace/scale", duracao_clip("Jump_Start") / maxf(duracao_impulso, 0.05))
	arvore.set("parameters/Air/Pace/scale", 1.0)
	arvore.set("parameters/Land/Pace/scale", duracao_clip("Jump_Land") / maxf(duracao_aterragem, 0.05))
	arvore.set("parameters/Interact/Pace/scale", 1.0)
	arvore.advance(0.0)


func duracao_clip(nome: String) -> float:
	return animador.get_animation(clips[nome.to_lower()]).length


func mudar_estado(novo: String) -> void:
	if estado == novo:
		return
	estado = novo
	tempo_estado = 0.0
	maquina.travel(novo)
	if debug_animacoes:
		print("[Lewis] ", novo)


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(arvore) or not jogador.jogador_local or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("interagir") and jogador.is_on_floor() and movimento.length() < 0.12:
		var raio := jogador.get_node_or_null("Camera3D/Interacao") as RayCast3D
		if raio != null:
			raio.force_raycast_update()
			var alvo := raio.get_collider()
			interacao_pendente = is_instance_valid(alvo) and alvo.has_method("interagir")


func sincronizar_corpo(delta: float) -> Basis:
	var anterior: Vector3 = jogador.get("posicao_anterior")
	var atual: Vector3 = jogador.get("posicao_atual")
	var yaw: float = jogador.get("yaw_atual")
	var fracao := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var diferenca := wrapf(yaw - yaw_corpo, -PI, PI)
	var limite := deg_to_rad(limite_atraso_yaw)
	yaw_corpo = yaw - clampf(diferenca, -limite, limite)
	yaw_corpo = lerp_angle(yaw_corpo, yaw, 1.0 - exp(-suavidade_corpo * delta))
	var base := Basis(Vector3.UP, yaw_corpo)
	global_transform = Transform3D(base, anterior.lerp(atual, fracao))
	return base


func _process(delta: float) -> void:
	if not is_instance_valid(arvore):
		return
	var base := sincronizar_corpo(delta)
	var no_chao := jogador.is_on_floor()
	var v := base.inverse() * jogador.get_real_velocity()
	var planar := Vector2(v.x, -v.z)
	var rapidez := planar.length()
	var objetivo := planar / maxf(0.8, 0.01)
	objetivo = objetivo.limit_length(1.0)
	if rapidez < 0.08:
		objetivo = Vector2.ZERO
	movimento = movimento.lerp(objetivo, 1.0 - exp(-suavidade_direcao * delta))
	velocidade_visual = lerpf(velocidade_visual, rapidez, 1.0 - exp(-9.0 * delta))
	var alvo_corrida := smoothstep(velocidade_strafe, maxf(velocidade_referencia, velocidade_strafe + 0.1), velocidade_visual)
	corrida = lerpf(corrida, alvo_corrida, 1.0 - exp(-7.0 * delta))
	peso_movimento = lerpf(peso_movimento, smoothstep(0.08, 0.8, velocidade_visual), 1.0 - exp(-10.0 * delta))
	arvore.set("parameters/Locomotion/Strafe/blend_position", movimento)
	arvore.set("parameters/Locomotion/Run/blend_position", movimento)
	arvore.set("parameters/Locomotion/SpeedBlend/blend_amount", corrida)
	arvore.set("parameters/Locomotion/MotionBlend/blend_amount", peso_movimento)
	# As duas familias de clips tem a mesma duracao e mantem a fase no blend.
	var ritmo_objetivo := lerpf(0.72, ritmo_caminhada, smoothstep(0.0, velocidade_referencia, velocidade_visual))
	ritmo = lerpf(ritmo, ritmo_objetivo, 1.0 - exp(-8.0 * delta))
	arvore.set("parameters/Locomotion/Pace/scale", lerpf(1.0, ritmo, peso_movimento))
	arvore.set("parameters/Locomotion/SprintBlend/blend_amount", 1.0 if jogador.a_correr else 0.0)
	arvore.set("parameters/Crouch/blend_position", clampf(rapidez / 2.0, 0.0, 1.0))
	tempo_estado += delta
	var saltou := teve_contacto and estava_no_chao and not no_chao and jogador.velocity.y > 0.1
	var aterrou := teve_contacto and no_chao and not estava_no_chao and velocidade_y_anterior < -0.5
	if no_chao:
		teve_contacto = true
	estava_no_chao = no_chao
	velocidade_y_anterior = jogador.velocity.y
	if not no_chao:
		if saltou:
			mudar_estado("Takeoff")
		elif estado != "Takeoff" or tempo_estado >= duracao_impulso:
			mudar_estado("Air")
	elif aterrou:
		mudar_estado("Land")
	elif estado == "Land" and tempo_estado < duracao_aterragem:
		pass
	elif jogador.agachado:
		mudar_estado("Crouch")
	elif interacao_pendente and movimento.length() < 0.12:
		mudar_estado("Interact")
	elif estado == "Interact" and tempo_estado < duracao_clip("Interact") and movimento.length() < 0.12:
		pass
	else:
		mudar_estado("Locomotion")
	interacao_pendente = false
	arvore.advance(delta)
