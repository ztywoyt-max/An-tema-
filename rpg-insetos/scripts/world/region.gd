class_name WorldRegion
extends Node3D
## Base de uma região explorável: ambiente pintado, área caminhável, grupo, câmera, HUD, zonas
## (atmosfera/música/ambiência), interações, inimigos de campo, gatilhos, diálogos, lojas,
## descanso/salvamento e ida/volta do combate. Cada região concreta implementa `_build_world()`.

const PAUSE_SCENE := "res://scenes/menu/pause_menu.tscn"

@export var region_name: String = "Região"
@export var start_atmosphere: StringName = &"bosque_ambar"
@export var spawn_position: Vector3 = Vector3.ZERO
@export var spawn_yaw_deg: float = 0.0

var walk := WalkArea.new()
var player: ExplorerPlayer
var camera: ChaseCamera
var hud: ExploreHUD
var env: Environment
var sun: DirectionalLight3D
var world: Node3D
var rng := RandomNumberGenerator.new()
var zones: Array = []        # [{id, nome, sub, atmo, musica, amb, c: Vector2, r: float} | rect: Rect2]
var triggers: Array = []     # [{id, c: Vector2, r, cond, flag, fn: Callable}]
var shops: Dictionary = {}   # id -> [item_id, ...]
var current_zone: Dictionary = {}
var busy: bool = false       # diálogo/cena/menu aberto
var _focus_it: Interactable
var _loc_timer: float = 0.0
var _zone_seen: Dictionary = {}
var _pending_stun: StringName = &""


func _ready() -> void:
	rng.seed = 4242
	if not GameState.started:
		GameState.new_game()   # aberto direto (editor/testes): começa uma partida nova
	_dev_setup()
	_process_battle_return()
	var e := Scenery.make_environment(self, start_atmosphere, 55.0)
	env = e["env"]
	sun = e["sun"]
	world = Node3D.new()
	world.name = "Mundo"
	add_child(world)
	_build_world()

	player = ExplorerPlayer.new()
	player.name = "Grupo"
	player.walk = walk
	player.region = self
	add_child(player)
	camera = ChaseCamera.new()
	camera.target = player
	add_child(camera)
	player.camera = camera
	camera.make_current()

	hud = ExploreHUD.new()
	add_child(hud)
	hud.prompt_pressed = _try_interact

	for fe in get_tree().get_nodes_in_group(&"inimigos_campo"):
		_hook_enemy(fe)

	_place_player()
	camera.snap()
	Settings.apply_graphics(get_viewport())
	GameState.location["scene"] = scene_file_path
	_update_zone(true)
	if _pending_stun != &"":
		for fe in get_tree().get_nodes_in_group(&"inimigos_campo"):
			if fe.field_id == _pending_stun:
				fe.stun(5.0)
	await get_tree().process_frame
	if Dev.arg("tour") != "":
		_dev_tour()
	else:
		_after_ready()
	if Dev.arg("pausa") != "":
		_dev_pause_tour()
	if Dev.arg("falar") != "":
		_dev_talk(StringName(Dev.arg("falar")))


## Argumentos de desenvolvimento (capturas e testes automatizados):
##   --flags=a,b   --etapa=missao:n[,missao:n]   --itens=id:n,...   --sem-intro   --pos=x,z,yaw
##   --tour=x,z,yaw;x,z,yaw;...  --tour-intervalo=s   (teleporta o grupo por pontos, para capturas)
func _dev_setup() -> void:
	if Dev.args.is_empty():
		return
	for f in Dev.arg("flags").split(",", false):
		GameState.set_flag(StringName(f), true)
	if Dev.args.has("sem-intro"):
		GameState.set_flag(&"intro_vista", true)
	for e in Dev.arg("etapa").split(",", false):
		var kv := e.split(":")
		var qid := StringName(kv[0])
		GameState.start_quest(qid)
		GameState.advance_quest(qid, int(kv[1]))
	for e in Dev.arg("itens").split(",", false):
		var kv2 := e.split(":")
		GameState.add_item(StringName(kv2[0]), int(kv2[1]) if kv2.size() > 1 else 1, false)
	if Dev.arg("pos") != "":
		var p := Dev.arg("pos").split(",")
		GameState.location = {"scene": scene_file_path, "position": [float(p[0]), 0.0, float(p[1])],
			"yaw": float(p[2]) if p.size() > 2 else 0.0}


