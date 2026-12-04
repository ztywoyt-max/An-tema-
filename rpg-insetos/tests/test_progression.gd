extends RefCounted
## Progressão: experiência, níveis, árvore, evoluções, equipamento.

func test_curva_de_experiencia(t) -> void:
	var prev := 0
	for lvl in range(1, 20):
		var x := PartyMember.xp_to_next(lvl)
		t.check(x > prev, "xp para o nível %d cresce" % (lvl + 1))
		prev = x


func test_subir_nivel_aumenta_atributos(t) -> void:
	var m := PartyMember.create(&"besouro", 1)
	var hp1 := m.max_hp()
	var gained := m.gain_xp(PartyMember.xp_to_next(1) + PartyMember.xp_to_next(2))
	t.check(m.level >= 3, "subiu dois níveis (%d)" % m.level)
	t.check(gained >= 1, "ganhou pontos de muda")
	t.check(m.max_hp() > hp1, "vitalidade cresce com o nível")


func test_arvore_de_habilidades(t) -> void:
	var m := PartyMember.create(&"louva_deus", 5)
	m.skill_points = 10
	var learned := 0
	for n in m.species().arvore:
		if m.can_learn(n) and m.learn(n):
			learned += 1
	t.check(learned >= 3, "aprendeu nós da árvore (%d)" % learned)
	t.check(m.passives().size() >= 1, "nós passivos refletem nas passivas")


func test_evolucao_muda_visual(t) -> void:
	var m := PartyMember.create(&"besouro", 10)
	var evs := m.available_evolutions()
	t.check(not evs.is_empty(), "besouro nível 10 pode evoluir")
	if not evs.is_empty():
		t.check(m.evolve(evs[0]), "evolução aplicada")
		t.check(m.visual_variant() != "", "evolução troca a variante visual")


func test_equipamento_respeita_anatomia(t) -> void:
	GameState.new_game()
	var bor: PartyMember = null
	var bes: PartyMember = null
	for p in GameState.party:
		if p.species_id == &"borboleta":
			bor = p
		if p.species_id == &"besouro":
			bes = p
	var chifre := DB.item(&"chifre_de_espinho")
	t.check(bes.can_equip(chifre), "besouro pode usar peças de chifre")
	t.check(not bor.can_equip(chifre), "borboleta não tem chifre para equipar")
	GameState.add_item(&"chifre_de_espinho", 1, false)
	var f0: float = bes.stats().forca
	t.check(GameState.equip(bes, &"chifre_de_espinho"), "equipar funciona")
	t.check(bes.stats().forca >= f0, "equipamento soma atributos")
