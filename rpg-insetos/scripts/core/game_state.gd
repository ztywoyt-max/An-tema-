extends Node
## Estado da partida: grupo, inventário, missões, flags, bestiário, posição e tempo de jogo.

const PARTY_ACTIVE := 3

var party: Array[PartyMember] = []
var inventory: Dictionary = {}    # item_id -> quantidade
var seiva: int = 0                # moeda (seiva cristalizada)
var quests: Dictionary = {}       # quest_id -> {"stage": int, "done": bool}
var flags: Dictionary = {}
var bestiary: Dictionary = {}     # enemy_id -> {"seen": bool, "defeated": int, "weak": Array}
var location: Dictionary = {"scene": "res://scenes/world/bosque_ambar.tscn", "position": [0.0, 0.0, 0.0], "zone": "vila"}
var playtime: float = 0.0
var leader_index: int = 0
var started: bool = false
var visited_map_cells: Dictionary = {}

## Estado transitório (não salvo) usado pela troca exploração <-> combate.
var pending_battle: Dictionary = {}
var last_battle_result: Dictionary = {}


func _process(delta: float) -> void:
	if started and not get_tree().paused:
		playtime += delta


func new_game() -> void:
	party.clear()
	party.append(PartyMember.create(&"besouro", 3))
	party.append(PartyMember.create(&"borboleta", 3))
	party.append(PartyMember.create(&"louva_deus", 3))
	# equipamento inicial
	equip_default()
	inventory = {&"gota_nectar": 4, &"seiva_concentrada": 2, &"ambar_quente": 1}
	seiva = 60
	quests.clear()
	flags.clear()
	bestiary.clear()
	visited_map_cells.clear()
	location = {"scene": "res://scenes/world/bosque_ambar.tscn", "position": [0.0, 0.0, 6.0], "zone": "vila"}
	playtime = 0.0
	leader_index = 0
	started = true
	start_quest(&"sombra_sobre_a_vila")
	Events.party_changed.emit()


func equip_default() -> void:
	var defaults := {
		&"besouro": {&"cabeca": &"capa_chifre_resina", &"dorso": &"verniz_elitros"},
		&"borboleta": {&"dorso": &"po_escamas_douradas"},
		&"louva_deus": {&"membros": &"fio_lamina_quartzo"},
	}
	for m in party:
		var d: Dictionary = defaults.get(m.species_id, {})
		for slot in d:
			if DB.item(d[slot]):
				m.equipment[slot] = d[slot]
		m.full_restore()


func active_party() -> Array[PartyMember]:
	var out: Array[PartyMember] = []
	for i in mini(PARTY_ACTIVE, party.size()):
		out.append(party[i])
	return out


func leader() -> PartyMember:
	if party.is_empty():
		return null
	return party[clampi(leader_index, 0, party.size() - 1)]


func cycle_leader() -> void:
	if party.is_empty():
		return
	leader_index = (leader_index + 1) % mini(PARTY_ACTIVE, party.size())
	Events.party_changed.emit()


func party_has_field_ability(ability: StringName) -> bool:
	for m in active_party():
		var sp := m.species()
		if sp and sp.exploracao_habilidade == ability:
			return true
	return false


func member_with_field_ability(ability: StringName) -> PartyMember:
	for m in active_party():
		var sp := m.species()
		if sp and sp.exploracao_habilidade == ability:
			return m
	return null


# ------------------------------------------------------------------ inventário
func add_item(id: StringName, amount: int = 1, notify: bool = true) -> void:
	inventory[id] = int(inventory.get(id, 0)) + amount
	Events.item_gained.emit(id, amount)
	if notify:
		var it := DB.item(id)
		Events.notify.emit("+%d %s" % [amount, it.nome if it else String(id)], &"item")


func remove_item(id: StringName, amount: int = 1) -> bool:
	var have: int = inventory.get(id, 0)
	if have < amount:
		return false
	have -= amount
	if have <= 0:
		inventory.erase(id)
	else:
		inventory[id] = have
	return true


func has_item(id: StringName, amount: int = 1) -> bool:
	return int(inventory.get(id, 0)) >= amount


func count_item(id: StringName) -> int:
	return int(inventory.get(id, 0))


func add_seiva(amount: int) -> void:
	seiva = maxi(0, seiva + amount)
	Events.seiva_changed.emit(seiva)


func equip(member: PartyMember, item_id: StringName) -> bool:
	var it := DB.item(item_id)
	if it == null or not member.can_equip(it) or not has_item(item_id):
		return false
	var prev = member.equipment.get(it.slot)
	if prev:
		add_item(prev, 1, false)
	remove_item(item_id, 1)
	member.equipment[it.slot] = item_id
	member.hp = minf(member.hp, member.max_hp())
	member.ep = minf(member.ep, member.max_ep())
	Events.party_changed.emit()
	return true


func unequip(member: PartyMember, slot: StringName) -> void:
	var prev = member.equipment.get(slot)
	if prev:
		add_item(prev, 1, false)
		member.equipment.erase(slot)
		member.hp = minf(member.hp, member.max_hp())
		member.ep = minf(member.ep, member.max_ep())
		Events.party_changed.emit()


