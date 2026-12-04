class_name BattleAI
extends RefCounted
## Escolha de ação e alvo dos inimigos: coerente com a categoria (predador caça o mais fraco,
## territorial pune quem o ameaça, defensivo protege-se quando ferido) e com as fases do chefe.


static func condition_ok(e: Combatant, act: EnemyActionData) -> bool:
	match String(act.condition):
		"":
			return true
		"no_ar":
			return e.airborne
		"em_solo":
			return not e.airborne
		"vida_baixa":
			return e.hp_frac() < 0.5
		"sem_captura":
			return e.captured == null
		"com_captura":
			return e.captured != null and e.captured.alive()
		"aliados_feridos":
			return true
	return true


static func available_actions(e: Combatant) -> Array:
	var out := []
	for act in e.enemy.acoes:
		if e.phase < act.phase_min or e.phase > act.phase_max:
			continue
		if e.cooldowns.get(act.id, 0) > 0:
			continue
		if not condition_ok(e, act):
			continue
		if act.source_part != &"" and e.part_broken(act.source_part):
			continue
		if act.special == &"defender" and e.has_tag(&"guarda"):
			continue
		out.append(act)
	return out


static func choose_action(e: Combatant, rng: RandomNumberGenerator) -> EnemyActionData:
	var acts := available_actions(e)
	if e.forced_action != &"":
		for a in e.enemy.acoes:
			if a.id == e.forced_action and condition_ok(e, a):
				e.forced_action = &""
				return a
		e.forced_action = &""
	if acts.is_empty():
		return null
	# devorar tem prioridade absoluta quando há presa
	for a in acts:
		if a.special == &"devorar":
			return a
	var total := 0.0
	for a in acts:
		total += a.weight
	var r := rng.randf() * total
	for a in acts:
		r -= a.weight
		if r <= 0.0:
			return a
	return acts.back()


static func choose_target(e: Combatant, act: EnemyActionData, heroes: Array, rng: RandomNumberGenerator) -> Combatant:
	var alive := []
	for h in heroes:
		if h.alive() and h.captured_by == null:
			alive.append(h)
	if act.target == EnemyActionData.Target.CAPTURED:
		return e.captured
	if alive.is_empty():
		for h in heroes:
			if h.alive():
				return h
		return null
	for h in alive:
		if h.has_tag(&"provocando"):
			return h
	var cat := String(e.enemy.categoria)
	var weights := []
	var total := 0.0
	for h in alive:
		var w := 1.0
		match cat:
			"predatoria":
				w = 0.6 + (1.0 - h.hp_frac()) * 2.0  # caça o mais ferido
			"territorial":
				w = 1.0 + float(h.turns_taken) * 0.05
			_:
				w = 1.0
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in alive.size():
		r -= weights[i]
		if r <= 0.0:
			return alive[i]
	return alive.back()
