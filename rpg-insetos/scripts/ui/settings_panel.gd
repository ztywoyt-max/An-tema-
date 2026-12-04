class_name SettingsPanel
extends ModalPanel
## Configurações: áudio, vídeo (perfil gráfico), acessibilidade de combate e controles.
## Tudo é aplicado na hora e gravado em user://configuracoes.cfg ao fechar.

var _body: VBoxContainer


func _init() -> void:
	panel_size = Vector2(860, 640)


func _build() -> void:
	set_title("Configurações")
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	sc.add_child(_body)

	_section("Áudio")
	_slider("Volume geral", "volume_master", 0.0, 1.0, 0.05, true)
	_slider("Música", "volume_music", 0.0, 1.0, 0.05, true)
	_slider("Efeitos", "volume_sfx", 0.0, 1.0, 0.05, true)
	_slider("Ambiência", "volume_ambience", 0.0, 1.0, 0.05, true)

	_section("Vídeo")
	_options("Qualidade gráfica", "graphics_profile", Settings.PROFILE_NAMES)
	if not OS.has_feature("mobile"):
		_toggle("Tela cheia", "fullscreen")
		_toggle("Sincronização vertical", "vsync")

	_section("Combate e acessibilidade")
	_slider("Janela de reação (esquiva/aparar)", "reaction_window", 0.75, 2.0, 0.05, false, "×%.2f")
	_toggle("Reações assistidas (o jogo reage por você, com dano reduzido)", "assisted_reactions")
	_slider("Tremor de câmera", "camera_shake", 0.0, 1.0, 0.1, true)
	_toggle("Reduzir clarões", "reduce_flashes")
	_toggle("Mostrar números de dano", "show_damage_numbers")
	_slider("Velocidade do texto", "text_speed", 0.5, 3.0, 0.25, false, "×%.2f")

	_section("Controles")
	_options("Controles de toque", "touch_controls", ["Automático", "Sempre", "Nunca"])
	_options("Idioma", "language", ["Português (Brasil)", "English"], ["pt_BR", "en"])
	_body.add_child(UIKit.label("Teclado: WASD/setas mover · Shift correr · E interagir · F habilidade de campo · Tab trocar líder · Z/C câmera · Esc menu", 16, "text", UIKit.INK_DIM))
	_body.add_child(UIKit.label("Combate: Espaço esquivar · E aparar · Enter confirmar · Esc voltar.  Controle: Ⓐ confirmar/interagir · Ⓑ esquivar · RB aparar", 16, "text", UIKit.INK_DIM))
	var first := _body.find_children("*", "Slider", true, false)
	if not first.is_empty():
		(first[0] as Control).grab_focus()


func _section(t: String) -> void:
	_body.add_child(UIKit.label(t, 25, "title_med", UIKit.AMBER))


func _row(label: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l := UIKit.label(label, 20, "text", UIKit.INK)
	l.custom_minimum_size = Vector2(430, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	_body.add_child(h)
	return h


func _slider(label: String, key: String, mn: float, mx: float, step: float, percent: bool, fmt: String = "") -> void:
	var h := _row(label)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = float(Settings.get(key))
	s.custom_minimum_size = Vector2(240, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var v := UIKit.label("", 19, "bold", UIKit.AMBER_LIGHT)
	h.add_child(v)
	var upd := func(x: float):
		v.text = ("%d%%" % int(round(x * 100.0))) if percent else (fmt % x)
	upd.call(s.value)
	s.value_changed.connect(func(x: float):
		Settings.set(key, x)
		upd.call(x)
		Settings.apply())


func _toggle(label: String, key: String) -> void:
	var h := _row(label)
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.get(key))
	c.toggled.connect(func(on: bool):
		Settings.set(key, on)
		Settings.apply())
	h.add_child(c)


func _options(label: String, key: String, names: Array, values: Array = []) -> void:
	var h := _row(label)
	var o := OptionButton.new()
	for n in names:
		o.add_item(n)
	var cur = Settings.get(key)
	o.selected = values.find(cur) if not values.is_empty() else int(cur)
	UIKit.style_button(o, 19)
	o.item_selected.connect(func(i: int):
		Settings.set(key, values[i] if not values.is_empty() else i)
		Settings.apply())
	h.add_child(o)


func close() -> void:
	Settings.save_settings()
	super.close()
