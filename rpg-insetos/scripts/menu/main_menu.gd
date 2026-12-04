extends Node3D
## Menu principal: diorama pintado ao vivo (Clareira do Sabiá ao entardecer) com os três heróis de costas
## olhando o horizonte, câmera em deriva lenta, pólen e raios de luz; título e opções à esquerda.

var arena: BattleArena
var cam: Camera3D
var _t: float = 0.0
var _ui: CanvasLayer
var _buttons: VBoxContainer
var _title: Label
var _sub: Label
var _heroes: Array = []
var _bird_t: float = 6.0
var _shadow: MeshInstance3D


func _ready() -> void:
	get_tree().paused = false
	arena = BattleArena.new()
	add_child(arena)
	arena.build(&"clareira")
	cam = Camera3D.new()
	cam.fov = 46.0
	add_child(cam)
	cam.make_current()
	var xs := [-1.3, 0.0, 1.25]
	var ids := [&"louva_deus", &"besouro", &"borboleta"]
	for i in 3:
		var sp: SpeciesData = DB.species.get(ids[i])
		if sp == null:
			continue
		var r := PaintedRig3D.new()
		r.family = sp.familia_anim
		r.scale_mult = sp.escala
		r.rig_dir = sp.rig_costas
		r.position = Vector3(xs[i], 0, 1.2 + absf(xs[i]) * 0.25)
		add_child(r)
		_heroes.append(r)
	_build_ui()
	Settings.apply_graphics(get_viewport())
	AudioDirector.set_state(&"menu", 2.0)
	AudioDirector.play_ambience(&"clareira", 2.0)
	_update_camera(0.0)


func _process(delta: float) -> void:
	_t += delta
	_update_camera(delta)
	# de tempos em tempos, a sombra de um pássaro cruza a clareira
	_bird_t -= delta
	if _bird_t <= 0.0:
		_bird_t = randf_range(16.0, 26.0)
		_bird_pass()


func _update_camera(_d: float) -> void:
	var a := sin(_t * 0.07) * 0.22
	# heróis no terço direito do quadro, livres da coluna de opções à esquerda
	var pos := Vector3(sin(a) * 3.6 + 0.2, 1.25 + sin(_t * 0.11) * 0.12, 6.8 + cos(a) * 0.4)
	cam.global_position = pos
	cam.look_at(Vector3(-3.7 + sin(_t * 0.05) * 0.5, 2.6, -14.0), Vector3.UP)


func _bird_pass() -> void:
	if _shadow == null:
		_shadow = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(22, 11)
		q.orientation = PlaneMesh.FACE_Y
		_shadow.mesh = q
		var g := Gradient.new()
		g.set_color(0, Color(0.05, 0.02, 0.03, 0.45))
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
		_shadow.material_override = m
		add_child(_shadow)
	_shadow.position = Vector3(-35, 0.06, -20)
	var tw := create_tween()
	tw.tween_property(_shadow, "position", Vector3(35, 0.06, 0), 3.2)
	AudioDirector.play_sfx(&"vento_asas", -10.0)
	for h in _heroes:
		(h as PaintedRig3D).play_once("defend", 0.2, 1.0, "idle")


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(root)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.06, 0.03, 0.01, 0.82))
	g.set_color(1, Color(0.06, 0.03, 0.01, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_bottom = 1.0
	shade.offset_right = 760
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var col := VBoxContainer.new()
	col.position = Vector2(84, 60)
	col.add_theme_constant_override("separation", 8)
	root.add_child(col)
	_title = UIKit.outline_label(UIKit.label("Sob a Relva", 76, "title", UIKit.AMBER_LIGHT), 12)
	col.add_child(_title)
	_sub = UIKit.outline_label(UIKit.label("onde uma folha é um telhado e o céu tem fome", 24, "italic", UIKit.INK), 6)
	col.add_child(_sub)
	var tag := UIKit.label("título provisório · fatia vertical 0.1 — Bosque Âmbar", 17, "text", UIKit.INK_DIM)
	col.add_child(tag)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 26)
	col.add_child(sp)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	col.add_child(_buttons)
	if SaveSystem.any_save():
		_add_button("Continuar", _continue)
	_add_button("Novo jogo", _new_game)
	_add_button("Carregar", _load)
	_add_button("Configurações", func(): root.add_child(SettingsPanel.new()))
	_add_button("Créditos", func(): root.add_child(CreditsPanel.new()))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_add_button("Sair", func(): get_tree().quit())
	(_buttons.get_child(0) as Button).grab_focus()
	var ver := UIKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0"), 16, "text", UIKit.INK_DIM)
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -120
	ver.offset_top = -40
	root.add_child(ver)
	# entrada animada
	col.modulate.a = 0.0
	col.position.x = 40
	var tw := create_tween().set_parallel()
	tw.tween_property(col, "modulate:a", 1.0, 1.6).set_delay(0.4)
	tw.tween_property(col, "position:x", 84.0, 1.8).set_delay(0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _add_button(text: String, fn: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UIKit.style_button(b, 24)
	b.custom_minimum_size = Vector2(320, 48)
	b.pressed.connect(func():
		AudioDirector.play_sfx(&"ui_confirmar", -4.0)
		fn.call())
	b.focus_entered.connect(func(): AudioDirector.play_sfx(&"ui_mover", -12.0))
	_buttons.add_child(b)


func _continue() -> void:
	var slot := SaveSystem.latest_slot()
	if slot >= 0 and SaveSystem.load_game(slot):
		_ir_para_o_mundo()


func _new_game() -> void:
	if SaveSystem.any_save():
		var c := ConfirmPanel.new()
		c.question = "Começar uma nova jornada? Seus salvamentos continuam guardados nos espaços."
		c.yes_text = "Começar"
		c.no_text = "Voltar"
		_ui.get_child(0).add_child(c)
		if not await c.answered:
			return
	GameState.new_game()
	_ir_para_o_mundo()


func _load() -> void:
	var p := SaveSlotsPanel.new()
	p.mode = SaveSlotsPanel.Mode.CARREGAR
	p.loaded.connect(func(_s): _ir_para_o_mundo())
	_ui.get_child(0).add_child(p)


## (Não se chama "_enter_world": o Godot 4.7 trata esse nome como método virtual de Node3D
## e o chamaria sozinho ao entrar na árvore.)
func _ir_para_o_mundo() -> void:
	var scene: String = GameState.location.get("scene", "res://scenes/world/bosque_ambar.tscn")
	if not ResourceLoader.exists(scene):
		scene = "res://scenes/world/bosque_ambar.tscn"
	SceneRouter.goto(scene, {}, 0, 0.9)
