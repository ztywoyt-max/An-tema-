extends WorldRegion
## Bosque Âmbar — fatia vertical. Norte é -Z.
##   Vila do Toco (0,0) → portão sob a raiz (0,-14) → Trilha das Raízes (fresta das tesourinhas, recantos
##   secretos atrás da casca e do capinzal, Raízes Sombrias, poça de orvalho) → Clareira do Sabiá (0,-96).
## Missões: Sombra sobre a Vila (principal), Resina para Melina, Pintinha Sumiu.

const Q := &"sombra_sobre_a_vila"
const NPC_DIR := "res://assets/art/npcs/"

const TRAIL := [Vector2(0, -12), Vector2(3, -24), Vector2(-2, -36), Vector2(-6, -46), Vector2(0, -56),
	Vector2(6, -66), Vector2(2, -76), Vector2(0, -84), Vector2(0, -89)]

var guard: NPC
var _shadow_decal: MeshInstance3D

var TALL := [
	["bosque/capim_1", 3.0, 0.75, 1.25, {"sway": 0.35}],
	["bosque/capim_2", 3.0, 0.8, 1.3, {"sway": 0.4}],
	["bosque/capim_3", 2.0, 0.7, 1.15, {"sway": 0.3}],
	["bosque/flor", 0.7, 0.75, 1.1, {"sway": 0.25}],
	["bosque/flor_amarela", 0.7, 0.75, 1.1, {"sway": 0.25}],
	["bosque/trevo", 1.2, 0.6, 1.0, {"sway": 0.18}],
]
var EDGE := [
	["bosque/cogumelo_1", 0.8, 0.45, 0.8, {}],
	["bosque/cogumelo_2", 1.0, 0.5, 0.9, {}],
	["bosque/pedra_1", 1.0, 0.6, 1.1, {}],
	["bosque/pedra_2", 1.0, 0.6, 1.1, {}],
	["bosque/capim_2", 1.6, 0.3, 0.55, {"sway": 0.45}],
	["bosque/capim_1", 1.2, 0.3, 0.5, {"sway": 0.45}],
	["bosque/graveto", 0.5, 0.5, 0.8, {}],
	["bosque/trevo", 0.8, 0.35, 0.55, {"sway": 0.2}],
]
var LEAVES := [
	["bosque/folha_seca_1", 1.0, 0.5, 0.9, {"lying": true, "billboard": false}],
	["bosque/folha_seca_2", 1.0, 0.5, 0.9, {"lying": true, "billboard": false}],
	["bosque/folha_seca_3", 1.0, 0.5, 0.9, {"lying": true, "billboard": false}],
]


func _init() -> void:
	region_name = "Bosque Âmbar"
	start_atmosphere = &"bosque_ambar_vila"
	spawn_position = Vector3(0, 0, 6)
	spawn_yaw_deg = 0.0
	shops = {"melina": [&"gota_nectar", &"seiva_concentrada", &"ambar_quente", &"polen_dourado", &"orvalho_puro"]}


# ------------------------------------------------------------------ construção
func _build_world() -> void:
	RenderingServer.global_shader_parameter_set(&"prop_near_fade", 3.4)
	rng.seed = 777
	_build_walk_area()
	_build_ground()
	_build_backdrop()
	_build_village()
	_build_trail()
	_build_secrets()
	_build_clearing()
	_build_vegetation()
	_build_air()
	_build_enemies()
	_build_zones()
	Events.flag_changed.connect(_on_flag)
	Events.quest_updated.connect(func(_q, _s): _check_quests())


