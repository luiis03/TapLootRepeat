class_name Item
extends RefCounted
## Un objeto de equipo: hueco, rareza, nivel (fase en que cayó), atributos y efecto Saga.

var slot := ""
var rarity := ""
var level := 1
## id de atributo -> valor ya tirado (porcentaje o puntos; la armadura en % de K).
var stats := {}
## id del efecto Saga, o "" si no tiene.
var saga := ""
## Veces que se ha reforjado (encarece la siguiente).
var reforges := 0


func to_dict() -> Dictionary:
	return {
		"slot": slot,
		"rarity": rarity,
		"level": level,
		"stats": stats.duplicate(),
		"saga": saga,
		"reforges": reforges,
	}


## Null si los datos no describen un objeto (partida dañada o de otra versión).
static func from_dict(data: Variant) -> Item:
	if not (
		data is Dictionary and data.get("rarity") is String and data.get("stats") is Dictionary
	):
		return null
	var item := Item.new()
	item.slot = str(data.get("slot", ""))
	item.rarity = data["rarity"]
	item.level = int(data.get("level", 1))
	for key: Variant in data["stats"]:
		item.stats[str(key)] = float(data["stats"][key])
	item.saga = str(data.get("saga", ""))
	item.reforges = int(data.get("reforges", 0))
	return item
