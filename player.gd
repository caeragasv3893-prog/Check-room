extends CharacterBody3D

@export var jogador_local := true
@export_group("Controlos adicionais")
@export var velocidade_corrida := 7.2
@export var velocidade_agachado := 2.4
var a_correr := false
var agachado := false
var altura_agachado := 0.0
var forma_de_pe: CapsuleShape3D
var lanterna: SpotLight3D
var luz_difusa_lanterna: SpotLight3D
var animacao_lanterna: Tween
var lanterna_ativa := false
var rotacao_lanterna := Quaternion.IDENTITY

@export_group("Stamina")
@export_range(1.0,200.0,1.0) var stamina_max := 100.0
@export_range(0.0,100.0,0.5) var consumo_stamina := 18.0
@export_range(1.0,100.0,0.5) var recuperacao_stamina := 24.0
@export_range(0.0,5.0,0.05) var atraso_recuperacao_stamina := 0.9
var stamina := 100.0
var stamina_espera := 0.0
var stamina_esgotada := false

@export_group("Lanterna")
@export_range(0.0, 0.4, 0.01, "suffix:s") var atraso_lanterna := 0.10
@export_range(0.0, 30.0, 1.0, "suffix:°") var limite_atraso_lanterna := 14.0


@export_group("Movimento")
@export var velocidade := 5.0
@export var aceleracao := 60.0
@export var desaceleracao := 80.0

@export_group("Salto")
@export var forca_salto := 4.5
@export var gravidade_subida := 1.3
@export var gravidade_queda := 1.8
@export var controlo_aereo := 6.0

@export_group("Camera")
@export var sensibilidade := 0.0025
@export var suavidade_camera := 40.0

@export_group("Camera Bob")
@export var frequencia_bob := 12.0
@export var intensidade_vertical := 0.074
@export var intensidade_lateral := 0.009
@export var intensidade_rotacao := 0.0056
@export var intensidade_pitch := 0.0168
@export var suavidade_bob := 14.0

@export_group("Camera Tilt")
@export var intensidade_tilt := 3.0
@export var suavidade_tilt := 9.0

@export_group("Mouse Tilt")
@export var intensidade_mouse_tilt := 0.25
@export var limite_mouse_tilt := 2.0
@export var suavidade_mouse_tilt := 12.0

@export_group("Jump Camera")
@export var efeito_salto := true
@export var elasticidade_vertical := 24.0
@export var amortecimento_vertical := 0.72
@export var intensidade_pitch_salto := 0.12

@export_group("Audio")
@export var audio_ativo := true
@export var volume_passos := -8.0
@export var volume_aterragem := -5.0
@export var piso_padrao := "mosaico"
@export var reverberacao_passos := true
@export var forcar_eco_lobby := true

