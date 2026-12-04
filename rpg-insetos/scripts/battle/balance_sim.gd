class_name BalanceSim
extends RefCounted
## Simulador numérico de batalhas (sem cena, sem animação) para ajustar o balanceamento.
## Usa as mesmas fórmulas (CombatRules), IA (BattleAI) e dados do jogo. Simplificações: sem itens,
## sem sinergias, reações resolvidas por probabilidade ("skill" = chance de reagir no tempo certo).
## Usado por tests/test_balance.gd e pela ferramenta tools/godot/simular_balanceamento.gd.

var rng := RandomNumberGenerator.new()
const PARTY := [&"besouro", &"borboleta", &"louva_deus"]


func _init(seed_v: int = 1234) -> void:
	rng.seed = seed_v


## Roda `runs` batalhas do encontro com o grupo no nível `level`.
func run(enc_id: StringName, runs: int = 50, level: int = 3, skill: float = 0.5) -> Dictionary:
	var enc: EncounterData = DB.encounters.get(enc_id)
	if enc == null:
		return {"win_rate": 0.0, "avg_turns": 0.0, "avg_hp_left": 0.0}
	var wins := 0
	var turns := 0.0
	var hp_left := 0.0
	for i in runs:
		var r := battle(enc, level, skill)
		if r["win"]:
			wins += 1
			hp_left += r["hp_left"]
		turns += r["rounds"]
	return {"win_rate": wins / float(runs), "avg_turns": turns / runs,
		"avg_hp_left": hp_left / maxf(1.0, wins)}


func battle(enc: EncounterData, level: int, skill: float) -> Dictionary:
	var heroes: Array = []
	for i in PARTY.size():
		var m := PartyMember.create(PARTY[i], level)
		heroes.append(Combatant.from_member(m, i))
	var enemies: Array = []
	for i in enc.inimigos.size():
		var e := Combatant.from_enemy(enc.inimigos[i], i)
		if enc.inimigos[i].voa and not enc.inimigos[i].chefe:
			e.add_status(DB.status(&"no_ar"), 99)
		enemies.append(e)
	for c in heroes + enemies:
		c.time = c.speed_delay() * rng.randf_range(0.15, 0.9)
	var actions := 0
	while actions < 400:
		actions += 1
		var living := (heroes + enemies).filter(func(c): return c.alive())
		var actor: Combatant = living[0]
		for c in living:
			if c.time < actor.time:
				actor = c
		var tick := actor.tick_start()
		if tick[0] > 0.0:
			actor.apply_damage(tick[0])
		if tick[1] > 0.0:
			actor.heal(tick[1])
		if actor.alive() and not actor.cannot_act():
			if actor.is_hero():
				_hero_act(actor, enemies)
			else:
				_enemy_act(actor, heroes, skill)
		actor.tick_end()
		if actor.has_tag(&"quebrado") == false and actor.posture <= 0.0:
			actor.recover_posture()
		actor.time += actor.speed_delay()
		var foes_alive := enemies.filter(func(e): return e.alive())
		if foes_alive.is_empty():
			var hl := 0.0
			for h in heroes:
				hl += h.hp_frac()
			return {"win": true, "rounds": actions / float(heroes.size() + enemies.size()), "hp_left": hl / heroes.size()}
		if heroes.filter(func(h): return h.alive()).is_empty():
			return {"win": false, "rounds": actions / float(heroes.size() + enemies.size()), "hp_left": 0.0}
	return {"win": false, "rounds": actions / float(heroes.size() + enemies.size()), "hp_left": 0.0}


func _usable(h: Combatant, ab: AbilityData, enemies: Array) -> bool:
	if ab == null or h.ep < ab.energy_cost or h.resource < ab.resource_cost:
		return false
	if ab.require_pattern != &"" and h.pattern != ab.require_pattern:
		return false
	if h.cooldowns.get(ab.id, 0) > 0:
		return false
	if ab.only_ground and enemies.filter(func(e): return e.alive() and not e.airborne).is_empty():
		return false
	return true


