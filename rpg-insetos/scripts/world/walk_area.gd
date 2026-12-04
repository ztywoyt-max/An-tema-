class_name WalkArea
extends RefCounted
## Área caminhável da exploração descrita como união de corredores (cápsulas) e clareiras (círculos),
## no plano XZ. Mais leve e previsível que centenas de colisores: o cenário pintado fica fora dela.
## Bloqueios (capinzal, casca, guarda no portão) são círculos removíveis que recortam a área.

var capsules: Array = []   # [{a: Vector2, b: Vector2, r: float}]
var circles: Array = []    # [{c: Vector2, r: float}]
var blockers: Dictionary = {}  # id -> {c: Vector2, r: float}


func add_path(points: PackedVector2Array, radius: float) -> void:
	for i in points.size() - 1:
		capsules.append({"a": points[i], "b": points[i + 1], "r": radius})


func add_circle(center: Vector2, radius: float) -> void:
	circles.append({"c": center, "r": radius})


func add_blocker(id: StringName, center: Vector2, radius: float) -> void:
	blockers[id] = {"c": center, "r": radius}


func remove_blocker(id: StringName) -> void:
	blockers.erase(id)


static func _closest_on_segment(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.000001:
		return a
	return a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)


## Distância até a borda da área (0 se dentro). Ignora bloqueios.
func distance_outside(p: Vector2) -> float:
	var best := INF
	for s in capsules:
		var d: float = p.distance_to(_closest_on_segment(p, s["a"], s["b"])) - s["r"]
		best = minf(best, d)
	for c in circles:
		best = minf(best, p.distance_to(c["c"]) - c["r"])
	return maxf(0.0, best)


func contains(p: Vector2, margin: float = 0.0) -> bool:
	if distance_outside(p) > margin:
		return false
	for id in blockers:
		var b: Dictionary = blockers[id]
		if p.distance_to(b["c"]) < b["r"]:
			return false
	return true


## Ponto mais próximo de `p` dentro da área (sem considerar bloqueios).
func project(p: Vector2) -> Vector2:
	var best := p
	var best_d := INF
	for s in capsules:
		var q := _closest_on_segment(p, s["a"], s["b"])
		var d := p.distance_to(q)
		if d <= s["r"]:
			return p
		var cand: Vector2 = q + (p - q).normalized() * (s["r"] - 0.01)
		if d - s["r"] < best_d:
			best_d = d - s["r"]
			best = cand
	for c in circles:
		var d2: float = p.distance_to(c["c"])
		if d2 <= c["r"]:
			return p
		if d2 - c["r"] < best_d:
			best_d = d2 - c["r"]
			best = c["c"] + (p - c["c"]).normalized() * (c["r"] - 0.01)
	return best


## Move de `from` para `to` deslizando pelas bordas e contornando bloqueios.
func constrain(from: Vector2, to: Vector2) -> Vector2:
	var p := to
	for i in 3:
		p = project(p)
		for id in blockers:
			var b: Dictionary = blockers[id]
			var d: float = p.distance_to(b["c"])
			if d < b["r"]:
				var dir: Vector2 = (p - b["c"]) if d > 0.001 else (from - b["c"])
				p = b["c"] + dir.normalized() * (b["r"] + 0.01)
	if not contains(p, 0.05):
		return from
	return p