const SONS_PASSOS := {
	"mosaico": [
		preload("res://Sounds/Passos/mosaico/passo_01.wav"),
		preload("res://Sounds/Passos/mosaico/passo_02.wav"),
		preload("res://Sounds/Passos/mosaico/passo_03.wav"),
		preload("res://Sounds/Passos/mosaico/passo_04.wav"),
		preload("res://Sounds/Passos/mosaico/passo_05.wav"),
		preload("res://Sounds/Passos/mosaico/passo_06.wav"),
		preload("res://Sounds/Passos/mosaico/passo_07.wav"),
		preload("res://Sounds/Passos/mosaico/passo_08.wav"),
		preload("res://Sounds/Passos/mosaico/passo_09.wav")
	],
	"betao": [
		preload("res://Sounds/Passos/betao/passo_01.wav"),
		preload("res://Sounds/Passos/betao/passo_02.wav"),
		preload("res://Sounds/Passos/betao/passo_03.wav"),
		preload("res://Sounds/Passos/betao/passo_04.wav"),
		preload("res://Sounds/Passos/betao/passo_05.wav"),
		preload("res://Sounds/Passos/betao/passo_06.wav"),
		preload("res://Sounds/Passos/betao/passo_07.wav"),
		preload("res://Sounds/Passos/betao/passo_08.wav"),
		preload("res://Sounds/Passos/betao/passo_09.wav")
	],
	"madeira": [
		preload("res://Sounds/Passos/madeira/passo_01.wav"),
		preload("res://Sounds/Passos/madeira/passo_02.wav"),
		preload("res://Sounds/Passos/madeira/passo_03.wav"),
		preload("res://Sounds/Passos/madeira/passo_04.wav"),
		preload("res://Sounds/Passos/madeira/passo_05.wav"),
		preload("res://Sounds/Passos/madeira/passo_06.wav"),
		preload("res://Sounds/Passos/madeira/passo_07.wav"),
		preload("res://Sounds/Passos/madeira/passo_08.wav"),
		preload("res://Sounds/Passos/madeira/passo_09.wav")
	],
	"metal": [
		preload("res://Sounds/Passos/metal/passo_01.wav"),
		preload("res://Sounds/Passos/metal/passo_02.wav"),
		preload("res://Sounds/Passos/metal/passo_03.wav"),
		preload("res://Sounds/Passos/metal/passo_04.wav"),
		preload("res://Sounds/Passos/metal/passo_05.wav"),
		preload("res://Sounds/Passos/metal/passo_06.wav"),
		preload("res://Sounds/Passos/metal/passo_07.wav"),
		preload("res://Sounds/Passos/metal/passo_08.wav")
	],
	"relva": [
		preload("res://Sounds/Passos/relva/passo_01.wav"),
		preload("res://Sounds/Passos/relva/passo_02.wav"),
		preload("res://Sounds/Passos/relva/passo_03.wav"),
		preload("res://Sounds/Passos/relva/passo_04.wav"),
		preload("res://Sounds/Passos/relva/passo_05.wav"),
		preload("res://Sounds/Passos/relva/passo_06.wav"),
		preload("res://Sounds/Passos/relva/passo_07.wav"),
		preload("res://Sounds/Passos/relva/passo_08.wav"),
		preload("res://Sounds/Passos/relva/passo_09.wav")
	],
	"gravilha": [
		preload("res://Sounds/Passos/gravilha/passo_01.wav"),
		preload("res://Sounds/Passos/gravilha/passo_02.wav"),
		preload("res://Sounds/Passos/gravilha/passo_03.wav"),
		preload("res://Sounds/Passos/gravilha/passo_04.wav"),
		preload("res://Sounds/Passos/gravilha/passo_05.wav"),
		preload("res://Sounds/Passos/gravilha/passo_06.wav"),
		preload("res://Sounds/Passos/gravilha/passo_07.wav"),
		preload("res://Sounds/Passos/gravilha/passo_08.wav"),
		preload("res://Sounds/Passos/gravilha/passo_09.wav"),
		preload("res://Sounds/Passos/gravilha/passo_10.wav")
	],
	"agua": [
		preload("res://Sounds/Passos/agua/passo_01.wav"),
		preload("res://Sounds/Passos/agua/passo_02.wav"),
		preload("res://Sounds/Passos/agua/passo_03.wav"),
		preload("res://Sounds/Passos/agua/passo_04.wav"),
		preload("res://Sounds/Passos/agua/passo_05.wav")
	],
}

@onready var camera: Camera3D = $Camera3D
@onready var interacao: RayCast3D = $Camera3D/Interacao

var gravidade := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var posicao_camera := Vector3.ZERO
var posicao_anterior := Vector3.ZERO
var posicao_atual := Vector3.ZERO
var yaw_objetivo := 0.0
var yaw_atual := 0.0
var pitch_objetivo := 0.0
var pitch_camera := 0.0
var tempo_bob := 0.0
var intensidade_bob := 0.0
var tilt_atual := 0.0
var mouse_tilt_atual := 0.0
var offset_camera := Vector3.ZERO
var pitch_bob := 0.0
var roll_bob := 0.0
var altura_visual := 0.0
var velocidade_visual := 0.0
var pitch_salto := 0.0

