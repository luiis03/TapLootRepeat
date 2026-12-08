class_name BigNum
extends RefCounted
## Números enormes (más allá de 1e308) como mantisa y exponente en base 10.
##
## Valor = mantissa * 10^exponent, con 1 <= |mantissa| < 10 (o 0 si el número es 0).
## Es inmutable: cada operación devuelve un BigNum nuevo.

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T"]
const LETTERS := "abcdefghijklmnopqrstuvwxyz"
## Si los exponentes difieren más, el número pequeño no cambia el grande (precisión de float).
const MAX_EXPONENT_GAP := 17

var mantissa: float = 0.0
var exponent: int = 0


func _init(p_mantissa: float = 0.0, p_exponent: int = 0) -> void:
	mantissa = p_mantissa
	exponent = p_exponent
	_normalize()


static func from_float(value: float) -> BigNum:
	if is_nan(value) or is_inf(value):
		push_error("BigNum.from_float: valor no finito %s" % value)
		return BigNum.new()
	return BigNum.new(value, 0)


## Acepta "1234", "1.5e30" o "2.5e1000" (más allá del rango de float).
static func from_string(text: String) -> BigNum:
	var parts := text.strip_edges().to_lower().split("e")
	if parts.size() > 2 or not parts[0].is_valid_float():
		push_error("BigNum.from_string: texto no válido '%s'" % text)
		return BigNum.new()
	if parts.size() == 1:
		return BigNum.new(parts[0].to_float(), 0)
	if not parts[1].is_valid_int():
		push_error("BigNum.from_string: exponente no válido '%s'" % text)
		return BigNum.new()
	return BigNum.new(parts[0].to_float(), parts[1].to_int())


## Desde un logaritmo en base 10 (útil para potencias y curvas exponenciales).
static func from_log10(value: float) -> BigNum:
	var exp_part := floori(value)
	return BigNum.new(pow(10.0, value - exp_part), exp_part)


func is_zero() -> bool:
	return mantissa == 0.0


func is_negative() -> bool:
	return mantissa < 0.0


func negated() -> BigNum:
	return BigNum.new(-mantissa, exponent)


func add(other: BigNum) -> BigNum:
	if other.is_zero():
		return BigNum.new(mantissa, exponent)
	if is_zero():
		return BigNum.new(other.mantissa, other.exponent)
	var gap := exponent - other.exponent
	if gap > MAX_EXPONENT_GAP:
		return BigNum.new(mantissa, exponent)
	if gap < -MAX_EXPONENT_GAP:
		return BigNum.new(other.mantissa, other.exponent)
	return BigNum.new(mantissa + other.mantissa * pow(10.0, -gap), exponent)


func sub(other: BigNum) -> BigNum:
	return add(other.negated())


func mul(other: BigNum) -> BigNum:
	return BigNum.new(mantissa * other.mantissa, exponent + other.exponent)


func div(other: BigNum) -> BigNum:
	if other.is_zero():
		push_error("BigNum.div: división entre cero")
		return BigNum.new()
	return BigNum.new(mantissa / other.mantissa, exponent - other.exponent)


## Potencia con exponente real. Solo para bases no negativas (oro, daño, costes).
func power(p: float) -> BigNum:
	if is_negative():
		push_error("BigNum.power: base negativa")
		return BigNum.new()
	if is_zero():
		if p < 0.0:
			push_error("BigNum.power: cero elevado a un exponente negativo")
			return BigNum.new()
		return BigNum.new(0.0 if p > 0.0 else 1.0, 0)
	return BigNum.from_log10(log10() * p)


## Logaritmo en base 10 del valor absoluto. Para 0 devuelve -INF.
func log10() -> float:
	if is_zero():
		return -INF
	return exponent + log(absf(mantissa)) / log(10.0)


## -1, 0 o 1 según si este número es menor, igual o mayor que [param other].
func compare(other: BigNum) -> int:
	if is_negative() != other.is_negative() or is_zero() or other.is_zero():
		return signi(int(signf(mantissa) - signf(other.mantissa)))
	var by_magnitude := 0
	if exponent != other.exponent:
		by_magnitude = 1 if exponent > other.exponent else -1
	elif absf(mantissa) != absf(other.mantissa):
		by_magnitude = 1 if absf(mantissa) > absf(other.mantissa) else -1
	return -by_magnitude if is_negative() else by_magnitude


func is_greater_than(other: BigNum) -> bool:
	return compare(other) > 0


func is_less_than(other: BigNum) -> bool:
	return compare(other) < 0


func equals(other: BigNum) -> bool:
	return compare(other) == 0


## Como float. Devuelve ±INF fuera de rango.
func to_float() -> float:
	return mantissa * pow(10.0, exponent)


## Texto para la interfaz: "999", "1.5K", "12.3aa" o, con [param scientific], "1.23e45".
func format(scientific: bool = false, decimals: int = 2) -> String:
	if is_zero():
		return "0"
	var sign_text := "-" if is_negative() else ""
	var abs_value := BigNum.new(absf(mantissa), exponent)
	var small := snappedf(abs_value.to_float(), pow(10.0, -decimals))
	if abs_value.exponent < 3 and small < 1000.0:  # 999.999 redondea a 1000: va a "1K"
		return sign_text + _trim(small, decimals)
	if scientific:
		return sign_text + abs_value._format_scientific(decimals)
	var tier := abs_value.exponent / 3
	var shown := snappedf(
		abs_value.mantissa * pow(10.0, abs_value.exponent % 3), pow(10.0, -decimals)
	)
	if shown >= 1000.0:  # el redondeo puede saltar al siguiente nivel: 999.999K -> 1M
		tier += 1
		shown /= 1000.0
	var suffix := _suffix(tier)
	if suffix.is_empty():
		return sign_text + abs_value._format_scientific(decimals)
	return sign_text + _trim(shown, decimals) + suffix


func _to_string() -> String:
	return "%se%d" % [mantissa, exponent]


func _format_scientific(decimals: int) -> String:
	var m := snappedf(mantissa, pow(10.0, -decimals))
	var e := exponent
	if m >= 10.0:
		m /= 10.0
		e += 1
	return "%se%d" % [_trim(m, decimals), e]


## "" para el nivel 0, K/M/B/T y luego aa, ab… zz. Vacío si se acaban las letras.
static func _suffix(tier: int) -> String:
	if tier < SUFFIXES.size():
		return SUFFIXES[tier]
	var index := tier - SUFFIXES.size()
	if index >= LETTERS.length() * LETTERS.length():
		return ""
	return LETTERS[index / LETTERS.length()] + LETTERS[index % LETTERS.length()]


static func _trim(value: float, decimals: int) -> String:
	var text := String.num(value, decimals)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text


func _normalize() -> void:
	if mantissa == 0.0 or is_nan(mantissa) or is_inf(mantissa):
		if mantissa != 0.0:
			push_error("BigNum: mantisa no finita")
		mantissa = 0.0
		exponent = 0
		return
	var shift := floori(log(absf(mantissa)) / log(10.0))
	mantissa /= pow(10.0, shift)
	exponent += shift
	# corrige el error de redondeo del logaritmo en los bordes (p. ej. 1000 -> 9.999…e2)
	if absf(mantissa) >= 10.0:
		mantissa /= 10.0
		exponent += 1
	elif absf(mantissa) < 1.0:
		mantissa *= 10.0
		exponent -= 1