func _build_walk_area() -> void:
	walk.add_circle(Vector2(0, 0), 13.0)                        # praça da vila
	walk.add_path(PackedVector2Array([Vector2(0, -9), Vector2(0, -15)]), 2.0)   # portão
	walk.add_path(PackedVector2Array(TRAIL), 3.0)
	walk.add_circle(Vector2(3, -24), 5.0)                       # fresta das tesourinhas
	walk.add_circle(Vector2(-5, -47), 5.5)                      # raízes sombrias
	walk.add_circle(Vector2(4.5, -67), 4.8)                     # raiz da emboscada
	walk.add_circle(Vector2(0, -97), 12.5)                      # clareira
	walk.add_circle(Vector2(6.3, -62), 1.6)                     # beira da poça
	# recanto A (atrás da casca) e B (atrás do capinzal)
	walk.add_path(PackedVector2Array([Vector2(0.5, -30.5), Vector2(-8.5, -31.5)]), 1.6)
	walk.add_circle(Vector2(-10.8, -31.5), 3.0)
	walk.add_path(PackedVector2Array([Vector2(-1.2, -37.5), Vector2(8.0, -39.5)]), 1.6)
	walk.add_circle(Vector2(10.2, -40.2), 3.2)
	# recanto C (do outro lado da poça; só planando)
	walk.add_circle(Vector2(14.0, -62.0), 2.8)
	# casas e objetos sólidos da vila
	walk.add_blocker(&"casa_anciã", Vector2(-9.0, -8.6), 3.6)
	walk.add_blocker(&"casa_sete", Vector2(10.0, -5.2), 2.6)
	walk.add_blocker(&"casa_oeste", Vector2(-10.5, 5.0), 2.6)
	walk.add_blocker(&"banca", Vector2(8.2, 5.6), 1.2)
	walk.add_blocker(&"flor_vila", Vector2(3.6, 7.2), 0.9)
	walk.add_blocker(&"flor_trilha", Vector2(-3.4, -80.2), 0.9)
	if not GameState.get_flag(&"portao_liberado", false):
		walk.add_blocker(&"guarda", Vector2(0, -13.0), 1.5)
	if DialogueLogic.quest_stage(Q) < 3:
		walk.add_blocker(&"clareira", Vector2(0, -88.6), 2.9)


func _build_ground() -> void:
	var paths := [{"points": PackedVector2Array(TRAIL), "width": 3.4},
		{"points": PackedVector2Array([Vector2(0.5, -30.5), Vector2(-10, -31.5)]), "width": 1.8},
		{"points": PackedVector2Array([Vector2(-1.2, -37.5), Vector2(10, -40)]), "width": 1.8}]
	var patches := [
		{"center": Vector2(0, 0), "radius": 9.0, "channel": 1, "strength": 0.75},
		{"center": Vector2(-5, -47), "radius": 9.0, "channel": 0, "strength": 1.0},
		{"center": Vector2(-5, -47), "radius": 6.0, "channel": 2, "strength": 0.8},
		{"center": Vector2(9.5, -62), "radius": 4.0, "channel": 2, "strength": 1.0},
		{"center": Vector2(0, -97), "radius": 10.0, "channel": 1, "strength": 0.85},
		{"center": Vector2(-10.8, -31.5), "radius": 4.0, "channel": 0, "strength": 0.9},
	]
	Scenery.ground(world, Rect2(-60, -160, 120, 200), paths, patches, {
		"seed": 17, "base": "serapilheira", "moss": 0.4, "tile": 0.15, "splat_res": 256,
		"splat_cache": "bosque_ambar", "edge_radius": 78.0, "edge_center": Vector2(0, -48)})


func _build_backdrop() -> void:
	Scenery.backdrop(world, Scenery.ENV_DIR + "bosque/fundo_mata.png", Vector3(0, 0, -48), 96.0, 62.0,
		-180.0, 180.0, 5.0, 0.25, -2.0)