var audio_passos := AudioStreamPlayer.new()
var audio_aterragem := AudioStreamPlayer.new()
var ultimo_passo: AudioStream
var ultima_aterragem: AudioStream
var piso_atual := "mosaico"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	stamina=stamina_max
	if jogador_local:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		add_to_group("local_player")
	else:
		$HUD.hide()
		$Bodycam.hide()
	camera.current = jogador_local
	forma_de_pe = ($CollisionShape3D.shape as CapsuleShape3D).duplicate()
	$CollisionShape3D.shape = forma_de_pe.duplicate()
	lanterna = SpotLight3D.new()
	lanterna.name = "Lanterna"
	lanterna.position = Vector3(0.0, 0.0, -0.1)
	lanterna.light_color = Color(1.0, 0.98, 0.94)
	lanterna.light_energy = 0.0
	lanterna.spot_range = 13.0
	lanterna.spot_angle = 31.0
	lanterna.light_projector = load("res://Graphics/Lanterna_Projetor.tres")
	lanterna.light_size = 0.045
	lanterna.shadow_blur = 1.3
	lanterna.shadow_bias = 0.025
	lanterna.shadow_normal_bias = 0.35
	lanterna.shadow_enabled = true
	lanterna.light_cull_mask = (1 << 19) - 1
	lanterna.visible = false
	camera.add_child(lanterna)
	luz_difusa_lanterna = SpotLight3D.new()
	luz_difusa_lanterna.name = "HaloDifuso"
	luz_difusa_lanterna.light_color = Color(1.0, 0.98, 0.94)
	luz_difusa_lanterna.light_energy = 0.0
	luz_difusa_lanterna.spot_angle = 43.0
	luz_difusa_lanterna.spot_range = 7.0
	luz_difusa_lanterna.spot_angle_attenuation = 1.5
	luz_difusa_lanterna.light_cull_mask = (1 << 19) - 1
	lanterna.add_child(luz_difusa_lanterna)
	UIGlobal.settings_changed.connect(aplicar_definicoes)
	aplicar_definicoes()
	interacao.add_exception(self)
	posicao_camera = camera.position
	posicao_anterior = global_position
	posicao_atual = global_position
	altura_visual = global_position.y
	yaw_objetivo = global_rotation.y
	yaw_atual = yaw_objetivo
	pitch_objetivo = camera.rotation.x
	pitch_camera = pitch_objetivo
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	aplicar_camera(0.0)
	atualizar_lanterna(0.0, true)

	rng.randomize()
	piso_atual = piso_padrao if SONS_PASSOS.has(piso_padrao) else "mosaico"
	audio_passos.name = "AudioPassos"
	audio_aterragem.name = "AudioAterragem"
	preparar_bus_eco()
	audio_passos.bus = obter_bus_passos()
	audio_aterragem.bus = audio_passos.bus
	add_child(audio_passos)
	add_child(audio_aterragem)


func _unhandled_input(event: InputEvent) -> void:
	if not jogador_local or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		alternar_lanterna()
	if event.is_action_pressed("interagir"):
		interacao.force_raycast_update()
		var alvo := interacao.get_collider()
		if is_instance_valid(alvo) and alvo.has_method("interagir"):
			alvo.call("interagir")

	if event is InputEventMouseMotion:
		yaw_objetivo -= event.relative.x * sensibilidade
		pitch_objetivo = clampf(
			pitch_objetivo - event.relative.y * sensibilidade * (-1.0 if UIGlobal.settings.invert_y else 1.0),
			deg_to_rad(-85.0), deg_to_rad(85.0)
		)


func _physics_process(delta: float) -> void:
	posicao_anterior = posicao_atual
	global_rotation.y = yaw_atual

	var direcao := Vector3.ZERO
	var no_chao := is_on_floor()
	var controlo_ativo := jogador_local and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	if controlo_ativo:
		if Input.is_physical_key_pressed(KEY_W):
			direcao.z -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			direcao.z += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			direcao.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			direcao.x += 1.0

	var quer_agachar := controlo_ativo and (Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C))
	if quer_agachar != agachado and (quer_agachar or pode_levantar()):
		agachado = quer_agachar
		$CollisionShape3D.shape.height = 1.25 if agachado else forma_de_pe.height
		$CollisionShape3D.position.y = -(forma_de_pe.height - 1.25) * 0.5 if agachado else 0.0
	a_correr = controlo_ativo and Input.is_physical_key_pressed(KEY_SHIFT) and direcao.z < 0 and not agachado and pode_correr()
	var velocidade_alvo := velocidade_agachado if agachado else (velocidade_corrida if a_correr else velocidade)
	direcao = (Basis(Vector3.UP, yaw_atual) * direcao).normalized()
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var objetivo := direcao * velocidade_alvo

	if no_chao:
		var taxa := aceleracao if direcao != Vector3.ZERO else desaceleracao
		horizontal = horizontal.move_toward(objetivo, taxa * delta)
		velocity.y = -0.5
		if controlo_ativo and not agachado and Input.is_action_just_pressed("ui_accept"):
			velocity.y = forca_salto
	else:
		if direcao != Vector3.ZERO:
			horizontal = horizontal.move_toward(objetivo, controlo_aereo * delta)
		var multiplicador := gravidade_subida if velocity.y > 0.0 else gravidade_queda
		velocity.y -= gravidade * multiplicador * delta

	velocity.x = horizontal.x
	velocity.z = horizontal.z

	var velocidade_queda := maxf(-velocity.y, 0.0)
	move_and_slide()
	var movimento_real := get_real_velocity()
	var corrida_real := a_correr and is_on_floor() and Vector2(movimento_real.x,movimento_real.z).length()>velocidade*0.9
	atualizar_stamina(delta,corrida_real)
	posicao_atual = global_position

	if is_on_floor():
		atualizar_piso()
		if not no_chao and velocidade_queda > 1.0:
			tocar_aterragem(velocidade_queda)


