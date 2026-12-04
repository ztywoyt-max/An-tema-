class_name ExploreHUD
extends CanvasLayer
## Interface da exploração: objetivo da missão, nome da área, aviso de interação, notificações,
## retratos do grupo, seiva, caixa de diálogo e controles de toque (quando houver tela de toque).

var dialogue: DialogueBox
var touch: TouchControls
var _objective_title: Label
var _objective_text: Label
var _objective_box: PanelContainer
var _zone: Label
var _zone_sub: Label
var _prompt_box: PanelContainer
var _prompt_key: Label
var _prompt_text: Label
var _toasts: VBoxContainer
var _party_row: HBoxContainer
var _seiva: Label
var _ability: Label
var _legend: Label
var _root: Control
var _zone_tween: Tween
var prompt_pressed: Callable


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_objective()
	_build_zone()
	_build_prompt()
	_build_toasts()
	_build_party()
	dialogue = DialogueBox.new()
	_root.add_child(dialogue)
	touch = TouchControls.new()
	_root.add_child(touch)
	Events.notify.connect(toast)
	Events.item_gained.connect(_on_item)
	Events.quest_updated.connect(func(_q, _s): refresh_objective())
	Events.quest_completed.connect(_on_quest_done)
	Events.seiva_changed.connect(func(_t): _refresh_seiva())
	Events.party_changed.connect(refresh_party)
	Events.input_mode_changed.connect(func(_m): _refresh_legend())
	refresh_objective()
	refresh_party()
	_refresh_seiva()
	_refresh_legend()


func _build_objective() -> void:
	_objective_box = PanelContainer.new()
	_objective_box.add_theme_stylebox_override("panel", UIKit.panel("resina", 14))
	_objective_box.position = Vector2(24, 22)
	_objective_box.custom_minimum_size = Vector2(380, 0)
	_objective_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_objective_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_objective_box.add_child(v)
	_objective_title = UIKit.label("", 21, "title_med", UIKit.AMBER_LIGHT)
	v.add_child(_objective_title)
	_objective_text = UIKit.label("", 19, "text", UIKit.INK)
	_objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_text.custom_minimum_size = Vector2(360, 0)
	v.add_child(_objective_text)


func _build_zone() -> void:
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.offset_left = -400
	box.offset_right = 400
	box.offset_top = 70
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	_zone = UIKit.outline_label(UIKit.label("", 50, "title", UIKit.AMBER_LIGHT), 10)
	_zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_zone)
	_zone_sub = UIKit.outline_label(UIKit.label("", 24, "italic", UIKit.INK), 6)
	_zone_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_zone_sub)
	_zone.modulate.a = 0.0
	_zone_sub.modulate.a = 0.0


func _build_prompt() -> void:
	_prompt_box = PanelContainer.new()
	_prompt_box.add_theme_stylebox_override("panel", UIKit.panel("quitina", 10))
	_prompt_box.anchor_left = 0.5
	_prompt_box.anchor_right = 0.5
	_prompt_box.anchor_top = 1.0
	_prompt_box.anchor_bottom = 1.0
	_prompt_box.offset_top = -150
	_prompt_box.offset_bottom = -100
	_prompt_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_prompt_box.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and prompt_pressed.is_valid():
			prompt_pressed.call())
	_root.add_child(_prompt_box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_prompt_box.add_child(h)
	_prompt_key = UIKit.label("E", 22, "bold", Color(0.12, 0.07, 0.03))
	var key_bg := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIKit.AMBER
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	key_bg.add_theme_stylebox_override("panel", sb)
	key_bg.add_child(_prompt_key)
	h.add_child(key_bg)
	_prompt_text = UIKit.label("", 23, "bold", UIKit.INK)
	h.add_child(_prompt_text)
	_prompt_box.visible = false


func _build_toasts() -> void:
	_toasts = VBoxContainer.new()
	_toasts.anchor_left = 1.0
	_toasts.anchor_right = 1.0
	_toasts.offset_left = -440
	_toasts.offset_right = -24
	_toasts.offset_top = 90
	_toasts.add_theme_constant_override("separation", 8)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)
	_seiva = UIKit.outline_label(UIKit.label("", 24, "bold", UIKit.AMBER_LIGHT), 6)
	_seiva.anchor_left = 1.0
	_seiva.anchor_right = 1.0
	_seiva.offset_left = -300
	_seiva.offset_right = -28
	_seiva.offset_top = 30
	_seiva.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_seiva)


func _build_party() -> void:
	_party_row = HBoxContainer.new()
	_party_row.anchor_top = 1.0
	_party_row.anchor_bottom = 1.0
	_party_row.offset_left = 24
	_party_row.offset_top = -132
	_party_row.offset_bottom = -20
	_party_row.add_theme_constant_override("separation", 10)
	_party_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_party_row)
	_ability = UIKit.outline_label(UIKit.label("", 19, "bold", UIKit.INK), 5)
	_ability.anchor_top = 1.0
	_ability.anchor_bottom = 1.0
	_ability.offset_left = 26
	_ability.offset_top = -164
	_ability.offset_bottom = -138
	_root.add_child(_ability)
	_legend = UIKit.outline_label(UIKit.label("", 17, "text", UIKit.INK_DIM), 4)
	_legend.anchor_left = 1.0
	_legend.anchor_right = 1.0
	_legend.anchor_top = 1.0
	_legend.anchor_bottom = 1.0
	_legend.offset_left = -620
	_legend.offset_right = -24
	_legend.offset_top = -40
	_legend.offset_bottom = -14
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_legend)


