extends RefCounted
## Fórmulas de combate.

func _hero(sid: StringName, lvl: int = 5) -> Combatant:
	return Combatant.from_member(PartyMember.create(sid, lvl), 0)


func _enemy(eid: StringName) -> Combatant:
	return Combatant.from_enemy(DB.enemies[eid], 0)


func test_dano_base_simetrico(t) -> void:
	t.near(CombatRules.base_damage(50, 50, 100), 50.0, 0.001, "A = D e poder 100 → dano = A")
	t.check(CombatRules.base_damage(50, 10, 100) > CombatRules.base_damage(50, 40, 100), "mais defesa → menos dano")
	t.check(CombatRules.base_damage(50, 30, 150) > CombatRules.base_damage(50, 30, 100), "mais poder → mais dano")
	t.check(CombatRules.base_damage(0, 30, 100) >= 0.0, "ataque nulo não gera dano negativo")


func test_variacao_limitada(t) -> void:
	var a := _hero(&"besouro")
	var e := _enemy(&"tesourinha")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var base: float = CombatRules.compute(a, e, 100, AbilityData.DamageType.IMPACTO, AbilityData.Stat.FORCA,
		{"no_variance": true, "force_crit": false})["damage"]
	for i in 200:
		var d: float = CombatRules.compute(a, e, 100, AbilityData.DamageType.IMPACTO, AbilityData.Stat.FORCA,
			{"rng": rng, "force_crit": false})["damage"]
		if not t.check(d >= floor(base * 0.92) - 1 and d <= ceil(base * 1.08) + 1, "dano %.0f fora de ±8%% de %.0f" % [d, base]):
			break


func test_critico_e_execucao(t) -> void:
	var a := _hero(&"louva_deus")
	var e := _enemy(&"percevejo")
	var n: float = CombatRules.compute(a, e, 100, AbilityData.DamageType.CORTE, AbilityData.Stat.FORCA, {"no_variance": true, "force_crit": false})["damage"]
	var c: float = CombatRules.compute(a, e, 100, AbilityData.DamageType.CORTE, AbilityData.Stat.FORCA, {"no_variance": true, "force_crit": true})["damage"]
	t.near(c / n, CombatRules.CRIT_MULT, 0.05, "crítico multiplica por 1,5")
	var timed: float = CombatRules.compute(a, e, 100, AbilityData.DamageType.CORTE, AbilityData.Stat.FORCA, {"no_variance": true, "force_crit": false, "timed": true})["damage"]
	t.near(timed / n, CombatRules.TIMED_MULT, 0.05, "execução precisa multiplica por 1,25")


func test_fraqueza_da_tesourinha(t) -> void:
	var a := _hero(&"besouro")
	var e := _enemy(&"tesourinha")
	t.check(e.affinity(AbilityData.DamageType.IMPACTO, -1) > 1.0, "tesourinha é fraca a impacto")


func test_ordem_por_agilidade(t) -> void:
	var fast := _hero(&"louva_deus")
	var slow := _hero(&"besouro")
	t.check(fast.speed_delay() < slow.speed_delay(), "louva-a-deus (ágil) age antes do besouro")
	var order := CombatRules.predict_order([fast, slow], 6)
	var nf := order.filter(func(c): return c == fast).size()
	t.check(nf >= 3, "o mais rápido aparece mais vezes na previsão (%d/6)" % nf)


func test_postura_e_quebra(t) -> void:
	var e := _enemy(&"percevejo")
	var broke := false
	for i in 30:
		if e.damage_posture(20.0):
			broke = true
			break
	t.check(broke, "postura quebra depois de dano suficiente")
	t.check(e.posture <= 0.0, "postura zerada ao quebrar")


func test_carapaca_reduz_dano(t) -> void:
	var b := _hero(&"besouro")
	b.resource = 0
	var m0 := b.damage_taken_mult()
	b.resource = 80
	t.check(b.damage_taken_mult() < m0, "Carapaça ≥ 60 reduz o dano recebido")


func test_status_expiram(t) -> void:
	var b := _hero(&"borboleta")
	b.add_status(DB.status(&"veneno"), 2)
	t.check(not b.status_entry(&"veneno").is_empty(), "veneno aplicado")
	b.tick_end()
	b.tick_end()
	t.check(b.status_entry(&"veneno").is_empty(), "veneno expira após 2 turnos")


func test_acerto_limites(t) -> void:
	var a := _hero(&"borboleta")
	var e := _enemy(&"mosca_ladra")
	var c := CombatRules.hit_chance(a, e)
	t.check(c >= 0.05 and c <= 1.0, "chance de acerto entre 5%% e 100%% (%.2f)" % c)
	e.add_status(DB.status(&"quebrado"), 1)
	t.near(CombatRules.hit_chance(a, e), 1.0, 0.001, "alvo quebrado é sempre atingido")
