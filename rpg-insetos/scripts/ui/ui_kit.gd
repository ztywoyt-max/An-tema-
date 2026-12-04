class_name UIKit
extends RefCounted
## Kit visual da interface: resina, quitina, seda e âmbar. Usa as texturas pintadas de
## res://assets/art/ui quando existem (9-slice) e estilos equivalentes como reserva.

const UI_DIR := "res://assets/art/ui/"
const FONT_TITLE := "res://assets/fonts/AlegreyaSC-Bold.ttf"
const FONT_TITLE_MED := "res://assets/fonts/AlegreyaSC-Medium.ttf"
const FONT_TEXT := "res://assets/fonts/AlegreyaSans-Medium.ttf"
const FONT_TEXT_BOLD := "res://assets/fonts/AlegreyaSans-Bold.ttf"
const FONT_ITALIC := "res://assets/fonts/Alegreya-Italic-Variable.ttf"
const FONT_SERIF := "res://assets/fonts/Alegreya-Variable.ttf"

const AMBER := Color("e8b04a")
const AMBER_LIGHT := Color("f6dc98")
const RESIN := Color("3a2414")
const RESIN_DARK := Color("1d120a")
const INK := Color("f3e7cc")
const INK_DIM := Color("b9a785")
const HP := Color("d9573f")
const HP_LIGHT := Color("f28a62")
const EP := Color("5aa8c8")
const POSTURE := Color("e8c060")
const HEAL := Color("9be07a")
const CRIT := Color("ffd25a")

static var _cache: Dictionary = {}


static func font(path: String) -> Font:
	if _cache.has(path):
		return _cache[path]
	var f: Font = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	_cache[path] = f
	return f


static func ui_tex(name: String) -> Texture2D:
	var path := UI_DIR + name + ".png"
	var key := "tex:" + path
	if _cache.has(key):
		return _cache[key]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_cache[key] = t
	return t


static func icon(name: String) -> Texture2D:
	return ui_tex("icones/" + name)


## Painel: "resina" (âmbar escuro translúcido), "folha" (verde-escuro), "seda" (claro), "quitina" (botão).
static func panel(kind: String = "resina", margin: int = 18) -> StyleBox:
	var key := "panel:%s:%d" % [kind, margin]
	if _cache.has(key):
		return _cache[key]
	var sb: StyleBox
	var t := ui_tex("painel_" + kind)
	if t:
		var st := StyleBoxTexture.new()
		st.texture = t
		var m := int(t.get_width() * 0.28)
		st.texture_margin_left = m
		st.texture_margin_right = m
		st.texture_margin_top = m
		st.texture_margin_bottom = m
		st.content_margin_left = margin + 6
		st.content_margin_right = margin + 6
		st.content_margin_top = margin
		st.content_margin_bottom = margin
		sb = st
	else:
		var f := StyleBoxFlat.new()
		match kind:
			"folha":
				f.bg_color = Color(0.09, 0.12, 0.07, 0.9)
				f.border_color = Color(0.55, 0.62, 0.32)
			"seda":
				f.bg_color = Color(0.93, 0.89, 0.8, 0.95)
				f.border_color = Color(0.7, 0.6, 0.42)
			"quitina":
				f.bg_color = Color(0.16, 0.1, 0.06, 0.92)
				f.border_color = Color(0.6, 0.42, 0.2)
			_:
				f.bg_color = Color(0.13, 0.08, 0.04, 0.88)
				f.border_color = Color(0.78, 0.55, 0.24)
		f.set_border_width_all(2)
		f.set_corner_radius_all(14)
		f.corner_detail = 6
		f.shadow_color = Color(0, 0, 0, 0.45)
		f.shadow_size = 8
		f.set_content_margin_all(margin)
		sb = f
	_cache[key] = sb
	return sb