# ------------------------------------------------------------------ atualizações
func refresh_objective() -> void:
	var best: QuestData = null
	for id in GameState.quests:
		var st: Dictionary = GameState.quests[id]
		if st.get("done", false):
			continue
		var q: QuestData = DB.quests.get(StringName(id))
		if q and (best == null or (q.principal and not best.principal)):
			best = q
	_objective_box.visible = best != null
	if best:
		var stage := GameState.quest_stage(best.id)
		_objective_title.text = ("◆ " if best.principal else "◇ ") + best.nome
		_objective_text.text = best.etapas[clampi(stage, 0, best.etapas.size() - 1)] if best.etapas.size() > 0 else ""


func refresh_party() -> void:
	for c in _party_row.get_children():
		c.queue_free()
	var party := GameState.active_party()
	for i in party.size():
		var m := party[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var med := Medallion.new()
		var lead := i == GameState.leader_index
		med.custom_minimum_size = Vector2(84, 84) if lead else Vector2(66, 66)
		med.texture = UIKit.portrait(m.species().rig_costas, m.species().retrato)
		med.highlight = lead
		med.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		med.size_flags_vertical = Control.SIZE_SHRINK_END
		col.add_child(med)
		var hp := UIKit.bar("vida", 84, 9)
		hp.setup(m.hp, m.max_hp())
		col.add_child(hp)
		col.size_flags_vertical = Control.SIZE_SHRINK_END
		_party_row.add_child(col)
	var leader := GameState.leader()
	if leader:
		var sp := leader.species()
		_ability.text = "%s  ·  %s" % [_key_for("habilidade_campo"), sp.exploracao_nome]


func _refresh_seiva() -> void:
	_seiva.text = "Seiva  %d" % GameState.seiva


func _refresh_legend() -> void:
	match Settings.input_mode:
		&"controle":
			_legend.text = "Ⓐ interagir   Ⓨ habilidade   RB trocar líder   Start menu"
		&"toque":
			_legend.text = ""
		_:
			_legend.text = "WASD mover · Shift correr · E interagir · F habilidade · Tab trocar líder · Z/C câmera · Esc menu"
	refresh_party()
	touch.visible = Settings.wants_touch_controls()


func _key_for(action: String) -> String:
	if Settings.input_mode == &"controle":
		return {"interagir": "Ⓐ", "habilidade_campo": "Ⓨ"}.get(action, "")
	if Settings.input_mode == &"toque":
		return "Toque"
	return {"interagir": "E", "habilidade_campo": "F"}.get(action, "")


func show_prompt(text: String, available: bool = true) -> void:
	if text == "":
		_prompt_box.visible = false
		touch.set_interact_label("")
		return
	_prompt_box.visible = not dialogue.visible
	_prompt_key.text = _key_for("interagir")
	_prompt_text.text = text
	_prompt_text.add_theme_color_override("font_color", UIKit.INK if available else UIKit.INK_DIM)
	_prompt_box.reset_size()
	_prompt_box.offset_left = -_prompt_box.size.x * 0.5
	_prompt_box.offset_right = _prompt_box.size.x * 0.5
	touch.set_interact_label(text.split(" · ")[0])


func show_zone(title: String, subtitle: String = "") -> void:
	_zone.text = title
	_zone_sub.text = subtitle
	if _zone_tween:
		_zone_tween.kill()
	_zone_tween = create_tween()
	_zone_tween.tween_property(_zone, "modulate:a", 1.0, 0.8)
	_zone_tween.parallel().tween_property(_zone_sub, "modulate:a", 1.0, 1.2)
	_zone_tween.tween_interval(2.6)
	_zone_tween.tween_property(_zone, "modulate:a", 0.0, 1.2)
	_zone_tween.parallel().tween_property(_zone_sub, "modulate:a", 0.0, 1.2)


func toast(text: String, kind: StringName = &"info") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.panel("folha" if kind == &"quest" else "resina", 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(text, 20, "bold" if kind == &"quest" else "text",
		UIKit.AMBER_LIGHT if kind in [&"quest", &"item"] else UIKit.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380, 0)
	p.add_child(l)
	_toasts.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)
	if _toasts.get_child_count() > 5:
		_toasts.get_child(0).queue_free()


func _on_item(_id: StringName, _amount: int) -> void:
	AudioDirector.play_sfx(&"item", -4.0)


func _on_quest_done(_id: StringName) -> void:
	AudioDirector.play_sfx(&"missao", -2.0)
	refresh_objective()


func set_hud_visible(on: bool) -> void:
	for c in [_objective_box, _party_row, _ability, _legend, _seiva]:
		c.visible = on if c != _objective_box else (on and _objective_title.text != "")
	touch.visible = on and Settings.wants_touch_controls()
	if not on:
		_prompt_box.visible = false
