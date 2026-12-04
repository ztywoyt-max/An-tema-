class_name DialogueBox
extends Control
## Caixa de diálogo: retrato em medalhão, nome, texto com máquina de escrever e escolhas.
## Lê o formato JSON de resources/dialogues (ver docs/DIALOGOS.md) e executa condições/ações
## através de DialogueLogic. Funciona com teclado, controle, mouse e toque.

signal finished(out: Dictionary)

const CHARS_PER_SEC := 48.0

var dialog: Dictionary = {}
var npc_id: StringName
var default_speaker: Dictionary = {}
var out: Dictionary = {}
var _node: Dictionary = {}
var _lines: Array = []
var _line_i: int = 0
var _typing: bool = false
var _chars: float = 0.0
var _total: int = 0
var _options_shown: bool = false
var _t: float = 0.0
var _cooldown: float = 0.0

var _panel: PanelContainer
var _portrait: Medallion
var _name: Label
var _text: RichTextLabel
var _arrow: Label
var _options: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.panel("resina", 20))
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -560
	_panel.offset_right = 560
	_panel.offset_top = -214
	_panel.offset_bottom = -24
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_panel.add_child(row)
	_portrait = Medallion.new()
	_portrait.custom_minimum_size = Vector2(150, 150)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	_name = UIKit.label("", 30, "title", UIKit.AMBER_LIGHT)
	col.add_child(_name)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = false
	_text.scroll_active = false
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("normal_font", UIKit.font(UIKit.FONT_SERIF))
	_text.add_theme_font_override("italics_font", UIKit.font(UIKit.FONT_ITALIC))
	_text.add_theme_font_override("bold_font", UIKit.font(UIKit.FONT_TEXT_BOLD))
	_text.add_theme_font_size_override("normal_font_size", 27)
	_text.add_theme_font_size_override("italics_font_size", 27)
	_text.add_theme_font_size_override("bold_font_size", 26)
	_text.add_theme_color_override("default_color", UIKit.INK)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_text)
	_arrow = UIKit.label("▼", 22, "bold", UIKit.AMBER)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arrow)
	_options = VBoxContainer.new()
	_options.anchor_left = 0.5
	_options.anchor_right = 0.5
	_options.anchor_top = 1.0
	_options.anchor_bottom = 1.0
	_options.offset_left = 120
	_options.offset_right = 540
	_options.offset_bottom = -232
	_options.offset_top = -232
	_options.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_options.alignment = BoxContainer.ALIGNMENT_END
	_options.add_theme_constant_override("separation", 8)
	add_child(_options)


func is_open() -> bool:
	return visible


## Abre o diálogo `id` (nome do arquivo JSON). `speaker`: {"nome", "rig"} padrão do NPC.
func open(id: StringName, speaker: Dictionary = {}) -> bool:
	dialog = DB.dialogues.get(id, {})
	if dialog.is_empty():
		push_warning("Diálogo inexistente: %s" % id)
		return false
	npc_id = id
	default_speaker = speaker
	out = {}
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	Events.dialogue_started.emit(id)
	_goto(DialogueLogic.start_node(dialog))
	return true


func _goto(node_id: String) -> void:
	_clear_options()
	if node_id == "" or node_id == "fim" or not dialog.get("nos", {}).has(node_id):
		_close()
		return
	_node = dialog["nos"][node_id]
	if _node.has("missao") and GameState.quest_stage(StringName(_node["missao"])) < 0 and not GameState.quest_done(StringName(_node["missao"])):
		GameState.start_quest(StringName(_node["missao"]))
	if _node.has("acao"):
		out.merge(DialogueLogic.run_actions(_node["acao"]), true)
	var f = _node.get("fala", "")
	_lines = f if f is Array else [f]
	_line_i = 0
	_set_speaker(String(_node.get("quem", "")))
	_show_line()


func _set_speaker(who: String) -> void:
	var nome := String(default_speaker.get("nome", ""))
	var rig := String(default_speaker.get("rig", ""))
	if who == "lider":
		var m := GameState.leader()
		if m:
			nome = m.display_name
			rig = m.species().rig_costas
	elif who == "narrador":
		nome = ""
		rig = ""
	elif who != "":
		var sp: Dictionary = dialog.get("falantes", {}).get(who, {})
		if not sp.is_empty():
			nome = String(sp.get("nome", nome))
			rig = String(sp.get("rig", rig))
	_name.text = nome
	_name.visible = nome != ""
	_portrait.visible = rig != ""
	if rig != "":
		_portrait.texture = UIKit.portrait(rig)
	_text.add_theme_color_override("default_color", UIKit.INK if who != "narrador" else UIKit.INK_DIM)


func _show_line() -> void:
	var raw := DialogueLogic.format_text(String(_lines[_line_i]))
	if String(_node.get("quem", "")) == "narrador":
		raw = "[i]" + raw + "[/i]"
	_text.text = raw
	_total = _text.get_total_character_count()
	_chars = 0.0
	_text.visible_characters = 0
	_typing = true
	_arrow.visible = false
	_cooldown = 0.12
	AudioDirector.play_sfx(&"fala", -12.0, 0.1)


func _finish_line() -> void:
	_typing = false
	_text.visible_characters = -1
	if _line_i >= _lines.size() - 1 and _visible_options().size() > 0:
		_show_options()
	else:
		_arrow.visible = true


func _visible_options() -> Array:
	var res: Array = []
	for o in _node.get("opcoes", []):
		if DialogueLogic.check(String(o.get("cond", ""))):
			res.append(o)
	return res


func _show_options() -> void:
	_options_shown = true
	var first: Button = null
	for o in _visible_options():
		var b := Button.new()
		b.text = DialogueLogic.format_text(String(o.get("texto", "...")))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UIKit.style_button(b, 23)
		b.custom_minimum_size = Vector2(420, 50)
		b.pressed.connect(_choose.bind(o))
		_options.add_child(b)
		if first == null:
			first = b
	if first:
		first.grab_focus()


func _clear_options() -> void:
	_options_shown = false
	for c in _options.get_children():
		c.queue_free()


func _choose(o: Dictionary) -> void:
	AudioDirector.play_sfx(&"ui_confirmar", -6.0)
	if o.has("acao"):
		out.merge(DialogueLogic.run_actions(o["acao"]), true)
	_goto(String(o.get("ir", "fim")))


func _advance() -> void:
	if _cooldown > 0.0:
		return
	if _typing:
		_finish_line()
		return
	if _options_shown:
		return
	if _line_i < _lines.size() - 1:
		_line_i += 1
		_show_line()
		return
	_goto(String(_node.get("ir", "fim")))


func _close() -> void:
	visible = false
	_clear_options()
	Events.dialogue_finished.emit(npc_id)
	finished.emit(out)


func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("confirmar") or event.is_action_pressed("interagir"):
		if not _options_shown:
			_advance()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	if _typing:
		_chars += delta * CHARS_PER_SEC * Settings.text_speed
		_text.visible_characters = int(_chars)
		if int(_chars) >= _total:
			_finish_line()
	_arrow.position = _panel.position + Vector2(_panel.size.x - 46, _panel.size.y - 44 + sin(_t * 5.0) * 4.0)