func _process(delta: float) -> void:
	var yaw_anterior := yaw_atual
	if jogador_local and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var fator := 1.0 - exp(-suavidade_camera * delta)
		yaw_atual = lerpf(yaw_atual, yaw_objetivo, fator)
		pitch_camera = lerpf(pitch_camera, pitch_objetivo, fator)
	else:
		yaw_objetivo = yaw_atual
		pitch_objetivo = pitch_camera

	atualizar_camera_bob(delta)
	atualizar_mouse_tilt(delta, yaw_anterior)
	altura_agachado = lerpf(altura_agachado, -0.6 if agachado else 0.0, 1.0 - exp(-14.0 * delta))
	aplicar_camera(delta)
	atualizar_lanterna(delta)


func aplicar_camera(delta: float) -> void:
	var fracao := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var posicao_interpolada := posicao_anterior.lerp(posicao_atual, fracao)
	atualizar_altura_camera(posicao_interpolada.y, delta)
	posicao_interpolada.y = altura_visual

	var base_yaw := Basis(Vector3.UP, yaw_atual)
	var motion := float(UIGlobal.settings.motion)
	var deslocamento := posicao_camera + offset_camera * motion + Vector3(0, altura_agachado, 0)
	var pitch_final := clampf(
		pitch_camera + (pitch_bob + pitch_salto) * motion,
		deg_to_rad(-85.0), deg_to_rad(85.0)
	)
	var roll_final := (tilt_atual + roll_bob + mouse_tilt_atual) * motion
	var base := Basis.from_euler(Vector3(pitch_final, yaw_atual, roll_final))
	camera.global_transform = Transform3D(base, posicao_interpolada + base_yaw * deslocamento)


func atualizar_altura_camera(altura_objetivo: float, delta: float) -> void:
	if not efeito_salto or float(UIGlobal.settings.motion) <= 0.001:
		altura_visual = altura_objetivo
		velocidade_visual = 0.0
		pitch_salto = 0.0
		return

	var omega := maxf(elasticidade_vertical, 0.01)
	var amortecimento := clampf(amortecimento_vertical, 0.05, 0.99)
	var frequencia := omega * sqrt(1.0 - amortecimento * amortecimento)
	var erro := altura_visual - altura_objetivo
	var a := erro
	var b := (velocidade_visual + amortecimento * omega * erro) / frequencia
	var decaimento := exp(-amortecimento * omega * delta)
	var seno := sin(frequencia * delta)
	var cosseno := cos(frequencia * delta)
	var onda := a * cosseno + b * seno
	altura_visual = altura_objetivo + decaimento * onda
	velocidade_visual = decaimento * (
		-amortecimento * omega * onda + frequencia * (-a * seno + b * cosseno)
	)
	var pitch_objetivo_salto := clampf(
		(altura_visual - altura_objetivo) * intensidade_pitch_salto, -0.025, 0.025
	)
	pitch_salto = lerpf(pitch_salto, pitch_objetivo_salto, 1.0 - exp(-18.0 * delta))


