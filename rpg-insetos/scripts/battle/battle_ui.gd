class_name BattleUI
extends CanvasLayer
## Interface do combate frontal: barra do chefe no topo, ordem de turnos à esquerda, comandos junto
## ao personagem ativo, retratos do grupo no canto inferior direito, placas dos inimigos, números de
## dano, anel de reação (esquiva/aparar) e tela de resultados. Funciona com teclado, controle,
## mouse e toque.

signal _picked(result: Dictionary)
signal reaction_pressed(kind: StringName)

var battle  # BattleController
var root: Control
var boss_panel: PanelContainer
var boss_name: Label
var boss_phase: Label
var boss_hp: ValueBar
var boss_posture: ValueBar
var boss_parts: HBoxContainer
var turn_box: VBoxContainer
var party_box: VBoxContainer
var party_cards: Dictionary = {}   # uid -> {...}
var plates: Dictionary = {}        # uid -> {...}
var plate_layer: Control
var number_layer: Control
var menu_panel: PanelContainer
var menu_list: VBoxContainer
var menu_title: Label
var desc_panel: PanelContainer
var desc_label: RichTextLabel
var banner: PanelContainer
var banner_label: Label
var banner_sub: Label
var log_label: Label
var hint_label: RichTextLabel
var cursor: TextureRect
var cursor_label: Label
var ring_ctrl: ReactionRing
var touch_box: HBoxContainer
var flash_rect: ColorRect
var vignette: ColorRect
var objective_label: Label

var _menu_active := false
var _menu_anchor: Combatant
var _target_mode := false
var _targets: Array = []
var _target_idx := 0
var _part_idx := -1
var _target_hero: Combatant
var _hit_buttons: Array = []


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://assets/shaders/ui_vignette.gdshader")
	vignette.material = vm
	root.add_child(vignette)

	plate_layer = Control.new()
	plate_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate_layer)

	_build_boss_bar()
	_build_turn_order()
	_build_party()
	_build_menu()
	_build_banner()
	_build_misc()

	number_layer = Control.new()
	number_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	number_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(number_layer)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	root.add_child(flash_rect)
	Events.input_mode_changed.connect(func(_m): _update_hints())


