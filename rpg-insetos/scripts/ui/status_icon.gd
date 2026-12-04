class_name StatusIcon
extends Control
## Ícone de condição (usa ui/icones/<id>.png se existir; senão um selo colorido com a inicial).

var data: StatusData
var turns: int = 0
var stacks: int = 1
var shield: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var col := data.cor if data else Color("9ad0e0")
	var tex: Texture2D = UIKit.icon(data.icone) if data and data.icone != "" else UIKit.icon("escudo")
	draw_circle(c, r, Color(0.05, 0.03, 0.02, 0.9))
	if tex:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size).grow(-2), false)
	else:
		draw_circle(c, r - 2.0, col.darkened(0.25))
		draw_arc(c, r - 2.0, 0, TAU, 24, col.lightened(0.3), 1.5, true)
		var f := UIKit.font(UIKit.FONT_TEXT_BOLD)
		var ch := "◆" if shield > 0.0 else (data.nome.substr(0, 1) if data else "?")
		var fs := int(r * 1.2)
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, c + Vector2(-w * 0.5, fs * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.08, 0.04, 0.02))
	if data and not data.positivo:
		draw_arc(c, r - 0.5, 0, TAU, 24, Color(0.9, 0.3, 0.25), 1.5, true)
	if stacks > 1:
		var f2 := UIKit.font(UIKit.FONT_TEXT_BOLD)
		draw_string_outline(f2, Vector2(size.x - 8, size.y), str(stacks), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
		draw_string(f2, Vector2(size.x - 8, size.y), str(stacks), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
