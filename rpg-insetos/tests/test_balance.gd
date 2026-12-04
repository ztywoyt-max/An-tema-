extends RefCounted
## Simulação numérica de batalhas (sem gráficos) para verificar balanceamento:
## cada encontro comum deve ser vencível sem itens; o chefe deve exigir reações/recursos.

func test_encontros_comuns_venciveis(t) -> void:
	var sim := BalanceSim.new()
	for id in [&"enc_tesourinhas", &"enc_mosca", &"enc_percevejo"]:
		var r := sim.run(id, 60, 3, 0.5)
		t.check(r["win_rate"] >= 0.8, "%s vencível (%.0f%% de vitórias, %.1f turnos)" % [id, r["win_rate"] * 100, r["avg_turns"]])
		t.check(r["avg_turns"] >= 2.8, "%s não é trivial (%.1f turnos)" % [id, r["avg_turns"]])


func test_chefe_exige_habilidade(t) -> void:
	var sim := BalanceSim.new()
	var bad := sim.run(&"enc_devorador", 40, 6, 0.0)
	var good := sim.run(&"enc_devorador", 40, 6, 0.75)
	t.check(good["win_rate"] > bad["win_rate"] or good["avg_turns"] < bad["avg_turns"],
		"reagir bem melhora o resultado contra o chefe (%.0f%% → %.0f%%)" % [bad["win_rate"] * 100, good["win_rate"] * 100])
	t.check(good["win_rate"] >= 0.5, "chefe vencível por quem reage bem no nível 6 (%.0f%%)" % (good["win_rate"] * 100))