static func button_style(state: String) -> StyleBox:
	var key := "btn:" + state
	if _cache.has(key):
		return _cache[key]
	var sb: StyleBox
	var t := ui_tex("botao_" + state)
	if t:
		var st := StyleBoxTexture.new()
		st.texture = t
		var m := int(t.get_height() * 0.4)
		st.texture_margin_left = m
		st.texture_margin_right = m
		st.texture_margin_top = m
		st.texture_margin_bottom = m
		st.content_margin_left = 22
		st.content_margin_right = 22
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		sb = st
	else:
		var f := StyleBoxFlat.new()
		f.set_corner_radius_all(10)
		f.set_border_width_all(2)
		f.content_margin_left = 22
		f.content_margin_right = 22
		f.content_margin_top = 8
		f.content_margin_bottom = 8
		match state:
			"foco":
				f.bg_color = Color(0.55, 0.33, 0.1, 0.95)
				f.border_color = AMBER_LIGHT
			"pressionado":
				f.bg_color = Color(0.35, 0.2, 0.06, 0.95)
				f.border_color = AMBER
			"desativado":
				f.bg_color = Color(0.12, 0.09, 0.07, 0.7)
				f.border_color = Color(0.3, 0.25, 0.2)
			_:
				f.bg_color = Color(0.2, 0.12, 0.06, 0.9)
				f.border_color = Color(0.55, 0.38, 0.18)
		sb = f
	_cache[key] = sb
	return sb


static func style_button(b: BaseButton, font_size: int = 24) -> void:
	b.add_theme_stylebox_override("normal", button_style("normal"))
	b.add_theme_stylebox_override("hover", button_style("foco"))
	b.add_theme_stylebox_override("focus", button_style("foco"))
	b.add_theme_stylebox_override("pressed", button_style("pressionado"))
	b.add_theme_stylebox_override("disabled", button_style("desativado"))
	if b is Button:
		b.add_theme_font_override("font", font(FONT_TEXT_BOLD))
		b.add_theme_font_size_override("font_size", font_size)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", Color(1, 0.97, 0.88))
		b.add_theme_color_override("font_focus_color", Color(1, 0.97, 0.88))
		b.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.38))


static func label(text: String, size: int = 22, kind: String = "text", color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	var path := FONT_TEXT
	match kind:
		"title": path = FONT_TITLE
		"title_med": path = FONT_TITLE_MED
		"bold": path = FONT_TEXT_BOLD
		"italic": path = FONT_ITALIC
		"serif": path = FONT_SERIF
	l.add_theme_font_override("font", font(path))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 4)
	return l


static func outline_label(l: Label, outline: int = 6, color: Color = Color(0.08, 0.04, 0.02, 0.9)) -> Label:
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", color)
	return l


## Barra de valor com preenchimento pintado (vida, energia, postura) e "rastro" de dano.
static func bar(kind: String, w: float, h: float) -> ValueBar:
	var b := ValueBar.new()
	b.kind = kind
	b.custom_minimum_size = Vector2(w, h)
	return b


