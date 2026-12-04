class_name ReactionRing
extends Control
## Anel de reação: fecha-se sobre o alvo exatamente no instante do golpe. A faixa interna marca a
## janela de "aparar perfeito"; a externa, a de esquiva. Justo, legível e ajustável (acessibilidade).

var active := false
var center := Vector2.ZERO
var t_hit := 0.0          # instante do golpe (ms do relógio do jogo)
var t_start := 0.0
var color := Color(1.0, 0.85, 0.4)
var parry_window := 0.12
var dodge_window := 0.22
var label := ""
var _flash := 0.0
var _flash_color := Color.WHITE
var _flash_text := ""


func start(screen_pos: Vector2, hit_at_ms: float, lead_s: float, c: Color, pw: float, dw: float, lbl: String = "") -> void:
	active = true
	center = screen_pos
	t_hit = hit_at_ms
	t_start = hit_at_ms - lead_s * 1000.0
	color = c
	parry_window = pw
	dodge_window = dw
	label = lbl
	queue_redraw()


func stop() -> void:
	active = false
	queue_redraw()


func feedback(text: String, c: Color) -> void:
	_flash = 1.0
	_flash_color = c
	_flash_text = text


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.6)
	if active or _flash > 0.0:
		queue_redraw()


func _draw() -> void:
	var now := float(Time.get_ticks_msec())
	if active:
		var total := maxf(1.0, t_hit - t_start)
		var k := clampf((t_hit - now) / total, -0.3, 1.0)  # 1 → 0 no golpe
		var r_target := 46.0
		var r := r_target + 150.0 * maxf(k, 0.0)
		# alvo fixo (onde o anel deve encontrar)
		draw_arc(center, r_target, 0, TAU, 64, Color(0, 0, 0, 0.55), 9.0, true)
		draw_arc(center, r_target, 0, TAU, 64, Color(1, 0.95, 0.8, 0.9), 3.0, true)
		# faixa da janela de esquiva e de aparar (em pixels equivalentes ao tempo)
		var px_per_s := 150.0 / maxf(0.05, total / 1000.0)
		var dw := minf(dodge_window * px_per_s, 60.0)
		var pw := minf(parry_window * px_per_s, 40.0)
		draw_arc(center, r_target + dw * 0.5, 0, TAU, 64, Color(0.6, 0.85, 1.0, 0.18), dw, true)
		draw_arc(center, r_target + pw * 0.5, 0, TAU, 64, Color(1.0, 0.9, 0.4, 0.28), pw, true)
		# anel que se fecha
		var a := clampf(1.2 - k, 0.3, 1.0)
		draw_arc(center, r, 0, TAU, 72, Color(0, 0, 0, 0.6 * a), 10.0, true)
		draw_arc(center, r, 0, TAU, 72, Color(color.r, color.g, color.b, a), 5.0, true)
		for i in 4:
			var ang := TAU * i / 4.0 + now * 0.002
			var p := center + Vector2(cos(ang), sin(ang)) * r
			draw_circle(p, 5.0, Color(color.r, color.g, color.b, a))
		if label != "":
			var f := UIKit.font(UIKit.FONT_TEXT_BOLD)
			var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var lp := center + Vector2(-w * 0.5, r_target + 44)
			draw_string_outline(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.9))
			draw_string(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.INK)
	if _flash > 0.0 and _flash_text != "":
		var f2 := UIKit.font(UIKit.FONT_TITLE)
		var fs := int(40 + 10 * _flash)
		var w2 := f2.get_string_size(_flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p2 := center + Vector2(-w2 * 0.5, -70 - (1.0 - _flash) * 30.0)
		var c2 := Color(_flash_color.r, _flash_color.g, _flash_color.b, clampf(_flash * 1.5, 0, 1))
		draw_string_outline(f2, p2, _flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0, 0, 0, c2.a * 0.9))
		draw_string(f2, p2, _flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c2)
		if active == false:
			draw_arc(center, 46.0 + (1.0 - _flash) * 80.0, 0, TAU, 64, c2, 4.0 * _flash, true)