func _dev_tour() -> void:
	var dt := float(Dev.arg("tour-intervalo", "4"))
	player.control_enabled = false   # só observa: inimigos não engajam durante o passeio
	for stop in Dev.arg("tour").split(";", false):
		var p := stop.split(",")
		var yaw := deg_to_rad(float(p[2]) if p.size() > 2 else 0.0)
		var pos := Vector3(float(p[0]), 0, float(p[1]))
		player.place(pos, Vector3(-sin(yaw), 0, -cos(yaw)))
		camera.yaw = yaw
		camera.snap()
		_update_zone(false)
		await get_tree().create_timer(dt).timeout
		Dev.capture("tour")
	if Dev.args.has("sair-ao-fim"):
		get_tree().quit()


## --falar=<id do NPC>: conversa com o NPC logo depois de carregar (capturas de diálogo).
## As falas avançam sozinhas a cada --falar-intervalo segundos, escolhendo sempre a primeira opção.
func _dev_talk(npc_id: StringName) -> void:
	await get_tree().create_timer(float(Dev.arg("pausa-espera", "2"))).timeout
	for it in get_tree().get_nodes_in_group(&"interagiveis"):
		var npc = (it as Interactable).data.get("npc")
		if npc and npc.npc_id == npc_id:
			_dev_auto_advance()
			interact(it)
			return
	push_warning("NPC não encontrado: %s" % npc_id)


func _dev_auto_advance() -> void:
	var dt := float(Dev.arg("falar-intervalo", "3"))
	while is_inside_tree():
		await get_tree().create_timer(dt).timeout
		var ev := InputEventAction.new()
		ev.action = &"confirmar"
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().process_frame
		var up := InputEventAction.new()
		up.action = &"confirmar"
		up.pressed = false
		Input.parse_input_event(up)


## --pausa=aba1,aba2,...: abre o menu de pausa e percorre as abas (capturas das telas de menu).
func _dev_pause_tour() -> void:
	await get_tree().create_timer(float(Dev.arg("pausa-espera", "3"))).timeout
	open_pause()
	await get_tree().process_frame
	var pm: PauseMenu = null
	for c in get_children():
		if c is PauseMenu:
			pm = c
	if pm == null:
		return
	var dt := float(Dev.arg("tour-intervalo", "2"))
	for tab in Dev.arg("pausa").split(",", false):
		pm.dev_open(tab)
		await get_tree().create_timer(dt, true, false, true).timeout
		Dev.capture(tab)
	if Dev.args.has("sair-ao-fim"):
		get_tree().quit()


## Implementar nas regiões: cenário, área caminhável, NPCs, inimigos, zonas e gatilhos.
func _build_world() -> void:
	pass


## Chamado depois que tudo está montado (eventos de introdução, etc.).
func _after_ready() -> void:
	pass


## Ganchos para regiões.
func _on_event(_name: String, _it: Interactable = null) -> void:
	pass


func _on_pickup(_it: Interactable) -> void:
	pass


func _on_battle_won(_field_id: StringName, _encounter: StringName) -> void:
	pass


# ------------------------------------------------------------------ posição e retorno do combate
func _place_player() -> void:
	var loc: Dictionary = GameState.location
	var pos := spawn_position
	if String(loc.get("scene", "")) == scene_file_path and loc.has("position"):
		var p: Array = loc["position"]
		pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
	var p2 := walk.project(Vector2(pos.x, pos.z))
	pos = Vector3(p2.x, 0.0, p2.y)
	var yaw := deg_to_rad(float(loc.get("yaw", spawn_yaw_deg)))
	camera.yaw = yaw
	player.place(pos, Vector3(-sin(yaw), 0, -cos(yaw)))


