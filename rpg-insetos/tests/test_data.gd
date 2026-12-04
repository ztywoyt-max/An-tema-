extends RefCounted
## Integridade dos dados (Resources gerados por tools/godot/gerar_dados.gd).

func test_contagens_minimas(t) -> void:
	t.check(DB.species.size() >= 12, "12 espécies descritas (%d)" % DB.species.size())
	t.check(DB.species.values().filter(func(s): return s.jogavel).size() == 3, "3 espécies jogáveis na fatia vertical")
	t.check(DB.enemies.size() >= 4, "3 inimigos comuns + 1 chefe")
	t.check(DB.encounters.has(&"enc_devorador"), "encontro do chefe existe")
	t.check(DB.atmospheres.size() >= 6, "perfis atmosféricos das seis regiões")


func test_especies_jogaveis_completas(t) -> void:
	for s in DB.species.values():
		if not s.jogavel:
			continue
		t.check(s.ataque_basico != null, "%s tem ataque básico" % s.id)
		t.check(s.suprema != null, "%s tem suprema" % s.id)
		t.check(s.habilidades_iniciais.size() >= 2, "%s tem habilidades iniciais" % s.id)
		t.check(s.arvore.size() >= 5, "%s tem árvore de habilidades" % s.id)
		t.check(s.linhagens.size() >= 3, "%s tem linhagens" % s.id)
		t.check(FileAccess.file_exists(s.rig_costas.path_join("rig.json")), "%s tem rig de costas" % s.id)
		t.check(s.slots_equipamento.size() >= 2, "%s tem espaços de equipamento" % s.id)
		t.check(s.exploracao_habilidade != &"", "%s tem habilidade de exploração" % s.id)


func test_especies_futuras_descritas(t) -> void:
	for s in DB.species.values():
		t.check(s.nome != "" and s.recurso_nome != "", "%s tem nome e recurso" % s.id)
		t.check(s.cultura.length() > 20, "%s tem cultura" % s.id)
		t.check(s.limitacoes.length() > 10, "%s tem limitações" % s.id)


func test_inimigos_validos(t) -> void:
	for e in DB.enemies.values():
		t.check(e.acoes.size() >= 2, "%s tem ações" % e.id)
		t.check(FileAccess.file_exists(e.rig.path_join("rig.json")), "%s tem rig (%s)" % [e.id, e.rig])
		t.check(e.classificacao != "", "%s tem classificação biológica" % e.id)
		for a in e.acoes:
			t.check(a.nome != "", "ação sem nome em %s" % e.id)
			if a.damage_type != AbilityData.DamageType.NENHUM and a.power > 0:
				t.check(a.parryable or a.dodgeable or a.special != &"", "%s/%s pode ser respondida" % [e.id, a.id])
		for d in e.drops:
			t.check(DB.items.has(d.item), "%s solta item existente (%s)" % [e.id, d.item])


func test_habilidades_validas(t) -> void:
	for a in DB.abilities.values():
		t.check(a.nome != "" and a.descricao != "", "%s tem nome e descrição" % a.id)
		t.check(a.hits >= 1, "%s tem ao menos um golpe" % a.id)
		for e in a.effects:
			if e.kind == EffectData.Kind.APPLY_STATUS:
				t.check(e.status != null and DB.statuses.has(e.status.id), "%s aplica status registrado" % a.id)


func test_missoes_recompensas(t) -> void:
	for q in DB.quests.values():
		t.check(q.etapas.size() >= 2, "%s tem etapas" % q.id)
		for it in q.recompensa_itens:
			t.check(DB.items.has(StringName(it)), "%s recompensa item existente (%s)" % [q.id, it])


func test_sinergias(t) -> void:
	var impl := DB.synergies.values().filter(func(s): return s.implementada)
	t.check(impl.size() >= 3, "3 sinergias jogáveis entre Besouro, Borboleta e Louva")
	t.check(DB.synergies.size() >= 9, "sinergias planejadas registradas (%d)" % DB.synergies.size())
	for s in impl:
		t.check(s.habilidade != null, "%s tem habilidade" % s.id)


func test_dialogos_referenciam_missoes(t) -> void:
	for id in DB.dialogues:
		var d: Dictionary = DB.dialogues[id]
		t.check(d.has("nos") and d.has("inicio"), "diálogo %s tem nós e início" % id)
		if d.has("nos") and d.has("inicio"):
			t.check(d["nos"].has(d["inicio"]), "diálogo %s começa num nó existente" % id)
			for k in d["nos"]:
				var n: Dictionary = d["nos"][k]
				for op in n.get("opcoes", []):
					var nx: String = op.get("ir", "")
					t.check(nx == "" or nx == "fim" or d["nos"].has(nx), "%s/%s leva a nó existente (%s)" % [id, k, nx])
				var q: String = n.get("missao", "")
				if q != "":
					t.check(DB.quests.has(StringName(q)), "%s/%s cita missão existente" % [id, k])
