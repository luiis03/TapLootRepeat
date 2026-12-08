class_name FixedStep
extends RefCounted
## Convierte el tiempo real de cada fotograma en pasos fijos de simulación.

## Margen para errores de redondeo al sumar fracciones (0.05 + 0.05 debe dar un paso de 0.1).
const EPSILON := 1e-6

var _step_s: float
var _max_steps: int
var _accumulated := 0.0


## [param max_steps] limita los pasos por llamada: si la pestaña estuvo en segundo plano,
## el tiempo sobrante se descarta en vez de congelar el juego.
func _init(step_s: float, max_steps: int = 50) -> void:
	_step_s = step_s
	_max_steps = max_steps


func advance(delta: float) -> int:
	_accumulated += delta
	var steps := int((_accumulated + EPSILON) / _step_s)
	if steps > _max_steps:
		_accumulated = 0.0
		return _max_steps
	_accumulated = maxf(0.0, _accumulated - steps * _step_s)
	return steps
