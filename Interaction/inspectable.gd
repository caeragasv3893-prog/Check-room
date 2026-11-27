extends StaticBody3D

@export var nome := "Objeto"
@export_multiline var descricao := ""
@export var visual: NodePath = ^"Visual"
@export_enum("Cartão", "Documento", "Objeto") var icone_inventario := 2
var em_exame := false

func texto_interacao() -> String:
	return "Examinar · " + nome

func interagir() -> void:
	if not em_exame:
		ObjectInspection.begin(self)
