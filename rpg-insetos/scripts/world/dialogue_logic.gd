class_name DialogueLogic
extends RefCounted
## Condições e ações dos diálogos (arquivos JSON em resources/dialogues).
##
## Condições ("&&" = e, "||" = ou; "&&" tem precedência):
##   missao:<id>==N | >=N | <=N | >N | <N      etapa atual (-1 = não iniciada; concluída = nº de etapas)
##   missao_feita:<id>                          missão concluída
##   item:<id>>=N                               quantidade no inventário
##   flag:<nome>  |  !flag:<nome>               bandeiras da partida
## Ações (lista ou separadas por ";"):
##   missao:iniciar:<id> | missao:etapa:<id>:<n> | missao:concluir:<id>
##   item:dar:<id>:<n> | item:tirar:<id>:<n> | seiva:<n> | flag:<nome>[=valor]
##   descansar | salvar | loja:<id> | evento:<nome>


static func check(cond: String) -> bool:
	cond = cond.strip_edges()
	if cond == "":
		return true
	for alt in cond.split("||"):
		var ok := true
		for part in alt.split("&&"):
			if not _check_one(part.strip_edges()):
				ok = false
				break
		if ok:
			return true
	return false


static func _check_one(c: String) -> bool:
	var neg := c.begins_with("!")
	if neg:
		c = c.substr(1)
	var r := _eval(c)
	return not r if neg else r


static func _eval(c: String) -> bool:
	if c.begins_with("flag:"):
		return bool(GameState.get_flag(StringName(c.substr(5)), false))
	if c.begins_with("missao_feita:"):
		return GameState.quest_done(StringName(c.substr(13)))
	if c.begins_with("missao:"):
		var m := _split_cmp(c.substr(7))
		if m.is_empty():
			return false
		var stage := quest_stage(StringName(m[0]))
		return _cmp(stage, m[1], int(m[2]))
	if c.begins_with("item:"):
		var m2 := _split_cmp(c.substr(5))
		if m2.is_empty():
			return GameState.has_item(StringName(c.substr(5)))
		return _cmp(GameState.count_item(StringName(m2[0])), m2[1], int(m2[2]))
	push_warning("Condição de diálogo desconhecida: %s" % c)
	return false


## Etapa considerando missões concluídas (= número de etapas).
static func quest_stage(id: StringName) -> int:
	if GameState.quest_done(id):
		var q: QuestData = DB.quests.get(id)
		return q.etapas.size() if q else 99
	return GameState.quest_stage(id)


static func _split_cmp(s: String) -> Array:
	for op in [">=", "<=", "==", "!=", ">", "<"]:
		var i := s.find(op)
		if i > 0:
			return [s.substr(0, i), op, s.substr(i + op.length())]
	return []


static func _cmp(a: int, op: String, b: int) -> bool:
	match op:
		">=": return a >= b
		"<=": return a <= b
		"==": return a == b
		"!=": return a != b
		">": return a > b
		"<": return a < b
	return false


## Executa ações; devolve pedidos para a interface (ex.: {"loja": "melina"}).
static func run_actions(actions) -> Dictionary:
	var out := {}
	var list: Array = []
	if actions is String:
		for a in (actions as String).split(";"):
			if a.strip_edges() != "":
				list.append(a.strip_edges())
	elif actions is Array:
		list = actions
	for a in list:
		var p: PackedStringArray = String(a).split(":")
		match p[0]:
			"missao":
				if p.size() >= 3:
					var id := StringName(p[2])
					match p[1]:
						"iniciar": GameState.start_quest(id)
						"etapa": GameState.advance_quest(id, int(p[3]) if p.size() > 3 else -1)
						"concluir": GameState.complete_quest(id)
			"item":
				if p.size() >= 3:
					var n := int(p[3]) if p.size() > 3 else 1
					if p[1] == "dar":
						GameState.add_item(StringName(p[2]), n)
					elif p[1] == "tirar":
						GameState.remove_item(StringName(p[2]), n)
			"seiva":
				GameState.add_seiva(int(p[1]))
			"flag":
				var kv := String(a).substr(5).split("=")
				GameState.set_flag(StringName(kv[0]), true if kv.size() < 2 else _parse_value(kv[1]))
			"descansar":
				out["descansar"] = true
			"salvar":
				out["salvar"] = true
			"loja":
				out["loja"] = p[1] if p.size() > 1 else ""
			"evento":
				out["evento"] = p[1] if p.size() > 1 else ""
	return out


static func _parse_value(v: String) -> Variant:
	if v == "true":
		return true
	if v == "false":
		return false
	if v.is_valid_int():
		return int(v)
	return v


## Substitui marcadores no texto: {lider}, {n:item_id}, {seiva}.
static func format_text(t: String) -> String:
	var leader := GameState.leader()
	if leader:
		t = t.replace("{lider}", leader.display_name)
	t = t.replace("{seiva}", str(GameState.seiva))
	var i := t.find("{n:")
	while i >= 0:
		var j := t.find("}", i)
		if j < 0:
			break
		var id := t.substr(i + 3, j - i - 3)
		t = t.substr(0, i) + str(GameState.count_item(StringName(id))) + t.substr(j + 1)
		i = t.find("{n:")
	return t


## Escolhe o nó inicial conforme o estado da partida.
static func start_node(d: Dictionary) -> String:
	for e in d.get("inicios", []):
		if check(String(e.get("cond", ""))):
			return String(e["no"])
	return String(d.get("inicio", ""))
