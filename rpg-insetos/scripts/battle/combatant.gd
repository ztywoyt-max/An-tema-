class_name Combatant
extends RefCounted
## Estado de um participante durante o combate (herói ou inimigo).

signal changed

const SIDE_HERO := 0
const SIDE_ENEMY := 1
const IMPETO_MAX := 100.0

var uid: String
var side: int = SIDE_HERO
var nome: String
var member: PartyMember
var species: SpeciesData
var enemy: EnemyData
var base_stats: StatBlock
var level: int = 1

var hp: float = 1.0
var max_hp: float = 1.0
var ep: float = 0.0
var max_ep: float = 0.0
var resource: float = 0.0
var resource_max: float = 100.0
var posture: float = 50.0
var posture_max: float = 50.0
var shield: float = 0.0
var impeto: float = 0.0
var time: float = 0.0
var statuses: Array = []          # [{"data": StatusData, "turns": int, "stacks": int}]
var cooldowns: Dictionary = {}    # id -> turnos
var parts: Array = []             # [{"data": EnemyPartData, "hp": float, "max": float, "broken": bool}]
var airborne: bool = false
var captured: Combatant           # quem este chefe capturou
var captured_by: Combatant
var phase: int = 1
var pattern: StringName = &"aurora"
var pattern_changed: bool = false
var passives: Array[StringName] = []
var turns_taken: int = 0
var fled: bool = false
var forced_action: StringName

## Visual (PaintedRig3D) e posição de repouso na arena.
var view: Node3D
var home: Vector3 = Vector3.ZERO
var slot: int = 0


static func from_member(m: PartyMember, idx: int) -> Combatant:
	var c := Combatant.new()
	c.uid = "h%d" % idx
	c.side = SIDE_HERO
	c.member = m
	c.species = m.species()
	c.nome = m.display_name
	c.level = m.level
	c.base_stats = m.stats()
	c.max_hp = m.max_hp()
	c.hp = clampf(m.hp, 0.0, c.max_hp)
	c.max_ep = m.max_ep()
	c.ep = clampf(m.ep, 0.0, c.max_ep)
	c.resource_max = float(c.species.recurso_max)
	c.posture_max = maxf(20.0, c.base_stats.postura)
	c.posture = c.posture_max
	c.passives = m.passives()
	c.pattern = m.pattern
	c.slot = idx
	return c


static func from_enemy(e: EnemyData, idx: int) -> Combatant:
	var c := Combatant.new()
	c.uid = "e%d" % idx
	c.side = SIDE_ENEMY
	c.enemy = e
	c.nome = e.nome
	c.level = e.nivel
	c.base_stats = e.stats
	c.max_hp = e.stats.vitalidade
	c.hp = c.max_hp
	c.posture_max = e.postura_max
	c.posture = c.posture_max
	c.airborne = e.voa and not e.chefe
	for p in e.partes:
		c.parts.append({"data": p, "hp": p.vida, "max": p.vida, "broken": false})
	c.slot = idx
	return c


func is_hero() -> bool:
	return side == SIDE_HERO


func is_boss() -> bool:
	return enemy != null and enemy.chefe


func alive() -> bool:
	return hp > 0.0 and not fled


func family() -> String:
	if species:
		return species.familia_anim
	return enemy.familia_anim if enemy else ""


# ------------------------------------------------------------------ atributos
func stat(key: StringName) -> float:
	var v := base_stats.get_stat(key)
	for s in statuses:
		var mods: Dictionary = s["data"].modificadores
		if mods.has(String(key)):
			v *= float(mods[String(key)])
		elif mods.has(key):
			v *= float(mods[key])
	if key == &"agilidade" and captured_by != null:
		v *= 0.1
	return maxf(1.0, v)


func speed_delay() -> float:
	## Tempo até a próxima ação (CTB). Mais agilidade = turnos mais frequentes.
	return 1000.0 / (stat(&"agilidade") + 10.0)


func affinity(dtype: int, part_idx: int = -1) -> float:
	var mult := 1.0
	var table: Dictionary = species.afinidades if species else enemy.afinidades
	if table.has(dtype):
		mult = float(table[dtype])
	if part_idx >= 0 and part_idx < parts.size():
		var pt: EnemyPartData = parts[part_idx]["data"]
		if pt.afinidades.has(dtype):
			mult *= float(pt.afinidades[dtype])
	return mult


func damage_taken_mult() -> float:
	var m := 1.0
	for s in statuses:
		m *= s["data"].dano_recebido
	if species and species.id == &"besouro" and resource >= 60.0:
		m *= 0.85
	return m


func damage_dealt_mult() -> float:
	var m := 1.0
	for s in statuses:
		m *= s["data"].dano_causado
	if species and species.id == &"borboleta" and pattern == &"brasa":
		m *= 1.2 + (0.1 if passives.has(&"brasa_viva") else 0.0)
	return m


func miss_chance() -> float:
	var c := 0.0
	for s in statuses:
		c = 1.0 - (1.0 - c) * (1.0 - s["data"].chance_erro)
	return c