## Uso de consumível fora de combate.
func use_item_on(member: PartyMember, item_id: StringName) -> bool:
	var it := DB.item(item_id)
	if it == null or it.kind != ItemData.Kind.CONSUMIVEL or not has_item(item_id):
		return false
	var used := false
	for e in it.efeitos:
		match e.kind:
			EffectData.Kind.HEAL_PERCENT:
				if member.hp > 0 and member.hp < member.max_hp():
					member.hp = minf(member.max_hp(), member.hp + member.max_hp() * e.value)
					used = true
			EffectData.Kind.HEAL:
				if member.hp > 0 and member.hp < member.max_hp():
					member.hp = minf(member.max_hp(), member.hp + e.value)
					used = true
			EffectData.Kind.ENERGY:
				if member.ep < member.max_ep():
					member.ep = minf(member.max_ep(), member.ep + e.value)
					used = true
			EffectData.Kind.REVIVE:
				if member.hp <= 0:
					member.hp = member.max_hp() * e.value
					used = true
	if used:
		remove_item(item_id, 1)
		Events.party_changed.emit()
	return used


func rest_party() -> void:
	for m in party:
		m.full_restore()
	Events.party_changed.emit()


# ------------------------------------------------------------------ missões e flags
func start_quest(id: StringName) -> void:
	if quests.has(id):
		return
	quests[id] = {"stage": 0, "done": false}
	var q: QuestData = DB.quests.get(id)
	if q:
		Events.notify.emit("Nova missão: %s" % q.nome, &"quest")
	Events.quest_updated.emit(id, 0)


func quest_stage(id: StringName) -> int:
	return int(quests.get(id, {"stage": -1})["stage"])


func quest_done(id: StringName) -> bool:
	return bool(quests.get(id, {}).get("done", false))


func advance_quest(id: StringName, to_stage: int = -1) -> void:
	if not quests.has(id) or quests[id]["done"]:
		return
	var q: QuestData = DB.quests.get(id)
	var next: int = to_stage if to_stage >= 0 else int(quests[id]["stage"]) + 1
	if next <= int(quests[id]["stage"]):
		return
	quests[id]["stage"] = next
	if q and next >= q.etapas.size():
		complete_quest(id)
		return
	if q:
		Events.notify.emit("%s — %s" % [q.nome, q.etapas[next]], &"quest")
	Events.quest_updated.emit(id, next)


func complete_quest(id: StringName) -> void:
	if not quests.has(id):
		quests[id] = {"stage": 0, "done": false}
	if quests[id]["done"]:
		return
	quests[id]["done"] = true
	var q: QuestData = DB.quests.get(id)
	if q:
		quests[id]["stage"] = q.etapas.size()
		Events.notify.emit("Missão concluída: %s" % q.nome, &"quest")
		if q.recompensa_seiva > 0:
			add_seiva(q.recompensa_seiva)
		for item_id in q.recompensa_itens:
			add_item(StringName(item_id), int(q.recompensa_itens[item_id]))
		if q.recompensa_xp > 0:
			for i in party.size():
				var lv := party[i].gain_xp(q.recompensa_xp)
				if lv > 0:
					Events.level_up.emit(i, party[i].level)
	Events.quest_completed.emit(id)


func set_flag(flag: StringName, value: Variant = true) -> void:
	flags[flag] = value
	Events.flag_changed.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return flags.get(flag, default)


# ------------------------------------------------------------------ bestiário
func register_seen(enemy_id: StringName) -> void:
	if not bestiary.has(enemy_id):
		bestiary[enemy_id] = {"seen": true, "defeated": 0, "weak": []}


func register_defeat(enemy_id: StringName) -> void:
	register_seen(enemy_id)
	bestiary[enemy_id]["defeated"] = int(bestiary[enemy_id]["defeated"]) + 1


func register_weakness(enemy_id: StringName, damage_type: int) -> void:
	register_seen(enemy_id)
	var w: Array = bestiary[enemy_id]["weak"]
	if not w.has(damage_type):
		w.append(damage_type)


# ------------------------------------------------------------------ serialização
func to_dict() -> Dictionary:
	return {
		"party": party.map(func(m): return m.to_dict()),
		"inventory": _sn_dict_to_str(inventory),
		"seiva": seiva,
		"quests": _sn_dict_to_str(quests),
		"flags": _sn_dict_to_str(flags),
		"bestiary": _sn_dict_to_str(bestiary),
		"location": location.duplicate(true),
		"playtime": playtime,
		"leader": leader_index,
		"map": visited_map_cells.keys(),
	}


func from_dict(d: Dictionary) -> void:
	party.clear()
	for md in d.get("party", []):
		party.append(PartyMember.from_dict(md))
	inventory = _str_dict_to_sn(d.get("inventory", {}))
	seiva = int(d.get("seiva", 0))
	quests = _str_dict_to_sn(d.get("quests", {}))
	flags = _str_dict_to_sn(d.get("flags", {}))
	bestiary = _str_dict_to_sn(d.get("bestiary", {}))
	location = d.get("location", location)
	playtime = float(d.get("playtime", 0.0))
	leader_index = int(d.get("leader", 0))
	visited_map_cells.clear()
	for c in d.get("map", []):
		visited_map_cells[c] = true
	started = true
	Events.party_changed.emit()


static func _sn_dict_to_str(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


static func _str_dict_to_sn(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[StringName(k)] = d[k]
	return out
