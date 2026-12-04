class_name PartyMember
extends RefCounted
## Estado persistente de um personagem do grupo (nível, experiência, equipamentos, árvore, evolução).

const MAX_LEVEL := 30

var species_id: StringName
var display_name: String = ""
var level: int = 1
var xp: int = 0
var hp: float = -1.0
var ep: float = -1.0
var equipment: Dictionary = {}       # slot -> item_id
var learned_nodes: Array[StringName] = []
var skill_points: int = 0
var lineage_id: StringName
var evolution_id: StringName
var pattern: StringName = &"aurora"  # Cromatismo (borboleta)


static func create(sid: StringName, lvl: int = 1) -> PartyMember:
	var m := PartyMember.new()
	m.species_id = sid
	m.level = lvl
	var sp := m.species()
	if sp:
		m.display_name = sp.nome_personagem
		if not sp.linhagens.is_empty():
			m.lineage_id = sp.linhagens[0].id
	m.skill_points = maxi(0, lvl - 1)
	m.full_restore()
	return m


func species() -> SpeciesData:
	return DB.species.get(species_id)


func lineage() -> LineageData:
	var sp := species()
	if sp == null:
		return null
	for l in sp.linhagens:
		if l.id == lineage_id:
			return l
	return null


func evolution() -> EvolutionData:
	var l := lineage()
	if l == null or evolution_id == &"":
		return null
	for e in l.evolucoes:
		if e.id == evolution_id:
			return e
	return null


static func xp_to_next(lvl: int) -> int:
	return int(round(28.0 * pow(float(lvl), 1.55) + 22.0))


func stats() -> StatBlock:
	var sp := species()
	if sp == null:
		return StatBlock.new()
	var s := sp.stats_at(level)
	var l := lineage()
	if l and l.bonus:
		s = s.added(l.bonus)
	var e := evolution()
	if e and e.bonus:
		s = s.added(e.bonus)
	for slot in equipment:
		var it := DB.item(equipment[slot])
		if it and it.bonus:
			s = s.added(it.bonus)
	for node in skill_nodes_learned():
		if node.bonus:
			s = s.added(node.bonus)
	return s


func max_hp() -> float:
	return roundf(stats().vitalidade)


func max_ep() -> float:
	return roundf(stats().energia)


func full_restore() -> void:
	hp = max_hp()
	ep = max_ep()


func skill_nodes_learned() -> Array:
	var sp := species()
	var out := []
	if sp == null:
		return out
	for n in sp.arvore:
		if learned_nodes.has(n.id):
			out.append(n)
	return out


func passives() -> Array[StringName]:
	var out: Array[StringName] = []
	for n in skill_nodes_learned():
		if n.passiva != &"":
			out.append(n.passiva)
	for slot in equipment:
		var it := DB.item(equipment[slot])
		if it and it.passiva != &"":
			out.append(it.passiva)
	return out


func abilities() -> Array[AbilityData]:
	var sp := species()
	var out: Array[AbilityData] = []
	if sp == null:
		return out
	for a in sp.habilidades_iniciais:
		out.append(a)
	var l := lineage()
	if l:
		for a in l.habilidades:
			if not out.has(a):
				out.append(a)
	var e := evolution()
	if e:
		for a in e.habilidades_novas:
			if not out.has(a):
				out.append(a)
	for n in skill_nodes_learned():
		if n.habilidade and not out.has(n.habilidade):
			out.append(n.habilidade)
	return out


func can_learn(node: SkillNodeData) -> bool:
	if learned_nodes.has(node.id) or skill_points < node.custo:
		return false
	for r in node.requisitos:
		if not learned_nodes.has(r):
			return false
	return true


func learn(node: SkillNodeData) -> bool:
	if not can_learn(node):
		return false
	skill_points -= node.custo
	learned_nodes.append(node.id)
	hp = minf(hp, max_hp())
	return true


func available_evolutions() -> Array:
	var l := lineage()
	var out := []
	if l == null:
		return out
	for e in l.evolucoes:
		if e.id != evolution_id and level >= e.nivel_req:
			out.append(e)
	return out


func evolve(e: EvolutionData) -> bool:
	if level < e.nivel_req:
		return false
	if e.item_req != &"":
		if not GameState.has_item(e.item_req):
			return false
		GameState.remove_item(e.item_req, 1)
	evolution_id = e.id
	full_restore()
	return true


## Retorna quantos níveis subiu.
func gain_xp(amount: int) -> int:
	var gained := 0
	xp += amount
	while level < MAX_LEVEL and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		var old_max := max_hp()
		level += 1
		skill_points += 1
		gained += 1
		hp += max_hp() - old_max
	return gained


func can_equip(item: ItemData) -> bool:
	var sp := species()
	return sp != null and item != null and item.fits(sp)


func visual_variant() -> String:
	var e := evolution()
	return e.variante_visual if e else ""


func to_dict() -> Dictionary:
	return {
		"species": String(species_id), "name": display_name, "level": level, "xp": xp, "hp": hp, "ep": ep,
		"equipment": equipment.duplicate(), "nodes": learned_nodes.map(func(x): return String(x)),
		"points": skill_points, "lineage": String(lineage_id), "evolution": String(evolution_id),
		"pattern": String(pattern),
	}


static func from_dict(d: Dictionary) -> PartyMember:
	var m := PartyMember.new()
	m.species_id = StringName(d.get("species", ""))
	m.display_name = d.get("name", "")
	m.level = int(d.get("level", 1))
	m.xp = int(d.get("xp", 0))
	m.equipment = {}
	var eq: Dictionary = d.get("equipment", {})
	for k in eq:
		m.equipment[StringName(k)] = StringName(eq[k])
	for n in d.get("nodes", []):
		m.learned_nodes.append(StringName(n))
	m.skill_points = int(d.get("points", 0))
	m.lineage_id = StringName(d.get("lineage", ""))
	m.evolution_id = StringName(d.get("evolution", ""))
	m.pattern = StringName(d.get("pattern", "aurora"))
	m.hp = float(d.get("hp", -1))
	m.ep = float(d.get("ep", -1))
	if m.hp < 0:
		m.full_restore()
	return m
