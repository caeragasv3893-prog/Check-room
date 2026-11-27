extends Control

const INK := Color("f5f4ef")
const LOW := Color("dcc0a0")
const FONT := preload("res://Assets/Fonts/BarlowSemiCondensed-SemiBold.ttf")
var player: CharacterBody3D
var displayed := 1.0
var shown_alpha := 0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	player=get_parent().get_parent() as CharacterBody3D
	resized.connect(queue_redraw)

func _notification(what: int) -> void:
	if what==NOTIFICATION_PAUSED:hide()

func _process(delta: float) -> void:
	if not is_instance_valid(player):hide();return
	visible=player.jogador_local and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not get_tree().paused and not Inventory.active and not ObjectInspection.active
	if not visible:
		shown_alpha=0.0
		return
	shown_alpha=move_toward(shown_alpha,1.0,delta*6.0)
	displayed=lerpf(displayed,clampf(player.stamina/maxf(player.stamina_max,0.01),0,1),1-exp(-12*delta))
	modulate.a=shown_alpha
	queue_redraw()

func text(value: String, pos: Vector2, font_size: int, color: Color=INK) -> void:
	draw_string_outline(FONT,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,Color(0,0,0,0.75))
	draw_string(FONT,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _draw() -> void:
	if not is_instance_valid(player):return
	var ui_scale:=clampf(size.x/maxf(get_window().size.x,1.0),1.0,1.6)
	draw_set_transform(Vector2(0,size.y),0,Vector2.ONE*ui_scale)
	var base:=Vector2(56,-60)
	var color:=LOW if player.stamina_esgotada or displayed<0.2 else INK
	var radius:=24.0
	draw_arc(base,radius,0,TAU,80,Color(0,0,0,0.65),7,true)
	draw_arc(base,radius,-PI/2,TAU-PI/2,80,Color(1,1,1,0.2),3.5,true)
	if displayed>0.001:
		draw_arc(base,radius,-PI/2,-PI/2+TAU*displayed,80,color,3.5,true)
		for angle in [-PI/2,-PI/2+TAU*displayed]:draw_circle(base+Vector2.from_angle(angle)*radius,1.75,color)
	var number:=str(roundi(clampf(player.stamina/maxf(player.stamina_max,0.01),0,1)*100))
	var width:=FONT.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	text(number,base+Vector2(-width/2,7),20,color)
	text("STAMINA",base+Vector2(42,-5),13)
	var state: String="SHIFT  CORRER"
	if player.stamina_esgotada:state="A RECUPERAR"
	elif player.a_correr:state="A CORRER"
	elif player.stamina<player.stamina_max-0.1:state="A RECUPERAR" if player.stamina_espera<=0 else "RECUPERA EM BREVE"
	text(state,base+Vector2(42,14),13,color)
	if player.agachado:text("AGACHADO",base+Vector2(0,-42),13)
	draw_set_transform(Vector2(size.x,size.y),0,Vector2.ONE*ui_scale)
	var right:=Vector2(-205,-70)
	text("F",right,16)
	text("LANTERNA",right+Vector2(24,0),13)
	text("ON" if player.lanterna_ativa else "OFF",right+Vector2(124,0),13,INK if player.lanterna_ativa else Color("b9b8b3"))
	text("\\",right+Vector2(0,26),16)
	text("INVENTÁRIO",right+Vector2(24,26),13)
	text("%d/%d" % [Inventory.items.size(),Inventory.CAPACITY],right+Vector2(124,26),13)
	draw_set_transform(Vector2.ZERO)