## Marca células do mapa (6×6) ao redor do grupo como visitadas.
func _mark_visited() -> void:
	var base := scene_file_path.get_file().get_basename()
	var p := player.global_position
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var key := "%s:%d:%d" % [base, int(floor(p.x / 6.0)) + dx, int(floor(p.z / 6.0)) + dz]
			GameState.visited_map_cells[key] = true


func _save_location() -> void:
	var p := player.global_position
	GameState.location = {"scene": scene_file_path, "position": [p.x, 0.0, p.z],
		"zone": String(current_zone.get("id", "")), "yaw": rad_to_deg(camera.yaw)}


func _process_battle_return() -> void:
	if not SceneRouter.params.get("from_battle", false):
		return
	SceneRouter.params.erase("from_battle")
	var res: Dictionary = GameState.last_battle_result
	var pb: Dictionary = GameState.pending_battle
	var fid := StringName(pb.get("field_id", ""))
	var outcome := String(res.get("result", ""))
	if outcome == "vitoria":
		if fid != &"":
			GameState.set_flag(StringName("derrotado_" + String(fid)), true)
		if pb.has("on_victory"):
			DialogueLogic.run_actions(pb["on_victory"])
		_on_battle_won(fid, StringName(pb.get("encounter", "")))
	elif outcome == "fuga":
		_pending_stun = fid
	GameState.pending_battle = {}


# ------------------------------------------------------------------ laço
func _physics_process(delta: float) -> void:
	if player == null:
		return
	_loc_timer -= delta
	if _loc_timer <= 0.0:
		_loc_timer = 0.5
		_save_location()
		_mark_visited()
	_update_zone(false)
	_check_triggers()
	_update_focus()


func _update_focus() -> void:
	if busy or not player.control_enabled:
		if _focus_it:
			_focus_it = null
		hud.show_prompt("")
		return
	var best: Interactable = null
	var best_score := INF
	var pp := player.global_position
	for n in get_tree().get_nodes_in_group(&"interagiveis"):
		var it := n as Interactable
		if it == null or not it.available():
			continue
		var d := it.global_position - pp
		d.y = 0.0
		var dist := d.length()
		if dist > it.radius:
			continue
		var front := player.facing.dot(d.normalized()) if dist > 0.3 else 1.0
		var score := dist - front * 0.6
		if score < best_score:
			best_score = score
			best = it
	# inimigo desatento perto: golpe de vantagem
	var foe := _unaware_enemy_near()
	if foe and (best == null or best_score > 1.0):
		_focus_it = null
		hud.show_prompt("Golpear primeiro · " + (foe.data.nome if foe.data else ""), true)
		return
	_focus_it = best
	if best:
		hud.show_prompt(best.prompt(), best.can_use())
	else:
		hud.show_prompt("")


func _unaware_enemy_near() -> FieldEnemy:
	for n in get_tree().get_nodes_in_group(&"inimigos_campo"):
		var fe := n as FieldEnemy
		if fe == null or not fe._active or fe._hidden:
			continue
		if fe.is_unaware() and fe.global_position.distance_to(player.global_position) < 2.3:
			return fe
	return null