# ------------------------------------------------------------------ construção
func _build_boss_bar() -> void:
	boss_panel = PanelContainer.new()
	boss_panel.add_theme_stylebox_override("panel", UIKit.panel("chefe", 12))
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.position = Vector2(-330, 10)
	boss_panel.custom_minimum_size = Vector2(660, 0)
	boss_panel.visible = false
	root.add_child(boss_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	boss_panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	boss_name = UIKit.outline_label(UIKit.label("", 26, "title", UIKit.AMBER_LIGHT))
	boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(boss_name)
	boss_phase = UIKit.label("", 18, "italic", UIKit.INK_DIM)
	top.add_child(boss_phase)
	boss_hp = UIKit.bar("vida_chefe", 620, 20)
	boss_hp.show_text = true
	v.add_child(boss_hp)
	var ph := HBoxContainer.new()
	v.add_child(ph)
	var pl := UIKit.label("Postura", 15, "bold", UIKit.POSTURE)
	ph.add_child(pl)
	boss_posture = UIKit.bar("postura", 540, 9)
	boss_posture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_posture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(boss_posture)
	boss_parts = HBoxContainer.new()
	boss_parts.add_theme_constant_override("separation", 14)
	v.add_child(boss_parts)


func _build_turn_order() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel("folha", 8))
	panel.position = Vector2(10, 92)
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	var t := UIKit.label("Ordem", 15, "title_med", UIKit.AMBER_LIGHT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	turn_box = VBoxContainer.new()
	turn_box.add_theme_constant_override("separation", 3)
	v.add_child(turn_box)


func _build_party() -> void:
	party_box = VBoxContainer.new()
	party_box.add_theme_constant_override("separation", 6)
	party_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	party_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	party_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	party_box.position = Vector2(-10, -10)
	root.add_child(party_box)


func _build_menu() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.add_theme_stylebox_override("panel", UIKit.panel("resina", 12))
	menu_panel.visible = false
	menu_panel.custom_minimum_size = Vector2(250, 0)
	root.add_child(menu_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	menu_panel.add_child(v)
	menu_title = UIKit.label("", 19, "title_med", UIKit.AMBER_LIGHT)
	v.add_child(menu_title)
	var sep := HSeparator.new()
	v.add_child(sep)
	menu_list = VBoxContainer.new()
	menu_list.add_theme_constant_override("separation", 4)
	v.add_child(menu_list)

	desc_panel = PanelContainer.new()
	desc_panel.add_theme_stylebox_override("panel", UIKit.panel("seda", 12))
	desc_panel.visible = false
	desc_panel.custom_minimum_size = Vector2(360, 0)
	root.add_child(desc_panel)
	desc_label = RichTextLabel.new()
	desc_label.bbcode_enabled = true
	desc_label.fit_content = true
	desc_label.custom_minimum_size = Vector2(340, 0)
	desc_label.scroll_active = false
	desc_label.add_theme_color_override("default_color", Color("2a1a0c"))
	desc_label.add_theme_font_override("normal_font", UIKit.font(UIKit.FONT_TEXT))
	desc_label.add_theme_font_override("bold_font", UIKit.font(UIKit.FONT_TEXT_BOLD))
	desc_label.add_theme_font_override("italics_font", UIKit.font(UIKit.FONT_ITALIC))
	desc_label.add_theme_font_size_override("normal_font_size", 18)
	desc_label.add_theme_font_size_override("bold_font_size", 20)
	desc_label.add_theme_font_size_override("italics_font_size", 17)
	desc_panel.add_child(desc_label)


func _build_banner() -> void:
	banner = PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UIKit.panel("faixa", 10))
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_left = -240
	banner.offset_right = 240
	banner.offset_top = 150
	banner.custom_minimum_size = Vector2(480, 0)
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.add_child(v)
	banner_label = UIKit.outline_label(UIKit.label("", 30, "title", UIKit.AMBER_LIGHT), 8)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(banner_label)
	banner_sub = UIKit.label("", 17, "italic", UIKit.INK)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(banner_sub)


func _build_misc() -> void:
	log_label = UIKit.outline_label(UIKit.label("", 18, "italic", UIKit.INK))
	log_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	log_label.position = Vector2(-400, -44)
	log_label.custom_minimum_size = Vector2(800, 0)
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(log_label)

	objective_label = UIKit.outline_label(UIKit.label("", 16, "italic", UIKit.INK_DIM))
	objective_label.position = Vector2(14, 12)
	objective_label.custom_minimum_size = Vector2(420, 0)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(objective_label)

	hint_label = RichTextLabel.new()
	hint_label.bbcode_enabled = true
	hint_label.fit_content = true
	hint_label.scroll_active = false
	hint_label.custom_minimum_size = Vector2(560, 0)
	hint_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint_label.position = Vector2(14, -34)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.add_theme_font_override("normal_font", UIKit.font(UIKit.FONT_TEXT))
	hint_label.add_theme_font_size_override("normal_font_size", 16)
	hint_label.add_theme_color_override("default_color", UIKit.INK_DIM)
	root.add_child(hint_label)

	cursor = TextureRect.new()
	cursor.texture = UIKit.ui_tex("cursor_alvo")
	cursor.visible = false
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.custom_minimum_size = Vector2(56, 56)
	cursor.size = Vector2(56, 56)
	cursor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cursor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(cursor)
	if cursor.texture == null:
		var arrow := TargetArrow.new()
		arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
		cursor.add_child(arrow)
	cursor_label = UIKit.outline_label(UIKit.label("", 20, "bold", UIKit.AMBER_LIGHT), 6)
	cursor_label.visible = false
	root.add_child(cursor_label)

	ring_ctrl = ReactionRing.new()
	ring_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ring_ctrl)

	touch_box = HBoxContainer.new()
	touch_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	touch_box.position = Vector2(30, -190)
	touch_box.add_theme_constant_override("separation", 26)
	touch_box.visible = false
	root.add_child(touch_box)
	for k in [[&"esquivar", "Esquivar"], [&"aparar", "Aparar"]]:
		var b := Button.new()
		b.text = k[1]
		b.custom_minimum_size = Vector2(170, 130)
		UIKit.style_button(b, 26)
		b.focus_mode = Control.FOCUS_NONE
		var kind: StringName = k[0]
		b.button_down.connect(func(): reaction_pressed.emit(kind))
		touch_box.add_child(b)
	_update_hints()