static func build_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font(FONT_TEXT)
	th.default_font_size = 22
	for cls in ["Button", "OptionButton", "MenuButton"]:
		th.set_stylebox("normal", cls, button_style("normal"))
		th.set_stylebox("hover", cls, button_style("foco"))
		th.set_stylebox("focus", cls, button_style("foco"))
		th.set_stylebox("pressed", cls, button_style("pressionado"))
		th.set_stylebox("disabled", cls, button_style("desativado"))
		th.set_color("font_color", cls, INK)
		th.set_color("font_hover_color", cls, Color(1, 0.97, 0.88))
		th.set_color("font_focus_color", cls, Color(1, 0.97, 0.88))
		th.set_color("font_pressed_color", cls, AMBER_LIGHT)
		th.set_color("font_disabled_color", cls, Color(0.5, 0.45, 0.38))
		th.set_font("font", cls, font(FONT_TEXT_BOLD))
	th.set_stylebox("panel", "PanelContainer", panel("resina"))
	th.set_stylebox("panel", "Panel", panel("resina"))
	th.set_color("font_color", "Label", INK)
	th.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	th.set_constant("shadow_offset_y", "Label", 2)
	th.set_color("default_color", "RichTextLabel", INK)
	th.set_font("normal_font", "RichTextLabel", font(FONT_TEXT))
	th.set_font("bold_font", "RichTextLabel", font(FONT_TEXT_BOLD))
	th.set_font("italics_font", "RichTextLabel", font(FONT_ITALIC))
	var grab := StyleBoxFlat.new()
	grab.bg_color = AMBER
	grab.set_corner_radius_all(8)
	th.set_stylebox("grabber_area", "HSlider", _slider_fill())
	th.set_stylebox("grabber_area_highlight", "HSlider", _slider_fill())
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.1, 0.06, 0.03, 0.9)
	track.set_corner_radius_all(6)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	th.set_stylebox("slider", "HSlider", track)
	var gt := ui_tex("grabber")
	if gt:
		th.set_icon("grabber", "HSlider", gt)
		th.set_icon("grabber_highlight", "HSlider", gt)
	var sep := StyleBoxLine.new()
	sep.color = Color(0.78, 0.55, 0.24, 0.5)
	sep.thickness = 2
	th.set_stylebox("separator", "HSeparator", sep)
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(0.1, 0.06, 0.03, 0.6)
	sc.set_corner_radius_all(4)
	th.set_stylebox("scroll", "VScrollBar", sc)
	var sg := StyleBoxFlat.new()
	sg.bg_color = Color(0.78, 0.55, 0.24, 0.8)
	sg.set_corner_radius_all(4)
	th.set_stylebox("grabber", "VScrollBar", sg)
	th.set_stylebox("grabber_highlight", "VScrollBar", sg)
	var tip := panel("resina", 10)
	th.set_stylebox("panel", "TooltipPanel", tip)
	return th


static func _slider_fill() -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = AMBER
	f.set_corner_radius_all(6)
	f.content_margin_top = 4
	f.content_margin_bottom = 4
	return f


## Cor do recurso exclusivo de cada espécie.
static func resource_color(species_id: StringName) -> Color:
	match species_id:
		&"besouro": return Color("72d07a")
		&"borboleta": return Color("f2a2e0")
		&"louva_deus": return Color("d8f0a0")
	return AMBER


static func pattern_color(p: StringName) -> Color:
	match p:
		&"aurora": return Color("ffd27a")
		&"brasa": return Color("ff6a3a")
		&"veu": return Color("b8d8ff")
		&"miragem": return Color("d49cff")
	return Color.WHITE


static func pattern_name(p: StringName) -> String:
	match p:
		&"aurora": return "Aurora"
		&"brasa": return "Brasa"
		&"veu": return "Véu"
		&"miragem": return "Miragem"
	return String(p)


## Retrato de um rig: usa ui/retratos/<nome>.png se existir; senão recorta a prévia do rig.
static func portrait(rig_dir: String, retrato: String = "") -> Texture2D:
	var key := "portrait:" + rig_dir + retrato
	if _cache.has(key):
		return _cache[key]
	var t: Texture2D = null
	if retrato != "":
		t = ui_tex("retratos/" + retrato)
	if t == null:
		var p := rig_dir.path_join("_preview.png")
		var img: Image = null
		if ResourceLoader.exists(p):
			var tex: Texture2D = load(p)
			img = tex.get_image()
		elif FileAccess.file_exists(p):
			img = Image.load_from_file(p)
		if img:
			if img.is_compressed():
				img.decompress()
			var used := img.get_used_rect()
			var side := mini(used.size.x, used.size.y)
			var rect := Rect2i(used.position.x + (used.size.x - side) / 2, used.position.y, side, side)
			var crop := img.get_region(rect)
			crop.resize(192, 192, Image.INTERPOLATE_LANCZOS)
			t = ImageTexture.create_from_image(crop)
	_cache[key] = t
	return t
