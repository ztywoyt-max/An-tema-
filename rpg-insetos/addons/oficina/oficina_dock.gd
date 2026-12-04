@tool
extends ScrollContainer
## Painel da Oficina. Tudo aqui roda processos reais (Godot sem janela ou Python) ou abre
## cenas do jogo com argumentos de desenvolvimento (ver scripts/core/dev.gd e scripts/world/region.gd).

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const REGION_SCENE := "res://scenes/world/bosque_ambar.tscn"
const ENCOUNTER_DIR := "res://resources/data/encounters"
const QUESTS := ["", "sombra_sobre_a_vila:0", "sombra_sobre_a_vila:1", "sombra_sobre_a_vila:2",
	"sombra_sobre_a_vila:3", "sombra_sobre_a_vila:4"]
## Pontos de interesse do Bosque Âmbar (x, z, direção em graus).
const POINTS := {
	"Vila do Toco (início)": "0,6,0",
	"Salão da Anciã": "-6,-2,30",
	"Portão de raízes": "0,-9,0",
	"Trilha das Raízes": "0,-28,0",
	"Raízes Sombrias": "-4,-44,20",
	"Recanto escondido": "14,-62,90",
	"Entrada da Clareira": "0,-80,0",
}

var _enc: OptionButton
var _auto: CheckBox
var _point: OptionButton
var _quest: OptionButton
var _skip_intro: CheckBox
var _profile: OptionButton
var _capture: CheckBox
var _log: TextEdit
var _status: Label
var _thread: Thread


func _init() -> void:
	custom_minimum_size = Vector2(260, 300)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	_section(v, "Testar batalha")
	_enc = OptionButton.new()
	for f in _list(ENCOUNTER_DIR, ".tres"):
		_enc.add_item(f.get_basename())
	v.add_child(_enc)
	_auto = CheckBox.new()
	_auto.text = "Heróis automáticos (observar)"
	v.add_child(_auto)
	_button(v, "Abrir batalha", _play_battle)

	_section(v, "Testar região")
	_point = OptionButton.new()
	for k in POINTS:
		_point.add_item(k)
	v.add_child(_point)
	_quest = OptionButton.new()
	for q in QUESTS:
		_quest.add_item("(estado da partida nova)" if q == "" else q)
	v.add_child(_quest)
	_skip_intro = CheckBox.new()
	_skip_intro.text = "Pular introdução"
	_skip_intro.button_pressed = true
	v.add_child(_skip_intro)
	_button(v, "Abrir região", _play_region)

	_section(v, "Opções de execução")
	_profile = OptionButton.new()
	for p in ["Gráficos: baixo", "Gráficos: médio", "Gráficos: alto"]:
		_profile.add_item(p)
	_profile.select(2)
	v.add_child(_profile)
	_capture = CheckBox.new()
	_capture.text = "Salvar capturas a cada 3 s (user://capturas)"
	v.add_child(_capture)

	_section(v, "Verificações")
	_button(v, "Rodar testes automáticos", func(): _run_godot(["res://tests/test_runner.tscn"], "Testes"))
	_button(v, "Verificar todos os scripts", func(): _run_godot(["res://tools/godot/verificar.tscn"], "Verificação"))
	_button(v, "Simular balanceamento", func(): _run_godot(["res://tools/godot/simular_balanceamento.tscn"], "Balanceamento"))

	_section(v, "Gerar conteúdo procedural (Python)")
	_button(v, "Regenerar diálogos", func(): _run_python(["tools/dialogos/gerar_dialogos.py"], "Diálogos"))
	_button(v, "Regenerar efeitos sonoros", func(): _run_python(["tools/audio/sintetizar.py", "sfx"], "Efeitos"))
	_button(v, "Regenerar ambiências e música", func(): _run_python(["tools/audio/sintetizar.py", "amb"], "Ambiências", ["tools/audio/sintetizar.py", "musica"]))
	_button(v, "Regenerar arte (lento)", func(): _run_python(["tools/art/build_all.py"], "Arte"))

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	_log = TextEdit.new()
	_log.editable = false
	_log.custom_minimum_size = Vector2(0, 220)
	_log.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(_log)


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


func _section(v: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	v.add_child(HSeparator.new())
	v.add_child(l)


func _button(v: VBoxContainer, text: String, fn: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(fn)
	v.add_child(b)


func _list(dir: String, ext: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(f)
	out.sort()
	return out


func _common_args() -> PackedStringArray:
	var a := PackedStringArray(["--perfil=%d" % _profile.selected])
	if _capture.button_pressed:
		a.append("--capturar=%s,3" % ProjectSettings.globalize_path("user://capturas"))
	return a


func _play(scene: String, args: PackedStringArray) -> void:
	# argumentos depois de "--" chegam ao jogo em OS.get_cmdline_user_args()
	ProjectSettings.set_setting("editor/run/main_run_args", "-- " + " ".join(args))
	EditorInterface.play_custom_scene(scene)
	_status.text = "Rodando %s %s" % [scene.get_file(), " ".join(args)]


func _play_battle() -> void:
	if _enc.selected < 0:
		return
	var a := _common_args()
	a.append("--encontro=" + _enc.get_item_text(_enc.selected))
	if _auto.button_pressed:
		a.append("--auto")
	_play(BATTLE_SCENE, a)


func _play_region() -> void:
	var a := _common_args()
	a.append("--pos=" + String(POINTS[_point.get_item_text(_point.selected)]))
	var q: String = QUESTS[_quest.selected]
	if q != "":
		a.append("--etapa=" + q)
	if _skip_intro.button_pressed:
		a.append("--sem-intro")
	_play(REGION_SCENE, a)


func _run_godot(args: Array, label: String) -> void:
	var full := ["--headless", "--path", ProjectSettings.globalize_path("res://")] + args
	_run(OS.get_executable_path(), [full], label)


func _run_python(args: Array, label: String, then: Array = []) -> void:
	var py := "python" if OS.get_name() == "Windows" else "python3"
	var root := ProjectSettings.globalize_path("res://")
	var calls := [_abs(args, root)]
	if not then.is_empty():
		calls.append(_abs(then, root))
	_run(py, calls, label, true)


func _abs(args: Array, root: String) -> Array:
	var out := args.duplicate()
	out[0] = root.path_join(String(args[0]))
	return out


func _run(exe: String, calls: Array, label: String, reimport: bool = false) -> void:
	if _thread and _thread.is_alive():
		_status.text = "Aguarde: outra tarefa ainda está rodando."
		return
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_status.text = "%s: rodando..." % label
	_log.text = ""
	_thread = Thread.new()
	_thread.start(func():
		var all := ""
		var code := 0
		for c in calls:
			var out: Array = []
			code = OS.execute(exe, PackedStringArray(c), out, true)
			all += "\n".join(out)
			if code != 0:
				break
		call_deferred("_done", label, code, all, reimport))


func _done(label: String, code: int, text: String, reimport: bool) -> void:
	_thread.wait_to_finish()
	_log.text = text.strip_edges()
	_log.scroll_vertical = _log.get_line_count()
	_status.text = "%s: %s" % [label, "concluído" if code == 0 else "falhou (código %d)" % code]
	if reimport and code == 0:
		EditorInterface.get_resource_filesystem().scan()
