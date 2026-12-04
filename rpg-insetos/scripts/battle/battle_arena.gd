class_name BattleArena
extends Node3D
## Palco da batalha frontal. Monta as camadas de profundidade (horizonte pintado, fundo de capim,
## plano médio, superfície jogável, primeiro plano que vaza do quadro), luz, névoa e vida no ar.
## Layout: heróis em z≈0 de costas para a câmera; inimigos em z≈-6; chefe em z≈-11.5.

const ARENAS := {
	"trilha": {
		"atmo": &"bosque_ambar", "fundo": "bosque/fundo_mata", "seed": 101, "base": "serapilheira",
		"paths": [[Vector2(-1.5, 12), Vector2(0.5, 2), Vector2(-0.5, -6), Vector2(1.5, -16), Vector2(0, -30)]],
		"path_width": 5.0, "moss": 0.4, "shafts": 4, "dew": 3,
	},
	"sombra": {
		"atmo": &"bosque_ambar_sombra", "fundo": "bosque/fundo_sombra", "seed": 202, "base": "serapilheira",
		"paths": [[Vector2(2, 12), Vector2(0, 0), Vector2(-2, -12), Vector2(-1, -30)]],
		"path_width": 3.5, "moss": 0.7, "shafts": 2, "dew": 2, "glow_mushrooms": true,
	},
	"clareira": {
		"atmo": &"clareira_devorador", "fundo": "bosque/fundo_clareira", "seed": 303, "base": "serapilheira",
		"paths": [[Vector2(0, 12), Vector2(0, -4)]], "path_width": 4.0, "moss": 0.25, "shafts": 5, "dew": 4,
		"open": true, "clearing": {"center": Vector2(0, -7), "radius": 11.0},
	},
}

var cfg: Dictionary
var env: Environment
var sun: DirectionalLight3D
var props_root: Node3D
var rng := RandomNumberGenerator.new()


func build(arena_id: StringName) -> void:
	cfg = ARENAS.get(String(arena_id), ARENAS["trilha"])
	RenderingServer.global_shader_parameter_set(&"prop_near_fade", 0.0)
	rng.seed = int(cfg["seed"])
	var e := Scenery.make_environment(self, cfg["atmo"], 50.0)
	env = e["env"]
	sun = e["sun"]
	props_root = Node3D.new()
	props_root.name = "Cenario"
	add_child(props_root)
	_build_ground()
	_build_backdrop()
	_build_props()
	_build_air()


func _build_ground() -> void:
	var paths: Array = []
	for pts in cfg["paths"]:
		paths.append({"points": PackedVector2Array(pts), "width": cfg["path_width"]})
	var patches: Array = []
	if cfg.has("clearing"):
		patches.append({"center": cfg["clearing"]["center"], "radius": cfg["clearing"]["radius"], "channel": 1, "strength": 0.9})
	patches.append({"center": Vector2(-9, -9), "radius": 4.0, "channel": 2, "strength": 0.7})
	patches.append({"center": Vector2(10, -14), "radius": 5.0, "channel": 0, "strength": 1.0})
	Scenery.ground(self, Rect2(-40, -50, 80, 70), paths, patches, {
		"seed": cfg["seed"], "base": cfg["base"], "moss": cfg["moss"], "tile": 0.15,
		"edge_radius": 34.0, "edge_center": Vector2(0, -8)})


func _build_backdrop() -> void:
	var tex: String = Scenery.ENV_DIR + cfg["fundo"] + ".png"
	Scenery.backdrop(self, tex, Vector3(0, 0, -4), 38.0, 30.0, -120.0, 120.0, 2.0, 0.2, -1.0)


