class_name PauseMenu
extends CanvasLayer
## Menu de pausa da exploração. Abas: Grupo, Inventário, Equipamento, Habilidades, Evoluções,
## Bestiário, Mapa, Diário, Salvar, Configurações e Sair. Pausa a árvore enquanto aberto.

const TABS := [
	["grupo", "Grupo"], ["inventario", "Inventário"], ["equipamento", "Equipamento"],
	["habilidades", "Habilidades"], ["evolucoes", "Evoluções"], ["bestiario", "Bestiário"],
	["mapa", "Mapa"], ["diario", "Diário"], ["salvar", "Salvar"], ["config", "Configurações"],
	["sair", "Menu principal"],
]
const SLOT_NAMES := {&"cabeca": "Cabeça", &"dorso": "Dorso", &"membros": "Membros", &"amuleto": "Amuleto"}
const DAMAGE_NAMES := ["Impacto", "Corte", "Perfuração", "Química", "Luz", "Vibração", "Vento", "—"]

var _root: Control
var _tabs: VBoxContainer
var _content: MarginContainer
var _page: String = ""
var _member_i: int = 0
var _tab_buttons: Dictionary = {}
var _closing: bool = false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.03, 0.015, 0.78)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var frame := HBoxContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 40
	frame.offset_right = -40
	frame.offset_top = 36
	frame.offset_bottom = -36
	frame.add_theme_constant_override("separation", 22)
	_root.add_child(frame)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	left.add_theme_constant_override("separation", 6)
	frame.add_child(left)
	var title := UIKit.label("Pausa", 44, "title", UIKit.AMBER_LIGHT)
	left.add_child(title)
	var where := UIKit.label(_zone_text(), 19, "italic", UIKit.INK_DIM)
	left.add_child(where)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	left.add_child(sp)
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	left.add_child(_tabs)
	for t in TABS:
		var b := Button.new()
		b.text = t[1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UIKit.style_button(b, 22)
		b.custom_minimum_size = Vector2(240, 44)
		b.pressed.connect(_open_page.bind(t[0]))
		_tabs.add_child(b)
		_tab_buttons[t[0]] = b
	var info := UIKit.label("Tempo de jogo  %s\nSeiva  %d" % [SaveSlotsPanel._time(GameState.playtime), GameState.seiva], 18, "text", UIKit.INK_DIM)
	left.add_child(info)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel("resina", 22))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(panel)
	_content = MarginContainer.new()
	panel.add_child(_content)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)
	AudioDirector.play_sfx(&"ui_abrir", -5.0)
	AudioDirector.duck(-8.0, 0.3)
	_open_page("grupo")
	(_tab_buttons["grupo"] as Button).grab_focus()


func _zone_text() -> String:
	return SaveSlotsPanel._zone_name(String(GameState.location.get("zone", "")))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") or event.is_action_pressed("cancelar"):
		if _root.get_children().any(func(c): return c is ModalPanel):
			return
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if _closing:
		return
	_closing = true
	AudioDirector.play_sfx(&"ui_cancelar", -5.0)
	AudioDirector.duck(0.0, 0.3)
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.14)
	await tw.finished
	get_tree().paused = false
	queue_free()


## Abre uma aba diretamente (ferramentas de captura/teste).
func dev_open(id: String) -> void:
	for c in _root.get_children():
		if c is ModalPanel:
			c.queue_free()
	_open_page(id)


func _open_page(id: String) -> void:
	if id == "sair":
		_confirm_quit()
		return
	if id == "salvar":
		var p := SaveSlotsPanel.new()
		p.mode = SaveSlotsPanel.Mode.SALVAR
		_root.add_child(p)
		return
	if id == "config":
		var s := SettingsPanel.new()
		_root.add_child(s)
		return
	_page = id
	AudioDirector.play_sfx(&"ui_mover", -8.0)
	for c in _content.get_children():
		c.queue_free()
	for k in _tab_buttons:
		(_tab_buttons[k] as Button).add_theme_color_override("font_color", UIKit.AMBER_LIGHT if k == id else UIKit.INK)
	if _tab_buttons.has(id) and not (_tab_buttons[id] as Button).has_focus():
		(_tab_buttons[id] as Button).grab_focus()
	var page: Control
	match id:
		"grupo": page = _page_party()
		"inventario": page = _page_inventory()
		"equipamento": page = _page_equipment()
		"habilidades": page = _page_skills()
		"evolucoes": page = _page_evolutions()
		"bestiario": page = _page_bestiary()
		"mapa": page = _page_map()
		"diario": page = _page_journal()
	if page:
		_content.add_child(page)