# ------------------------------------------------------------------ grupo e inimigos
func setup(heroes: Array, enemies: Array) -> void:
	for c in party_box.get_children():
		c.queue_free()
	party_cards.clear()
	for h in heroes:
		_add_party_card(h)
	for e in enemies:
		if e.is_boss():
			_setup_boss(e)
		else:
			_add_plate(e)
	refresh_all()


func _add_party_card(h: Combatant) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel("resina", 8))
	party_box.add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	panel.add_child(hb)
	var med := Medallion.new()
	med.custom_minimum_size = Vector2(70, 70)
	med.texture = UIKit.portrait(h.species.rig_costas, h.species.retrato)
	med.ring_color = h.species.cor_tema
	hb.add_child(med)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	hb.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var nm := UIKit.label(h.nome, 20, "title_med", UIKit.INK)
	nm.custom_minimum_size = Vector2(96, 0)
	top.add_child(nm)
	var lv := UIKit.label("Nv %d" % h.level, 15, "italic", UIKit.INK_DIM)
	top.add_child(lv)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 2)
	status_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.alignment = BoxContainer.ALIGNMENT_END
	top.add_child(status_row)
	var hp := UIKit.bar("vida", 210, 16)
	hp.show_text = true
	v.add_child(hp)
	var ep := UIKit.bar("energia", 210, 9)
	v.add_child(ep)
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 6)
	v.add_child(res_row)
	var res_lbl := UIKit.label(h.species.recurso_nome, 13, "bold", UIKit.resource_color(h.species.id))
	res_lbl.custom_minimum_size = Vector2(78, 0)
	res_row.add_child(res_lbl)
	var res := UIKit.bar("recurso", 126, 9)
	res.fill_override = UIKit.resource_color(h.species.id)
	res.segments = 5
	res.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	res_row.add_child(res)
	var imp_row := HBoxContainer.new()
	imp_row.add_theme_constant_override("separation", 6)
	v.add_child(imp_row)
	var imp_lbl := UIKit.label("Ímpeto", 13, "bold", Color("f0c060"))
	imp_lbl.custom_minimum_size = Vector2(78, 0)
	imp_row.add_child(imp_lbl)
	var imp := UIKit.bar("impeto", 126, 9)
	imp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	imp_row.add_child(imp)
	party_cards[h.uid] = {"panel": panel, "med": med, "hp": hp, "ep": ep, "res": res, "res_lbl": res_lbl, "imp": imp,
		"status": status_row, "c": h, "lv": lv}
	h.changed.connect(func(): _refresh_card(h))


func _setup_boss(e: Combatant) -> void:
	boss_panel.visible = true
	boss_name.text = e.nome
	boss_hp.setup(e.hp, e.max_hp)
	boss_posture.setup(e.posture, e.posture_max)
	for c in boss_parts.get_children():
		c.queue_free()
	for i in e.parts.size():
		var p: Dictionary = e.parts[i]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		var l := UIKit.label(p["data"].nome, 14, "bold", UIKit.INK_DIM)
		hb.add_child(l)
		var b := UIKit.bar("parte", 90, 7)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.setup(p["hp"], p["max"])
		hb.add_child(b)
		boss_parts.add_child(hb)
	e.changed.connect(func(): _refresh_boss(e))


func _add_plate(e: Combatant) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_layer.add_child(v)
	var nm := UIKit.outline_label(UIKit.label(e.nome, 16, "bold", UIKit.INK), 5)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var hp := UIKit.bar("vida", 120, 10)
	v.add_child(hp)
	var po := UIKit.bar("postura", 120, 5)
	v.add_child(po)
	var st := HBoxContainer.new()
	st.alignment = BoxContainer.ALIGNMENT_CENTER
	st.add_theme_constant_override("separation", 2)
	v.add_child(st)
	plates[e.uid] = {"box": v, "hp": hp, "po": po, "status": st, "c": e}
	hp.setup(e.hp, e.max_hp)
	po.setup(e.posture, e.posture_max)
	e.changed.connect(func(): _refresh_plate(e))


func refresh_all() -> void:
	for k in party_cards:
		_refresh_card(party_cards[k]["c"])
	for k in plates:
		_refresh_plate(plates[k]["c"])
	if battle:
		for e in battle.enemies:
			if e.is_boss():
				_refresh_boss(e)


