class_name TargetArrow
extends Control
## Cursor de alvo desenhado (garra de âmbar apontando para baixo) — usado se não houver textura.

func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var t := Time.get_ticks_msec() * 0.006
	var glow := 0.6 + 0.4 * sin(t)
	var pts := PackedVector2Array([c + Vector2(0, 24), c + Vector2(-18, -14), c + Vector2(-6, -8), c + Vector2(0, -24),
		c + Vector2(6, -8), c + Vector2(18, -14)])
	draw_colored_polygon(pts, Color(0.1, 0.05, 0.02, 0.9))
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.72 + Vector2(0, 2))
	draw_colored_polygon(inner, Color(1.0, 0.75 + 0.15 * glow, 0.3, 1.0))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 0.95, 0.75, glow), 2.0, true)
