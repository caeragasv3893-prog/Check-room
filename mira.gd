extends Control

const FONTE := preload("res://Assets/Fonts/BarlowSemiCondensed-SemiBold.ttf")

@export_range(0.05, 0.5, 0.01) var duracao := 0.22
@onready var raio: RayCast3D = $"../../Camera3D/Interacao"

var progresso := 0.0
var pressao := 0.0
var acao := ""
var camada_sombra := StyleBoxFlat.new()
var camada_base := StyleBoxFlat.new()
var camada_face := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	for estilo: StyleBoxFlat in [camada_sombra, camada_base, camada_face]:
		estilo.set_corner_radius_all(4)
		estilo.set_border_width_all(1)
		estilo.anti_aliasing = true
		estilo.anti_aliasing_size = 1.0
		estilo.corner_detail = 12

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		hide()

func _process(delta: float) -> void:
	visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not visible:
		return
	var anterior := Vector3(progresso,pressao,0)
	var acao_anterior := acao
	var alvo := raio.get_collider()
	var interativo := is_instance_valid(alvo) and alvo.has_method("interagir")
	var destino := 1.0 if interativo else 0.0
	if interativo:
		acao = str(alvo.call("texto_interacao")) if alvo.has_method("texto_interacao") else ("Fechar" if alvo.get("aberta") else "Abrir")
	var velocidade := duracao if interativo else duracao * 0.85
	progresso = move_toward(progresso, destino, delta / velocidade)
	var destino_pressao := 1.0 if interativo and Input.is_physical_key_pressed(KEY_E) else 0.0
	pressao = move_toward(pressao, destino_pressao, delta * 22.0)
	if progresso <= 0.0:
		acao = ""
	if progresso!=anterior.x or pressao!=anterior.y or acao!=acao_anterior:
		queue_redraw()

func _draw() -> void:
	var centro := size * 0.5
	var t := smoothstep(0.0, 1.0, progresso)
	var raio_visual := lerpf(4.0, 7.0, t)
	draw_arc(centro, raio_visual, 0, TAU, 48, Color(0, 0, 0, 0.65), 3.0, true)
	draw_arc(centro, raio_visual, 0, TAU, 48, Color(1, 1, 1, 0.92), 1.35, true)
	if acao.is_empty() or t <= 0.001:
		return
	desenhar_interacao(centro, t)

func desenhar_interacao(centro: Vector2, t: float) -> void:
	var dimensao_tecla := Vector2(23, 24)
	var tamanho_texto := 17
	var intervalo := 8.0
	var largura_texto := FONTE.get_string_size(acao, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_texto).x
	var largura_total := dimensao_tecla.x + intervalo + largura_texto
	var escala := lerpf(0.94, 1.0, t)
	var deslocamento := lerpf(7.0, 0.0, t)
	var origem := Vector2(centro.x, centro.y + 23.0 + deslocamento)
	draw_set_transform(origem, 0.0, Vector2(escala, escala))
	var pos := Vector2(-largura_total * 0.5, 0)
	desenhar_tecla(pos, dimensao_tecla, t)
	var pos_texto := Vector2(pos.x + dimensao_tecla.x + intervalo, pos.y + (dimensao_tecla.y - FONTE.get_height(tamanho_texto)) * 0.5 + FONTE.get_ascent(tamanho_texto) - 1.0)
	draw_string_outline(FONTE, pos_texto, acao, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_texto, 2, Color(0, 0, 0, 0.55 * t))
	draw_string(FONTE, pos_texto, acao, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_texto, Color(0.98, 0.98, 0.98, t))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func desenhar_tecla(pos: Vector2, dimensao: Vector2, t: float) -> void:
	var animacao_pressao := smoothstep(0.0, 1.0, pressao)
	var pos_tecla := pos + Vector2(0, animacao_pressao * 2.0)
	var dimensao_face := Vector2(dimensao.x, dimensao.y - 3.0)
	camada_sombra.bg_color = Color(0, 0, 0, 0.35 * t)
	camada_sombra.border_color = Color.TRANSPARENT
	draw_style_box(camada_sombra, Rect2(pos_tecla + Vector2(-1, 2), dimensao + Vector2(2, 1)))
	camada_base.bg_color = Color(0.46, 0.46, 0.46, t)
	camada_base.border_color = Color(0.32, 0.32, 0.32, t)
	draw_style_box(camada_base, Rect2(pos_tecla, dimensao))
	var luminosidade := lerpf(0.96, 0.87, animacao_pressao)
	camada_face.bg_color = Color(luminosidade, luminosidade, luminosidade, t)
	camada_face.border_color = Color(0.56, 0.56, 0.56, t)
	draw_style_box(camada_face, Rect2(pos_tecla, dimensao_face))
	draw_line(pos_tecla + Vector2(4, 2), pos_tecla + Vector2(dimensao.x - 4, 2), Color(1, 1, 1, 0.85 * t), 1.0, true)
	var tamanho_letra := 15
	var largura_letra := FONTE.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_letra).x
	var centro_letra := pos_tecla + dimensao_face * 0.5
	var pos_letra := Vector2(centro_letra.x - largura_letra * 0.5, centro_letra.y - FONTE.get_height(tamanho_letra) * 0.5 + FONTE.get_ascent(tamanho_letra))
	draw_string(FONTE, pos_letra, "E", HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_letra, Color(0.12, 0.12, 0.12, t))
