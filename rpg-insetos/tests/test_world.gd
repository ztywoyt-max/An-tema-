extends RefCounted
## Exploração: área caminhável, lógica de diálogos e validação dos arquivos de diálogo.


func test_dialogos_validos(t) -> void:
	var problems := DataValidator.validate_dialogues()
	for p in problems:
		t.check(false, p)
	t.check(problems.is_empty(), "todos os diálogos válidos (%d problemas)" % problems.size())


func test_referencias_de_dados(t) -> void:
	var problems := DataValidator.validate_references()
	for p in problems:
		t.check(false, p)


func test_area_caminhavel_limita_movimento(t) -> void:
	var w := WalkArea.new()
	w.add_path(PackedVector2Array([Vector2(0, 0), Vector2(0, -20)]), 2.0)
	w.add_circle(Vector2(0, -24), 4.0)
	t.check(w.contains(Vector2(0, -10)), "ponto na trilha está dentro")
	t.check(not w.contains(Vector2(6, -10)), "ponto fora da trilha está fora")
	t.check(w.contains(Vector2(3, -24)), "clareira circular está dentro")
	var r: Vector2 = w.constrain(Vector2(0, -10), Vector2(5, -10))
	t.check(w.contains(r, 0.05), "movimento para fora é contido (%s)" % r)
	t.check(absf(r.x) <= 2.05, "fica na largura da trilha (%.2f)" % r.x)
	# obstáculo removível (ex.: galho que a Investida quebra)
	w.add_blocker(&"galho", Vector2(0, -15), 1.5)
	var r2: Vector2 = w.constrain(Vector2(0, -12.6), Vector2(0, -15))
	t.check(r2.distance_to(Vector2(0, -15)) >= 1.4, "obstáculo bloqueia a passagem")
	w.remove_blocker(&"galho")
	var r3: Vector2 = w.constrain(Vector2(0, -12.6), Vector2(0, -15))
	t.check(r3.distance_to(Vector2(0, -15)) < 0.01, "sem o obstáculo a passagem abre")


func test_condicoes_e_acoes_de_dialogo(t) -> void:
	GameState.new_game()
	var q := &"pintinha_sumiu"
	t.check(DialogueLogic.check("missao:pintinha_sumiu==-1"), "missão não iniciada = -1")
	DialogueLogic.run_actions("missao:iniciar:pintinha_sumiu;item:dar:gota_resina:2;flag:portao_liberado")
	t.check(GameState.quest_stage(q) == 0, "ação inicia a missão")
	t.check(DialogueLogic.check("item:gota_resina>=2 && flag:portao_liberado"), "condição composta com '&&'")
	t.check(DialogueLogic.check("flag:inexistente || missao:pintinha_sumiu>=0"), "condição com '||'")
	t.check(not DialogueLogic.check("!flag:portao_liberado"), "negação")
	var out := DialogueLogic.run_actions(["item:tirar:gota_resina:2", "loja:melina", "descansar"])
	t.check(GameState.count_item(&"gota_resina") == 0, "ação retira itens")
	t.check(out.get("loja", "") == "melina" and out.get("descansar", false), "pedidos à interface")
	DialogueLogic.run_actions("missao:concluir:pintinha_sumiu")
	var qd: QuestData = DB.quests[q]
	t.check(DialogueLogic.quest_stage(q) == qd.etapas.size(), "missão concluída conta como última etapa")
	t.check(DialogueLogic.check("missao_feita:pintinha_sumiu"), "missao_feita")
	GameState.new_game()


func test_inicio_condicional(t) -> void:
	GameState.new_game()
	var d: Dictionary = DB.dialogues.get(&"ancia", {})
	t.check(not d.is_empty(), "diálogo da Anciã existe")
	if d.is_empty():
		return
	var first := DialogueLogic.start_node(d)
	t.check(d["nos"].has(first), "nó inicial existe (%s)" % first)
	GameState.start_quest(&"sombra_sobre_a_vila")
	GameState.advance_quest(&"sombra_sobre_a_vila", 2)
	var later := DialogueLogic.start_node(d)
	t.check(d["nos"].has(later), "nó inicial após avançar existe (%s)" % later)
	GameState.new_game()