func atualizar_camera_bob(delta: float) -> void:
	var movimento_real := get_real_velocity()
	var rapidez := Vector2(movimento_real.x, movimento_real.z).length()
	var proporcao := clampf(rapidez / maxf(velocidade, 0.01), 0.0, 1.0)
	var objetivo_bob := proporcao if is_on_floor() and rapidez > 0.1 else 0.0
	intensidade_bob = lerpf(intensidade_bob, objetivo_bob, 1.0 - exp(-suavidade_bob * delta))

	var fase_anterior := tempo_bob
	tempo_bob += delta * frequencia_bob * intensidade_bob

	# Cada minimo vertical do bob corresponde a um contacto do pe.
	if is_on_floor() and rapidez > 0.25 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if floori((tempo_bob + PI) / TAU) > floori((fase_anterior + PI) / TAU):
			tocar_passo()

	var vertical := -0.5 * (1.0 - cos(tempo_bob))
	var lateral := sin(tempo_bob * 0.5)
	offset_camera = Vector3(lateral * intensidade_lateral, vertical * intensidade_vertical, 0.0) * intensidade_bob
	pitch_bob = sin(tempo_bob) * intensidade_pitch * intensidade_bob
	roll_bob = lateral * intensidade_rotacao * intensidade_bob

	var velocidade_local := Basis(Vector3.UP, yaw_atual).inverse() * movimento_real
	var direcao_lateral := clampf(velocidade_local.x / maxf(velocidade, 0.01), -1.0, 1.0)
	var tilt_objetivo := -direcao_lateral * deg_to_rad(intensidade_tilt)
	tilt_atual = lerpf(tilt_atual, tilt_objetivo, 1.0 - exp(-suavidade_tilt * delta))


func atualizar_mouse_tilt(delta: float, yaw_anterior: float) -> void:
	var rapidez_rotacao := (yaw_atual - yaw_anterior) / maxf(delta, 0.0001)
	var limite := deg_to_rad(limite_mouse_tilt)
	var objetivo := clampf(rapidez_rotacao * intensidade_mouse_tilt, -limite, limite)
	mouse_tilt_atual = lerpf(mouse_tilt_atual, objetivo, 1.0 - exp(-suavidade_mouse_tilt * delta))


func atualizar_piso() -> void:
	for i in range(get_slide_collision_count()):
		var colisao := get_slide_collision(i)
		if colisao.get_normal().dot(up_direction) < cos(floor_max_angle):
			continue

		var piso := colisao.get_collider() as Node
		piso_atual = identificar_piso(piso)
		return


func identificar_piso(piso: Node) -> String:
	var no := piso

	while is_instance_valid(no):
		if no.has_meta("material_chao"):
			var material := str(no.get_meta("material_chao")).to_lower().strip_edges()
			if SONS_PASSOS.has(material):
				return material

		for material in SONS_PASSOS.keys():
			if no.is_in_group("chao_" + str(material)):
				return str(material)

		no = no.get_parent()

	return piso_padrao if SONS_PASSOS.has(piso_padrao) else "mosaico"


func escolher_som(ultimo: AudioStream) -> AudioStream:
	var lista: Array = SONS_PASSOS.get(piso_atual, SONS_PASSOS["mosaico"])
	if lista.is_empty():
		return null

	var indice := rng.randi_range(0, lista.size() - 1)
	if lista.size() > 1 and lista[indice] == ultimo:
		indice = (indice + rng.randi_range(1, lista.size() - 1)) % lista.size()

	return lista[indice] as AudioStream


func preparar_bus_eco() -> void:
	var indice := AudioServer.get_bus_index(&"PassosLobby")
	if indice < 0:
		AudioServer.add_bus()
		indice = AudioServer.bus_count - 1
		AudioServer.set_bus_name(indice, &"PassosLobby")
		AudioServer.set_bus_send(indice, &"Master")

	for i in range(AudioServer.get_bus_effect_count(indice)):
		if AudioServer.get_bus_effect(indice, i) is AudioEffectReverb:
			AudioServer.set_bus_effect_enabled(indice, i, true)
			AudioServer.set_bus_bypass_effects(indice, false)
			print("[Passos] Reverb encontrado em PassosLobby")
			return

	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.85
	reverb.damping = 0.35
	reverb.predelay_msec = 30.0
	reverb.predelay_feedback = 0.10
	reverb.dry = 0.85
	reverb.wet = 0.65
	AudioServer.add_bus_effect(indice, reverb)
	AudioServer.set_bus_bypass_effects(indice, false)
	print("[Passos] Reverb criado em PassosLobby")


func obter_bus_passos() -> StringName:
	if not reverberacao_passos:
		return &"Passos" if AudioServer.get_bus_index(&"Passos") >= 0 else &"Master"

	if forcar_eco_lobby:
		return &"PassosLobby"

	for zona in get_tree().get_nodes_in_group("zona_acustica"):
		var forma := zona.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if not is_instance_valid(forma):
			continue
		var caixa := forma.shape as BoxShape3D
		if caixa == null:
			continue

		var local := forma.to_local(global_position)
		var metade := caixa.size * 0.5
		if absf(local.x) <= metade.x and absf(local.y) <= metade.y and absf(local.z) <= metade.z:
			var bus := StringName(str(zona.get_meta("bus_passos", "Passos")))
			if AudioServer.get_bus_index(bus) >= 0:
				return bus

	return &"Passos"


