class_name RegionMapView
extends Control
## Mapa desenhado a partir da área caminhável da região: trilhas como pinceladas de âmbar sobre papel
## de casca, névoa nas partes não visitadas, marcadores de missão, descanso, baús e a posição do grupo.

var region: WorldRegion
var _bounds := Rect2(-20, -112, 40, 128)


func _ready() -> void:
	custom_minimum_size = Vector2(500, 420)
	resized.connect(queue_redraw)


func _to_screen(p: Vector2) -> Vector2:
	var s := size
	var k := minf(s.x / _bounds.size.x, s.y / _bounds.size.y) * 0.95
	var off := (s - _bounds.size * k) * 0.5
	return off + (p - _bounds.position) * k


func _scale() -> float:
	return minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * 0.95


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.11, 0.07, 0.9))
	if region == null:
		draw_string(UIKit.font(UIKit.FONT_ITALIC), Vector2(20, 40), "Sem mapa nesta área.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.INK_DIM)
		return
	var k := _scale()
	var w := region.walk
	var paper := Color(0.86, 0.72, 0.48)
	var ink := Color(0.35, 0.2, 0.1)
	# contorno (tinta) e preenchimento (papel)
	for pass_i in 2:
		var grow := 0.6 if pass_i == 0 else 0.0
		var col := ink if pass_i == 0 else paper
		for c in w.circles:
			draw_circle(_to_screen(c["c"]), (c["r"] + grow) * k, col)
		for s in w.capsules:
			var a := _to_screen(s["a"])
			var b := _to_screen(s["b"])
			draw_line(a, b, col, (s["r"] + grow) * 2.0 * k)
			draw_circle(a, (s["r"] + grow) * k, col)
			draw_circle(b, (s["r"] + grow) * k, col)
	# névoa: células não visitadas
	var cell := 6.0
	var y := _bounds.position.y
	while y < _bounds.end.y:
		var x := _bounds.position.x
		while x < _bounds.end.x:
			var key := "%s:%d:%d" % [region.scene_file_path.get_file().get_basename(), int(floor(x / cell)), int(floor(y / cell))]
			if not GameState.visited_map_cells.has(key):
				draw_rect(Rect2(_to_screen(Vector2(x, y)), Vector2(cell, cell) * k), Color(0.12, 0.08, 0.05, 0.88))
			x += cell
		y += cell
	var f := UIKit.font(UIKit.FONT_TEXT_BOLD)
	# marcadores
	for n in region.get_tree().get_nodes_in_group(&"interagiveis"):
		var it := n as Interactable
		if it == null or not it.available():
			continue
		var p := Vector2(it.global_position.x, it.global_position.z)
		if not _visited(p):
			continue
		var sp := _to_screen(p)
		match it.kind:
			&"descansar":
				draw_string(f, sp + Vector2(-8, 8), "✿", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.5, 0.6))
			&"abrir":
				draw_rect(Rect2(sp - Vector2(6, 6), Vector2(12, 12)), Color(0.55, 0.32, 0.12))
			&"falar":
				var npc: NPC = it.data.get("npc")
				if npc and npc._marker and npc._marker.visible:
					draw_string(f, sp + Vector2(-8, 8), "◆", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.AMBER)
	# nomes de áreas
	for z in region.zones:
		if float(z["r"]) > 100.0 or not _visited(z["c"]):
			continue
		var tp := _to_screen(z["c"])
		var t: String = z["nome"]
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(f, tp + Vector2(-tw * 0.5 + 40, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	# grupo
	if region.player:
		var pp := region.player.global_position
		var ps := _to_screen(Vector2(pp.x, pp.z))
		draw_circle(ps, 9, Color(0.95, 0.35, 0.2))
		draw_arc(ps, 13, 0, TAU, 24, Color(1, 0.9, 0.7), 2.0)
	draw_string(f, Vector2(size.x - 60, 34), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)


func _visited(p: Vector2) -> bool:
	var key := "%s:%d:%d" % [region.scene_file_path.get_file().get_basename(), int(floor(p.x / 6.0)), int(floor(p.y / 6.0))]
	return GameState.visited_map_cells.has(key)