func _refresh_card(h: Combatant) -> void:
	var d: Dictionary = party_cards.get(h.uid, {})
	if d.is_empty():
		return
	d["hp"].max_value = h.max_hp
	d["hp"].value = h.hp
	d["ep"].max_value = maxf(1.0, h.max_ep)
	d["ep"].value = h.ep
	d["res"].max_value = h.resource_max
	d["res"].value = h.resource
	d["imp"].max_value = Combatant.IMPETO_MAX
	d["imp"].value = h.impeto
	var lbl := h.species.recurso_nome
	if h.species.id == &"borboleta":
		lbl = UIKit.pattern_name(h.pattern)
		d["res_lbl"].add_theme_color_override("font_color", UIKit.pattern_color(h.pattern))
	d["res_lbl"].text = lbl
	d["med"].dim = not h.alive()
	d["panel"].modulate = Color(1, 1, 1) if h.alive() else Color(0.6, 0.55, 0.55)
	_fill_status(d["status"], h)


func _refresh_plate(e: Combatant) -> void:
	var d: Dictionary = plates.get(e.uid, {})
	if d.is_empty():
		return
	d["hp"].max_value = e.max_hp
	d["hp"].value = e.hp
	d["po"].max_value = e.posture_max
	d["po"].value = e.posture
	_fill_status(d["status"], e)
	if not e.alive():
		var tw: Tween = (d["box"] as Control).create_tween()
		tw.tween_property(d["box"], "modulate:a", 0.0, 0.5)


func _refresh_boss(e: Combatant) -> void:
	boss_hp.max_value = e.max_hp
	boss_hp.value = e.hp
	boss_posture.max_value = e.posture_max
	boss_posture.value = e.posture
	var phase_names := ["", "Em solo", "Senhor do Céu", "Fúria"]
	var pn: String = phase_names[clampi(e.phase, 0, 3)]
	if e.airborne:
		pn += " · no ar"
	boss_phase.text = pn
	for i in mini(e.parts.size(), boss_parts.get_child_count()):
		var hb := boss_parts.get_child(i)
		var b: ValueBar = hb.get_child(1)
		b.value = e.parts[i]["hp"]
		var l: Label = hb.get_child(0)
		var dd: EnemyPartData = e.parts[i]["data"]
		if e.parts[i]["broken"]:
			l.text = dd.nome + " (ferido)"
			l.add_theme_color_override("font_color", Color("e07050"))
		elif dd.so_no_ar and not e.airborne:
			l.add_theme_color_override("font_color", Color(0.5, 0.45, 0.4))
		else:
			l.add_theme_color_override("font_color", UIKit.INK_DIM)


func _fill_status(row: HBoxContainer, c: Combatant) -> void:
	for ch in row.get_children():
		ch.queue_free()
	for s in c.statuses:
		var d: StatusData = s["data"]
		if d.tag == &"no_ar":
			continue
		var ic := StatusIcon.new()
		ic.data = d
		ic.turns = s["turns"]
		ic.stacks = s["stacks"]
		ic.custom_minimum_size = Vector2(22, 22)
		ic.tooltip_text = "%s — %s" % [d.nome, d.descricao]
		row.add_child(ic)
	if c.shield > 0.5:
		var sh := StatusIcon.new()
		sh.shield = c.shield
		sh.custom_minimum_size = Vector2(22, 22)
		sh.tooltip_text = "Escudo: %d" % int(c.shield)
		row.add_child(sh)