func _refresh() -> void:
	var keep := _page
	_open_page(keep)


# ------------------------------------------------------------------ utilidades de página
func _scroll_page(title: String) -> Array:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UIKit.label(title, 34, "title", UIKit.AMBER_LIGHT))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	sc.add_child(body)
	return [v, body]


func _member_selector(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var party := GameState.party
	_member_i = clampi(_member_i, 0, party.size() - 1)
	for i in party.size():
		var m: PartyMember = party[i]
		var b := Button.new()
		b.text = "%s (%s)" % [m.display_name, m.species().nome]
		UIKit.style_button(b, 20)
		if i == _member_i:
			b.add_theme_color_override("font_color", UIKit.AMBER_LIGHT)
		b.pressed.connect(func():
			_member_i = i
			_refresh())
		row.add_child(b)
	parent.add_child(row)


func _wrap_label(text: String, size: int = 20, kind: String = "text", color: Color = UIKit.INK) -> Label:
	var l := UIKit.label(text, size, kind, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(300, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _card() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.panel("quitina", 14))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return [p, v]


# ------------------------------------------------------------------ Grupo
func _page_party() -> Control:
	var pg := _scroll_page("Grupo")
	var body: VBoxContainer = pg[1]
	for i in GameState.party.size():
		var m: PartyMember = GameState.party[i]
		var sp := m.species()
		var c := _card()
		body.add_child(c[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		c[1].add_child(row)
		var med := Medallion.new()
		med.custom_minimum_size = Vector2(120, 120)
		med.texture = UIKit.portrait(sp.rig_costas, sp.retrato)
		med.highlight = i == GameState.leader_index
		row.add_child(med)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var lin := m.lineage()
		var evo := m.evolution()
		col.add_child(UIKit.label("%s  ·  %s%s" % [m.display_name, sp.nome, (" — " + lin.nome) if lin else ""], 26, "title_med", UIKit.AMBER_LIGHT))
		col.add_child(UIKit.label("Nível %d   ·   %s%s" % [m.level, sp.papel, ("   ·   " + evo.nome) if evo else ""], 19, "text", UIKit.INK_DIM))
		var bars := HBoxContainer.new()
		bars.add_theme_constant_override("separation", 16)
		col.add_child(bars)
		for b in [["vida", m.hp, m.max_hp(), "Vida"], ["energia", m.ep, m.max_ep(), "Energia"],
				["postura", float(m.xp), float(PartyMember.xp_to_next(m.level)), "Experiência"]]:
			var bc := VBoxContainer.new()
			bc.add_child(UIKit.label("%s  %d/%d" % [b[3], int(b[1]), int(b[2])], 16, "text", UIKit.INK_DIM))
			var vb := UIKit.bar(b[0], 190, 12)
			vb.setup(b[1], b[2])
			bc.add_child(vb)
			bars.add_child(bc)
		var st := m.stats()
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 26)
		for k in StatBlock.KEYS:
			grid.add_child(UIKit.label("%s  %d" % [StatBlock.LABELS[k], int(st.get_stat(k))], 17, "text", UIKit.INK))
		col.add_child(grid)
		col.add_child(_wrap_label("%s: %s" % [sp.recurso_nome, sp.recurso_descricao], 17, "italic", UIKit.INK_DIM))
		col.add_child(_wrap_label("Exploração — %s: %s" % [sp.exploracao_nome, sp.exploracao_descricao], 17, "italic", UIKit.INK_DIM))
		var acts := HBoxContainer.new()
		if i != GameState.leader_index and i < GameState.PARTY_ACTIVE:
			var lead := Button.new()
			lead.text = "Pôr na frente"
			UIKit.style_button(lead, 18)
			lead.pressed.connect(func():
				GameState.leader_index = i
				Events.party_changed.emit()
				_refresh())
			acts.add_child(lead)
		if m.skill_points > 0:
			acts.add_child(UIKit.label("   %d ponto(s) de muda para gastar em Habilidades" % m.skill_points, 17, "bold", UIKit.CRIT))
		col.add_child(acts)
	return pg[0]


# ------------------------------------------------------------------ Inventário
func _page_inventory() -> Control:
	var pg := _scroll_page("Inventário")
	var body: VBoxContainer = pg[1]
	var groups := {ItemData.Kind.CONSUMIVEL: "Consumíveis", ItemData.Kind.EQUIPAMENTO: "Equipamentos",
		ItemData.Kind.MATERIAL: "Materiais", ItemData.Kind.CHAVE: "Itens-chave"}
	var any := false
	for kind in groups:
		var ids: Array = []
		for id in GameState.inventory:
			var it := DB.item(StringName(id))
			if it and it.kind == kind and int(GameState.inventory[id]) > 0:
				ids.append(it)
		if ids.is_empty():
			continue
		any = true
		body.add_child(UIKit.label(groups[kind], 24, "title_med", UIKit.AMBER))
		for it in ids:
			var c := _card()
			body.add_child(c[0])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			c[1].add_child(row)
			var dot := ColorRect.new()
			dot.color = it.cor
			dot.custom_minimum_size = Vector2(14, 40)
			row.add_child(dot)
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(col)
			col.add_child(UIKit.label("%s   ×%d" % [it.nome, GameState.count_item(it.id)], 21, "bold", UIKit.INK))
			var desc: String = it.descricao
			if it.bonus and not it.bonus.is_empty():
				desc += "  (" + it.bonus.describe_bonus() + ")"
			col.add_child(_wrap_label(desc, 17, "text", UIKit.INK_DIM))
			if it.kind == ItemData.Kind.CONSUMIVEL and it.uso_em_campo:
				for m in GameState.active_party():
					var b := Button.new()
					b.text = "Usar em %s" % m.display_name
					UIKit.style_button(b, 16)
					b.pressed.connect(func():
						if GameState.use_item_on(m, it.id):
							AudioDirector.play_sfx(&"item", -3.0)
						else:
							AudioDirector.play_sfx(&"ui_negar", -3.0)
						_refresh())
					row.add_child(b)
	if not any:
		body.add_child(UIKit.label("A bolsa está vazia.", 20, "italic", UIKit.INK_DIM))
	return pg[0]


# ------------------------------------------------------------------ Equipamento
func _page_equipment() -> Control:
	var pg := _scroll_page("Equipamento")
	var body: VBoxContainer = pg[1]
	_member_selector(body)
	var m: PartyMember = GameState.party[_member_i]
	var sp := m.species()
	body.add_child(_wrap_label("Equipamentos são adaptados à anatomia: %s não pode usar peças feitas para outras formas de corpo." % sp.nome, 17, "italic", UIKit.INK_DIM))
	for slot in sp.slots_equipamento:
		var c := _card()
		body.add_child(c[0])
		var cur: StringName = m.equipment.get(slot, &"")
		var cur_it := DB.item(cur) if cur != &"" else null
		c[1].add_child(UIKit.label("%s:  %s" % [SLOT_NAMES.get(slot, String(slot)), cur_it.nome if cur_it else "—"], 21, "bold", UIKit.AMBER_LIGHT))
		if cur_it:
			c[1].add_child(_wrap_label(cur_it.descricao + ("  (" + cur_it.bonus.describe_bonus() + ")" if cur_it.bonus else ""), 17, "text", UIKit.INK_DIM))
			var un := Button.new()
			un.text = "Retirar"
			UIKit.style_button(un, 16)
			un.pressed.connect(func():
				GameState.unequip(m, slot)
				_refresh())
			c[1].add_child(un)
		var opts := HFlowContainer.new()
		opts.add_theme_constant_override("h_separation", 8)
		opts.add_theme_constant_override("v_separation", 8)
		for id in GameState.inventory:
			var it := DB.item(StringName(id))
			if it == null or it.slot != slot or it.kind != ItemData.Kind.EQUIPAMENTO:
				continue
			var b := Button.new()
			b.text = "%s  (%s)" % [it.nome, it.bonus.describe_bonus() if it.bonus else ""]
			UIKit.style_button(b, 16)
			b.disabled = not m.can_equip(it)
			if b.disabled:
				b.tooltip_text = "Não serve na anatomia de %s." % sp.nome
			b.pressed.connect(func():
				if GameState.equip(m, it.id):
					AudioDirector.play_sfx(&"equipar", -3.0)
				_refresh())
			opts.add_child(b)
		c[1].add_child(opts)
	return pg[0]


# ------------------------------------------------------------------ Habilidades
func _page_skills() -> Control:
	var pg := _scroll_page("Habilidades")
	var body: VBoxContainer = pg[1]
	_member_selector(body)
	var m: PartyMember = GameState.party[_member_i]
	var sp := m.species()
	body.add_child(UIKit.label("Pontos de muda: %d" % m.skill_points, 22, "bold", UIKit.CRIT))
	body.add_child(UIKit.label("Habilidades conhecidas", 24, "title_med", UIKit.AMBER))
	var list := m.abilities()
	if sp.suprema:
		list.append(sp.suprema)
	for a in list:
		var c := _card()
		body.add_child(c[0])
		var cost := []
		if a.energy_cost > 0:
			cost.append("%d energia" % int(a.energy_cost))
		if a.resource_cost > 0:
			cost.append("%d %s" % [int(a.resource_cost), sp.recurso_nome])
		c[1].add_child(UIKit.label("%s%s" % [a.nome, ("   ·   " + ", ".join(cost)) if not cost.is_empty() else ""], 20, "bold", UIKit.INK))
		c[1].add_child(_wrap_label(a.descricao, 17, "text", UIKit.INK_DIM))
	body.add_child(UIKit.label("Árvore de muda", 24, "title_med", UIKit.AMBER))
	for n in sp.arvore:
		var c2 := _card()
		body.add_child(c2[0])
		var learned := m.learned_nodes.has(n.id)
		var req := []
		for r in n.requisitos:
			for o in sp.arvore:
				if o.id == r:
					req.append(o.nome)
		var head := "%s   ·   custo %d%s" % [n.nome, n.custo, ("   ·   requer " + ", ".join(req)) if not req.is_empty() else ""]
		c2[1].add_child(UIKit.label(head, 19, "bold", UIKit.HEAL if learned else UIKit.INK))
		var d := n.descricao
		if n.bonus and not n.bonus.is_empty():
			d += "  (" + n.bonus.describe_bonus() + ")"
		c2[1].add_child(_wrap_label(d, 16, "text", UIKit.INK_DIM))
		if not learned:
			var b := Button.new()
			b.text = "Aprender"
			UIKit.style_button(b, 16)
			b.disabled = not m.can_learn(n)
			b.pressed.connect(func():
				if m.learn(n):
					AudioDirector.play_sfx(&"nivel", -3.0)
				_refresh())
			c2[1].add_child(b)
	return pg[0]


# ------------------------------------------------------------------ Evoluções
func _page_evolutions() -> Control:
	var pg := _scroll_page("Evoluções")
	var body: VBoxContainer = pg[1]
	_member_selector(body)
	var m: PartyMember = GameState.party[_member_i]
	var sp := m.species()
	body.add_child(_wrap_label("Evoluções mudam o corpo, os atributos e as habilidades. Algumas exigem um material raro.", 17, "italic", UIKit.INK_DIM))
	for l in sp.linhagens:
		var c := _card()
		body.add_child(c[0])
		var cur := m.lineage() == l
		c[1].add_child(UIKit.label("Linhagem: %s%s%s" % [l.nome, "   (atual)" if cur else "", "" if l.implementada else "   · prevista"], 21, "bold",
			UIKit.AMBER_LIGHT if cur else UIKit.INK))
		c[1].add_child(_wrap_label(l.descricao, 16, "text", UIKit.INK_DIM))
		if not cur:
			continue
		for e in l.evolucoes:
			var has := m.evolution_id == e.id
			var line := "  ▸ %s — nível %d%s%s" % [e.nome, e.nivel_req,
				(", requer " + (DB.item(e.item_req).nome if DB.item(e.item_req) else String(e.item_req))) if e.item_req != &"" else "",
				"   (atual)" if has else ""]
			c[1].add_child(UIKit.label(line, 18, "bold", UIKit.HEAL if has else UIKit.INK))
			c[1].add_child(_wrap_label("     " + e.descricao + ("  " + e.mudanca_fisica if e.mudanca_fisica != "" else ""), 16, "text", UIKit.INK_DIM))
			if not has:
				var b := Button.new()
				b.text = "Evoluir"
				UIKit.style_button(b, 16)
				b.disabled = not (m.level >= e.nivel_req and (e.item_req == &"" or GameState.has_item(e.item_req)))
				b.pressed.connect(func():
					if m.evolve(e):
						AudioDirector.play_sfx(&"suprema", -2.0)
						Events.party_changed.emit()
					_refresh())
				c[1].add_child(b)
	return pg[0]


# ------------------------------------------------------------------ Bestiário
func _page_bestiary() -> Control:
	var pg := _scroll_page("Bestiário")
	var body: VBoxContainer = pg[1]
	if GameState.bestiary.is_empty():
		body.add_child(UIKit.label("Nenhuma criatura registrada ainda.", 20, "italic", UIKit.INK_DIM))
	for id in GameState.bestiary:
		var e := DB.enemy(StringName(id))
		if e == null:
			continue
		var entry: Dictionary = GameState.bestiary[id]
		var c := _card()
		body.add_child(c[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		c[1].add_child(row)
		var med := Medallion.new()
		med.custom_minimum_size = Vector2(96, 96)
		med.texture = UIKit.portrait(e.rig)
		row.add_child(med)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UIKit.label("%s   ·   nível %d" % [e.nome, e.nivel], 22, "bold", UIKit.AMBER_LIGHT))
		col.add_child(UIKit.label("%s  ·  %s  ·  derrotados: %d" % [e.classificacao, String(e.categoria), int(entry.get("defeated", 0))], 16, "text", UIKit.INK_DIM))
		col.add_child(_wrap_label(e.descricao, 17, "text", UIKit.INK))
		var weak: Array = entry.get("weak", [])
		if not weak.is_empty():
			col.add_child(UIKit.label("Fraquezas descobertas: " + ", ".join(weak.map(func(w): return DAMAGE_NAMES[clampi(int(w), 0, 7)])), 17, "bold", UIKit.CRIT))
		if e.dica_bestiario != "" and int(entry.get("defeated", 0)) > 0:
			col.add_child(_wrap_label("Dica: " + e.dica_bestiario, 16, "italic", UIKit.INK_DIM))
		var parts := []
		for p in e.partes:
			parts.append(p.nome)
		if not parts.is_empty():
			col.add_child(UIKit.label("Partes: " + ", ".join(parts), 16, "text", UIKit.INK_DIM))
	return pg[0]


# ------------------------------------------------------------------ Mapa
func _page_map() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UIKit.label("Mapa — Bosque Âmbar", 34, "title", UIKit.AMBER_LIGHT))
	var mv := RegionMapView.new()
	mv.region = get_tree().current_scene as WorldRegion
	mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(mv)
	v.add_child(UIKit.label("◆ missão   ● você   ✿ descanso   ▣ baú fechado", 17, "text", UIKit.INK_DIM))
	return v


# ------------------------------------------------------------------ Diário
func _page_journal() -> Control:
	var pg := _scroll_page("Diário")
	var body: VBoxContainer = pg[1]
	var active: Array = []
	var done: Array = []
	for id in GameState.quests:
		var q: QuestData = DB.quests.get(StringName(id))
		if q == null:
			continue
		if GameState.quests[id].get("done", false):
			done.append(q)
		else:
			active.append(q)
	active.sort_custom(func(a, b): return a.principal and not b.principal)
	for pair in [["Em andamento", active], ["Concluídas", done]]:
		if pair[1].is_empty():
			continue
		body.add_child(UIKit.label(pair[0], 24, "title_med", UIKit.AMBER))
		for q in pair[1]:
			var c := _card()
			body.add_child(c[0])
			var stage := DialogueLogic.quest_stage(q.id)
			c[1].add_child(UIKit.label(("◆ " if q.principal else "◇ ") + q.nome, 22, "bold", UIKit.AMBER_LIGHT))
			c[1].add_child(_wrap_label(q.descricao, 17, "italic", UIKit.INK_DIM))
			for i in q.etapas.size():
				if i > stage:
					break
				var finished: bool = i < stage
				c[1].add_child(_wrap_label(("✓ " if finished else "▸ ") + q.etapas[i], 17, "text", UIKit.INK_DIM if finished else UIKit.INK))
			if GameState.quest_done(q.id):
				var rew := "Recompensa: %d XP, %d seiva" % [q.recompensa_xp, q.recompensa_seiva]
				c[1].add_child(UIKit.label(rew, 16, "text", UIKit.HEAL))
	if active.is_empty() and done.is_empty():
		body.add_child(UIKit.label("Nenhuma missão registrada.", 20, "italic", UIKit.INK_DIM))
	return pg[0]


# ------------------------------------------------------------------ sair
func _confirm_quit() -> void:
	var c := ConfirmPanel.new()
	c.question = "Voltar ao menu principal? O progresso desde o último salvamento será perdido (o salvamento automático guarda a última área visitada)."
	_root.add_child(c)
	var yes: bool = await c.answered
	if yes:
		get_tree().paused = false
		SceneRouter.goto("res://scenes/menu/main_menu.tscn")
		queue_free()