func _unhandled_input(event: InputEvent) -> void:
	if busy or player == null:
		return
	if event.is_action_pressed("interagir"):
		_try_interact()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("habilidade_campo"):
		_field_ability()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("trocar_lider"):
		GameState.cycle_leader()
		AudioDirector.play_sfx(&"ui_mover", -4.0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu"):
		open_pause()
		get_viewport().set_input_as_handled()


func _try_interact() -> void:
	if busy or not player.control_enabled:
		return
	var foe := _unaware_enemy_near()
	if foe and _focus_it == null:
		_strike(foe)
		return
	if _focus_it:
		interact(_focus_it)


func _field_ability() -> void:
	if not player.control_enabled:
		return
	if _focus_it and _focus_it.requires_ability != &"":
		interact(_focus_it)
		return
	var foe := _unaware_enemy_near()
	if foe:
		_strike(foe)
		return
	var leader := GameState.leader()
	if leader:
		player.perform("attack")
		Events.field_ability_used.emit(leader.species().exploracao_habilidade)


func _strike(foe: FieldEnemy) -> void:
	player.control_enabled = false
	player.perform("attack")
	AudioDirector.play_sfx(&"golpe", -2.0)
	await get_tree().create_timer(0.3).timeout
	foe.struck_first()


# ------------------------------------------------------------------ zonas e gatilhos
func add_zone(id: String, nome: String, sub: String, atmo: StringName, musica: StringName, amb: StringName,
		center: Vector2, radius: float) -> void:
	zones.append({"id": id, "nome": nome, "sub": sub, "atmo": atmo, "musica": musica, "amb": amb,
		"c": center, "r": radius})


func zone_at(p: Vector2) -> Dictionary:
	for z in zones:
		if p.distance_to(z["c"]) <= z["r"]:
			return z
	return zones[zones.size() - 1] if not zones.is_empty() else {}


func _update_zone(force: bool) -> void:
	if player == null:
		return
	var z := zone_at(Vector2(player.global_position.x, player.global_position.z))
	if z.is_empty() or (not force and z.get("id") == current_zone.get("id")):
		return
	var first := current_zone.is_empty()
	current_zone = z
	Atmosphere.set_profile(z["atmo"], 0.01 if first else 3.0)
	Events.atmosphere_changed.emit(z["atmo"])
	AudioDirector.set_state(z["musica"], 2.5)
	AudioDirector.play_ambience(z["amb"], 2.5)
	if not _zone_seen.has(z["id"]) or first:
		_zone_seen[z["id"]] = true
		hud.show_zone(z["nome"], z["sub"])
	if not first:
		SaveSystem.autosave()


func add_trigger(id: String, center: Vector2, radius: float, fn: Callable, cond: String = "", flag: StringName = &"") -> void:
	triggers.append({"id": id, "c": center, "r": radius, "fn": fn, "cond": cond, "flag": flag, "inside": false})


func _check_triggers() -> void:
	if busy or not player.control_enabled:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	for t in triggers:
		var inside: bool = p.distance_to(t["c"]) <= t["r"]
		if inside and not t["inside"]:
			t["inside"] = true
			if t["flag"] != &"" and GameState.get_flag(t["flag"], false):
				continue
			if not DialogueLogic.check(t["cond"]):
				continue
			if t["flag"] != &"":
				GameState.set_flag(t["flag"], true)
			(t["fn"] as Callable).call()
		elif not inside:
			t["inside"] = false


# ------------------------------------------------------------------ inimigos
func spawn_enemy(field_id: StringName, enemy_id: StringName, encounter: StringName, pos: Vector3,
		patrol: Array = [], opts: Dictionary = {}) -> FieldEnemy:
	if GameState.get_flag(StringName("derrotado_" + String(field_id)), false):
		return null
	var fe := FieldEnemy.new()
	fe.field_id = field_id
	fe.enemy_id = enemy_id
	fe.encounter_id = encounter
	var pts := PackedVector3Array()
	for p in patrol:
		pts.append(Vector3(p.x, 0, p.y) if p is Vector2 else p)
	fe.patrol = pts
	fe.ambush = opts.get("ambush", false)
	fe.leash = opts.get("leash", 9.0)
	fe.position = pos
	fe.walk = walk
	world.add_child(fe)
	return fe


func _hook_enemy(fe: FieldEnemy) -> void:
	fe.player = player
	if not fe.engaged.is_connected(_on_enemy_engaged):
		fe.engaged.connect(_on_enemy_engaged)


func _on_enemy_engaged(fe: FieldEnemy, ctx: Dictionary) -> void:
	if busy:
		fe.reactivate()
		return
	start_encounter(fe.encounter_id, ctx, fe.field_id, fe.global_position)


func start_encounter(encounter: StringName, ctx: Dictionary = {}, field_id: StringName = &"",
		at: Vector3 = Vector3.INF, on_victory: String = "") -> void:
	busy = true
	player.control_enabled = false
	hud.show_prompt("")
	# volta um passo para não reencostar no inimigo ao retornar
	if at != Vector3.INF:
		var away := player.global_position - at
		away.y = 0.0
		if away.length() < 0.01:
			away = -player.facing
		var back := walk.constrain(Vector2(player.global_position.x, player.global_position.z),
			Vector2(player.global_position.x, player.global_position.z) + Vector2(away.x, away.z).normalized() * 2.2)
		player.global_position = Vector3(back.x, 0, back.y)
	_save_location()
	SaveSystem.autosave()
	var full := ctx.duplicate()
	full["field_id"] = String(field_id)
	if on_victory != "":
		full["on_victory"] = on_victory
	if ctx.get("vantagem", false):
		hud.toast("Vantagem! O grupo age primeiro.", &"info")
	elif ctx.get("emboscada", false):
		hud.toast("Emboscada!", &"info")
	camera.shake(0.12, 0.3)
	SceneRouter.start_battle(encounter, full)


# ------------------------------------------------------------------ interações
func interact(it: Interactable) -> void:
	if not it.available():
		return
	if it.requires_ability != &"" and not it.can_use():
		hud.toast(it.missing_hint(), &"info")
		AudioDirector.play_sfx(&"ui_negar", -4.0)
		return
	match it.kind:
		&"falar":
			var npc: NPC = it.data.get("npc")
			if npc:
				talk(npc)
		&"pegar":
			_pickup(it)
		&"abrir":
			_open_chest(it)
		&"quebrar", &"cortar":
			_clear_obstacle(it)
		&"planar":
			_glide(it)
		&"descansar":
			run_dialogue(&"descanso", {"nome": "Flor de descanso", "rig": ""}, it.global_position)
		&"examinar":
			examine(String(it.data.get("texto", "...")), it.global_position)
		_:
			_on_event(String(it.data.get("evento", "")), it)


func _set_leader_with(ability: StringName) -> void:
	var m := GameState.member_with_field_ability(ability)
	if m == null:
		return
	var idx := GameState.active_party().find(m)
	if idx >= 0 and idx != GameState.leader_index:
		GameState.leader_index = idx
		Events.party_changed.emit()
		await get_tree().process_frame


func _pickup(it: Interactable) -> void:
	busy = true
	player.perform("cast")
	var prop: Node3D = it.data.get("prop")
	if prop and prop.has_method("dissolve_out"):
		prop.dissolve_out(0.6)
	elif prop:
		prop.visible = false
	if it.once_flag != &"":
		GameState.set_flag(it.once_flag, true)
	var item_id := StringName(it.data.get("item", ""))
	if item_id != &"":
		GameState.add_item(item_id, int(it.data.get("n", 1)))
	await get_tree().create_timer(0.35).timeout
	busy = false
	_on_pickup(it)


func _open_chest(it: Interactable) -> void:
	busy = true
	player.control_enabled = false
	AudioDirector.play_sfx(&"bau", -2.0)
	var prop: PaintedProp3D = it.data.get("prop")
	if prop:
		prop.prop = it.data.get("aberto", "bosque/bau_aberto")
		prop.flash(Color(1, 0.85, 0.5), 0.5)
	if it.once_flag != &"":
		GameState.set_flag(it.once_flag, true)
	var items: Dictionary = it.data.get("items", {})
	for id in items:
		GameState.add_item(StringName(id), int(items[id]))
	if int(it.data.get("seiva", 0)) > 0:
		GameState.add_seiva(int(it.data["seiva"]))
		hud.toast("+%d seiva" % int(it.data["seiva"]), &"item")
	await get_tree().create_timer(0.6).timeout
	player.control_enabled = true
	busy = false


func _clear_obstacle(it: Interactable) -> void:
	busy = true
	player.control_enabled = false
	await _set_leader_with(it.requires_ability)
	var m := GameState.leader()
	if m:
		hud.toast("%s usa %s!" % [m.display_name, m.species().exploracao_nome], &"info")
	var t := player.perform("skill" if it.kind == &"quebrar" else "attack")
	await get_tree().create_timer(minf(t, 0.6)).timeout
	AudioDirector.play_sfx(&"quebra_parte" if it.kind == &"quebrar" else &"corte", 0.0)
	camera.shake(0.18 if it.kind == &"quebrar" else 0.06, 0.35)
	var prop: Node3D = it.data.get("prop")
	if prop and prop.has_method("dissolve_out"):
		prop.dissolve_out(0.9)
	walk.remove_blocker(StringName(it.data.get("blocker", "")))
	if it.once_flag != &"":
		GameState.set_flag(it.once_flag, true)
	await get_tree().create_timer(0.5).timeout
	player.control_enabled = true
	busy = false


func _glide(it: Interactable) -> void:
	busy = true
	await _set_leader_with(&"planar")
	var pts := PackedVector3Array()
	for p in it.data.get("caminho", []):
		pts.append(Vector3(p.x, 0, p.y))
	if pts.is_empty():
		busy = false
		return
	AudioDirector.play_sfx(&"asas", -2.0)
	hud.toast("Planando...", &"info")
	await player.scripted_move(pts, 2.2, "cast", 1.4)
	busy = false


## Abre um diálogo com enquadramento de câmera.
func talk(npc: NPC) -> void:
	npc.begin_talk(player.global_position)
	await run_dialogue(npc.dialogue, {"nome": npc.display_name, "rig": npc.rig_dir}, npc.global_position)
	npc.end_talk()
	npc.refresh()


func run_dialogue(id: StringName, speaker: Dictionary, focus_at: Vector3 = Vector3.INF) -> Dictionary:
	busy = true
	player.control_enabled = false
	hud.show_prompt("")
	hud.set_hud_visible(false)
	if focus_at != Vector3.INF:
		_frame_conversation(focus_at)
	if not hud.dialogue.open(id, speaker):
		_end_dialogue()
		return {}
	var out: Dictionary = await hud.dialogue.finished
	camera.release(0.7)
	await _handle_dialogue_out(out)
	_end_dialogue()
	return out


func examine(text: String, focus_at: Vector3 = Vector3.INF) -> void:
	DB.dialogues[&"_examinar"] = {"inicio": "a", "nos": {"a": {"quem": "narrador", "fala": text}}}
	await run_dialogue(&"_examinar", {}, focus_at)


func _end_dialogue() -> void:
	hud.set_hud_visible(true)
	player.control_enabled = true
	busy = false
	hud.refresh_objective()


## Plano de conversa sobre o ombro do líder (a arte dos heróis é de costas e a dos NPCs, de frente):
## herói no canto inferior esquerdo, interlocutor à esquerda do centro, livre das opções à direita.
func _frame_conversation(at: Vector3) -> void:
	var a := player.global_position
	var dir := at - a
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = camera.flat_forward()
	var dist := dir.length()
	dir = dir.normalized()
	var right := Vector3(-dir.z, 0, dir.x)   # direita de quem olha de a para at
	var cam_pos := a - dir * 1.7 + right * 0.9 + Vector3.UP * 1.45
	var look := at + Vector3.UP * 0.85 + right * clampf(dist * 0.22, 0.5, 1.2)
	if walk and not walk.contains(Vector2(cam_pos.x, cam_pos.z), 1.5):
		# sem espaço atrás do grupo: recua para o lado oposto
		cam_pos = a - dir * 1.2 + right * 0.9 + Vector3.UP * 1.45
	camera.focus(cam_pos, look, 0.8)


func _handle_dialogue_out(out: Dictionary) -> void:
	if out.get("descansar", false):
		await rest()
	if out.has("loja"):
		await open_shop(String(out["loja"]))
	if out.has("evento"):
		_on_event(String(out["evento"]))
	if out.has("salvar"):
		await open_save_menu()


func rest() -> void:
	SceneRouter.cover(0.6, 0)
	await get_tree().create_timer(0.7).timeout
	GameState.rest_party()
	AudioDirector.play_sfx(&"descanso", -2.0)
	SceneRouter.reveal(0.8)
	hud.toast("O grupo descansou. Vida e energia restauradas.", &"info")
	_save_location()
	SaveSystem.autosave("descanso")


func open_shop(id: String) -> void:
	var stock: Array = shops.get(id, [])
	if stock.is_empty():
		return
	var shop := ShopPanel.new()
	shop.stock = stock
	hud.add_child(shop)
	await shop.closed


func open_save_menu() -> void:
	_save_location()
	var panel := SaveSlotsPanel.new()
	panel.mode = SaveSlotsPanel.Mode.SALVAR
	hud.add_child(panel)
	await panel.closed


func open_pause() -> void:
	if busy or not ResourceLoader.exists(PAUSE_SCENE):
		return
	busy = true
	_save_location()
	var pm: Node = load(PAUSE_SCENE).instantiate()
	add_child(pm)
	await pm.tree_exited
	busy = false
	# A pausa também sai da árvore quando a região está sendo trocada ou o jogo fecha.
	if not is_inside_tree() or not player.is_inside_tree():
		return
	player.rebuild()
	hud.refresh_party()
	hud.refresh_objective()


# ------------------------------------------------------------------ construção auxiliar
func prop(id: String, pos: Vector3, scale_v: float = 1.0, opts: Dictionary = {}) -> PaintedProp3D:
	return Scenery.prop(world, id, pos, scale_v, opts)


func add_interactable(kind: StringName, pos: Vector3, label: String = "", data: Dictionary = {},
		opts: Dictionary = {}) -> Interactable:
	var it := Interactable.new()
	it.kind = kind
	it.label_text = label
	it.data = data
	it.radius = opts.get("radius", 2.0)
	it.requires_ability = opts.get("ability", &"")
	it.once_flag = opts.get("flag", &"")
	it.position = pos
	world.add_child(it)
	return it


func add_npc(id: StringName, nome: String, rig: String, dialogue: StringName, pos: Vector3,
		opts: Dictionary = {}) -> NPC:
	var n := NPC.new()
	n.npc_id = id
	n.display_name = nome
	n.rig_dir = rig
	n.family = opts.get("family", "npc")
	n.rig_scale = opts.get("scale", 1.0)
	n.dialogue = dialogue
	n.visible_cond = opts.get("visible", "")
	n.marker_cond = opts.get("marker", "")
	var route := PackedVector3Array()
	for p in opts.get("route", []):
		route.append(Vector3(p.x, 0, p.y))
	n.route = route
	n.position = pos
	world.add_child(n)
	return n


## Baú: mostra aberto se a bandeira já estiver marcada.
func add_chest(flag: StringName, pos: Vector3, items: Dictionary, seiva_v: int = 0, yaw: float = 0.0) -> void:
	var opened: bool = GameState.get_flag(flag, false)
	var p := prop("bosque/bau_aberto" if opened else "bosque/bau", pos, 0.55, {"yaw": yaw})
	walk.add_blocker(StringName("bau_" + String(flag)), Vector2(pos.x, pos.z), 0.55)
	add_interactable(&"abrir", pos, "Noz oca", {"prop": p, "items": items, "seiva": seiva_v}, {"flag": flag, "radius": 2.0})


func add_pickup(flag: StringName, pos: Vector3, prop_id: String, item_id: StringName, label: String,
		scale_v: float = 1.0, opts: Dictionary = {}) -> void:
	if GameState.get_flag(flag, false):
		return
	var p := prop(prop_id, pos, scale_v, opts)
	add_interactable(&"pegar", pos, label, {"prop": p, "item": item_id, "n": 1}, {"flag": flag, "radius": 1.7})


## Obstáculo que bloqueia um corredor até ser quebrado/cortado.
func add_obstacle(flag: StringName, kind: StringName, ability: StringName, pos: Vector3, prop_id: String,
		scale_v: float, block_radius: float, label: String) -> void:
	if GameState.get_flag(flag, false):
		return
	var p := prop(prop_id, pos, scale_v, {"billboard": false, "yaw": 0.0})
	var bid := StringName("obst_" + String(flag))
	walk.add_blocker(bid, Vector2(pos.x, pos.z), block_radius)
	add_interactable(kind, pos, label, {"prop": p, "blocker": bid},
		{"flag": flag, "ability": ability, "radius": block_radius + 1.4})
