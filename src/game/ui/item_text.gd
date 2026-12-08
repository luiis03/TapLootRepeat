class_name ItemText
## Nombres en español y colores de huecos, rarezas y atributos (hasta que llegue src/i18n).

const SLOTS := {
	"bow": "Arco",
	"hood": "Capucha",
	"cape": "Capa",
	"bracers": "Brazales",
	"boots": "Botas",
	"amulet": "Amuleto",
}
const RARITIES := {
	"tosco": "Tosco", "tallado": "Tallado", "runico": "Rúnico", "saga": "Saga", "divino": "Divino"
}
const COLORS := {
	"tosco": Color(0.75, 0.75, 0.75),
	"tallado": Color(0.45, 0.9, 0.45),
	"runico": Color(0.45, 0.65, 1.0),
	"saga": Color(1.0, 0.6, 0.2),
	"divino": Color(1.0, 0.85, 0.3),
}
const STATS := {
	"tap_pct": "toque",
	"auto_pct": "automático",
	"crit_chance": "prob. crítico",
	"crit_dmg": "daño crítico",
	"atk_speed": "vel. ataque",
	"boss_dmg": "daño a jefes",
	"hp_pct": "vida",
	"armor": "armadura",
	"dodge": "esquiva",
	"regen": "regeneración/s",
	"leech": "robo de vida",
	"gold_pct": "oro",
	"find_pct": "hallazgo",
	"seeds_pct": "Semillas",
}
const SAGAS := {
	"ullr": "Flecha de Ullr",
	"thor": "Ira de Thor",
	"skadi": "Aliento de Skadi",
	"fenrir": "Hambre de Fenrir",
}
const MATERIALS := {"shard": "Astillas", "vein": "Vetas", "dust": "Polvo rúnico"}


static func title(item: Item) -> String:
	return (
		"%s %s · nv %d"
		% [RARITIES.get(item.rarity, item.rarity), SLOTS.get(item.slot, ""), item.level]
	)


static func stats_line(item: Item) -> String:
	var parts: Array[String] = []
	for id: String in item.stats:
		parts.append("+%.1f %% %s" % [item.stats[id], STATS.get(id, id)])
	if item.saga != "":
		parts.append("«%s»" % SAGAS.get(item.saga, item.saga))
	return ", ".join(parts)


static func color(item: Item) -> Color:
	return COLORS.get(item.rarity, Color.WHITE)
