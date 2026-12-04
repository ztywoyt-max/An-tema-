class_name CombatRules
extends RefCounted
## Fórmulas de combate (puras e testáveis).
##
## dano = A × (poder/100) × A/(A+D) × 2 × variação × afinidade × crítico × modificadores
##   A = Força (físico) ou Potência especial (especial) do atacante
##   D = Defesa (físico) ou Resistência (especial) do alvo
## Com A = D e poder 100, o dano é igual ao atributo de ataque.

const CRIT_MULT := 1.5
const TIMED_MULT := 1.25
const PARRY_POSTURE_MULT := 1.6
const VARIANCE := 0.08


static func attack_stat(stat: int) -> StringName:
	return &"potencia" if stat == AbilityData.Stat.POTENCIA else &"forca"


static func defense_stat(stat: int) -> StringName:
	return &"resistencia" if stat == AbilityData.Stat.POTENCIA else &"defesa"


static func base_damage(a: float, d: float, power: float) -> float:
	a = maxf(1.0, a)
	d = maxf(0.0, d)
	return a * (power / 100.0) * (a / (a + d)) * 2.0


## opts: part (int), crit_bonus, execute_bonus, timed (bool), rng (RandomNumberGenerator), no_variance
static func compute(att: Combatant, tgt: Combatant, power: float, dtype: int, stat: int, opts: Dictionary = {}) -> Dictionary:
	var rng: RandomNumberGenerator = opts.get("rng", null)
	var a := att.stat(attack_stat(stat))
	var d := tgt.stat(defense_stat(stat))
	var dmg := base_damage(a, d, power)
	var variance := 1.0
	if not opts.get("no_variance", false):
		variance = 1.0 + (rng.randf_range(-VARIANCE, VARIANCE) if rng else randf_range(-VARIANCE, VARIANCE))
	dmg *= variance
	var part_idx: int = opts.get("part", -1)
	var aff := tgt.affinity(dtype, part_idx)
	dmg *= aff
	var crit := false
	var cc := att.crit_chance(opts.get("crit_bonus", 0.0))
	if opts.has("force_crit"):
		crit = opts["force_crit"]
	else:
		crit = (rng.randf() if rng else randf()) < cc
	if crit:
		dmg *= CRIT_MULT
	dmg *= att.damage_dealt_mult() * tgt.damage_taken_mult()
	var exe: float = opts.get("execute_bonus", 0.0)
	if att.passives.has(&"execucao") and tgt.hp_frac() < 0.3:
		exe += 0.25
	if exe > 0.0 and (tgt.has_tag(&"quebrado") or tgt.hp_frac() < 0.3):
		dmg *= 1.0 + exe
	if opts.get("timed", false):
		dmg *= TIMED_MULT
	return {"damage": maxf(1.0, round(dmg)), "crit": crit, "affinity": aff}


static func hit_chance(att: Combatant, tgt: Combatant, accuracy: float = 1.0) -> float:
	var c := accuracy
	if att.is_hero():
		c *= clampf(0.97 + (att.stat(&"precisao") - tgt.stat(&"agilidade")) * 0.006, 0.82, 1.0)
	c *= 1.0 - att.miss_chance()
	if tgt.has_tag(&"velado"):
		c *= 0.8
	if tgt.has_tag(&"quebrado") or tgt.has_tag(&"capturado"):
		c = 1.0
	return clampf(c, 0.05, 1.0)


static func posture_damage(att: Combatant, base: float, parried: bool = false) -> float:
	var v := base
	if att.passives.has(&"postura_pesada"):
		v *= 1.25
	if parried:
		v *= PARRY_POSTURE_MULT
	return v


## Poder final de uma habilidade (inclui escala por recurso consumido).
static func ability_power(ab: AbilityData, resource_spent: float) -> float:
	return ab.power + ab.per_resource_power * resource_spent


static func flee_chance(party: Array, enemies: Array) -> float:
	var pa := 0.0
	var n := 0
	for c in party:
		if c.alive():
			pa += c.stat(&"agilidade")
			n += 1
	pa /= maxf(1.0, n)
	var ea := 0.0
	var m := 0
	for e in enemies:
		if e.alive():
			ea += e.stat(&"agilidade")
			m += 1
	ea /= maxf(1.0, m)
	return clampf(0.5 + (pa - ea) * 0.04, 0.15, 0.9)


static func xp_reward(enemies: Array) -> int:
	var t := 0
	for e in enemies:
		t += e.enemy.xp
	return t


## Previsão da ordem de turnos (CTB) sem alterar o estado real.
static func predict_order(all: Array, count: int) -> Array:
	var sim := []
	for c in all:
		if c.alive():
			sim.append({"c": c, "t": c.time})
	var out := []
	if sim.is_empty():
		return out
	for i in count:
		var best = sim[0]
		for s in sim:
			if s["t"] < best["t"]:
				best = s
		out.append(best["c"])
		best["t"] += best["c"].speed_delay()
	return out