func tocar_passo() -> void:
	if not audio_ativo:
		return

	ultimo_passo = escolher_som(ultimo_passo)
	if ultimo_passo == null:
		return

	audio_passos.bus = obter_bus_passos()
	audio_passos.stream = ultimo_passo
	audio_passos.pitch_scale = rng.randf_range(0.96, 1.04)
	audio_passos.volume_db = volume_passos + rng.randf_range(-1.0, 1.0)
	audio_passos.play()


func tocar_aterragem(velocidade_queda: float) -> void:
	if not audio_ativo:
		return

	ultima_aterragem = escolher_som(ultima_aterragem)
	if ultima_aterragem == null:
		return

	audio_aterragem.bus = obter_bus_passos()
	audio_aterragem.stream = ultima_aterragem
	audio_aterragem.pitch_scale = rng.randf_range(0.78, 0.86)
	var intensidade := clampf(velocidade_queda / 5.0, 0.2, 1.5)
	audio_aterragem.volume_db = volume_aterragem + linear_to_db(intensidade)
	audio_aterragem.play()


func aplicar_definicoes() -> void:
	sensibilidade = float(UIGlobal.settings.sensitivity)
	camera.fov = float(UIGlobal.settings.fov)


func pode_levantar() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := forma_de_pe.duplicate() as CapsuleShape3D
	shape.radius -= 0.01
	shape.height -= 0.02
	query.shape = shape
	query.transform = global_transform
	query.transform.origin.y += 0.015
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func atualizar_lanterna(delta: float, reiniciar: bool = false) -> void:
	if not is_instance_valid(lanterna):
		return
	var objetivo := camera.global_basis.orthonormalized().get_rotation_quaternion()
	if reiniciar or not lanterna.visible or atraso_lanterna <= 0.001:
		rotacao_lanterna = objetivo
	else:
		# Exponential follow is independent of FPS and never delays the camera or input.
		var fator := 1.0 - exp(-maxf(delta, 0.0) / atraso_lanterna)
		rotacao_lanterna = rotacao_lanterna.slerp(objetivo, fator).normalized()
		var diferenca := objetivo.angle_to(rotacao_lanterna)
		var limite := deg_to_rad(limite_atraso_lanterna)
		if diferenca > limite and diferenca > 0.0001:
			rotacao_lanterna = objetivo.slerp(rotacao_lanterna, limite / diferenca).normalized()
	# Its origin stays on the camera mount; only the beam direction trails behind.
	lanterna.global_basis = Basis(rotacao_lanterna)


func alternar_lanterna() -> void:
	lanterna_ativa = not lanterna_ativa
	if animacao_lanterna:
		animacao_lanterna.kill()
	if lanterna_ativa:
		lanterna.show()
	animacao_lanterna = create_tween().set_parallel(true)
	animacao_lanterna.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	animacao_lanterna.tween_property(lanterna, "light_energy", 4.0 if lanterna_ativa else 0.0, 0.12)
	animacao_lanterna.tween_property(luz_difusa_lanterna, "light_energy", 0.24 if lanterna_ativa else 0.0, 0.12)
	if not lanterna_ativa:
		animacao_lanterna.chain().tween_callback(func():
			if not lanterna_ativa:
				lanterna.hide()
		)

func pode_correr() -> bool:
	return stamina>0.0 and not stamina_esgotada

func atualizar_stamina(delta: float, corrida_real: bool) -> void:
	if not jogador_local:return
	delta=maxf(delta,0.0)
	if corrida_real and pode_correr():
		stamina=maxf(0.0,stamina-consumo_stamina*delta)
		stamina_espera=atraso_recuperacao_stamina
		if stamina<=0.0:
			stamina_esgotada=true
			a_correr=false
	else:
		var recuperacao_delta:=maxf(0.0,delta-stamina_espera)
		stamina_espera=maxf(0.0,stamina_espera-delta)
		stamina=minf(stamina_max,stamina+recuperacao_stamina*recuperacao_delta)
		if stamina_esgotada and stamina>=stamina_max*0.25:stamina_esgotada=false
