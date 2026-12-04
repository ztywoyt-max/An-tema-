class_name BattleController
extends Node3D
## Combate por turnos frontal: três personagens vistos de costas, ordem por agilidade (CTB),
## habilidades com recursos raciais, sinergias, supremas, itens, defesa, fuga, pontos fracos,
## quebra de postura e reações em tempo real (esquiva, aparar, aparar perfeito, contra-ataque).

const HERO_X := [0.0, -1.75, 1.75]
const HERO_Z := [0.35, 0.0, 0.0]
const PARRY_WIN := Vector2(-0.13, 0.06)
const DODGE_WIN := Vector2(-0.24, 0.09)

var encounter: EncounterData
var context: Dictionary = {}
var heroes: Array = []
var enemies: Array = []
var cam: BattleCamera
var ui: BattleUI
var arena: BattleArena
var rng := RandomNumberGenerator.new()
var finished := false
var outcome := ""
var turn_count := 0
var fx_root: Node3D
## Piloto automático (testes de fumaça e capturas): heróis escolhem ações e reagem sozinhos.
var auto_play := false
var _once_effects: Dictionary = {}
var auto_skill_rate := 0.45
var auto_parry_rate := 0.6

# reações
var _react_open := false
var _react_hits: Array = []    # [{"t": ms, "kind": StringName, "press_t": ms}]
var _react_lock_until := 0.0
var _timed_open := false
var _timed_t := 0.0
var _timed_press := -1.0


