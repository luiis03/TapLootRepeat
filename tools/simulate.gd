extends SceneTree
## Simulador de equilibrio: un SimBot juega N horas con el mismo núcleo que el juego y escribe
## un informe en Markdown.
##
## Uso: godot --headless --path . --script tools/simulate.gd -- [--hours 10] [--seed 1]
##      [--taps 5] [--out reports/simulacion.md]


func _init() -> void:
	var args := _args()
	var hours := float(args.get("hours", "10"))
	var bot := SimBot.new(Balance.load_default(), int(args.get("seed", "1")))
	bot.taps_per_s = float(args.get("taps", "5"))
	var out: String = args.get("out", "reports/simulacion.md")
	var started := Time.get_ticks_msec()
	var by_hour: Array[int] = []
	for h in ceili(hours):
		bot.run(minf(1.0, hours - h) * 3600.0)
		by_hour.append(bot.state.best_phase)
		print("hora %d: récord %d, fase %d" % [h + 1, bot.state.best_phase, bot.state.phase])
	var report := _report(bot, hours, by_hour, (Time.get_ticks_msec() - started) / 1000.0)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(report)
	file.close()
	print(report)
	quit()


func _args() -> Dictionary:
	var result := {}
	var list := OS.get_cmdline_user_args()
	for i in range(0, list.size() - 1):
		if list[i].begins_with("--"):
			result[list[i].substr(2)] = list[i + 1]
	return result


func _report(bot: SimBot, hours: float, by_hour: Array[int], took_s: float) -> String:
	var lines: Array[String] = [
		"# Simulación de equilibrio",
		"",
		(
			"%.1f h de juego · %.1f toques/s · runas %d %% · Siega tras %d min sin récord"
			% [hours, bot.taps_per_s, roundi(bot.weak_hit_chance * 100), bot.harvest_after_s / 60]
		),
		"Simulado en %.1f s." % took_s,
		"",
		"## Resumen",
		"",
		"- Récord: fase %d" % bot.state.best_phase,
		"- Siegas: %d" % bot.state.harvests,
		"- Muertes: %d" % bot.deaths,
		"- Semillas totales: %d" % bot.state.seeds,
		"",
		"## Récord por hora",
		"",
		"| Hora | Récord |",
		"|---|---|",
	]
	for h in by_hour.size():
		lines.append("| %d | %d |" % [h + 1, by_hour[h]])
	lines.append_array(["", "## Hitos", "", "| Minuto | Hito |", "|---|---|"])
	for e in bot.log:
		var what := ""
		match e["type"]:
			"boss":
				what = "jefe de la fase %d" % e["phase"]
			"act":
				what = "**Acto 1 superado**"
			"harvest":
				what = "Siega en la fase %d (+%d semillas)" % [e["phase"], e["seeds"]]
		lines.append("| %.1f | %s |" % [e["t"] / 60.0, what])
	return "\n".join(lines) + "\n"
