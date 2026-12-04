extends Node
## Ferramenta de balanceamento: simula cada encontro em vários níveis e graus de habilidade de reação.
## Uso: godot --headless --path . res://tools/godot/simular_balanceamento.tscn [-- --runs=100]

func _ready() -> void:
	var runs := 80
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.substr(7))
	var sim := BalanceSim.new(77)
	var lines: PackedStringArray = []
	lines.append("encontro            nível  reação  vitórias  rodadas  vida_restante")
	for id in [&"enc_tesourinhas", &"enc_mosca", &"enc_percevejo", &"enc_emboscada", &"enc_devorador"]:
		for lvl in ([2, 3, 4] if id != &"enc_devorador" else [5, 6, 7]):
			for skill in [0.0, 0.5, 0.8]:
				var r := sim.run(id, runs, lvl, skill)
				lines.append("%-19s %5d  %6.1f  %7.0f%%  %7.1f  %12.0f%%" % [id, lvl, skill, r["win_rate"] * 100, r["avg_turns"], r["avg_hp_left"] * 100])
	for l in lines:
		print(l)
	var f := FileAccess.open("res://docs/balanceamento_simulacao.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\n")
	get_tree().quit()