func crit_chance(bonus: float = 0.0) -> float:
	var c := 0.05 + bonus + (stat(&"precisao") - 10.0) * 0.004
	if passives.has(&"critico_extra"):
		c += 0.1
	if has_tag(&"espreita"):
		c = 1.0
	return clampf(c, 0.0, 1.0)


# ------------------------------------------------------------------ condições
func has_tag(tag: StringName) -> bool:
	for s in statuses:
		if s["data"].tag == tag:
			return true
	return false


func status_entry(id: StringName) -> Dictionary:
	for s in statuses:
		if s["data"].id == id:
			return s
	return {}


func add_status(data: StatusData, turns: int = 0) -> bool:
	if data == null or not alive():
		return false
	var cur := status_entry(data.id)
	var dur := turns if turns > 0 else data.duracao_padrao
	if not cur.is_empty():
		cur["turns"] = maxi(cur["turns"], dur)
		cur["stacks"] = mini(cur["stacks"] + 1, data.max_acumulos)
	else:
		statuses.append({"data": data, "turns": dur, "stacks": 1})
	changed.emit()
	return true


func remove_status(id: StringName) -> void:
	for i in range(statuses.size() - 1, -1, -1):
		if statuses[i]["data"].id == id:
			statuses.remove_at(i)
	changed.emit()


func remove_tag(tag: StringName) -> void:
	for i in range(statuses.size() - 1, -1, -1):
		if statuses[i]["data"].tag == tag:
			statuses.remove_at(i)
	changed.emit()


func cleanse() -> int:
	var n := 0
	for i in range(statuses.size() - 1, -1, -1):
		var d: StatusData = statuses[i]["data"]
		if not d.positivo and d.tag != &"capturado" and d.tag != &"no_ar":
			statuses.remove_at(i)
			n += 1
	changed.emit()
	return n


func cannot_act() -> bool:
	for s in statuses:
		if s["data"].impede_acao:
			return true
	return false


## Dano/cura periódicos no início do turno. Retorna [dano, cura].
func tick_start() -> Array:
	var dmg := 0.0
	var heal := 0.0
	for s in statuses:
		var d: StatusData = s["data"]
		dmg += d.dano_por_turno * max_hp * s["stacks"]
		heal += d.cura_por_turno * max_hp
	if passives.has(&"orvalho"):
		heal += max_hp * 0.03
	return [dmg, heal]


## Reduz a duração das condições no fim do turno; retorna as que expiraram.
func tick_end() -> Array:
	var expired := []
	for i in range(statuses.size() - 1, -1, -1):
		var s: Dictionary = statuses[i]
		if s["data"].duracao_padrao >= 99 or s["turns"] >= 99:
			continue
		s["turns"] -= 1
		if s["turns"] <= 0:
			expired.append(s["data"])
			statuses.remove_at(i)
	for k in cooldowns.keys():
		cooldowns[k] = maxi(0, cooldowns[k] - 1)
	changed.emit()
	return expired


# ------------------------------------------------------------------ vida, escudo, postura
func apply_damage(amount: float) -> Dictionary:
	var absorbed := minf(shield, amount)
	shield -= absorbed
	var dealt := minf(hp, amount - absorbed)
	hp -= dealt
	changed.emit()
	return {"dealt": dealt, "absorbed": absorbed, "killed": hp <= 0.0}


func heal(amount: float) -> float:
	if hp <= 0.0:
		return 0.0
	var h := minf(max_hp - hp, amount)
	hp += h
	changed.emit()
	return h


func revive(frac: float) -> void:
	hp = maxf(1.0, max_hp * frac)
	posture = posture_max
	statuses.clear()
	time = 0.0
	changed.emit()


func gain_resource(v: float) -> void:
	if species == null:
		return
	if species.id == &"borboleta" and passives.has(&"pigmento_extra") and v > 0:
		v *= 1.5
	resource = clampf(resource + v, 0.0, resource_max)
	changed.emit()


func gain_ep(v: float) -> void:
	ep = clampf(ep + v, 0.0, max_ep)
	changed.emit()


func gain_impeto(v: float) -> void:
	if not is_hero():
		return
	impeto = clampf(impeto + v, 0.0, IMPETO_MAX)
	changed.emit()


## Aplica dano de postura; retorna true se a postura quebrou agora.
func damage_posture(v: float) -> bool:
	if has_tag(&"quebrado"):
		return false
	posture = maxf(0.0, posture - v)
	changed.emit()
	return posture <= 0.0


func recover_posture() -> void:
	posture = posture_max
	changed.emit()


func hp_frac() -> float:
	return hp / maxf(1.0, max_hp)


func targetable_parts() -> Array:
	var out := []
	for i in parts.size():
		var p: Dictionary = parts[i]
		var d: EnemyPartData = p["data"]
		if p["broken"]:
			continue
		if d.so_no_ar and not airborne:
			continue
		if d.so_em_solo and airborne:
			continue
		out.append(i)
	return out


func part_broken(part_id: StringName) -> bool:
	for p in parts:
		if p["data"].id == part_id:
			return p["broken"]
	return false


## Sincroniza o estado de volta ao PartyMember ao fim do combate.
func write_back() -> void:
	if member == null:
		return
	member.hp = maxf(0.0, hp)
	member.ep = ep
	member.pattern = pattern