# ------------------------------------------------------------------ quadro a quadro
func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _menu_active and menu_panel.visible and _menu_anchor:
		# acompanha o movimento da câmera até o plano assentar
		var goal := _menu_target(_menu_anchor)
		menu_panel.position = menu_panel.position.lerp(goal, 1.0 - exp(-10.0 * delta))
		if desc_panel.visible:
			_place_desc()
	for k in plates:
		var d: Dictionary = plates[k]
		var e: Combatant = d["c"]
		if e.view == null:
			continue
		var top: Vector3 = e.view.global_position + Vector3.UP * (e.view.height_units() + 0.25)
		if cam.is_position_behind(top):
			d["box"].visible = false
			continue
		d["box"].visible = true
		var p := cam.unproject_position(top)
		d["box"].position = p - Vector2(d["box"].size.x * 0.5, d["box"].size.y)
		# placas sob o menu de comandos ficam quase invisíveis (o painel é translúcido)
		var r := Rect2(d["box"].position, d["box"].size)
		var hidden := menu_panel.visible and r.intersects(menu_panel.get_rect()) \
			or desc_panel.visible and r.intersects(desc_panel.get_rect())
		d["box"].modulate.a = move_toward(d["box"].modulate.a, 0.08 if hidden else 1.0, delta * 6.0)
	if _target_mode and not _targets.is_empty():
		_place_cursor(cam)
	for b in _hit_buttons:
		var c: Combatant = b.get_meta("c")
		if c.view:
			var center := cam.unproject_position(c.view.center_global())
			var hw := 70.0 if not c.is_boss() else 200.0
			b.position = center - Vector2(hw, hw)
			b.size = Vector2(hw * 2, hw * 2)


func _place_cursor(cam: Camera3D) -> void:
	var t: Combatant = _targets[_target_idx]
	if t.view == null:
		return
	var pos: Vector3
	var label := t.nome
	if _part_idx >= 0 and _part_idx < t.parts.size():
		var pd: EnemyPartData = t.parts[_part_idx]["data"]
		pos = t.view.part_global_position(pd.osso)
		label = "%s · %s" % [t.nome, pd.nome]
	else:
		pos = t.view.global_position + Vector3.UP * (t.view.height_units() * (0.6 if not t.is_boss() else 0.5))
	var p := cam.unproject_position(pos)
	var bob := sin(Time.get_ticks_msec() * 0.008) * 5.0
	cursor.position = p - Vector2(28, 76 + bob)
	cursor_label.text = label
	cursor_label.position = p + Vector2(-cursor_label.size.x * 0.5, -112)


# ------------------------------------------------------------------ ordem de turnos
func update_turn_order(order: Array, current: Combatant) -> void:
	for c in turn_box.get_children():
		c.queue_free()
	for i in order.size():
		var c: Combatant = order[i]
		var m := Medallion.new()
		var s := 62.0 if i == 0 else 44.0
		m.custom_minimum_size = Vector2(s, s)
		var rig_dir := c.species.rig_costas if c.species else c.enemy.rig
		m.texture = UIKit.portrait(rig_dir, c.species.retrato if c.species else "")
		m.ring_color = c.species.cor_tema if c.species else Color("c0503a")
		m.bg_color = Color(0.1, 0.12, 0.08) if c.is_hero() else Color(0.16, 0.05, 0.04)
		m.highlight = (i == 0)
		m.tooltip_text = c.nome
		var row := CenterContainer.new()
		row.custom_minimum_size = Vector2(66, s)
		row.add_child(m)
		turn_box.add_child(row)


# ------------------------------------------------------------------ menus
## Mostra um menu de comandos junto ao personagem e aguarda a escolha.
## items: [{"text", "id", "disabled", "desc", "cost", "icon"}]. Retorna o dicionário escolhido ou {"id": "voltar"}.
func choose(title: String, items: Array, anchor: Combatant, allow_back: bool) -> Dictionary:
	menu_title.text = title
	for c in menu_list.get_children():
		c.queue_free()
	var first: Button = null
	for it in items:
		var b := Button.new()
		b.text = it["text"]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(230, 42)
		UIKit.style_button(b, 21)
		b.disabled = it.get("disabled", false)
		if it.has("cost") and it["cost"] != "":
			b.text = "%s   %s" % [it["text"], it["cost"]]
		var ic: Texture2D = it.get("icon_tex", null)
		if ic:
			b.icon = ic
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 28)
		var data: Dictionary = it
		b.pressed.connect(func(): _finish_menu(data))
		b.focus_entered.connect(func(): _show_desc(data))
		b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
		menu_list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if allow_back:
		var back := Button.new()
		back.text = "‹ Voltar"
		back.custom_minimum_size = Vector2(230, 36)
		UIKit.style_button(back, 18)
		back.pressed.connect(func(): _finish_menu({"id": "voltar"}))
		back.focus_entered.connect(func(): desc_panel.visible = false)
		menu_list.add_child(back)
		if first == null:
			first = back
	menu_panel.visible = true
	menu_panel.modulate.a = 0.0
	menu_panel.reset_size()
	_position_menu(anchor)
	var tw := create_tween()
	tw.tween_property(menu_panel, "modulate:a", 1.0, 0.12)
	_menu_active = true
	_update_hints()
	if first:
		first.grab_focus.call_deferred()
	AudioDirector.play_sfx(&"ui_abrir", -6.0)
	var res: Dictionary = await _picked
	return res