func _build_village() -> void:
	# paredes do toco: cascas gigantes emolduram a praça
	prop("bosque/casca", Vector3(-21, 0, -2), 3.0, {"billboard": false, "yaw": 90})
	prop("bosque/casca", Vector3(21, 0, -4), 3.0, {"billboard": false, "yaw": -90, "flip": true})
	prop("bosque/casca", Vector3(-6, 0, 19), 3.2, {"billboard": false, "yaw": 180})
	prop("bosque/casca", Vector3(10, 0, 18), 2.8, {"billboard": false, "yaw": 200, "flip": true})
	# casas
	prop("bosque/casa_cogumelo", Vector3(-9.0, 0, -9.4), 0.95, {"billboard": false, "yaw": 25})
	prop("bosque/casa_bolota", Vector3(10.0, 0, -5.6), 0.9, {"billboard": false, "yaw": -30})
	prop("bosque/casa_bolota_2", Vector3(-10.5, 0, 5.0), 0.85, {"billboard": false, "yaw": 60})
	# portão: arco de raiz e lanternas
	prop("bosque/raiz", Vector3(0, 0, -15.2), 0.78, {"billboard": false})
	for p in [Vector3(-2.6, 0, -11.2), Vector3(2.6, 0, -11.2), Vector3(5.6, 0, 3.0), Vector3(-6.4, 0, 1.4), Vector3(-4.6, 0, -6.2)]:
		_lantern(p)
	# banca de Melina: lanterna, flores e potes (gotas de resina como mercadoria)
	prop("bosque/flor_amarela", Vector3(9.4, 0, 6.4), 0.35, {"sway": 0.2})
	prop("bosque/gota_resina", Vector3(7.6, 0, 6.2), 0.6, {})
	prop("bosque/gota_resina", Vector3(8.4, 0, 6.6), 0.45, {})
	prop("bosque/cogumelo_2", Vector3(8.2, 0, 5.4), 0.55, {})
	# descanso da vila
	prop("bosque/flor_descanso", Vector3(3.6, 0, 7.2), 0.55, {"sway": 0.15})
	add_interactable(&"descansar", Vector3(3.6, 0, 6.6), "Flor de descanso", {}, {"radius": 2.2})
	add_chest(&"bau_vila", Vector3(-11.4, 0, 8.6), {&"gota_nectar": 2}, 10, 40)
	# habitantes
	add_npc(&"ancia", "Anciã Ébano", NPC_DIR + "ancia", &"ancia", Vector3(-6.2, 0, -5.4), {"family": "npc",
		"marker": "missao:sombra_sobre_a_vila==0||missao:sombra_sobre_a_vila==2||missao:sombra_sobre_a_vila==4"})
	var gpos := Vector3(2.6, 0, -12.4) if GameState.get_flag(&"portao_liberado", false) else Vector3(0, 0, -12.6)
	guard = add_npc(&"cabo_sauva", "Cabo Saúva", NPC_DIR + "formiga_guarda", &"cabo_sauva", gpos, {"family": "formiga"})
	add_npc(&"melina", "Melina", NPC_DIR + "abelha", &"melina", Vector3(7.4, 0, 4.6), {"family": "abelha",
		"marker": "missao:resina_para_melina==-1||missao:resina_para_melina==1"})
	add_npc(&"sete_pintas", "Dona Sete-Pintas", NPC_DIR + "joaninha", &"sete_pintas", Vector3(8.0, 0, -2.0),
		{"family": "joaninha", "marker": "missao:pintinha_sumiu==-1||missao:pintinha_sumiu==1"})
	add_npc(&"pintinha_vila", "Pintinha", NPC_DIR + "joaninha_filhote", &"pintinha", Vector3(6.6, 0, -0.8),
		{"family": "joaninha", "visible": "flag:pintinha_salva"})
	add_npc(&"operaria", "Operária", NPC_DIR + "formiga", &"operaria", Vector3(-2, 0, 3), {"family": "formiga",
		"route": [Vector2(-2, 3), Vector2(4, -2), Vector2(2, -8), Vector2(-4, -4)]})
	add_interactable(&"examinar", Vector3(0, 0, -16.4), "Raiz do portão", {"texto":
		"Uma raiz do carvalho velho, curvada como um portal. As formigas entalharam nela as marcas de cada colheita — as últimas três estão riscadas em vermelho."}, {"radius": 1.8})


func _lantern(pos: Vector3) -> void:
	prop("bosque/lanterna", pos, 0.42, {})
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.38)
	l.light_energy = 1.6
	l.omni_range = 5.5
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.position = pos + Vector3(0, 2.1, 0)
	world.add_child(l)