func _hero_act(h: Combatant, enemies: Array) -> void:
	var ab: AbilityData = h.species.ataque_basico
	if h.impeto >= Combatant.IMPETO_MAX and _usable(h, h.species.suprema, enemies):
		ab = h.species.suprema
	elif rng.randf() < 0.5:
		var opts := h.member.abilities().filter(func(a): return a.power > 0 and a.targets_enemies() and _usable(h, a, enemies))
		if not opts.is_empty():
			ab = opts[rng.randi() % opts.size()]
	var alive := enemies.filter(func(e): return e.alive())
	var cands := alive.filter(func(e): return not (ab.only_ground and e.airborne) and (ab.reaches_air or not e.airborne or e.is_boss()))
	if cands.is_empty():
		cands = alive.filter(func(e): return not e.airborne or e.is_boss())
		ab = h.species.ataque_basico
	if cands.is_empty():
		h.gain_ep(10)
		return
	cands.sort_custom(func(a, b): return a.hp < b.hp)
	var targets: Array = [cands[0]]
	if ab.target == AbilityData.Target.ALL_ENEMIES:
		targets = cands
	h.gain_ep(-ab.energy_cost)
	var spent := 0.0
	if ab.consumes_all_resource:
		spent = h.resource
		h.resource = 0.0
	else:
		h.resource = maxf(0.0, h.resource - ab.resource_cost)
	if ab.cooldown > 0:
		h.cooldowns[ab.id] = ab.cooldown
	var power := ab.power + ab.per_resource_power * spent
	var timed := ab.timed_bonus and rng.randf() < 0.6
	for t in targets:
		for i in ab.hits:
			if not t.alive():
				break
			if rng.randf() > CombatRules.hit_chance(h, t, ab.accuracy):
				continue
			var res := CombatRules.compute(h, t, power, ab.damage_type, ab.stat, {"rng": rng, "crit_bonus": ab.crit_bonus,
				"execute_bonus": ab.execute_bonus, "timed": timed})
			t.apply_damage(res["damage"])
			if t.damage_posture(CombatRules.posture_damage(h, ab.posture_power)):
				t.add_status(DB.status(&"quebrado"), 1)
	h.gain_resource(ab.resource_gain)
	if ab.kind == AbilityData.Kind.BASIC:
		h.gain_ep(5)
	if ab.kind == AbilityData.Kind.SUPREME:
		h.impeto = 0.0
	else:
		h.gain_impeto(9)
	for k in h.cooldowns.keys():
		h.cooldowns[k] = maxi(0, h.cooldowns[k] - 1)


func _enemy_act(e: Combatant, heroes: Array, skill: float) -> void:
	var act := BattleAI.choose_action(e, rng)
	if act == null:
		return
	match act.special:
		&"decolar":
			e.airborne = true
			e.add_status(DB.status(&"no_ar"), 99)
			return
		&"pousar":
			e.airborne = false
			e.remove_status(&"no_ar")
			return
		&"defender":
			e.add_status(DB.status(&"guarda"), 1)
			return
	if act.cooldown > 0:
		e.cooldowns[act.id] = act.cooldown
	for k in e.cooldowns.keys():
		if k != act.id:
			e.cooldowns[k] = maxi(0, e.cooldowns[k] - 1)
	var alive := heroes.filter(func(h): return h.alive())
	if alive.is_empty():
		return
	var targets: Array = []
	if act.target == EnemyActionData.Target.ALL:
		targets = alive
	else:
		var t := BattleAI.choose_target(e, act, heroes, rng)
		targets = [t if t else alive[0]]
	if act.power <= 0.0:
		return
	var hits := act.hit_times.size() if not act.hit_times.is_empty() else 1
	for t in targets:
		for i in hits:
			if not t.alive():
				break
			var r := rng.randf()
			if act.parryable and r < skill * 0.6:
				t.gain_impeto(12)
				if e.damage_posture(CombatRules.posture_damage(t, act.posture_power + 8.0, true)):
					e.add_status(DB.status(&"quebrado"), 1)
				continue
			if act.dodgeable and r < skill:
				t.gain_impeto(5)
				continue
			if rng.randf() > CombatRules.hit_chance(e, t, 1.0):
				continue
			var res := CombatRules.compute(e, t, act.power, act.damage_type, act.stat, {"rng": rng})
			t.apply_damage(res["damage"])
			t.gain_impeto(6)
			if t.species.id == &"besouro":
				t.gain_resource(12)
			if t.damage_posture(act.posture_power):
				t.add_status(DB.status(&"quebrado"), 1)
			if i == 0:
				for ef in act.effects:
					if ef.status != null and not ef.on_self and rng.randf() <= ef.chance:
						t.add_status(ef.status, ef.duration)