func _position_menu(anchor: Combatant) -> void:
	_menu_anchor = anchor
	menu_panel.position = _menu_target(anchor)
	_place_desc()


## Posição do menu ao lado do personagem ativo (no lado com mais espaço), sem cobri-lo
## e sem invadir a ordem de turnos (esquerda) nem os retratos do grupo (direita, embaixo).
func _menu_target(anchor: Combatant) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	var vp := root.size
	var ms := menu_panel.size
	var p := Vector2(vp.x * 0.3, vp.y * 0.45)
	if cam and anchor and anchor.view and not cam.is_position_behind(anchor.view.global_position):
		var hp := cam.unproject_position(anchor.view.global_position + Vector3.UP * anchor.view.height_units() * 0.6)
		if hp.x < vp.x * 0.55:
			p.x = hp.x + 120.0
		else:
			p.x = hp.x - ms.x - 120.0
		p.y = hp.y - ms.y * 0.5 - 40.0
	var left_limit := turn_box.get_global_rect().end.x + 24.0 if turn_box else 140.0
	p.x = clampf(p.x, left_limit, vp.x - ms.x - 20.0)
	p.y = clampf(p.y, 110.0, vp.y - ms.y - 20.0)
	if party_box:
		var pr := party_box.get_global_rect().grow(12.0)
		if Rect2(p, ms).intersects(pr):
			p.x = minf(p.x, pr.position.x - ms.x)
	return p


func _place_desc() -> void:
	var vp := root.size
	var p := menu_panel.position
	var ds := desc_panel.size
	var x := p.x + menu_panel.size.x + 12.0
	if x + ds.x > vp.x - 10.0 or (party_box and Rect2(Vector2(x, p.y), ds).intersects(party_box.get_global_rect())):
		x = p.x - ds.x - 12.0
	var left_limit := turn_box.get_global_rect().end.x + 12.0 if turn_box else 130.0
	if x < left_limit:
		# sem espaço dos lados: acima do menu
		desc_panel.position = Vector2(p.x, maxf(10.0, p.y - ds.y - 10.0))
	else:
		desc_panel.position = Vector2(x, p.y)


func _show_desc(d: Dictionary) -> void:
	AudioDirector.play_sfx(&"ui_mover", -12.0)
	var txt: String = d.get("desc", "")
	if txt == "":
		desc_panel.visible = false
		return
	desc_label.text = txt
	desc_panel.visible = true
	desc_panel.reset_size()
	_place_desc()


func _finish_menu(d: Dictionary) -> void:
	if not _menu_active:
		return
	_menu_active = false
	menu_panel.visible = false
	desc_panel.visible = false
	AudioDirector.play_sfx(&"ui_cancelar" if d.get("id", "") == "voltar" else &"ui_confirmar", -6.0)
	_update_hints()
	_picked.emit(d)


func hide_menu() -> void:
	menu_panel.visible = false
	desc_panel.visible = false
	_menu_active = false


## Seleção de alvo. candidates: Array[Combatant]. Para chefes, permite escolher partes (cima/baixo).
## Retorna {"ok": bool, "target": Combatant, "part": int}.
func choose_target(candidates: Array, hero: Combatant, allow_parts: bool, title: String) -> Dictionary:
	_targets = candidates
	_target_idx = 0
	_target_hero = hero
	_part_idx = -1
	_target_mode = true
	set_meta("allow_parts", allow_parts)
	cursor.visible = true
	cursor_label.visible = true
	log_label.text = title
	_make_hit_buttons()
	_focus_target()
	_update_hints()
	var res: Dictionary = await _picked
	_target_mode = false
	cursor.visible = false
	cursor_label.visible = false
	log_label.text = ""
	for b in _hit_buttons:
		b.queue_free()
	_hit_buttons.clear()
	_update_hints()
	return res