func _build_trail() -> void:
	# arcos de raiz que atravessam a trilha (sensação de túnel) e pedras-marco
	prop("bosque/raiz", Vector3(-1.5, 0, -42.5), 0.9, {"billboard": false, "yaw": 15})
	prop("bosque/raiz", Vector3(3.5, 0, -71.5), 0.85, {"billboard": false, "yaw": -20, "flip": true})
	prop("bosque/pedra_3", Vector3(7.2, 0, -27.5), 0.9, {})
	prop("bosque/pedra_3", Vector3(-9.0, 0, -58.0), 1.1, {"flip": true})
	prop("bosque/teia", Vector3(-10.5, 0, -44.0), 0.9, {"billboard": false, "yaw": 70})
	prop("bosque/teia", Vector3(9.0, 0, -76.5), 0.7, {"billboard": false, "yaw": -60})
	# descanso antes da clareira
	prop("bosque/flor_descanso", Vector3(-3.4, 0, -80.2), 0.55, {"sway": 0.15})
	add_interactable(&"descansar", Vector3(-3.0, 0, -79.6), "Flor de descanso", {}, {"radius": 2.2})
	# penas caídas (sinais da sombra) e resina
	if DialogueLogic.quest_stage(Q) <= 2:
		add_pickup(&"pena_1", Vector3(-1.6, 0.02, -33.0), "bosque/pena", &"pena_caida", "Pena caída", 0.32,
			{"lying": true, "billboard": false, "yaw": 30})
		add_pickup(&"pena_2", Vector3(-7.2, 0.02, -50.2), "bosque/pena", &"pena_caida", "Pena caída", 0.3,
			{"lying": true, "billboard": false, "yaw": -50})
		add_pickup(&"pena_3", Vector3(2.8, 0.02, -73.4), "bosque/pena", &"pena_caida", "Pena caída", 0.34,
			{"lying": true, "billboard": false, "yaw": 110})
	add_pickup(&"resina_1", Vector3(5.6, 0, -21.2), "bosque/gota_resina", &"gota_resina", "Gota de resina", 0.7)
	add_pickup(&"resina_2", Vector3(-7.6, 0, -43.6), "bosque/gota_resina", &"gota_resina", "Gota de resina", 0.7)
	add_pickup(&"resina_3", Vector3(7.2, 0, -57.6), "bosque/gota_resina", &"gota_resina", "Gota de resina", 0.7)
	add_chest(&"bau_sombra", Vector3(-9.6, 0, -49.6), {&"polen_dourado": 2, &"lamina_de_obsidiana": 1}, 0, -30)
	add_interactable(&"examinar", Vector3(-1.0, 0, -58.5), "Marcas no chão", {"texto":
		"Sulcos fundos na terra, três dedos para a frente e um para trás. Cada risco é mais largo que o corpo de Tarumã."}, {"radius": 1.8})
	# cogumelos luminosos nas Raízes Sombrias, com luz própria
	for p in [Vector3(-10.0, 0, -45.5), Vector3(-1.2, 0, -51.5), Vector3(-9.0, 0, -52.0), Vector3(0.5, 0, -44.0), Vector3(-11.5, 0, -48.5)]:
		prop("bosque/cogumelo_luz", p, rng.randf_range(0.55, 0.85), {})
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 1.0, 0.85)
		l.light_energy = 1.1
		l.omni_range = 4.0
		l.position = p + Vector3(0, 0.9, 0)
		world.add_child(l)


func _build_secrets() -> void:
	# A: casca solta (Investida do besouro) esconde um baú e resina
	add_obstacle(&"casca_quebrada", &"quebrar", &"quebrar", Vector3(-4.6, 0, -30.8), "bosque/casca", 0.62, 1.8, "Casca solta")
	add_chest(&"bau_casca", Vector3(-11.6, 0, -32.6), {&"elitros_de_ambar": 1}, 30, 20)
	add_pickup(&"resina_4", Vector3(-10.2, 0, -29.6), "bosque/gota_resina", &"gota_resina", "Gota de resina", 0.7)
	prop("bosque/cogumelo_luz", Vector3(-12.6, 0, -30.2), 0.6, {})
	# B: capinzal (Lâmina da louva-a-deus) esconde Pintinha
	add_obstacle(&"capinzal_cortado", &"cortar", &"cortar", Vector3(4.4, 0, -38.6), "bosque/capinzal", 0.62, 1.8, "Capinzal fechado")
	add_npc(&"pintinha", "Pintinha", NPC_DIR + "joaninha_filhote", &"pintinha", Vector3(10.6, 0, -40.6),
		{"family": "joaninha", "visible": "!flag:pintinha_salva", "marker": "!flag:pintinha_salva"})
	prop("bosque/flor", Vector3(12.6, 0, -42.0), 0.45, {"sway": 0.2})
	# C: poça de orvalho (Planar da borboleta) — recanto do outro lado
	var poca := Scenery.dew_drop(world, Vector3(9.9, -0.05, -62.0), 2.0)
	poca.scale = Vector3(1.0, 0.12, 1.25)
	add_interactable(&"planar", Vector3(6.6, 0, -62.0), "Poça de orvalho", {"caminho": [Vector2(9.0, -62.4), Vector2(12.8, -62.0)]},
		{"ability": &"planar", "radius": 1.9})
	add_interactable(&"planar", Vector3(12.6, 0, -62.0), "Voltar planando", {"caminho": [Vector2(10.0, -61.6), Vector2(6.0, -62.0)]},
		{"ability": &"planar", "radius": 1.6})
	add_chest(&"bau_orvalho", Vector3(15.2, 0, -63.2), {&"amuleto_orvalho": 1, &"orvalho_puro": 2}, 0, -40)
	prop("bosque/flor_amarela", Vector3(16.0, 0, -60.6), 0.5, {"sway": 0.2})