func _ready() -> void:
	rng.randomize()
	var params: Dictionary = SceneRouter.params if SceneRouter.params else {}
	var enc_id: StringName = params.get("encounter", &"")
	context = params.get("context", {})
	auto_play = params.get("auto", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--encontro="):
			enc_id = StringName(a.substr(11))
		elif a == "--auto":
			auto_play = true
	if enc_id == &"":
		enc_id = &"enc_tesourinhas"
	encounter = DB.encounters.get(enc_id)
	if GameState.party.is_empty():
		GameState.new_game()
	fx_root = Node3D.new()
	fx_root.name = "VFX"
	add_child(fx_root)
	arena = BattleArena.new()
	arena.name = "Arena"
	add_child(arena)
	arena.build(encounter.arena if encounter else &"trilha")
	cam = BattleCamera.new()
	cam.name = "Camera"
	cam.fov = 50.0
	cam.boss_mode = encounter != null and encounter.chefe
	add_child(cam)
	cam.current = true
	cam.overview(0.0)
	ui = BattleUI.new()
	ui.battle = self
	add_child(ui)
	ui.reaction_pressed.connect(_on_reaction)
	_spawn()
	ui.setup(heroes, enemies)
	if encounter:
		ui.set_objective(encounter.objetivo)
	Settings.apply_graphics(get_viewport())
	_run.call_deferred()


# ------------------------------------------------------------------ montagem
func _spawn() -> void:
	var party := GameState.active_party()
	for i in party.size():
		var c := Combatant.from_member(party[i], i)
		c.home = Vector3(HERO_X[i], 0.0, HERO_Z[i])
		c.view = _make_rig(c.species.rig_costas, c.species.familia_anim, c.species.escala)
		c.view.position = c.home
		c.view.set_variant(_hero_variant(c))
		heroes.append(c)
		if c.hp <= 0.0:
			c.view.play("defeat", 0.0)
			c.view.set_opacity(0.55)
	var list: Array = encounter.inimigos if encounter else []
	var n := list.size()
	var xs: Array = [[0.0], [-1.7, 1.7], [-2.8, 0.0, 2.8]][clampi(n, 1, 3) - 1]
	for i in n:
		var ed: EnemyData = list[i]
		var c := Combatant.from_enemy(ed, i)
		if ed.chefe:
			c.home = Vector3(0.0, 0.0, -11.5)
		else:
			c.home = Vector3(xs[mini(i, xs.size() - 1)], 0.0, -4.7 - (0.5 if i == 1 and n == 3 else 0.0))
		c.view = _make_rig(ed.rig, ed.familia_anim, ed.escala * (1.9 if ed.chefe else 1.0))
		c.view.position = c.home
		if ed.voa and not ed.chefe:
			c.view.position.y = 0.9
			c.add_status(DB.status(&"no_ar"), 99)
		enemies.append(c)
		GameState.register_seen(ed.id)
	# vantagem/emboscada vindas da exploração
	for c in heroes + enemies:
		c.time = c.speed_delay() * rng.randf_range(0.15, 0.9)
		if context.get("vantagem", false) and c.is_hero():
			c.time *= 0.3
		if context.get("emboscada", false) and not c.is_hero():
			c.time *= 0.3


func _make_rig(dir: String, fam: String, scale_m: float) -> PaintedRig3D:
	var r := PaintedRig3D.new()
	r.family = fam
	r.scale_mult = scale_m
	r.cast_shadows = Settings.profile().get("cast_char_shadows", true)
	r.rig_dir = dir
	add_child(r)
	return r


func _hero_variant(c: Combatant) -> String:
	var evo := c.member.visual_variant() if c.member else ""
	if c.species.id == &"borboleta":
		var parts := []
		if c.pattern != &"aurora":
			parts.append(String(c.pattern))
		if evo != "":
			parts.append(String(c.pattern) + "_evo")
		return "+".join(parts)
	return evo


func all_combatants() -> Array:
	return heroes + enemies


func alive_heroes() -> Array:
	return heroes.filter(func(h): return h.alive())


func alive_enemies() -> Array:
	return enemies.filter(func(e): return e.alive())


# ------------------------------------------------------------------ ciclo principal
func _run() -> void:
	await _intro()
	while not finished:
		if _check_end():
			break
		var actor := _next_actor()
		if actor == null:
			break
		await _take_turn(actor)
		turn_count += 1
	await _finish()


func _intro() -> void:
	var boss: Combatant = null
	for e in enemies:
		if e.is_boss():
			boss = e
	AudioDirector.set_state(&"chefe" if (encounter and encounter.chefe) else &"combate", 0.6)
	AudioDirector.play_ambience(&"batalha", 1.2)
	if boss:
		ui.root.modulate.a = 0.0
		boss.view.play("roar")
		AudioDirector.play_sfx(&"grito", 2.0)
		cam.shake(0.25)
		await cam.boss_reveal(boss)
		ui.show_banner(boss.nome, boss.enemy.classificacao, Color("ffb070"), 1.8)
		await get_tree().create_timer(1.6).timeout
		var tw := create_tween()
		tw.tween_property(ui.root, "modulate:a", 1.0, 0.5)
	else:
		for e in enemies:
			e.view.play_once("enter")
		await cam.overview(1.0).finished
	if context.get("vantagem", false):
		ui.show_banner("Ataque surpresa!", "O grupo age primeiro.", UIKit.HEAL)
	elif context.get("emboscada", false):
		ui.show_banner("Emboscada!", "Os inimigos agem primeiro.", Color("ff7a5a"))


func _next_actor() -> Combatant:
	var best: Combatant = null
	for c in all_combatants():
		if not c.alive():
			continue
		if best == null or c.time < best.time:
			best = c
	return best


func _check_end() -> bool:
	if alive_heroes().is_empty():
		outcome = "derrota"
		finished = true
	elif alive_enemies().is_empty():
		outcome = "vitoria"
		finished = true
	return finished


func _take_turn(actor: Combatant) -> void:
	ui.update_turn_order(CombatRules.predict_order(all_combatants(), 8), actor)
	ui.refresh_all()
	# --- início do turno
	actor.remove_tag(&"guarda")
	actor.pattern_changed = false
	var tick := actor.tick_start()
	if tick[0] > 0.5:
		var r := actor.apply_damage(round(tick[0]))
		ui.number(actor.view.center_global(), str(int(r["dealt"])), Color("a8e070"))
		actor.view.flash(Color(0.6, 1.0, 0.4), 0.3)
		if r["killed"]:
			await _on_death(actor)
			actor.time += actor.speed_delay()
			return
	if tick[1] > 0.5 and actor.hp < actor.max_hp:
		var h := actor.heal(round(tick[1]))
		if h > 0.5:
			ui.number(actor.view.center_global(), "+%d" % int(h), UIKit.HEAL)
	if actor.passives.has(&"carapaca_viva"):
		actor.gain_resource(10)
	if actor.passives.has(&"foco_paciencia"):
		actor.gain_resource(15)
	if actor.cannot_act():
		var why := "Atordoado"
		if actor.has_tag(&"capturado"):
			why = "Capturado"
		elif actor.has_tag(&"quebrado"):
			why = "Cambaleando"
		ui.set_log("%s não pode agir (%s)." % [actor.nome, why])
		actor.view.play_once("hurt")
		await get_tree().create_timer(0.8).timeout
		ui.set_log("")
	elif actor.is_hero():
		await _hero_turn(actor)
	else:
		await _enemy_turn(actor)
	if finished:
		return
	# --- fim do turno
	if actor.is_hero() and actor.species.id == &"borboleta" and actor.pattern == &"aurora" and actor.alive():
		var pct := 0.07 if actor.passives.has(&"aurora_forte") else 0.04
		for h in alive_heroes():
			var healed: float = h.heal(round(h.max_hp * pct))
			if healed >= 1.0:
				ui.number(h.view.center_global() + Vector3(0, 0.3, 0), "+%d" % int(healed), UIKit.HEAL)
	var expired := actor.tick_end()
	for s in expired:
		if s.tag == &"quebrado":
			actor.recover_posture()
			ui.number(actor.view.center_global(), "Postura recuperada", UIKit.POSTURE, false)
	actor.turns_taken += 1
	actor.time += actor.speed_delay()
	ui.refresh_all()


# ------------------------------------------------------------------ turno do herói
func _hero_turn(h: Combatant) -> void:
	h.view.set_glow(0.35)
	cam.active_hero(h)
	AudioDirector.play_sfx(&"turno", -8.0)
	if auto_play:
		await _auto_turn(h)
		h.view.set_glow(0.0)
		return
	while true:
		var cmd: Dictionary = await ui.choose(h.nome, _main_items(h), h, false)
		var id: String = cmd.get("id", "")
		var done := false
		match id:
			"atacar":
				done = await _use_ability(h, h.species.ataque_basico)
			"habilidades":
				var sub: Dictionary = await ui.choose("Habilidades", _skill_items(h), h, true)
				if sub.get("id", "") != "voltar":
					done = await _use_ability(h, sub["ability"])
			"padrao":
				var p: Dictionary = await ui.choose("Muda de Padrão", _pattern_items(h), h, true)
				if p.get("id", "") != "voltar":
					await _change_pattern(h, p["pattern"])
			"suprema":
				done = await _use_ability(h, h.species.suprema)
			"combinado":
				var s: Dictionary = await ui.choose("Ataque combinado", _synergy_items(h), h, true)
				if s.get("id", "") != "voltar":
					done = await _use_synergy(h, s["synergy"])
			"itens":
				var it: Dictionary = await ui.choose("Itens", _item_items(), h, true)
				if it.get("id", "") != "voltar":
					done = await _use_item(h, it["item"])
			"defender":
				await _defend(h)
				done = true
			"fugir":
				await _try_flee(h)
				done = true
		if done or finished:
			break
		cam.active_hero(h, 0.35)
	h.view.set_glow(0.0)


## Escolha automática: suprema quando disponível, habilidade útil às vezes, senão ataque básico.
func _auto_turn(h: Combatant) -> void:
	await get_tree().create_timer(0.5).timeout
	var ab: AbilityData = h.species.ataque_basico
	if h.impeto >= Combatant.IMPETO_MAX and h.species.suprema and _ability_usable(h, h.species.suprema) == "":
		ab = h.species.suprema
	elif rng.randf() < auto_skill_rate:
		var opts := []
		for a in h.member.abilities():
			if a.id == &"trocar_padrao" or _ability_usable(h, a) != "":
				continue
			if a.target in [AbilityData.Target.ALLY_DEAD]:
				continue
			opts.append(a)
		if not opts.is_empty():
			ab = opts[rng.randi() % opts.size()]
	if h.species.id == &"borboleta" and not h.pattern_changed and h.resource >= 10 and rng.randf() < 0.3:
		var pats := _patterns_for(h).filter(func(p): return p != h.pattern)
		if not pats.is_empty():
			await _change_pattern(h, pats[rng.randi() % pats.size()])
	if _ability_usable(h, ab) != "":
		ab = h.species.ataque_basico
	var targets: Array = []
	var part := -1
	match ab.target:
		AbilityData.Target.ENEMY, AbilityData.Target.RANDOM_ENEMIES:
			var cands := alive_enemies().filter(func(e): return not (ab.only_ground and e.airborne) and (ab.reaches_air or not e.airborne or e.is_boss()))
			if cands.is_empty():
				await _defend(h)
				return
			cands.sort_custom(func(a, b): return a.hp < b.hp)
			targets = [cands[0]]
			var tp: Array = cands[0].targetable_parts()
			if not tp.is_empty() and rng.randf() < 0.5:
				part = tp[rng.randi() % tp.size()]
		AbilityData.Target.ALL_ENEMIES:
			targets = alive_enemies().filter(func(e): return not (ab.only_ground and e.airborne))
		AbilityData.Target.ALLY:
			var al := alive_heroes()
			al.sort_custom(func(a, b): return a.hp_frac() < b.hp_frac())
			targets = [al[0]]
		AbilityData.Target.ALL_ALLIES:
			targets = alive_heroes()
		AbilityData.Target.SELF:
			targets = [h]
	if targets.is_empty():
		await _defend(h)
		return
	if ab.timed_bonus:
		var ev_t := _event_time(h.view, String(ab.animation) if h.view.has_anim(String(ab.animation)) else "attack", "hit")
		get_tree().create_timer(maxf(0.0, ev_t + 0.35 + rng.randf_range(-0.08, 0.08))).timeout.connect(func():
			if _timed_open and _timed_press < 0.0:
				_timed_press = Time.get_ticks_msec())
	await perform(h, ab, targets, part)


func _auto_react(hit: Dictionary) -> void:
	var now := float(Time.get_ticks_msec())
	var r := rng.randf()
	var kind := &"aparar" if r < auto_parry_rate else &"esquivar"
	var off := rng.randf_range(-0.09, 0.04) if rng.randf() < 0.7 else rng.randf_range(-0.4, -0.25)
	var wait := maxf(0.0, (float(hit["t"]) - now) / 1000.0 + off)
	get_tree().create_timer(wait).timeout.connect(func(): _on_reaction(kind))


func _main_items(h: Combatant) -> Array:
	var items := []
	var basic: AbilityData = h.species.ataque_basico
	items.append({"text": "Atacar", "id": "atacar", "desc": _ability_desc(h, basic)})
	items.append({"text": "Habilidades", "id": "habilidades", "desc": "Técnicas da espécie. Custam energia e/ou %s." % h.species.recurso_nome})
	if h.species.id == &"borboleta":
		items.append({"text": "Muda de Padrão", "id": "padrao", "disabled": h.pattern_changed or h.resource < 10,
			"desc": "[b]Cromatismo[/b]\nPadrão atual: [b]%s[/b]. Trocar custa 10 de Pigmento e [b]não encerra o turno[/b] (uma vez por turno)." % UIKit.pattern_name(h.pattern)})
	var syn := _synergy_items(h)
	if not syn.is_empty():
		items.append({"text": "Combinado", "id": "combinado", "disabled": syn.all(func(s): return s.get("disabled", false)),
			"desc": "Ataques combinados com um aliado. Ambos pagam energia; o aliado perde parte do próximo turno."})
	if h.impeto >= Combatant.IMPETO_MAX:
		items.append({"text": "★ Suprema", "id": "suprema", "desc": _ability_desc(h, h.species.suprema)})
	items.append({"text": "Itens", "id": "itens", "disabled": _item_items().is_empty(), "desc": "Usar um item da bolsa."})
	items.append({"text": "Defender", "id": "defender",
		"desc": "Recebe metade do dano até o próximo turno, recupera 10 de energia e protege a postura." +
			("\n+25 de Carapaça." if h.species.id == &"besouro" else "") + ("\n+15 de Foco." if h.species.id == &"louva_deus" else "")})
	if encounter == null or encounter.pode_fugir:
		items.append({"text": "Fugir", "id": "fugir", "desc": "Tenta escapar. Chance: %d%%." % int(CombatRules.flee_chance(heroes, enemies) * 100)})
	return items


func _ability_usable(h: Combatant, ab: AbilityData) -> String:
	if ab == null:
		return "—"
	if h.ep < ab.energy_cost:
		return "Energia insuficiente"
	if ab.resource_cost > 0 and h.resource < ab.resource_cost:
		return "%s insuficiente" % h.species.recurso_nome
	if ab.require_pattern != &"" and h.pattern != ab.require_pattern:
		return "Requer padrão %s" % UIKit.pattern_name(ab.require_pattern)
	if h.cooldowns.get(ab.id, 0) > 0:
		return "Recarregando"
	if ab.targets_enemies() and ab.only_ground:
		var any := false
		for e in alive_enemies():
			if not e.airborne:
				any = true
		if not any:
			return "Alvos fora de alcance (no ar)"
	return ""


func _ability_desc(h: Combatant, ab: AbilityData) -> String:
	var t := "[b]%s[/b]\n" % ab.nome
	var tags := []
	if ab.damage_type != AbilityData.DamageType.NENHUM and ab.power > 0:
		tags.append("%s · Poder %d%s" % [ab.type_name(), int(ab.power), (" ×%d" % ab.hits) if ab.hits > 1 else ""])
	if ab.energy_cost > 0:
		tags.append("Energia %d" % ab.energy_cost)
	if ab.resource_cost > 0:
		tags.append("%s %d" % [h.species.recurso_nome, ab.resource_cost])
	if ab.is_area():
		tags.append("Área")
	if ab.only_ground:
		tags.append("Só alvos em solo")
	if ab.timed_bonus:
		tags.append("Execução precisa")
	if not tags.is_empty():
		t += "[i]%s[/i]\n" % "  ·  ".join(tags)
	t += ab.descricao
	var why := _ability_usable(h, ab)
	if why != "":
		t += "\n[color=#a03020][b]%s[/b][/color]" % why
	return t


func _skill_items(h: Combatant) -> Array:
	var out := []
	for ab in h.member.abilities():
		if ab.kind == AbilityData.Kind.RACIAL and ab.id == &"trocar_padrao":
			continue
		var cost := ""
		if ab.energy_cost > 0:
			cost = "%d EN" % ab.energy_cost
		if ab.resource_cost > 0:
			cost += (" · " if cost != "" else "") + "%d %s" % [ab.resource_cost, h.species.recurso_nome.substr(0, 3)]
		out.append({"text": ab.nome, "id": String(ab.id), "ability": ab, "cost": cost,
			"disabled": _ability_usable(h, ab) != "", "desc": _ability_desc(h, ab), "icon_tex": UIKit.icon(ab.icon)})
	return out


func _patterns_for(h: Combatant) -> Array:
	var out := [&"aurora", &"brasa"]
	if h.passives.has(&"padrao_veu"):
		out.append(&"veu")
	if h.passives.has(&"padrao_miragem"):
		out.append(&"miragem")
	return out


func _pattern_items(h: Combatant) -> Array:
	var desc := {
		&"aurora": "Ao fim de cada turno de Aurélia, o grupo recupera 4% da vitalidade. Libera Brisa da Aurora.",
		&"brasa": "+20% de dano; ataques podem Chamuscar. Libera Chama Escarlate.",
		&"veu": "Ao trocar, o grupo fica Velado (inimigos erram 20%). Libera Cortina Velada.",
		&"miragem": "Ataques podem Iludir os inimigos. Libera Dança das Miragens.",
	}
	var out := []
	for p in _patterns_for(h):
		out.append({"text": UIKit.pattern_name(p), "id": String(p), "pattern": p, "disabled": p == h.pattern,
			"desc": "[b]Padrão %s[/b]\n%s" % [UIKit.pattern_name(p), desc[p]]})
	return out


func _synergy_items(h: Combatant) -> Array:
	var out := []
	for s in DB.synergies.values():
		if not s.implementada:
			continue
		var partner_species: StringName
		if s.especie_a == h.species.id:
			partner_species = s.especie_b
		elif s.especie_b == h.species.id:
			partner_species = s.especie_a
		else:
			continue
		var partner := _hero_by_species(partner_species)
		if partner == null:
			continue
		var why := ""
		if not partner.alive() or partner.cannot_act():
			why = "%s não pode participar" % partner.nome
		elif h.ep < s.custo_cada or partner.ep < s.custo_cada:
			why = "Energia insuficiente (%d cada)" % s.custo_cada
		elif s.habilidade.targets_enemies() and not s.habilidade.reaches_air:
			var any := false
			for e in alive_enemies():
				if not e.airborne:
					any = true
			if not any:
				why = "Alvos fora de alcance (no ar)"
		var d := "[b]%s[/b] com %s\n%s\n[i]Custo: %d de energia de cada.[/i]" % [s.nome, partner.nome, s.descricao, s.custo_cada]
		if why != "":
			d += "\n[color=#a03020][b]%s[/b][/color]" % why
		out.append({"text": s.nome, "id": String(s.id), "synergy": s, "disabled": why != "", "desc": d})
	return out


func _hero_by_species(sid: StringName) -> Combatant:
	for x in heroes:
		if x.species.id == sid:
			return x
	return null


func _item_items() -> Array:
	var out := []
	for id in GameState.inventory:
		var it := DB.item(id)
		if it == null or it.kind != ItemData.Kind.CONSUMIVEL:
			continue
		var n: int = GameState.inventory[id]
		if n <= 0:
			continue
		out.append({"text": "%s ×%d" % [it.nome, n], "id": String(id), "item": it, "desc": "[b]%s[/b]\n%s" % [it.nome, it.descricao],
			"icon_tex": UIKit.icon(it.icone)})
	return out


# ------------------------------------------------------------------ alvos
func _pick_targets(h: Combatant, ab: AbilityData) -> Dictionary:
	match ab.target:
		AbilityData.Target.ENEMY, AbilityData.Target.RANDOM_ENEMIES:
			var cands := []
			for e in alive_enemies():
				if ab.only_ground and e.airborne:
					continue
				if not ab.reaches_air and e.airborne and not e.is_boss():
					continue
				cands.append(e)
			if cands.is_empty():
				return {"ok": false}
			var allow_parts := false
			for c in cands:
				if not c.parts.is_empty():
					allow_parts = true
			var r: Dictionary = await ui.choose_target(cands, h, allow_parts, ab.nome)
			if not r.get("ok", false):
				return {"ok": false}
			return {"ok": true, "targets": [r["target"]], "part": r["part"]}
		AbilityData.Target.ALL_ENEMIES:
			var all := []
			for e in alive_enemies():
				if ab.only_ground and e.airborne:
					continue
				all.append(e)
			return {"ok": not all.is_empty(), "targets": all, "part": -1}
		AbilityData.Target.ALLY:
			var r2: Dictionary = await ui.choose_target(alive_heroes(), h, false, ab.nome)
			if not r2.get("ok", false):
				return {"ok": false}
			return {"ok": true, "targets": [r2["target"]], "part": -1}
		AbilityData.Target.ALLY_DEAD:
			var dead := heroes.filter(func(x): return not x.alive())
			if dead.is_empty():
				return {"ok": false}
			var r3: Dictionary = await ui.choose_target(dead, h, false, ab.nome)
			if not r3.get("ok", false):
				return {"ok": false}
			return {"ok": true, "targets": [r3["target"]], "part": -1}
		AbilityData.Target.ALL_ALLIES:
			return {"ok": true, "targets": alive_heroes(), "part": -1}
		AbilityData.Target.SELF:
			return {"ok": true, "targets": [h], "part": -1}
	return {"ok": false}


# ------------------------------------------------------------------ execução de habilidades
func _use_ability(h: Combatant, ab: AbilityData) -> bool:
	if ab == null or _ability_usable(h, ab) != "":
		return false
	var sel: Dictionary = await _pick_targets(h, ab)
	if not sel.get("ok", false):
		return false
	await perform(h, ab, sel["targets"], sel.get("part", -1))
	return true


## Executa uma habilidade (heróis). Também usada pelos testes automatizados.
func perform(h: Combatant, ab: AbilityData, targets: Array, part: int = -1, partner: Combatant = null) -> void:
	_once_effects.clear()
	# custos
	h.gain_ep(-ab.energy_cost)
	var spent := 0.0
	if ab.consumes_all_resource:
		spent = h.resource
		h.resource = 0.0
	elif ab.resource_cost > 0:
		spent = ab.resource_cost
		h.gain_resource(-ab.resource_cost)
	if ab.kind == AbilityData.Kind.SUPREME:
		h.impeto = 0.0
	if ab.cooldown > 0:
		h.cooldowns[ab.id] = ab.cooldown
	h.changed.emit()
	var is_basic := ab.kind == AbilityData.Kind.BASIC
	if not is_basic:
		var col := h.species.cor_tema
		var sub := ""
		if ab.kind == AbilityData.Kind.SUPREME:
			sub = "Suprema"
		elif ab.kind == AbilityData.Kind.COMBO:
			sub = "Ataque combinado"
		ui.show_banner(ab.nome, sub, col.lightened(0.35))
	ui.set_log("")
	# câmera
	var main_t: Combatant = targets[0] if not targets.is_empty() else h
	match String(ab.camera):
		"supreme":
			ui.screen_flash(Color(0, 0, 0), 0.6, 0.6)
			cam.supreme_view(h, 0.7)
			h.view.play_once("fury" if h.view.has_anim("fury") else "cast", 0.1, 0.8)
			AudioDirector.play_sfx(&"suprema", 0.0)
			BattleVFX.burst(fx_root, h.view.center_global(), h.species.cor_tema.lightened(0.4), {"amount": 60,
				"texture": "glow", "speed": -3.0, "emission_radius": 2.0, "gravity": Vector3.ZERO, "lifetime": 0.8,
				"explosiveness": 0.5})
			await get_tree().create_timer(1.1).timeout
			cam.overview(0.5)
		"self", "party":
			cam.active_hero(h, 0.4)
		"attack":
			if not main_t.is_hero():
				cam.target_view(main_t, h, 0.45)
		_:
			if ab.targets_enemies() and ab.melee:
				cam.target_view(main_t, h, 0.5)
			else:
				cam.skill_view(h, 0.5)
	# aproximação corpo a corpo
	var moved := false
	var hitters := [h]
	if partner:
		hitters.append(partner)
	if ab.melee and ab.targets_enemies() and not ab.is_area() and not main_t.is_hero():
		moved = true
		for who in hitters:
			var dest := _approach_point(who, main_t)
			who.view.play("walk", 0.1, 1.6)
			var tw := create_tween()
			tw.tween_property(who.view, "position", dest, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await get_tree().create_timer(0.34).timeout
	elif ab.melee and ab.is_area() and ab.targets_enemies():
		moved = true
		for who in hitters:
			var tw2 := create_tween()
			tw2.tween_property(who.view, "position", who.home + Vector3(0, 0, -2.2), 0.3).set_trans(Tween.TRANS_QUAD)
		await get_tree().create_timer(0.3).timeout
	# precisão (anel de tempo)
	var timed := false
	var anim := String(ab.animation)
	if not h.view.has_anim(anim):
		anim = "attack"
	var ev_t := _event_time(h.view, anim, "hit")
	if ab.timed_bonus:
		_timed_open = true
		_timed_press = -1.0
		_timed_t = Time.get_ticks_msec() + ev_t * 1000.0
		ui.ring_ctrl.start(_screen_pos(main_t), _timed_t, ev_t, Color(0.7, 1.0, 0.6), 0.1, 0.1, "Agora!")
	for who in hitters:
		who.view.play_once(anim, 0.06)
	AudioDirector.play_sfx(ab.sfx if ab.sfx != &"" else &"golpe", -2.0)
	await get_tree().create_timer(ev_t).timeout
	if ab.timed_bonus:
		_timed_open = false
		ui.ring_ctrl.stop()
		if _timed_press > 0.0 and absf(_timed_press - _timed_t) <= 110.0 * Settings.reaction_multiplier():
			timed = true
			ui.ring_ctrl.feedback("Perfeito!", Color("c8ff90"))
			AudioDirector.play_sfx(&"aparar_perfeito", -2.0)
	# projétil para habilidades à distância
	if not ab.melee and ab.targets_enemies() and ab.power > 0:
		var travel := 0.0
		for t in targets:
			var col2 := UIKit.pattern_color(h.pattern) if h.species.id == &"borboleta" else h.species.cor_tema
			travel = BattleVFX.projectile(fx_root, h.view.center_global() + Vector3(0, 0.3, -0.3), _hit_point(t, part),
				col2, 0.3, "flake" if ab.damage_type == AbilityData.DamageType.VENTO else "glow")
		await get_tree().create_timer(travel).timeout
	# golpes
	for i in maxi(1, ab.hits):
		for t in targets:
			if not t.alive() and ab.target != AbilityData.Target.ALLY_DEAD:
				continue
			await _apply_hit(h, t, ab, part, i, timed, spent)
		if i < ab.hits - 1:
			await get_tree().create_timer(0.17).timeout
			if moved:
				for who in hitters:
					who.view.play_once(anim, 0.04, 1.4)
	# efeitos sem dano (cura, escudo...) aplicados uma vez
	if ab.power <= 0.0 or ab.damage_type == AbilityData.DamageType.NENHUM:
		for i in targets.size():
			var t: Combatant = targets[i]
			for e in ab.effects:
				# efeitos sobre si mesmo ou sobre todo o grupo valem uma vez só
				if (e.on_self or e.to_all_allies) and i > 0:
					continue
				await _apply_effect(h, t, e)
			BattleVFX.impact(fx_root, ab.vfx, t.view.center_global(), h.species.cor_tema)
	# suprema da borboleta: efeito do padrão
	if ab.id == &"eclipse_mil_cores":
		await _eclipse_pattern_bonus(h, targets)
	if ab.resource_gain > 0:
		h.gain_resource(ab.resource_gain)
	if ab.kind == AbilityData.Kind.BASIC:
		h.gain_ep(5)
	h.gain_impeto(9 if ab.kind != AbilityData.Kind.SUPREME else 0)
	if ab.power > 0 and ab.targets_enemies():
		h.remove_tag(&"espreita")
	await get_tree().create_timer(0.35).timeout
	if moved:
		for who in hitters:
			who.view.play("walk", 0.1, 1.6)
			var tw3 := create_tween()
			tw3.tween_property(who.view, "position", who.home, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await get_tree().create_timer(0.42).timeout
		for who in hitters:
			who.view.play(who.view.idle_anim, 0.2)
	await _process_boss_state()


func _approach_point(who: Combatant, t: Combatant) -> Vector3:
	var tp := t.view.position if t.view else t.home
	if t.is_boss():
		return Vector3(tp.x + (who.home.x * 0.5), 0.0, tp.z + 4.2)
	return Vector3(tp.x + (who.home.x - tp.x) * 0.15, 0.0, tp.z + 1.35)


func _event_time(rig: PaintedRig3D, anim: String, ev: String) -> float:
	var defs := RigAnims.definitions(rig.family)
	if defs.has(anim):
		for e in defs[anim].get("events", []):
			if e[1] == ev:
				return float(e[0])
		return float(defs[anim].get("len", 0.6)) * 0.5
	return 0.35


func _hit_point(t: Combatant, part: int) -> Vector3:
	if t.view == null:
		return t.home + Vector3.UP
	if part >= 0 and part < t.parts.size():
		return t.view.part_global_position(t.parts[part]["data"].osso)
	if t.is_boss():
		return t.view.part_global_position("body")
	return t.view.center_global()


func _screen_pos(t: Combatant) -> Vector2:
	if t == null or t.view == null:
		return ui.root.size * 0.5
	return cam.unproject_position(t.view.center_global())


## Um golpe de habilidade de herói em um alvo.
func _apply_hit(h: Combatant, t: Combatant, ab: AbilityData, part: int, hit_i: int, timed: bool, spent: float) -> void:
	if ab.power <= 0.0 or ab.damage_type == AbilityData.DamageType.NENHUM:
		return
	var p := _hit_point(t, part)
	var vfx_col := UIKit.pattern_color(h.pattern) if h.species and h.species.id == &"borboleta" else Color(1, 0.85, 0.5)
	if t.is_hero():
		return
	if rng.randf() > CombatRules.hit_chance(h, t, ab.accuracy):
		ui.number(p, "Errou", UIKit.INK_DIM)
		t.view.play_once("dodge")
		AudioDirector.play_sfx(&"esquiva", -4.0)
		return
	var power := CombatRules.ability_power(ab, spent)
	var res := CombatRules.compute(h, t, power, ab.damage_type, ab.stat,
		{"part": part, "crit_bonus": ab.crit_bonus, "execute_bonus": ab.execute_bonus, "timed": timed, "rng": rng})
	var dmg: float = res["damage"]
	var body_dmg := dmg
	var part_broke := false
	if part >= 0 and part < t.parts.size() and not t.parts[part]["broken"]:
		var pe: Dictionary = t.parts[part]
		pe["hp"] = maxf(0.0, pe["hp"] - dmg)
		body_dmg = round(dmg * pe["data"].repasse)
		if pe["hp"] <= 0.0:
			pe["broken"] = true
			part_broke = true
	var r := t.apply_damage(body_dmg)
	BattleVFX.impact(fx_root, ab.vfx, p, vfx_col, 1.3 if t.is_boss() else 1.0)
	var sub := ""
	if res["crit"]:
		sub = "Crítico!"
	if res["affinity"] > 1.05:
		sub = ("%s  Fraqueza!" % sub).strip_edges()
		GameState.register_weakness(t.enemy.id, ab.damage_type)
	elif res["affinity"] < 0.95:
		sub = ("%s  Resiste" % sub).strip_edges()
	var col := UIKit.CRIT if res["crit"] else UIKit.INK
	ui.number(p, str(int(dmg)), col, res["crit"] or power >= 180.0, sub)
	if r["absorbed"] > 0.5:
		ui.number(p + Vector3(0, 0.4, 0), "Escudo -%d" % int(r["absorbed"]), Color("9ad0e0"))
	t.view.flash(Color(1, 0.95, 0.85), 0.16)
	if t.alive():
		t.view.play_once("hurt")
	var heavy: bool = res["crit"] or power >= 160.0
	cam.shake(0.12 if not heavy else 0.3)
	if heavy:
		cam.punch(3.0)
		cam.hitstop(0.07)
	AudioDirector.play_sfx(&"critico" if res["crit"] else &"impacto", -3.0 if res["crit"] else -6.0)
	h.gain_impeto(2)
	# postura
	var broke := t.damage_posture(CombatRules.posture_damage(h, ab.posture_power))
	if broke:
		await _posture_break(t)
	if part_broke:
		await _break_part(t, part)
	# efeitos com dano
	if hit_i == 0 and t.alive():
		for e in ab.effects:
			if e.on_self or e.to_all_allies:
				if _once_effects.has(e):
					continue
				_once_effects[e] = true
			await _apply_effect(h, t, e)
		# passivas de padrão (borboleta)
		if h.species and h.species.id == &"borboleta":
			if h.pattern == &"brasa" and rng.randf() < 0.35:
				_add_status(t, &"chamuscado", 2)
			elif h.pattern == &"miragem" and rng.randf() < 0.4:
				_add_status(t, &"ilusao", 2)
	if r["killed"]:
		await _on_death(t)
	if t.is_boss():
		await _check_phase(t)


func _apply_effect(src: Combatant, tgt: Combatant, e: EffectData) -> void:
	var targets := [tgt]
	if e.on_self:
		targets = [src]
	if e.to_all_allies:
		targets = alive_heroes() if src.is_hero() else alive_enemies()
	for t in targets:
		if t == null:
			continue
		if e.chance < 1.0 and rng.randf() > e.chance:
			continue
		var pos: Vector3 = t.view.center_global() if t.view else t.home
		match e.kind:
			EffectData.Kind.HEAL:
				var hh: float = t.heal(e.value)
				ui.number(pos, "+%d" % int(hh), UIKit.HEAL)
				BattleVFX.impact(fx_root, &"cura", pos)
			EffectData.Kind.HEAL_PERCENT:
				var hp2: float = t.heal(round(t.max_hp * e.value))
				ui.number(pos, "+%d" % int(hp2), UIKit.HEAL)
			EffectData.Kind.APPLY_STATUS:
				if e.status:
					_add_status(t, e.status.id, e.duration)
			EffectData.Kind.REMOVE_STATUS:
				if e.status:
					t.remove_status(e.status.id)
			EffectData.Kind.SHIELD:
				var v := e.value + src.stat(&"defesa") * 0.5
				t.shield += round(v)
				t.changed.emit()
				ui.number(pos, "Escudo +%d" % int(round(v)), Color("9ad0e0"))
			EffectData.Kind.RESOURCE:
				t.gain_resource(e.value)
			EffectData.Kind.ENERGY:
				t.gain_ep(e.value)
				ui.number(pos, "+%d EN" % int(e.value), UIKit.EP)
			EffectData.Kind.TURN_DELAY:
				t.time += t.speed_delay() * e.value
				ui.number(pos + Vector3(0, 0.4, 0), "Atrasado", Color("c0d8ff"))
			EffectData.Kind.TURN_ADVANCE:
				t.time -= t.speed_delay() * e.value
			EffectData.Kind.POSTURE:
				if t.damage_posture(e.value):
					await _posture_break(t)
			EffectData.Kind.REVIVE:
				if not t.alive():
					t.revive(e.value)
					t.view.set_opacity(1.0)
					t.view.play("idle", 0.3)
					ui.number(pos, "De pé!", UIKit.HEAL, true)
					BattleVFX.impact(fx_root, &"cura", pos)
			EffectData.Kind.CLEANSE:
				t.cleanse()
				ui.number(pos, "Purificado", UIKit.HEAL)
			EffectData.Kind.TAUNT:
				_add_status(t, &"provocando", maxi(1, e.duration))
			EffectData.Kind.MARK:
				_add_status(t, &"marcado", maxi(1, e.duration))
			EffectData.Kind.SUPREME_CHARGE:
				t.gain_impeto(e.value)
	ui.refresh_all()


func _add_status(t: Combatant, id: StringName, dur: int) -> void:
	var s := DB.status(id)
	if s == null or not t.alive():
		return
	t.add_status(s, dur)
	if t.view:
		ui.number(t.view.center_global() + Vector3(0, 0.5, 0), s.nome, s.cor, false)


func _posture_break(t: Combatant) -> void:
	_add_status(t, &"quebrado", 1)
	t.time = maxf(t.time, _now_time()) + t.speed_delay() * 0.5
	AudioDirector.play_sfx(&"quebra_postura", 0.0)
	ui.show_banner("Postura quebrada!", t.nome, UIKit.POSTURE, 0.8)
	cam.shake(0.35)
	cam.punch(5.0, 0.3)
	ui.screen_flash(Color(1, 0.9, 0.6), 0.35)
	BattleVFX.ring(fx_root, t.view.center_global(), Color(1, 0.85, 0.4), 2.4, 0.5, false, 0.08)
	if t.view:
		t.view.play_once("hurt", 0.05, 0.6)
	if t.is_boss() and t.captured:
		_release_captured(t, "O Devorador cambaleia e solta a presa!")
	if t.is_boss() and t.airborne:
		await _fall_from_sky(t)


func _now_time() -> float:
	var m := INF
	for c in all_combatants():
		if c.alive():
			m = minf(m, c.time)
	return 0.0 if m == INF else m


func _break_part(t: Combatant, part: int) -> void:
	var pd: EnemyPartData = t.parts[part]["data"]
	ui.show_banner("%s ferido!" % pd.nome, pd.descricao_quebra, Color("ff9a6a"), 1.2)
	AudioDirector.play_sfx(&"quebra_parte", 0.0)
	cam.shake(0.3)
	match String(pd.efeito_quebra):
		"cegar":
			_add_status(t, &"cegueira", 3)
		"derrubar":
			if t.airborne:
				await _fall_from_sky(t)
		"soltar":
			if t.captured:
				_release_captured(t, "As garras feridas se abrem!")
		"desarmar":
			pass


func _fall_from_sky(t: Combatant) -> void:
	t.airborne = false
	t.remove_tag(&"no_ar")
	ui.show_banner("Despencou!", "%s está no chão e atordoado." % t.nome, Color("ffd080"), 1.0)
	t.view.play_once("land", 0.05, 1.6)
	await get_tree().create_timer(0.6).timeout
	cam.shake(0.45)
	BattleVFX.impact(fx_root, &"impacto_terra", t.view.global_position + Vector3(0, 0.5, 2.0), Color.WHITE, 2.0)
	_add_status(t, &"atordoado", 1)
	t.view.play(t.view.idle_anim, 0.2)
	ui.refresh_all()


func _eclipse_pattern_bonus(h: Combatant, targets: Array) -> void:
	match h.pattern:
		&"aurora":
			for a in alive_heroes():
				var hh: float = a.heal(round(a.max_hp * 0.3))
				ui.number(a.view.center_global(), "+%d" % int(hh), UIKit.HEAL)
				BattleVFX.impact(fx_root, &"cura", a.view.center_global())
		&"brasa":
			for t in targets:
				_add_status(t, &"chamuscado", 3)
		&"veu":
			for a in alive_heroes():
				_add_status(a, &"velado", 3)
		&"miragem":
			for t in targets:
				if rng.randf() < 0.75:
					_add_status(t, &"ilusao", 2)


func _change_pattern(h: Combatant, p: StringName) -> void:
	h.gain_resource(-10)
	h.pattern = p
	h.pattern_changed = true
	h.view.play_once("cast", 0.08, 1.3)
	AudioDirector.play_sfx(&"padrao", -2.0)
	await get_tree().create_timer(0.35).timeout
	h.view.set_variant(_hero_variant(h))
	h.view.flash(UIKit.pattern_color(p), 0.5, 0.8)
	BattleVFX.impact(fx_root, &"padrao", h.view.center_global(), UIKit.pattern_color(p))
	ui.show_banner("Padrão %s" % UIKit.pattern_name(p), "Cromatismo", UIKit.pattern_color(p), 0.7)
	if p == &"veu":
		for a in alive_heroes():
			_add_status(a, &"velado", 2)
	ui.refresh_all()
	await get_tree().create_timer(0.5).timeout


func _defend(h: Combatant) -> void:
	_add_status(h, &"guarda", 1)
	h.gain_ep(10)
	if h.species.id == &"besouro":
		h.gain_resource(25)
	elif h.species.id == &"louva_deus":
		h.gain_resource(15)
	h.view.play("defend", 0.1)
	AudioDirector.play_sfx(&"guarda", -4.0)
	BattleVFX.impact(fx_root, &"escudo", h.view.center_global())
	await get_tree().create_timer(0.6).timeout


func _use_item(h: Combatant, it: ItemData) -> bool:
	var targets := []
	match it.alvo:
		AbilityData.Target.ALL_ALLIES:
			targets = alive_heroes()
		AbilityData.Target.ALLY_DEAD:
			var dead := heroes.filter(func(x): return not x.alive())
			if dead.is_empty():
				ui.set_log("Ninguém precisa ser reanimado.")
				return false
			var r: Dictionary = await ui.choose_target(dead, h, false, it.nome)
			if not r.get("ok", false):
				return false
			targets = [r["target"]]
		_:
			var r2: Dictionary = await ui.choose_target(alive_heroes(), h, false, it.nome)
			if not r2.get("ok", false):
				return false
			targets = [r2["target"]]
	GameState.remove_item(it.id, 1)
	ui.show_banner(it.nome, "Item", Color("f2d27a"), 0.7)
	h.view.play_once("cast", 0.08, 1.2)
	AudioDirector.play_sfx(&"item", -2.0)
	await get_tree().create_timer(0.45).timeout
	for t in targets:
		for e in it.efeitos:
			await _apply_effect(h, t, e)
		BattleVFX.impact(fx_root, &"cura", t.view.center_global())
	await get_tree().create_timer(0.4).timeout
	return true


func _use_synergy(h: Combatant, s: SynergyData) -> bool:
	var partner_id := s.especie_b if s.especie_a == h.species.id else s.especie_a
	var partner := _hero_by_species(partner_id)
	if partner == null:
		return false
	var ab := s.habilidade
	var sel: Dictionary = await _pick_targets(h, ab)
	if not sel.get("ok", false):
		return false
	h.gain_ep(-s.custo_cada)
	partner.gain_ep(-s.custo_cada)
	partner.time += partner.speed_delay() * s.atraso_parceiro
	partner.view.set_glow(0.35)
	await perform(h, ab, sel["targets"], sel.get("part", -1), partner)
	partner.view.set_glow(0.0)
	return true


func _try_flee(h: Combatant) -> void:
	var c := CombatRules.flee_chance(heroes, enemies)
	ui.show_banner("Fuga", "Tentando escapar...", UIKit.INK, 0.6)
	for x in alive_heroes():
		x.view.play("walk", 0.1, 2.0)
	await get_tree().create_timer(0.8).timeout
	if rng.randf() < c:
		outcome = "fuga"
		finished = true
		AudioDirector.play_sfx(&"fuga", -2.0)
		for x in alive_heroes():
			var tw := create_tween()
			tw.tween_property(x.view, "position", x.home + Vector3(0, 0, 5.0), 0.6)
		await get_tree().create_timer(0.6).timeout
	else:
		for x in alive_heroes():
			x.view.play(x.view.idle_anim, 0.2)
		ui.show_banner("Não deu!", "Os inimigos fecharam a saída.", Color("ff8a6a"), 0.8)
		await get_tree().create_timer(0.8).timeout


# ------------------------------------------------------------------ turno do inimigo
func _enemy_turn(e: Combatant) -> void:
	var act := BattleAI.choose_action(e, rng)
	if act == null:
		await get_tree().create_timer(0.3).timeout
		return
	if act.cooldown > 0:
		e.cooldowns[act.id] = act.cooldown + 1
	var targets: Array = []
	match act.target:
		EnemyActionData.Target.SINGLE:
			var t := BattleAI.choose_target(e, act, heroes, rng)
			if t:
				targets = [t]
		EnemyActionData.Target.ALL:
			targets = alive_heroes().filter(func(x): return x.captured_by == null)
		EnemyActionData.Target.RANDOM:
			var al := alive_heroes()
			if not al.is_empty():
				targets = [al[rng.randi() % al.size()]]
		EnemyActionData.Target.CAPTURED:
			if e.captured:
				targets = [e.captured]
		EnemyActionData.Target.SELF:
			targets = [e]
	if targets.is_empty():
		return
	ui.show_banner(act.nome, act.descricao, Color("ffb090"), 0.9)
	var main_t: Combatant = targets[0]
	# ações especiais sem ataque
	match String(act.special):
		"defender":
			cam.target_view(e, heroes[0], 0.5)
			_add_status(e, &"guarda", 1)
			e.view.play("defend", 0.1)
			AudioDirector.play_sfx(&"guarda", -4.0)
			await get_tree().create_timer(0.9).timeout
			e.view.play(e.view.idle_anim, 0.3)
			return
		"decolar":
			await _boss_takeoff(e)
			return
		"pousar":
			cam.enemy_attack(e, heroes[0], 0.6)
			e.view.play_once("land", 0.1)
			AudioDirector.play_sfx(&"pouso", 0.0)
			await get_tree().create_timer(0.8).timeout
			cam.shake(0.3)
			e.airborne = false
			e.remove_tag(&"no_ar")
			e.view.idle_anim = "idle"
			await get_tree().create_timer(0.4).timeout
			return
	# telegrafia
	if act.target == EnemyActionData.Target.ALL:
		cam.enemy_attack(e, heroes[0], 0.55)
	else:
		cam.enemy_attack(e, main_t, 0.55)
	e.view.flash(act.cue_color, act.telegraph, 0.6)
	e.view.set_glow(0.6)
	AudioDirector.play_sfx(&"reacao_cue", -2.0)
	BattleVFX.light_flash(fx_root, e.view.center_global() + Vector3(0, 0, 1.0), act.cue_color, 2.0, 5.0, act.telegraph)
	var lead := act.telegraph * (1.35 if Settings.assisted_reactions else 1.0)
	await get_tree().create_timer(maxf(0.1, lead - 0.35)).timeout
	e.view.set_glow(0.0)
	# aproximação (inimigos comuns corpo a corpo)
	var moved := false
	var anim := String(act.animation)
	if not e.view.has_anim(anim):
		anim = "attack"
	if not e.is_boss() and act.target == EnemyActionData.Target.SINGLE and act.damage_type != AbilityData.DamageType.QUIMICA:
		moved = true
		var dest: Vector3 = main_t.home + Vector3((e.home.x - main_t.home.x) * 0.1, e.view.position.y, -1.5)
		var tw := create_tween()
		tw.tween_property(e.view, "position", dest, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var ev_t := _event_time(e.view, anim, "hit")
	var hit_times: Array = act.hit_times if not act.hit_times.is_empty() else [0.6]
	var t0 := Time.get_ticks_msec() + 350.0
	var slow := Settings.assisted_reactions
	# agenda os golpes e as janelas de reação
	_react_hits.clear()
	for ht in hit_times:
		_react_hits.append({"t": t0 + float(ht) * 1000.0 * (1.5 if slow else 1.0), "kind": &"", "press_t": -1.0})
	_react_open = true
	ui.show_touch_reactions(true)
	if auto_play:
		for hit in _react_hits:
			_auto_react(hit)
	var ring_pos := _screen_pos(main_t) if act.target != EnemyActionData.Target.ALL else _party_screen_center()
	var label := ""
	if act.parryable and act.dodgeable:
		label = "Esquivar ou Aparar"
	elif act.dodgeable:
		label = "Esquivar! (não dá para aparar)"
	elif act.parryable:
		label = "Aparar!"
	else:
		label = "Inevitável"
	await get_tree().create_timer(0.35).timeout
	var counter_hits := 0
	for i in _react_hits.size():
		var hit: Dictionary = _react_hits[i]
		var now := float(Time.get_ticks_msec())
		var until: float = (float(hit["t"]) - now) / 1000.0
		var mult := Settings.reaction_multiplier() * (1.8 if slow else 1.0)
		ui.ring_ctrl.start(ring_pos, hit["t"], maxf(until, 0.2), act.cue_color, (PARRY_WIN.y - PARRY_WIN.x) * mult,
			(DODGE_WIN.y - DODGE_WIN.x) * mult, label)
		# a animação é disparada para que o evento "hit" coincida com o golpe
		var start_in := maxf(0.0, until - ev_t)
		get_tree().create_timer(start_in).timeout.connect(e.view.play_once.bind(anim, 0.05))
		if slow:
			get_tree().create_timer(maxf(0.0, until - 0.45)).timeout.connect(func(): Engine.time_scale = 0.55)
		await get_tree().create_timer(maxf(0.0, until)).timeout
		Engine.time_scale = 1.0
		# janela "depois do golpe" ainda aceita entradas: aguarda um instante
		await get_tree().create_timer(DODGE_WIN.y * mult).timeout
		ui.ring_ctrl.stop()
		var outcome_r := _judge(hit, act, mult)
		for t in targets:
			var res := await _enemy_hit(e, t, act, outcome_r, i)
			if res == "parry_perfect":
				counter_hits += 1
		if act.special == &"devorar" and outcome_r == "hit":
			pass
	_react_open = false
	ui.show_touch_reactions(false)
	# contra-ataque após aparar todos os golpes
	if counter_hits >= hit_times.size() * targets.size() and act.target == EnemyActionData.Target.SINGLE and main_t.alive():
		await _counter_attack(main_t, e)
	elif counter_hits > 0 and main_t.alive() and main_t.passives.has(&"contra_ataque_louva") and main_t.resource >= 40:
		await _counter_attack(main_t, e)
	# capturas e devorar
	if act.special == &"devorar" and e.captured:
		_release_captured(e, "%s é cuspido de volta!" % e.captured.nome)
	if act.special == &"fortalecer":
		_add_status(e, &"fortalecido", 3)
	await get_tree().create_timer(0.3).timeout
	if moved and e.alive():
		var tw2 := create_tween()
		tw2.tween_property(e.view, "position", e.home + Vector3(0, e.view.position.y if e.airborne else 0.0, 0), 0.35)
		await get_tree().create_timer(0.35).timeout
	await _process_boss_state()


func _party_screen_center() -> Vector2:
	var p := Vector3.ZERO
	var n := 0
	for h in alive_heroes():
		p += h.view.center_global()
		n += 1
	if n == 0:
		return ui.root.size * 0.5
	return cam.unproject_position(p / n)


func _judge(hit: Dictionary, act: EnemyActionData, mult: float) -> String:
	if hit["press_t"] < 0.0:
		return "hit"
	var dt: float = (hit["press_t"] - hit["t"]) / 1000.0
	if hit["kind"] == &"aparar" and act.parryable:
		if dt >= PARRY_WIN.x * mult and dt <= PARRY_WIN.y * mult:
			return "parry_perfect"
		return "parry_fail"
	if hit["kind"] == &"esquivar" and act.dodgeable:
		if dt >= DODGE_WIN.x * mult and dt <= DODGE_WIN.y * mult:
			return "dodge"
		return "dodge_fail"
	return "hit"


func _unhandled_input(event: InputEvent) -> void:
	if _timed_open and event.is_action_pressed("confirmar"):
		if _timed_press < 0.0:
			_timed_press = Time.get_ticks_msec()
		get_viewport().set_input_as_handled()
		return
	if not _react_open:
		return
	if event.is_action_pressed("esquivar"):
		_on_reaction(&"esquivar")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("aparar"):
		_on_reaction(&"aparar")
		get_viewport().set_input_as_handled()


func _on_reaction(kind: StringName) -> void:
	if not _react_open:
		return
	var now := float(Time.get_ticks_msec())
	if now < _react_lock_until:
		return
	# associa a entrada ao próximo golpe ainda não respondido
	for hit in _react_hits:
		if hit["press_t"] >= 0.0:
			continue
		var dt: float = (now - hit["t"]) / 1000.0
		var mult := Settings.reaction_multiplier() * (1.8 if Settings.assisted_reactions else 1.0)
		if dt < DODGE_WIN.x * mult - 0.12:
			# cedo demais: punição curta contra "apertar sem parar"
			_react_lock_until = now + 280.0
			return
		hit["press_t"] = now
		hit["kind"] = kind
		return


## Resolve um golpe inimigo em um herói. Retorna o resultado da reação.
func _enemy_hit(e: Combatant, t: Combatant, act: EnemyActionData, reaction: String, hit_i: int) -> String:
	if not t.alive():
		return "none"
	var pos: Vector3 = t.view.center_global()
	if reaction == "dodge":
		t.view.play_once("dodge", 0.04)
		ui.ring_ctrl.feedback("Esquiva!", Color("a8e0ff"))
		AudioDirector.play_sfx(&"esquiva", -2.0)
		t.gain_impeto(5)
		if t.species.id == &"louva_deus":
			t.gain_resource(10)
		elif t.species.id == &"borboleta":
			t.gain_resource(5)
		return "dodge"
	if reaction == "parry_perfect":
		t.view.play_once("parry", 0.03)
		ui.ring_ctrl.feedback("Aparado!", Color("ffe07a"))
		AudioDirector.play_sfx(&"aparar_perfeito", 0.0)
		BattleVFX.burst(fx_root, pos + Vector3(0, 0.2, -0.4), Color(1, 0.9, 0.5), {"amount": 22, "texture": "spark",
			"size": 0.14, "speed": 6.0, "lifetime": 0.3, "stretch": 3.0, "gravity": Vector3.ZERO})
		BattleVFX.light_flash(fx_root, pos + Vector3(0, 0, -0.5), Color(1, 0.9, 0.6), 4.0, 4.0, 0.2)
		cam.hitstop(0.08)
		cam.shake(0.15)
		t.gain_impeto(12)
		if t.species.id == &"besouro":
			t.gain_resource(20)
		elif t.species.id == &"louva_deus":
			t.gain_resource(20)
		if e.damage_posture(CombatRules.posture_damage(t, act.posture_power + 8.0, true)):
			await _posture_break(e)
		if t.passives.has(&"espinho"):
			var thorn := e.apply_damage(round(t.stat(&"forca") * 0.6))
			ui.number(e.view.center_global(), str(int(thorn["dealt"])), UIKit.INK)
		return "parry_perfect"
	# golpe acerta
	if rng.randf() > CombatRules.hit_chance(e, t, 1.0):
		ui.number(pos, "Errou", UIKit.INK_DIM)
		t.view.play_once("dodge")
		return "miss"
	var res := CombatRules.compute(e, t, act.power, act.damage_type, act.stat, {"rng": rng})
	var dmg: float = res["damage"]
	if reaction == "parry_fail" or reaction == "dodge_fail":
		ui.ring_ctrl.feedback("Fora do tempo", Color("ff8a6a"))
	var r := t.apply_damage(dmg)
	BattleVFX.impact(fx_root, act.vfx, pos, act.cue_color, 1.0)
	ui.number(pos, str(int(r["dealt"])), Color("ff7a5a") if not res["crit"] else UIKit.CRIT, res["crit"],
		"Crítico!" if res["crit"] else "")
	if r["absorbed"] > 0.5:
		ui.number(pos + Vector3(0, 0.4, 0), "Escudo -%d" % int(r["absorbed"]), Color("9ad0e0"))
	t.view.flash(Color(1.0, 0.45, 0.35), 0.22)
	t.view.play_once("hurt", 0.04)
	cam.shake(0.18 if act.power < 150 else 0.4)
	if act.power >= 150:
		cam.hitstop(0.06)
		ui.screen_flash(Color(0.8, 0.1, 0.05), 0.25)
	AudioDirector.play_sfx(&"dano_heroi", -3.0)
	t.gain_impeto(6)
	if t.species.id == &"besouro":
		t.gain_resource(12)
	var pd := act.posture_power * (0.5 if t.has_tag(&"guarda") else 1.0)
	if t.damage_posture(pd):
		await _posture_break(t)
	if hit_i == 0:
		for ef in act.effects:
			await _apply_effect(e, t, ef)
	if act.special == &"capturar" and t.alive() and e.captured == null:
		await _capture(e, t)
	if r["killed"]:
		await _on_death(t)
	return "hit"


func _counter_attack(h: Combatant, e: Combatant) -> void:
	if not e.alive() or not h.alive():
		return
	ui.show_banner("Contra-ataque!", h.nome, Color("ffe07a"), 0.6)
	var dest := _approach_point(h, e)
	var tw := create_tween()
	tw.tween_property(h.view, "position", dest, 0.18)
	await get_tree().create_timer(0.18).timeout
	h.view.play_once("attack", 0.03, 1.5)
	await get_tree().create_timer(0.22).timeout
	var res := CombatRules.compute(h, e, 90.0, h.species.ataque_basico.damage_type, AbilityData.Stat.FORCA,
		{"rng": rng, "crit_bonus": 0.15})
	var r := e.apply_damage(res["damage"])
	BattleVFX.impact(fx_root, &"corte_forte" if h.species.id == &"louva_deus" else &"impacto", e.view.center_global())
	ui.number(e.view.center_global(), str(int(r["dealt"])), UIKit.CRIT, true, "Contra-ataque")
	cam.shake(0.25)
	cam.hitstop(0.07)
	if e.damage_posture(CombatRules.posture_damage(h, 25.0)):
		await _posture_break(e)
	if r["killed"]:
		await _on_death(e)
	var tw2 := create_tween()
	tw2.tween_property(h.view, "position", h.home, 0.3)
	await get_tree().create_timer(0.3).timeout
	if e.is_boss():
		await _check_phase(e)


# ------------------------------------------------------------------ chefe
func _boss_takeoff(e: Combatant) -> void:
	cam.enemy_attack(e, heroes[0], 0.6)
	ui.show_banner("O céu é dele", "%s alça voo." % e.nome, Color("ffd0a0"), 1.2)
	e.view.play_once("takeoff", 0.1, 1.0, "airborne")
	AudioDirector.play_sfx(&"decolar", 0.0)
	BattleVFX.impact(fx_root, &"vento", e.view.global_position + Vector3(0, 1.0, 3.0))
	await get_tree().create_timer(1.6).timeout
	e.airborne = true
	e.view.idle_anim = "airborne"
	e.add_status(DB.status(&"no_ar"), 99)
	ui.refresh_all()


func _capture(e: Combatant, t: Combatant) -> void:
	e.captured = t
	t.captured_by = e
	t.add_status(DB.status(&"capturado"), 99)
	ui.show_banner("Capturado!", "%s está preso nas garras! Fira as Garras ou quebre a postura do Devorador." % t.nome,
		Color("ff6a5a"), 1.6)
	var leg_pos: Vector3 = e.view.part_global_position("leg_r") + Vector3(0, -0.6, 0.6)
	var tw := create_tween()
	tw.tween_property(t.view, "global_position", leg_pos, 0.35).set_trans(Tween.TRANS_BACK)
	t.view.play("hurt", 0.1)
	await get_tree().create_timer(0.5).timeout
	e.forced_action = &"devorar"


func _release_captured(e: Combatant, msg: String) -> void:
	var t := e.captured
	if t == null:
		return
	e.captured = null
	t.captured_by = null
	t.remove_tag(&"capturado")
	ui.set_log(msg)
	var tw := create_tween()
	tw.tween_property(t.view, "position", t.home, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if t.alive():
		t.view.play(t.view.idle_anim, 0.2)
	if e.forced_action == &"devorar":
		e.forced_action = &""


func _check_phase(e: Combatant) -> void:
	if not e.is_boss() or not e.alive():
		return
	var ph := 1
	for th in e.enemy.fases:
		if e.hp_frac() <= th:
			ph += 1
	if ph <= e.phase:
		return
	e.phase = ph
	ui.refresh_all()
	if ph == 2:
		ui.show_banner("O Devorador se enfurece", "Novas ações: Garras Descendentes, Decolar, Mergulho do Céu.", Color("ffb070"), 1.6)
		e.forced_action = &"decolar"
	elif ph == 3:
		ui.show_banner("Fúria do Céu", "Encurralado, ele não recua.", Color("ff6a4a"), 1.6)
		e.forced_action = &"grito_territorial"
		e.view.set_status_tint(Color(1.0, 0.3, 0.2), 0.12)
	AudioDirector.play_sfx(&"grito", 0.0)
	e.view.play_once("roar", 0.1)
	cam.shake(0.4)
	await get_tree().create_timer(1.2).timeout


func _process_boss_state() -> void:
	for e in enemies:
		if e.is_boss() and e.alive():
			if e.airborne:
				e.view.idle_anim = "airborne"
			if e.captured and not e.captured.alive():
				_release_captured(e, "")


# ------------------------------------------------------------------ mortes e fim
func _on_death(c: Combatant) -> void:
	if c.is_hero():
		c.statuses.clear()
		c.shield = 0.0
		if c.captured_by:
			_release_captured(c.captured_by, "")
		c.view.play_once("defeat", 0.05, 1.0, "defeat")
		AudioDirector.play_sfx(&"heroi_cai", 0.0)
		ui.show_banner("%s caiu" % c.nome, "Use Âmbar Quente para reanimar.", Color("ff7a6a"), 1.0)
		await get_tree().create_timer(0.8).timeout
		c.view.set_opacity(0.55)
	else:
		GameState.register_defeat(c.enemy.id)
		if c.is_boss():
			finished = true
			outcome = "vitoria"
			ui.show_banner("Expulso!", "%s foge da clareira." % c.nome, Color("ffe0a0"), 2.0)
			cam.enemy_attack(c, heroes[0], 0.8)
			c.view.play_once("defeat", 0.1, 1.0, "defeat")
			AudioDirector.play_sfx(&"decolar", 2.0)
			await get_tree().create_timer(2.2).timeout
		else:
			c.view.play_once("defeat", 0.05)
			AudioDirector.play_sfx(&"inimigo_cai", -2.0)
			await get_tree().create_timer(0.5).timeout
			c.view.dissolve_out(0.9)
			BattleVFX.burst(fx_root, c.view.center_global(), Color(1.0, 0.8, 0.45), {"amount": 26, "texture": "glow",
				"size": 0.08, "speed": 1.2, "gravity": Vector3(0, 1.4, 0), "lifetime": 1.2, "emission_radius": 0.5})
	ui.refresh_all()


func _finish() -> void:
	ui.hide_menu()
	ui.show_touch_reactions(false)
	Engine.time_scale = 1.0
	var result := {"result": outcome, "encounter": String(encounter.id) if encounter else ""}
	match outcome:
		"vitoria":
			AudioDirector.set_state(&"vitoria", 0.4)
			for h in alive_heroes():
				h.view.play_once("victory", 0.1, 1.0, "idle")
			cam.victory_view(heroes)
			await get_tree().create_timer(1.0).timeout
			var xp := 0
			var seiva := 0
			var items := []
			for e in enemies:
				xp += e.enemy.xp
				seiva += e.enemy.seiva
				for d in e.enemy.drops:
					if rng.randf() <= d.chance:
						GameState.add_item(d.item, d.quantidade, false)
						var it := DB.item(d.item)
						items.append("%s ×%d" % [it.nome if it else String(d.item), d.quantidade])
			GameState.add_seiva(seiva)
			var levels := []
			for h in heroes:
				h.write_back()
				if h.member.hp <= 0.0:
					h.member.hp = 1.0
				var gained = h.member.gain_xp(xp)
				if gained > 0:
					levels.append("%s subiu para o nível %d! (+%d Ponto de Muda)" % [h.nome, h.member.level, gained])
					AudioDirector.play_sfx(&"nivel", 0.0)
			var title := "Vitória"
			var subtitle := ""
			if encounter and encounter.vitoria == EncounterData.Victory.REPEL:
				title = "Território retomado"
				subtitle = "O Devorador do Céu fugiu. Ele vai lembrar de vocês."
			await ui.show_results({"title": title, "subtitle": subtitle, "xp": xp, "seiva": seiva, "items": items,
				"levels": levels})
			result["xp"] = xp
		"fuga":
			for h in heroes:
				h.write_back()
				if h.member.hp <= 0.0:
					h.member.hp = 1.0
		"derrota":
			AudioDirector.set_state(&"derrota", 0.6)
			ui.show_banner("Derrota", "A relva se fecha sobre o grupo.", Color("ff6a5a"), 2.4)
			await get_tree().create_timer(2.6).timeout
	SceneRouter.end_battle(result)
