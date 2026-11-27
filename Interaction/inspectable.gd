extends StaticBody3D

@export var nome := "Objeto"
@export_multiline var descricao := ""
@export var visual: NodePath = ^"Visual"
var em_exame := false

func texto_interacao() -> String:
	return "Examinar · " + nome

func interagir() -> void:
	if not em_exame:
		ObjectInspection.begin(self)