func _build_clearing() -> void:
	prop("bosque/pena", Vector3(-6.5, 0.03, -100.0), 0.9, {"lying": true, "billboard": false, "yaw": -25})
	prop("bosque/pena", Vector3(5.5, 0.03, -93.0), 0.7, {"lying": true, "billboard": false, "yaw": 140})
	prop("bosque/pena", Vector3(1.0, 0.03, -105.0), 0.6, {"lying": true, "billboard": false, "yaw": 70})
	prop("bosque/pedra_3", Vector3(9.5, 0, -103.0), 1.4, {})
	prop("bosque/pedra_1", Vector3(-10.5, 0, -92.0), 1.2, {})
	add_interactable(&"examinar", Vector3(-6.0, 0, -97.5), "Pena gigante", {"texto":
		"Uma pena inteira, marrom com a ponta clara. Daria para construir um telhado para a vila toda com ela — se alguém tivesse coragem de chegar perto do dono."}, {"radius": 2.5})
	# sementes espalhadas (a colheita abandonada)
	for i in 10:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.0, 9.0)
		prop("bosque/gota_resina" if i % 4 == 0 else "bosque/pedra_2", Vector3(cos(a) * r, 0, -97 + sin(a) * r),
			rng.randf_range(0.18, 0.3), {"variation": Color(0.9, 0.75, 0.5, 0.35)})
	# gatilhos: chegada cedo demais / confronto
	add_trigger("clareira_cedo", Vector2(0, -85.5), 2.6, _clearing_too_early, "missao:sombra_sobre_a_vila<3")
	add_trigger("chefe", Vector2(0, -90.5), 3.2, _clearing_boss, "missao:sombra_sobre_a_vila==3&&!flag:devorador_expulso")


func _build_vegetation() -> void:
	var g: float = Settings.profile().get("grass", 1.0)
	scatter_band(EDGE, int(170 * g), 0.15, 2.4, 1.3)
	scatter_band(TALL, int(260 * g), 2.4, 9.0, 1.7)
	scatter_band(TALL, int(130 * g), 9.0, 22.0, 2.6)
	scatter_inside(LEAVES, int(46 * g), 2.4)


## Espalha props numa faixa de distância fora da área caminhável (bordas, paredes de capim, fundo).
func scatter_band(kinds: Array, count: int, min_out: float, max_out: float, min_dist: float) -> void:
	var area := Rect2(-38, -122, 76, 146)
	var placed: Array = []
	var total := 0.0
	for k in kinds:
		total += float(k[1])
	var tries := 0
	while placed.size() < count and tries < count * 40:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var d := walk.distance_outside(p)
		if d < min_out or d > max_out:
			continue
		var ok := true
		for q in placed:
			if p.distance_squared_to(q) < min_dist * min_dist:
				ok = false
				break
		if not ok:
			continue
		var chosen: Array = _pick(kinds, total)
		var opts: Dictionary = (chosen[4] as Dictionary).duplicate()
		opts["flip"] = rng.randf() < 0.5
		opts["variation"] = Color(rng.randf_range(0.85, 1.05), rng.randf_range(0.85, 1.0), rng.randf_range(0.75, 0.95), rng.randf_range(0.0, 0.18))
		# mais perto da trilha = menor; mais longe = maior (profundidade)
		var s := rng.randf_range(chosen[2], chosen[3]) * lerpf(0.9, 1.15, clampf((d - min_out) / maxf(0.1, max_out - min_out), 0.0, 1.0))
		prop(chosen[0], Vector3(p.x, 0, p.y), s, opts)
		placed.append(p)


