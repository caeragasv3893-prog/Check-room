extends AnimatableBody3D

@export_multiline var legenda := "Porta dos\npaninas"

func _ready() -> void:
	$MeshInstance3D/Label3D.text = legenda

var aberta := false
var animacao: Tween

func interagir() -> void:
	if animacao and animacao.is_running():
		return

	aberta = not aberta
	var angulo := -90.0 if aberta else 0.0

	animacao = create_tween()
	animacao.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	animacao.set_trans(Tween.TRANS_SINE)
	animacao.set_ease(Tween.EASE_IN_OUT)
	animacao.tween_property(self, "rotation_degrees:y", angulo, 0.45)