func _build_props() -> void:
	var tall := [
		["bosque/capim_1", 3.0, 0.9, 1.4, {"sway": 0.35}],
		["bosque/capim_2", 3.0, 0.9, 1.4, {"sway": 0.4}],
		["bosque/capim_3", 2.0, 0.9, 1.3, {"sway": 0.3}],
		["bosque/flor", 0.6, 0.9, 1.2, {"sway": 0.25}],
		["bosque/flor_amarela", 0.6, 0.9, 1.2, {"sway": 0.25}],
		["bosque/trevo", 1.0, 0.8, 1.1, {"sway": 0.18}],
	]
	var mid := [
		["bosque/cogumelo_1", 1.0, 0.7, 1.1, {}],
		["bosque/cogumelo_2", 1.2, 0.7, 1.1, {}],
		["bosque/pedra_1", 1.0, 0.8, 1.3, {}],
		["bosque/pedra_2", 1.2, 0.8, 1.3, {}],
		["bosque/capim_2", 1.6, 0.6, 0.9, {"sway": 0.4}],
		["bosque/graveto", 0.5, 0.8, 1.1, {}],
	]
	if cfg.get("glow_mushrooms", false):
		mid.append(["bosque/cogumelo_luz", 2.0, 0.6, 1.0, {}])
	var decals := [
		["bosque/folha_seca_1", 1.0, 0.8, 1.4, {"lying": true, "billboard": false}],
		["bosque/folha_seca_2", 1.0, 0.8, 1.4, {"lying": true, "billboard": false}],
		["bosque/folha_seca_3", 1.0, 0.8, 1.4, {"lying": true, "billboard": false}],
	]
	# zona livre de combate (heróis, inimigos, chefe e trajetos de ataque)
	var fight := Rect2(-6.0, -16.0 if cfg.get("open", false) else -11.0, 12.0, 18.5)
	var cam_lane := Rect2(-3.2, 1.0, 6.4, 12.0)
	var avoid := [fight, cam_lane]

	# fundo: muralha de capim e flores (árvores do mundo inseto)
	var back_z := -24.0 if cfg.get("open", false) else -19.0
	Scenery.scatter(props_root, rng, tall, Rect2(-22, back_z - 8.0, 44, 7.0), 34, avoid, 1.3)
	Scenery.scatter(props_root, rng, tall, Rect2(-26, back_z - 16.0, 52, 8.0), 26, avoid, 2.0)
	# laterais
	Scenery.scatter(props_root, rng, tall, Rect2(-20, -16, 10, 18), 14, avoid, 1.6)
	Scenery.scatter(props_root, rng, tall, Rect2(10, -16, 10, 18), 14, avoid, 1.6)
	Scenery.scatter(props_root, rng, mid, Rect2(-13, -15, 6, 15), 7, avoid, 1.8)
	Scenery.scatter(props_root, rng, mid, Rect2(7, -15, 6, 15), 7, avoid, 1.8)
	# raiz em arco atravessando o fundo, cria uma "porta" natural
	Scenery.prop(props_root, "bosque/raiz", Vector3(-11.0, 0, back_z + 1.0), 1.2, {"flip": false})
	Scenery.prop(props_root, "bosque/pedra_3", Vector3(12.5, 0, back_z + 2.5), 1.3, {})
	# decalques no chão (folhas caídas), mais densos nas bordas
	Scenery.scatter(props_root, rng, decals, Rect2(-18, -22, 36, 26), 22, [Rect2(-4.5, -9.0, 9.0, 10.0)], 2.2)
	# primeiro plano: elementos grandes que vazam do quadro e dão escala
	Scenery.prop(props_root, "bosque/capim_3", Vector3(-5.4, 0, 3.6), 1.5, {"sway": 0.3, "flip": true})
	Scenery.prop(props_root, "bosque/capim_1", Vector3(6.2, 0, 3.2), 1.6, {"sway": 0.35})
	Scenery.prop(props_root, "bosque/cogumelo_2", Vector3(-7.5, 0, 1.0), 1.2, {})
	Scenery.prop(props_root, "bosque/folha_seca_2", Vector3(5.0, 0.03, 2.0), 1.6, {"lying": true, "billboard": false, "yaw": 30})
	if cfg.has("clearing"):
		Scenery.prop(props_root, "bosque/pena", Vector3(-8.5, 0, -10.0), 1.6, {"lying": true, "billboard": false, "yaw": -25})
		Scenery.prop(props_root, "bosque/pena", Vector3(9.0, 0, -5.0), 1.2, {"lying": true, "billboard": false, "yaw": 140})
	# gotas de orvalho (lentes vivas) nas bordas
	for i in int(cfg.get("dew", 2)):
		var side := -1.0 if i % 2 == 0 else 1.0
		Scenery.dew_drop(props_root, Vector3(side * rng.randf_range(7.5, 11.0), 0.0, rng.randf_range(-12.0, -2.0)), rng.randf_range(0.35, 0.7))


func _build_air() -> void:
	for i in int(cfg.get("shafts", 3)):
		var x := lerpf(-14.0, 14.0, (i + 0.5) / float(cfg["shafts"])) + rng.randf_range(-2, 2)
		Scenery.light_shaft(self, Vector3(x, 15.0, rng.randf_range(-22.0, -10.0)), 18.0, rng.randf_range(1.8, 3.4),
			rng.randf_range(18.0, 30.0), rng.randf_range(-10, 10), rng.randf_range(0.18, 0.32))
	var kind := "polen"
	var p: AtmosphereProfile = DB.atmospheres.get(cfg["atmo"])
	if p:
		kind = String(p.particulas)
	Scenery.ambient_particles(self, kind, Vector3(0, 3.0, -8.0), Vector3(16, 3.5, 12), 1.0)
	if cfg.has("clearing"):
		Scenery.ambient_particles(self, "penas", Vector3(0, 6.0, -10.0), Vector3(12, 4, 8), 0.12)