func scatter_inside(kinds: Array, count: int, min_dist: float) -> void:
	var area := Rect2(-16, -110, 32, 124)
	var placed: Array = []
	var total := 0.0
	for k in kinds:
		total += float(k[1])
	var tries := 0
	while placed.size() < count and tries < count * 30:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if walk.distance_outside(p) > 0.5 or p.length() < 9.0:
			continue
		var ok := true
		for q in placed:
			if p.distance_squared_to(q) < min_dist * min_dist:
				ok = false
				break
		if not ok:
			continue
		var chosen: Array = _pick(kinds, total)
		var opts: Dictionary = (chosen[4] as Dictionary).duplicate()
		opts["yaw"] = rng.randf_range(0, 360)
		opts["variation"] = Color(1.0, rng.randf_range(0.85, 1.0), rng.randf_range(0.7, 0.9), rng.randf_range(0.0, 0.2))
		prop(chosen[0], Vector3(p.x, 0.02 + placed.size() * 0.0004, p.y), rng.randf_range(chosen[2], chosen[3]), opts)
		placed.append(p)


func _pick(kinds: Array, total: float) -> Array:
	var pick := rng.randf() * total
	for k in kinds:
		pick -= float(k[1])
		if pick <= 0.0:
			return k
	return kinds[0]


func _build_air() -> void:
	var shafts := [Vector3(-4, 15, -4), Vector3(6, 15, -20), Vector3(-6, 15, -34), Vector3(4, 15, -58),
		Vector3(-2, 15, -70), Vector3(-5, 16, -96), Vector3(4, 16, -101), Vector3(0, 16, -92)]
	for p in shafts:
		Scenery.light_shaft(world, p, 18.0, rng.randf_range(1.8, 3.4), rng.randf_range(18.0, 30.0),
			rng.randf_range(-20, 20), rng.randf_range(0.16, 0.3))
	Scenery.ambient_particles(world, "polen", Vector3(0, 3.0, 0), Vector3(12, 3, 12), 0.7)
	Scenery.ambient_particles(world, "polen", Vector3(0, 3.0, -30), Vector3(10, 3, 18), 0.6)
	Scenery.ambient_particles(world, "esporos", Vector3(-5, 2.5, -47), Vector3(8, 2.5, 8), 1.0)
	Scenery.ambient_particles(world, "polen", Vector3(2, 3.0, -68), Vector3(10, 3, 14), 0.6)
	Scenery.ambient_particles(world, "penas", Vector3(0, 6.0, -97), Vector3(11, 4, 11), 0.12)
	Scenery.ambient_particles(world, "poeira", Vector3(0, 1.5, -97), Vector3(10, 1.5, 10), 0.3)
	for p in [Vector3(8.5, 0, -24.5), Vector3(-9.5, 0, -38.0), Vector3(11.5, 0, -64.5), Vector3(-7.5, 0, -88.0)]:
		Scenery.dew_drop(world, p, rng.randf_range(0.4, 0.7))


func _build_enemies() -> void:
	spawn_enemy(&"tesourinhas_fresta", &"tesourinha", &"enc_tesourinhas", Vector3(4.0, 0, -25.0),
		[Vector2(1.2, -22.6), Vector2(6.0, -26.0), Vector2(3.0, -27.5)], {"leash": 8.0})
	spawn_enemy(&"mosca_trilha", &"mosca_ladra", &"enc_mosca", Vector3(-1.0, 0, -40.0),
		[Vector2(-3.4, -41.5), Vector2(1.0, -37.6), Vector2(-2.2, -35.4)], {"leash": 10.0})
	spawn_enemy(&"percevejo_sombra", &"percevejo", &"enc_percevejo", Vector3(-6.0, 0, -48.5),
		[Vector2(-7.5, -45.5), Vector2(-3.8, -50.0)], {"leash": 7.0})
	spawn_enemy(&"emboscada_raiz", &"tesourinha", &"enc_emboscada", Vector3(5.6, 0, -68.6), [], {"ambush": true})