func _make_hit_buttons() -> void:
	for b in _hit_buttons:
		b.queue_free()
	_hit_buttons.clear()
	for i in _targets.size():
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.modulate.a = 0.0
		b.set_meta("c", _targets[i])
		var idx := i
		b.pressed.connect(func():
			if _target_idx == idx:
				_confirm_target()
			else:
				_target_idx = idx
				_part_idx = -1
				_focus_target())
		root.add_child(b)
		root.move_child(b, plate_layer.get_index() + 1)
		_hit_buttons.append(b)


func _focus_target() -> void:
	AudioDirector.play_sfx(&"ui_mover", -10.0)
	var t: Combatant = _targets[_target_idx]
	if battle and battle.cam:
		if t.is_hero():
			battle.cam.active_hero(t, 0.35)
		else:
			battle.cam.target_view(t, _target_hero, 0.4)
	var txt := "[b]%s[/b]" % t.nome
	if not t.is_hero():
		var e := t.enemy
		txt += "  [i]%s[/i]\n" % e.classificacao
		var weak := []
		for k in e.afinidades:
			if float(e.afinidades[k]) > 1.05 and GameState.bestiary.get(e.id, {}).get("weak", []).has(int(k)):
				weak.append(AbilityData.TYPE_NAMES[int(k)])
		if not weak.is_empty():
			txt += "Fraqueza conhecida: %s\n" % ", ".join(weak)
		if _part_idx >= 0:
			var pd: EnemyPartData = t.parts[_part_idx]["data"]
			txt += "[b]Ponto fraco: %s[/b] — %s" % [pd.nome, pd.descricao_quebra]
		elif t.parts.size() > 0 and get_meta("allow_parts", false):
			txt += "[i]Cima/baixo: mirar em partes do corpo.[/i]"
	desc_label.text = txt
	desc_panel.visible = true
	desc_panel.position = Vector2(root.size.x * 0.5 - 180, root.size.y - 230)
	desc_panel.reset_size()


func _confirm_target() -> void:
	desc_panel.visible = false
	AudioDirector.play_sfx(&"ui_confirmar", -6.0)
	_picked.emit({"ok": true, "target": _targets[_target_idx], "part": _part_idx})


func _unhandled_input(event: InputEvent) -> void:
	if _target_mode:
		if event.is_action_pressed("ui_right") or event.is_action_pressed("mover_direita"):
			_target_idx = (_target_idx + 1) % _targets.size()
			_part_idx = -1
			_focus_target()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("mover_esquerda"):
			_target_idx = (_target_idx - 1 + _targets.size()) % _targets.size()
			_part_idx = -1
			_focus_target()
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")) and get_meta("allow_parts", false):
			var t: Combatant = _targets[_target_idx]
			var parts := t.targetable_parts()
			if not parts.is_empty():
				var opts := [-1] + parts
				var cur := opts.find(_part_idx)
				var step := 1 if event.is_action_pressed("ui_down") else -1
				_part_idx = opts[(cur + step + opts.size()) % opts.size()]
				_focus_target()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			_confirm_target()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_cancel"):
			desc_panel.visible = false
			AudioDirector.play_sfx(&"ui_cancelar", -6.0)
			_picked.emit({"ok": false})
			get_viewport().set_input_as_handled()
	elif _menu_active and event.is_action_pressed("ui_cancel"):
		for b in menu_list.get_children():
			if b is Button and b.text.begins_with("‹"):
				_finish_menu({"id": "voltar"})
				get_viewport().set_input_as_handled()
				return


# ------------------------------------------------------------------ feedback
func show_banner(title: String, sub: String = "", color: Color = UIKit.AMBER_LIGHT, hold: float = 1.1) -> void:
	banner_label.text = title
	banner_label.add_theme_color_override("font_color", color)
	banner_sub.text = sub
	banner_sub.visible = sub != ""
	banner.reset_size()
	banner.offset_left = -banner.size.x * 0.5
	banner.offset_right = banner.size.x * 0.5
	var tw := create_tween()
	banner.scale = Vector2(0.92, 0.92)
	banner.pivot_offset = banner.size * 0.5
	tw.set_parallel(true)
	tw.tween_property(banner, "modulate:a", 1.0, 0.15)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(banner, "modulate:a", 0.0, 0.3)


func set_log(text: String) -> void:
	log_label.text = text


func set_objective(text: String) -> void:
	objective_label.text = text


