class_name ValueBar
extends Control
## Barra pintada com "rastro" (o dano recente desce devagar), brilho e segmentos opcionais.

@export var kind: String = "vida"
@export var max_value: float = 100.0
@export var value: float = 100.0:
	set(v):
		var old := value
		value = clampf(v, 0.0, max_value)
		if is_inside_tree():
			if value < old:
				_trail_delay = 0.35
			else:
				_trail = value
			queue_redraw()
@export var segments: int = 0
@export var show_text: bool = false
@export var fill_override: Color = Color(0, 0, 0, 0)

var _trail: float = 100.0
var _trail_delay: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	_trail = value


func setup(v: float, m: float) -> void:
	max_value = maxf(1.0, m)
	value = v
	_trail = value
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	if _trail > value:
		if _trail_delay > 0.0:
			_trail_delay -= delta
		else:
			_trail = maxf(value, _trail - max_value * delta * 0.9)
		queue_redraw()
	elif kind == "impeto" and value >= max_value:
		queue_redraw()


func _colors() -> Array:
	if fill_override.a > 0.0:
		return [fill_override.darkened(0.35), fill_override, fill_override.lightened(0.35)]
	match kind:
		"vida": return [Color("8e2a1c"), UIKit.HP, UIKit.HP_LIGHT]
		"vida_chefe": return [Color("6e1a12"), Color("c8402a"), Color("ff9a5a")]
		"energia": return [Color("1f4a63"), UIKit.EP, Color("a8e2f2")]
		"postura": return [Color("6a4a10"), UIKit.POSTURE, Color("fff0b0")]
		"impeto": return [Color("5a3a0a"), Color("f0b030"), Color("fff2b0")]
		"parte": return [Color("4a3a2a"), Color("c8a070"), Color("f0dcb0")]
	return [Color("444"), Color("aaa"), Color("fff")]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var rad := minf(size.y * 0.5, 8.0)
	var cols := _colors()
	# fundo escuro com borda de quitina
	draw_style_box(_box(Color(0.06, 0.035, 0.02, 0.92), Color(0.5, 0.34, 0.16, 0.95), rad, 2), r)
	var inner := r.grow(-3.0)
	if inner.size.x <= 0:
		return
	var f := value / maxf(1.0, max_value)
	var tf := _trail / maxf(1.0, max_value)
	if tf > f:
		draw_style_box(_box(Color(1.0, 0.92, 0.75, 0.85), Color(0, 0, 0, 0), rad - 2, 0),
			Rect2(inner.position, Vector2(inner.size.x * tf, inner.size.y)))
	if f > 0.0:
		var fr := Rect2(inner.position, Vector2(maxf(inner.size.x * f, 2.0), inner.size.y))
		draw_style_box(_box(cols[1], Color(0, 0, 0, 0), rad - 2, 0), fr)
		# brilho superior (resina)
		var hl := Rect2(fr.position + Vector2(2, 1), Vector2(maxf(fr.size.x - 4, 0), fr.size.y * 0.38))
		draw_style_box(_box(Color(cols[2].r, cols[2].g, cols[2].b, 0.45), Color(0, 0, 0, 0), rad - 3, 0), hl)
		# sombra inferior
		var sh := Rect2(fr.position + Vector2(0, fr.size.y * 0.7), Vector2(fr.size.x, fr.size.y * 0.3))
		draw_style_box(_box(Color(cols[0].r, cols[0].g, cols[0].b, 0.5), Color(0, 0, 0, 0), rad - 3, 0), sh)
	if segments > 1:
		for i in range(1, segments):
			var x := inner.position.x + inner.size.x * float(i) / segments
			draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0.05, 0.03, 0.02, 0.8), 2.0)
	if kind == "impeto" and value >= max_value:
		var a := 0.35 + 0.35 * sin(_pulse * 6.0)
		draw_style_box(_box(Color(1, 0.9, 0.5, a), Color(0, 0, 0, 0), rad, 0), r)
	if show_text:
		var fnt := UIKit.font(UIKit.FONT_TEXT_BOLD)
		var fs := int(clampf(size.y * 0.8, 11, 20))
		var txt := "%d / %d" % [int(round(value)), int(round(max_value))]
		var w := fnt.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2(size.x - w - 6, size.y * 0.5 + fs * 0.36)
		draw_string_outline(fnt, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
		draw_string(fnt, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIKit.INK)


func _box(bg: Color, border: Color, radius: float, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(int(maxf(radius, 0)))
	s.anti_aliasing = true
	return s