func _build_zones() -> void:
	add_zone("vila", "Vila do Toco", "sob o carvalho caído", &"bosque_ambar_vila", &"vila", &"vila", Vector2(0, 0), 15.0)
	add_zone("sombra", "Raízes Sombrias", "onde a luz não desce", &"bosque_ambar_sombra", &"perigo", &"sombra", Vector2(-5, -47), 8.5)
	add_zone("clareira", "Clareira do Sabiá", "a colheita abandonada", &"clareira_devorador", &"perigo", &"clareira", Vector2(0, -96), 13.5)
	add_zone("bolsao", "Recanto escondido", "", &"bosque_ambar", &"exploracao", &"bosque", Vector2(14, -62), 3.5)
	add_zone("trilha", "Trilha das Raízes", "Bosque Âmbar", &"bosque_ambar", &"exploracao", &"bosque", Vector2(0, -50), 999.0)


# ------------------------------------------------------------------ eventos
func _after_ready() -> void:
	if GameState.get_flag(&"devorador_expulso", false) and not GameState.get_flag(&"pos_chefe_visto", false):
		GameState.set_flag(&"pos_chefe_visto", true)
		await get_tree().create_timer(0.8).timeout
		await run_dialogue(&"clareira_pos", {}, player.global_position + Vector3(0, 0, -4))
		return
	if not GameState.get_flag(&"intro_vista", false):
		await get_tree().create_timer(1.2).timeout
		await run_dialogue(&"intro", {})


func _on_flag(flag: StringName, value: Variant) -> void:
	if flag == &"portao_liberado" and value:
		walk.remove_blocker(&"guarda")
		if guard:
			var tw := guard.create_tween()
			guard.rig.play("walk", 0.1)
			tw.tween_property(guard, "position", Vector3(2.6, 0, -12.4), 1.4)
			tw.tween_callback(func(): guard.rig.play("idle", 0.2))


func _check_quests() -> void:
	if GameState.quest_stage(Q) == 1 and GameState.count_item(&"pena_caida") >= 3:
		GameState.advance_quest(Q, 2)
	if GameState.quest_stage(&"resina_para_melina") == 0 and GameState.count_item(&"gota_resina") >= 3:
		GameState.advance_quest(&"resina_para_melina", 1)
	if DialogueLogic.quest_stage(Q) >= 3:
		walk.remove_blocker(&"clareira")


func _on_pickup(_it: Interactable) -> void:
	_check_quests()


func _clearing_too_early() -> void:
	await run_dialogue(&"clareira_cedo", {})
	await player.scripted_move(PackedVector3Array([Vector3(0.3, 0, -82.5)]), 0.8)


func _clearing_boss() -> void:
	await run_dialogue(&"clareira", {}, Vector3(0, 0, -96))


func _on_event(event_name: String, _it: Interactable = null) -> void:
	if event_name == "chefe":
		_boss_cinematic()


func _boss_cinematic() -> void:
	busy = true
	player.control_enabled = false
	hud.set_hud_visible(false)
	# a sombra do pássaro varre o chão; a câmera olha para o alto
	_shadow_decal = _make_bird_shadow()
	_shadow_decal.position = Vector3(-40, 0.08, -110)
	camera.focus(player.global_position + Vector3(2.5, 1.2, 4.5), Vector3(0, 6.0, -100), 1.2)
	AudioDirector.play_sfx(&"vento_asas", 0.0)
	var tw := create_tween()
	tw.tween_property(_shadow_decal, "position", Vector3(30, 0.08, -86), 2.2).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.0).timeout
	AudioDirector.play_sfx(&"grito", 2.0)
	camera.shake(0.35, 0.9)
	await tw.finished
	_shadow_decal.queue_free()
	camera.release(0.3)
	start_encounter(&"enc_devorador", {}, &"devorador", Vector3.INF,
		"flag:devorador_expulso;missao:etapa:sombra_sobre_a_vila:4")


func _make_bird_shadow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(26, 13)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.02, 0.03, 0.62))
	g.set_color(1, Color(0.05, 0.02, 0.03, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation_degrees.y = -25
	world.add_child(mi)
	return mi


func _on_battle_won(field_id: StringName, _encounter: StringName) -> void:
	if field_id == &"devorador":
		GameState.location["position"] = [0.0, 0.0, -93.0]
