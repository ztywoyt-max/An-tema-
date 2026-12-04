class_name Medallion
extends Control
## Medalhão redondo (ordem de turnos, retratos): imagem recortada em círculo com aro de quitina/âmbar.

@export var texture: Texture2D:
	set(v):
		texture = v
		queue_redraw()
@export var ring_color: Color = Color("c89048"):
	set(v):
		ring_color = v
		queue_redraw()
@export var highlight: bool = false:
	set(v):
		highlight = v
		queue_redraw()
@export var dim: bool = false:
	set(v):
		dim = v
		queue_redraw()
@export var bg_color: Color = Color(0.12, 0.07, 0.04)
var badge_text: String = ""
var _t: float = 0.0


func _process(delta: float) -> void:
	if highlight:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 2.0
	if highlight:
		var a := 0.45 + 0.25 * sin(_t * 5.0)
		draw_circle(c, r + 4.0, Color(1.0, 0.85, 0.45, a))
	draw_circle(c, r, Color(0.04, 0.02, 0.01))
	draw_circle(c, r - 3.0, bg_color)
	if texture:
		# desenha a textura recortada em círculo via polígono com UV
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var n := 40
		var ri := r - 4.0
		for i in n:
			var a := TAU * i / n
			var p := Vector2(cos(a), sin(a))
			pts.append(c + p * ri)
			uvs.append(Vector2(0.5, 0.5) + p * 0.5)
		var col := Color(1, 1, 1) if not dim else Color(0.45, 0.42, 0.4)
		draw_colored_polygon(pts, col, uvs, texture)
	draw_arc(c, r - 1.5, 0, TAU, 48, Color(0.05, 0.03, 0.02), 4.0, true)
	draw_arc(c, r - 2.5, 0, TAU, 48, ring_color, 3.0, true)
	draw_arc(c, r - 5.5, PI * 1.05, PI * 1.6, 16, Color(1, 0.95, 0.8, 0.45), 2.0, true)
	if badge_text != "":
		var f := UIKit.font(UIKit.FONT_TEXT_BOLD)
		var fs := int(r * 0.55)
		var w := f.get_string_size(badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(c.x - w * 0.5, size.y - 2)
		draw_string_outline(f, p, badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
		draw_string(f, p, badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIKit.INK)