func number(world_pos: Vector3, text: String, color: Color, big: bool = false, sub: String = "") -> void:
	if not Settings.show_damage_numbers and sub == "":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(world_pos):
		return
	var p := cam.unproject_position(world_pos) + Vector2(randf_range(-24, 24), randf_range(-10, 10))
	var holder := VBoxContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	number_layer.add_child(holder)
	var l := UIKit.outline_label(UIKit.label(text, 46 if big else 34, "title", color), 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(l)
	if sub != "":
		var s := UIKit.outline_label(UIKit.label(sub, 20, "bold", color.lightened(0.3)), 6)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.add_child(s)
	holder.reset_size()
	holder.position = p - holder.size * 0.5
	holder.pivot_offset = holder.size * 0.5
	holder.scale = Vector2(1.6, 1.6) if big else Vector2(1.3, 1.3)
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "position:y", holder.position.y - 60.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 0.0, 0.35)
	tw.tween_callback(holder.queue_free)


func screen_flash(color: Color, strength: float = 0.5, dur: float = 0.25) -> void:
	if Settings.reduce_flashes:
		strength *= 0.3
	flash_rect.color = Color(color.r, color.g, color.b, strength)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, dur)


func show_touch_reactions(on: bool) -> void:
	touch_box.visible = on and Settings.wants_touch_controls()


func _update_hints() -> void:
	if hint_label == null:
		return
	var mode := Settings.input_mode
	var t := ""
	if _target_mode:
		match mode:
			&"controle": t = "[b]◀ ▶[/b] alvo   [b]▲ ▼[/b] parte   [b]A[/b] confirmar   [b]B[/b] voltar"
			&"toque": t = "Toque no alvo para escolher; toque de novo para confirmar."
			_: t = "[b]← →[/b] alvo   [b]↑ ↓[/b] parte   [b]Enter[/b] confirmar   [b]Esc[/b] voltar"
	elif _menu_active:
		match mode:
			&"controle": t = "[b]▲ ▼[/b] escolher   [b]A[/b] confirmar   [b]B[/b] voltar"
			&"toque": t = "Toque num comando."
			_: t = "[b]↑ ↓[/b] escolher   [b]Enter[/b] confirmar   [b]Esc[/b] voltar"
	else:
		match mode:
			&"controle": t = "Ataques inimigos:  [b]B / LB[/b] esquivar   [b]RB / X[/b] aparar"
			&"toque": t = "Ataques inimigos: botões Esquivar e Aparar"
			_: t = "Ataques inimigos:  [b]Espaço[/b] esquivar   [b]E[/b] aparar"
	hint_label.text = t


# ------------------------------------------------------------------ resultados
func show_results(result: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel("resina", 24))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(620, 0)
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := UIKit.outline_label(UIKit.label(result.get("title", "Vitória"), 44, "title", UIKit.AMBER_LIGHT), 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	if result.has("subtitle"):
		var st := UIKit.label(result["subtitle"], 20, "italic", UIKit.INK)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(st)
	v.add_child(HSeparator.new())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	for row in [["Experiência", "+%d" % result.get("xp", 0)], ["Seiva", "+%d" % result.get("seiva", 0)]]:
		g.add_child(UIKit.label(row[0], 22, "bold", UIKit.INK_DIM))
		g.add_child(UIKit.label(row[1], 22, "bold", UIKit.AMBER_LIGHT))
	for it in result.get("items", []):
		g.add_child(UIKit.label("Item", 20, "text", UIKit.INK_DIM))
		g.add_child(UIKit.label(it, 20, "bold", UIKit.INK))
	for lv in result.get("levels", []):
		var l := UIKit.label(lv, 22, "title_med", UIKit.HEAL)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := Button.new()
	b.text = "Continuar"
	b.custom_minimum_size = Vector2(240, 50)
	UIKit.style_button(b, 24)
	var c := CenterContainer.new()
	c.add_child(b)
	v.add_child(c)
	panel.reset_size()
	panel.position = (root.size - panel.size) * 0.5
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.4)
	b.grab_focus.call_deferred()
	if battle and battle.get("auto_play"):
		get_tree().create_timer(2.5).timeout.connect(Callable(b, "emit_signal").bind("pressed"))
	await b.pressed
	AudioDirector.play_sfx(&"ui_confirmar")
