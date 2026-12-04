class_name DataValidator
extends RefCounted
## Validação dos dados do jogo (usada pelos testes automatizados e pela Oficina no editor).
## Devolve listas de problemas legíveis; lista vazia = tudo certo.

const CMP_OPS := [">=", "<=", "==", "!=", ">", "<"]
const SPEAKERS_FIXED := ["", "lider", "narrador"]
const ACTIONS := ["missao", "item", "seiva", "flag", "descansar", "salvar", "loja", "evento"]


static func validate_all() -> PackedStringArray:
	var out := PackedStringArray()
	out.append_array(validate_dialogues())
	out.append_array(validate_references())
	return out


## Diálogos: nós de início, destinos, falantes, condições e ações.
static func validate_dialogues() -> PackedStringArray:
	var out := PackedStringArray()
	for id in DB.dialogues:
		var d: Dictionary = DB.dialogues[id]
		var nos: Dictionary = d.get("nos", {})
		if nos.is_empty():
			out.append("%s: sem nós" % id)
			continue
		if not nos.has(String(d.get("inicio", ""))):
			out.append("%s: início '%s' não existe" % [id, d.get("inicio", "")])
		for e in d.get("inicios", []):
			if not nos.has(String(e.get("no", ""))):
				out.append("%s: início condicional leva a nó inexistente '%s'" % [id, e.get("no", "")])
			_check_cond(out, "%s/inicios" % id, String(e.get("cond", "")))
		var speakers: Dictionary = d.get("falantes", {})
		for k in nos:
			var n: Dictionary = nos[k]
			var where := "%s/%s" % [id, k]
			var who := String(n.get("quem", ""))
			if not (who in SPEAKERS_FIXED) and not speakers.has(who):
				out.append("%s: falante '%s' não declarado" % [where, who])
			var fala = n.get("fala", "")
			if (fala is String and String(fala).strip_edges() == "") and not n.has("opcoes"):
				out.append("%s: nó sem fala nem opções" % where)
			_check_target(out, where, nos, String(n.get("ir", "")))
			_check_actions(out, where, n.get("acao", []))
			var q := String(n.get("missao", ""))
			if q != "" and not DB.quests.has(StringName(q)):
				out.append("%s: missão '%s' não existe" % [where, q])
			for op in n.get("opcoes", []):
				if String(op.get("texto", "")).strip_edges() == "":
					out.append("%s: opção sem texto" % where)
				_check_target(out, where, nos, String(op.get("ir", "")))
				_check_cond(out, where, String(op.get("cond", "")))
				_check_actions(out, where, op.get("acao", []))
	return out


## Referências cruzadas entre recursos (encontros -> inimigos, missões -> itens).
static func validate_references() -> PackedStringArray:
	var out := PackedStringArray()
	for id in DB.encounters:
		var enc = DB.encounters[id]
		for e in enc.inimigos:
			if e == null:
				out.append("encontro %s: inimigo vazio" % id)
	for id in DB.quests:
		var q = DB.quests[id]
		if q.etapas.is_empty():
			out.append("missão %s: sem etapas" % id)
	return out


static func _check_target(out: PackedStringArray, where: String, nos: Dictionary, target: String) -> void:
	if target != "" and target != "fim" and not nos.has(target):
		out.append("%s: leva a nó inexistente '%s'" % [where, target])


static func _check_cond(out: PackedStringArray, where: String, cond: String) -> void:
	cond = cond.strip_edges()
	if cond == "":
		return
	for alt in cond.split("||"):
		for part in alt.split("&&"):
			var c := part.strip_edges().trim_prefix("!")
			if c.begins_with("flag:"):
				if c.length() <= 5:
					out.append("%s: bandeira sem nome" % where)
			elif c.begins_with("missao_feita:"):
				_need_quest(out, where, c.substr(13))
			elif c.begins_with("missao:"):
				var m := _split_cmp(c.substr(7))
				if m.is_empty() or not String(m[2]).is_valid_int():
					out.append("%s: condição de missão mal escrita '%s'" % [where, c])
				else:
					_need_quest(out, where, m[0])
			elif c.begins_with("item:"):
				var m2 := _split_cmp(c.substr(5))
				_need_item(out, where, m2[0] if not m2.is_empty() else c.substr(5))
			else:
				out.append("%s: condição desconhecida '%s'" % [where, c])


static func _check_actions(out: PackedStringArray, where: String, actions) -> void:
	var list: Array = []
	if actions is String:
		for a in (actions as String).split(";", false):
			list.append(a.strip_edges())
	elif actions is Array:
		list = actions
	for a in list:
		var p := String(a).split(":")
		if not (p[0] in ACTIONS):
			out.append("%s: ação desconhecida '%s'" % [where, a])
			continue
		match p[0]:
			"missao":
				if p.size() < 3 or not (p[1] in ["iniciar", "etapa", "concluir"]):
					out.append("%s: ação de missão mal escrita '%s'" % [where, a])
				else:
					_need_quest(out, where, p[2])
			"item":
				if p.size() < 3 or not (p[1] in ["dar", "tirar"]):
					out.append("%s: ação de item mal escrita '%s'" % [where, a])
				else:
					_need_item(out, where, p[2])
			"seiva":
				if p.size() < 2 or not p[1].is_valid_int():
					out.append("%s: seiva sem quantidade '%s'" % [where, a])


static func _need_quest(out: PackedStringArray, where: String, id: String) -> void:
	if not DB.quests.has(StringName(id)):
		out.append("%s: missão '%s' não existe" % [where, id])


static func _need_item(out: PackedStringArray, where: String, id: String) -> void:
	if not DB.items.has(StringName(id)):
		out.append("%s: item '%s' não existe" % [where, id])


static func _split_cmp(s: String) -> Array:
	for op in CMP_OPS:
		var i := s.find(op)
		if i > 0:
			return [s.substr(0, i), op, s.substr(i + op.length())]
	return []
