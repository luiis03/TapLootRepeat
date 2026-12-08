extends Control
## Pantalla provisional del hito 0: comprueba que el proyecto arranca (también en la web).

@onready var _label: Label = $Label


func _ready() -> void:
	var gold := BigNum.new(1.5, 18)
	_label.text = "Skörd: An Idle Saga\nHito 0\n\nOro de prueba: %s" % gold.format()
